extends RefCounted
## Pixel fronts use quantised rings and broken Max-only radial streaks in the impact plane. The opaque
## centre stays free. No animation nodes, timers or materials per contact.
const Batch=preload("res://flow53/batch.gd")
const LIMIT=[8,4,2,2]
const STEPS=[64,40,28,20]
const DURATION=.279
const TINT=["ff923b","ffc077","73bcff","ff5b26","ffd680","84ecff","ffc151","ff9346"]
const COUNT=[14,5,7,13,22,25,11,4]
const FORCE=[1.12,.84,.66,1.22,1.38,1.56,1.28,.99]
var room:Node
var fronts:Array[Dictionary]=[]
var pixels:MultiMesh
var painted:=0
var blades61:MultiMesh
const DAGGER_LIMIT=12
const DAGGER_PIXELS=8

func setup(h:Node)->void:
	room=h
	# All swarm weapons share one depth-tested batch, including every tail.
	blades61=Batch.create(h,"HolySwarm61",DAGGER_LIMIT*DAGGER_PIXELS)
	blades61.mesh.material.emission_enabled=true
	blades61.mesh.material.emission=Color("563813")
	blades61.mesh.material.emission_energy_multiplier=1.95
	pixels=Batch.create(h,"PixelFront55",LIMIT[0]*STEPS[0]*3)
	pixels.mesh.material.emission_enabled=true
	pixels.mesh.material.emission=Color("2d2119")
	pixels.mesh.material.emission_energy_multiplier=1.6

func reset()->void:
	fronts.clear()
	painted=0
	if pixels:pixels.visible_instance_count=0
	if blades61:blades61.visible_instance_count=0

func wave(at:Vector3,normal:Vector3,tone:Color,radius:float,major:=false)->void:
	var level:int=room.fight.splatter53.preset()
	if not at.is_finite() or room.eye.global_position.distance_squared_to(at)>625.:return
	if room.eye.is_position_behind(at) and room.eye.global_position.distance_squared_to(at)>pow(radius+1.,2.):return
	var n:=normal.normalized() if normal.length_squared()>.0001 else Vector3.UP
	var x:=n.cross(Vector3.UP if absf(n.y)<.96 else Vector3.RIGHT).normalized()
	var y:=x.cross(n)
	while fronts.size()>=LIMIT[level]:
		var cut:=0
		for i in fronts.size():
			if not fronts[i].major:
				cut=i
				break
		if not major and fronts[cut].major:return
		fronts.remove_at(cut)
	fronts.append({"at":at,"x":x,"y":y,"n":n,"tone":tone,"r":radius,"age":0.,"major":major})

func blades(level:int)->void:
	var fight=room.fight
	var darts:Array=fight.kit50.runes.darts
	if darts.is_empty() or fight.moves.active():
		if blades61.visible_instance_count:blades61.visible_instance_count=0
		return
	var eye:Camera3D=room.eye
	var frame:=eye.global_basis
	var drawn:=0
	for d in darts:
		if d.age<0. or d.wait>0.:continue
		var point:Vector3=d.p
		var relative:Vector3=point-eye.global_position
		var depth:float=-frame.z.dot(relative)
		if depth<.28 or absf(relative.dot(frame.x))>depth*2.7 or absf(relative.dot(frame.y))>depth*1.35:continue
		var dir:Vector3=d.v.normalized()
		if dir.length_squared()<.9:continue
		var wing:Vector3=frame.z.cross(dir)
		if wing.length_squared()<.02:wing=frame.x
		else:wing=wing.normalized()
		# Stepped quillons, bright edge and a broken trail. Retain the
		# silhouette at low detail but omit the trailing fragments.
		var count:=8 if level==0 and depth<24. else (6 if level<2 else 4)
		var unit:=clampf(.029+depth*.0016,.029,.074)
		for j in count:
			var offset:float=[0.,-2.,-4.,-6.,-4.,-4.,-9.,-13.][j]*unit
			var side:float=(1.61 if j==4 else (-1.61 if j==5 else 0.))*unit
			var p:=point+dir*offset+wing*side
			var width:float=[1.,1.45,2.4,.95,1.35,1.35,.85,.58][j]*unit
			var color:=Color("fff8ce" if j<2 else ("ffbc43" if j<6 else "f48828"))
			blades61.set_instance_transform(drawn,Transform3D(frame.scaled_local(Vector3(width,width,1.)),p))
			blades61.set_instance_color(drawn,color)
			drawn+=1
	blades61.visible_instance_count=drawn

func step(dt:float,level:int)->void:
	blades(level)
	if fronts.is_empty() and painted==0:return
	var cam:Camera3D=room.eye
	var axes:=cam.global_basis
	painted=0
	while fronts.size()>LIMIT[level]:fronts.pop_front()
	for i in range(fronts.size()-1,-1,-1):
		var row:=fronts[i]
		row.age+=dt
		var t:float=row.age/(.344 if level==0 and row.major else DURATION)
		if t>=1.:
			fronts.remove_at(i)
			continue
		var steps:int=STEPS[level]
		var rings:=(3 if level==0 else 2) if row.major and level<2 else 1
		var radius:float=row.r*(1.12 if level==0 and row.major else 1.)
		var front:float=.12+radius*(1.-pow(1.-t,2.7))
		var origin:Vector3=row.at+row.n*(.035+.13*t)
		for j in steps:
			var a:=TAU*float(j)/steps
			var spoke:Vector3=row.x*cos(a)+row.y*sin(a)
			for k in rings:
				if k==1 and j%4==0:continue
				if k==2 and (j%5>1 or t<.08):continue
				if t>.56 and (j*13%19)<(t-.56)*40.:continue
				var distance:float=front*(1.+t*.42 if k==2 else 1.-k*.23)
				var offset:Vector3=(spoke*distance).snapped(Vector3.ONE*.044)
				var p:=origin+offset
				var v:=p-cam.global_position
				var z:float=-v.dot(axes.z)
				if z<.49 or v.length_squared()<z*z*1.0017:continue
				var width:=minf(z*.045,(.081+.058*distance)*(1.-t*.7))
				var b:=axes.scaled_local(Vector3(width*(1. if j%3 else 1.41),width*(.69 if k else 1.),1.))
				if k==2:
					# Short, staggered shards break through the leading edge.
					var angle:=atan2(-spoke.dot(axes.x),spoke.dot(axes.y))
					b=axes*Basis(Vector3.BACK,angle)*Basis.from_scale(Vector3(width*.48,width*(1.33+j%3),1.))
				pixels.set_instance_transform(painted,Transform3D(b,p))
				pixels.set_instance_color(painted,Color("fff1c4") if (j+k)%4==0 else row.tone)
				painted+=1
	pixels.visible_instance_count=painted

func muzzle(slot:int,mod:bool,source:=Vector3.INF)->void:
	var b:Basis=room.eye.global_basis
	var offset:=b.x*(.27 if room.fight.saw.active else .07)-b.y*.165-b.z*.53
	var at:Vector3=source if source.is_finite() else room.eye.global_position+offset
	var dust=room.fight.splatter53
	var dir:Vector3=-b.z+Vector3.UP*(.33 if slot==3 else .1)
	var begin:int=dust.used
	var tint:=Color(TINT[slot])
	if slot==1 and mod:tint=Color("ff8635" if room.fight.modules9.key(1)=="micro" else "cdfaff")
	dust.burst(dust.ENERGY if slot in [2,5,6] else dust.SPARK,at,dir,COUNT[slot],FORCE[slot])
	for i in range(begin,dust.used):
		var a:float=TAU*(i-begin)/maxi(1,dust.used-begin)
		var v:Vector3=dust.vel[i]
		if slot in [0,4]:v=dir*3.1+b.x*cos(a)*2.5+b.y*sin(a)*1.1
		if slot in [2,5]:v=dir*4.5+(b.x*cos(a)+b.y*sin(a))*1.6
		if slot==6:v=dir*4.8+b.x*cos(a)*4.5
		dust.vel[i]=v
		dust.ink[i]=tint.lightened(.42 if i%3==0 else .0)
		dust.life[i]=.086+float(i%4)*.014
		dust.radius[i]*=.49
	if mod and slot in [2,6]:wave(at+dir*.6,dir,tint,1.45)
