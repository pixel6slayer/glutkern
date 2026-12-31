extends RefCounted
## Pixel debris lives in world space. A dense pool owns all simulation state,
## each material receives only the visible transforms. No Nodes per hit.
const Batch=preload("res://flow53/batch.gd")
const Book=preload("res://finish_book.gd")
enum { BLOOD, ICE, SPARK, METAL, ASH, FIRE, ENERGY, EMBER }
const CAP=[1360,656,260,152]
const BURST=[445,218,101,64]
const SIZE=[.082,.096,.077,.102,.069,.083,.073,.047]
const SPEED=[3.7,4.4,6.6,4.7,1.3,2.1,4.3,3.8]
const GRAVITY=[13.,12.,6.,15.,-.45,-2.,3.,1.4]
const LIFE=[.71,.66,.28,.74,.72,.44,.32,.72]
const MASK=[
	[".12.","2331","1232",".11."],
	["..23",".232","231.","1..."],
	["..3.","..3.",".2..",".1.."],
	[".333","222.","121.","11.."],
	["....","..21",".12.","...."],
	["..2.",".21.","2332","122."],
	[".2..","232.",".231","..1."],
	["....","..3.",".23.",".1.."]]
const PALETTE=[
	[Color("8b0912"),Color("c30612"),Color("fa2922")],
	[Color("77b9e8"),Color("adf4fe"),Color("eaffff")],
	[Color("ff9235"),Color("ffd460"),Color("fff0b0")],
	[Color("637181"),Color("b1b8c2"),Color("e1e4dd")],
	[Color("574039"),Color("8a7361"),Color("b6aa94")],
	[Color("ed4815"),Color("ff8024"),Color("ffd24b")],
	[Color("9552ed"),Color("c581ff"),Color("ede1ff")],
	[Color("c82e0d"),Color("fa6721"),Color("ffc373")],
	# The two alternative blood ramps follow the existing finish book.
	# Omit lime highlights reserved for attacks.
	[Color("28540e"),Color("486317"),Color("73841c")],
	[Color("0e268b"),Color("1b65e3"),Color("2ecaff")]]
var impact:=preload("res://visual55/impact.gd").new()
var residue:=preload("res://visual55/residue.gd").new()
var swept:=PackedByteArray()
var room:Node
var meshes:Array[MultiMesh]=[]
var pos:=PackedVector3Array()
var vel:=PackedVector3Array()
var life:=PackedFloat32Array()
var ground:=PackedFloat32Array()
var radius:=PackedFloat32Array()
var angle:=PackedFloat32Array()
var spin:=PackedFloat32Array()
var style:=PackedByteArray()
var ink:=PackedColorArray()
var visible:=PackedInt32Array()
var emitted:=PackedInt32Array()
var random:=RandomNumberGenerator.new()
var used:=0
var issued:=0
var contacts:=0
var landings:=0
var finishes:=0
var queries:=0
var last_point:=Vector3.INF

static func chip(kind:int)->Image:
	var im:=Image.create(4,4,false,Image.FORMAT_RGBA8)
	for y in 4:
		for x in 4:
			var code:int=MASK[kind][y].unicode_at(x)-48
			if code>0:
				var light:=.31+.23*code
				im.set_pixel(x,y,Color(light,light,light))
	return im

func setup(world:Node)->void:
	room=world
	impact.setup(room)
	residue.setup(room,chip(BLOOD))
	swept.resize(CAP[0])
	random.seed=53075
	for arr in [pos,vel,life,ground,radius,angle,spin,style,ink]:arr.resize(CAP[0])
	visible.resize(MASK.size())
	emitted.resize(MASK.size())
	for k in MASK.size():meshes.append(Batch.create(room,"Pixel53_"+str(k),CAP[0],chip(k)))
	clear()

func clear()->void:
	used=0
	impact.reset()
	residue.clear()
	issued=0
	queries=0
	visible.fill(0)
	for m in meshes:m.visible_instance_count=0

func preset()->int:
	return 3 if room.web_mobile_render_trim or room.compact_ui else room.hardware.index

# One vertical terrain probe per nearby burst, capped even for a shotgun.
# Debris has no collisions with the player and cannot affect gameplay RNG.
func burst(k:int,at:Vector3,dir:Vector3,n:int,force:=1.,tone:="",priority:=false)->void:
	if n<=0 or not at.is_finite() or not dir.is_finite() or not room:return
	var level:=preset()
	var reserve:int=0 if priority else BURST[level]/4
	var free:=mini(CAP[level]-used,BURST[level]-issued)-reserve
	if free<=0:return
	var d2:=at.distance_squared_to(room.eye.global_position)
	if d2>43.*43.:return
	if d2>64. and room.eye.is_position_behind(at):return
	var lod:=.20 if d2>24.*24. else (.47 if d2>12.*12. else 1.)
	if level==0 and d2<324. and (priority or k!=ENERGY):
		n=roundi(n*(1.38 if force>=1. else 1.19))
	n=mini(free,maxi(1,roundi(n*(4.25 if k in [BLOOD,METAL,ICE] else (2.03 if k in [SPARK,ASH,FIRE,EMBER] else 1.12))*lod*(1.-level*.15))))
	var floor_y:float=-INF
	if k in [BLOOD,ICE,METAL] and d2<324. and queries<6:
		queries+=1
		var floor_hit:Dictionary=room.footing.ray(at+Vector3.UP*.036,at+Vector3.DOWN*4.)
		if not floor_hit.is_empty() and floor_hit.normal.y>.5:floor_y=floor_hit.position.y+.021
	var palette:=k
	if k==BLOOD:
		if tone=="green":palette=8
		elif tone=="blue":palette=9
	var axis:=dir.normalized()
	var heft:=clampf(force,.35,1.65)
	last_point=at
	for j in n:
		var noise:=Vector3(random.randf_range(-1.,1.),random.randf_range(-.42,1.24),random.randf_range(-1.,1.))
		var velocity:Vector3=axis*(.82 if k!=ASH else .29)+noise*(.83 if k!=FIRE else .45)
		pos[used]=at
		vel[used]=velocity*SPEED[k]*heft*random.randf_range(.51,1.05)
		style[used]=k
		swept[used]=int(k in [BLOOD,METAL,ICE,SPARK] and d2<196. and (j%6==0 or j<2))
		radius[used]=SIZE[k]*random.randf_range(.39,1.55)*sqrt(heft)*(1. if lod==1. else 1.48)
		angle[used]=random.randf_range(-PI,PI)
		spin[used]=random.randf_range(-11.,11.) if k not in [SPARK,FIRE] else 0.
		ground[used]=floor_y
		life[used]=LIFE[k]*random.randf_range(.68,1.17)
		ink[used]=PALETTE[palette][random.randi_range(0,2)]
		if level==0 and d2<196. and j%6==0:
			# A heavy core drops first, finer edges shear off in the impact direction.
			if k in [METAL,ICE,BLOOD]:
				vel[used]*=.71
				radius[used]*=1.38
				spin[used]*=1.67
			elif k in [SPARK,EMBER]:
				vel[used]+=axis*3.1
				ink[used]=ink[used].lerp(Color("fff3bc"),.53)
				life[used]*=1.33
		used+=1
	issued+=n
	emitted[k]+=n

func remove(i:int)->void:
	used-=1
	if used==i:return
	pos[i]=pos[used]
	vel[i]=vel[used]
	ground[i]=ground[used]
	radius[i]=radius[used]
	angle[i]=angle[used]
	spin[i]=spin[used]
	life[i]=life[used]
	style[i]=style[used]
	swept[i]=swept[used]
	ink[i]=ink[used]

func tick(dt:float)->void:
	issued=0
	queries=0
	var profile:=preset()
	residue.tick(dt,profile)
	impact.step(dt,profile)
	used=mini(used,CAP[profile])
	visible.fill(0)
	var cam:Camera3D=room.eye
	var axes:=cam.global_basis
	var eye:=cam.global_position
	var i:=0
	while i<used:
		life[i]-=dt
		if life[i]<=0.:
			remove(i)
			continue
		var k:=style[i]
		var v:=vel[i]
		v.y-=GRAVITY[k]*dt
		var p:=pos[i]+v*dt
		# Only selected chips sweep geometry. Others use the inexpensive burst plane.
		if swept[i] and residue.casts<residue.CASTS[profile] and (v.y<0. or absf(v.x)+absf(v.z)>2.):
			residue.casts+=1
			var result:Dictionary=room.footing.ray(pos[i],p)
			if not result.is_empty():
				var n:Vector3=result.normal
				if n.length_squared()>.95:
					landings+=1
					if k!=SPARK:residue.add(result,ink[i],radius[i],k,profile)
					if k==BLOOD:
						remove(i)
						continue
					p=result.position+n*.023
					v=v.bounce(n)*.39
					swept[i]=0
					life[i]=minf(life[i],.16)
		if p.y<ground[i] and v.y<0.:
			landings+=1
			if k==BLOOD or v.y> -1.7:
				if k in [BLOOD,ICE,METAL] and residue.casts<residue.CASTS[profile] and i%3==0:
					residue.casts+=1
					var near:Dictionary=room.footing.ray(p+Vector3.UP*.43,p-Vector3.UP*.56)
					if not near.is_empty():residue.add(near,ink[i],radius[i],k,profile)
				remove(i)
				continue
			p.y=ground[i]
			v*=Vector3(.58,-.32,.58)
			life[i]=minf(life[i],.16)
		vel[i]=v*maxf(0.,1.-1.45*dt)
		pos[i]=p
		angle[i]+=spin[i]*dt
		var r:=p-eye
		var depth:float=-r.dot(axes.z)
		i+=1
		if depth<.38 or depth>46.:continue
		var x:=r.dot(axes.x)
		var y:=r.dot(axes.y)
		# Protect the sight line even on large impact fans at arm's length.
		if absf(x)>depth*2.7 or absf(y)>depth*1.35 or x*x+y*y<.00054*depth*depth:continue
		var id:=i-1
		var size:=minf(radius[id]*minf(1.,life[id]*14.),depth*.033)
		var a:=angle[id]
		if k==SPARK:a=atan2(-v.dot(axes.x),v.dot(axes.y))
		elif k==FIRE:a*=.14
		var b:=axes*Basis(Vector3.BACK,a)
		b.x*=size
		b.y*=size*(1.46 if k==SPARK else 1.)
		var m:=meshes[k]
		m.set_instance_transform(visible[k],Transform3D(b,p))
		m.set_instance_color(visible[k],ink[id])
		visible[k]+=1
	for k in meshes.size():
		if meshes[k].visible_instance_count!=visible[k]:meshes[k].visible_instance_count=visible[k]

func blood(e:Dictionary)->String:
	return Book.BOOK[e.key][2] if e.key in Book.BOOK else "red"

func contact(e:Dictionary,point:Vector3,source:String,amount:int,metal:bool,vector:=Vector3.ZERO)->void:
	if not point.is_finite():return
	contacts+=1
	var dir:Vector3=(room.eye.global_position-point).normalized()
	if vector.length_squared()>.0001:dir=vector.normalized()
	var count:=clampi(3+amount/12,3,14)
	var power:=clampf(.62+float(amount)*.004,.62,1.37)
	var close:=source=="punch" and e.has("hit52")
	if close:
		var hit:Dictionary=e.hit52
		var hand:=1. if hit.step%2==0 else -1.
		var lateral:Vector3=room.eye.global_basis.x*(hand if hit.style==2 else -hand)
		dir=dir*.37+lateral*(1. if hit.style==2 else .57)+Vector3.UP*(.88 if hit.style==3 else .22)
		if hit.splash and vector.length_squared()>.0001:dir=vector.normalized()+Vector3.UP*.46
		power=(1.34 if hit.major else .91)*(.61 if hit.splash else 1.)
		count=5 if hit.splash else (17 if hit.major else 10)
		if hit.kind==5:burst(ENERGY,point,dir,6,power,"",true)
		if hit.style==4:count=13 if hit.major else 7
		if hit.kind==4:burst(FIRE,point,dir+Vector3.UP,7,power,"",true)
	elif source in ["disc50","pin50"]:
		dir=room.eye.global_basis.x+dir*.3
		count=16
		power=1.27
	elif source in ["double","buck"]:
		count=4 if source=="double" else 3
		power=1.02 if source=="double" else .85
	elif source in ["plasma","ballista","bfg","rebound","rune50"]:
		burst(ENERGY,point,dir,6,power)
	elif source=="heat":
		burst(FIRE,point,Vector3.UP,7,power)
	elif source=="burn":
		burst(FIRE,point,Vector3.UP,2,.61)
		burst(ASH,point,Vector3.UP,2)
		return
	if preset()==0 and (close or amount>=60 or source=="rune50"):
		if e.frozen>0.:burst(ENERGY,point,Vector3.UP,5,.57)
		elif metal:burst(EMBER,point,dir,6,1.3)
		elif e.fire>0.:burst(ASH,point,Vector3.UP,7,1.22)
		elif close and e.hit52.style==4:burst(SPARK,point,dir,4,1.42)
	if e.frozen>0.:
		burst(ICE,point,dir,count+3,power,"",close)
	elif metal:
		burst(SPARK,point,dir,count,power,"",close)
		burst(METAL,point,dir,count/2,power,"",close)
	else:burst(BLOOD,point,dir,count,power,blood(e),close)

func trail54(point:Vector3,green:bool,form:=0,direction:=Vector3.ZERO,returned:=false)->void:
	var first:=used
	burst(ENERGY,point,Vector3.ZERO,2+int(form in [2,3,5]),.37)
	for i in range(first,used):
		ink[i]=Color("7cdaff" if returned else ("78ff83" if green else ["ffa347","ff7522","ff572a","ffbc52","ff7838","ff6270"][form]))
		life[i]=.083+.021*form
		radius[i]*=1.2 if form==2 else .83
		var b:Basis=room.eye.global_basis
		var side:=1. if i%2 else -1.
		vel[i]=vel[i]*.086-direction*(1.+form*.26)
		if form in [1,4]:vel[i]+=b.x*side*.78
		if form==3:vel[i]+=b.y*side*1.13
		if form==5:vel[i]+=(b.x*cos(i)+b.y*sin(i))*.87

func wave54(point:Vector3,axis:Vector3,tint:=Color("67faff"),reach:=2.56)->void:
	impact.wave(point,axis,tint,reach,true)
	var first:=used
	burst(ENERGY,point,axis,[44,32,19,14][preset()],1.2,"",true)
	var normal:=axis.normalized()
	var side:=normal.cross(Vector3.UP).normalized()
	if side.length_squared()<.1:side=Vector3.RIGHT
	var up:=side.cross(normal).normalized()
	for i in range(first,used):
		var a:=TAU*(i-first)/(used-first)
		var ray:=side*cos(a)+up*sin(a)
		pos[i]+=ray*.09
		vel[i]=ray*7.7+normal*1.8
		ink[i]=Color("fff3bc" if i%3==0 else tint.to_html(false))
		life[i]=.234
		radius[i]=.106

func parry(point:Vector3,dir:Vector3,contact_hit:bool)->void:
	wave54(point,dir,Color("70deff"),2.93)
	room.flash_world.pulse(point,-dir,Color("81edff"),26.,.133)
	burst(SPARK,point,dir,13 if contact_hit else 8,1.17,"",true)
	burst(ENERGY,point,dir,6 if contact_hit else 4,.69,"",true)

func finish(point:Vector3,plan:Dictionary,forward:Vector3,flames:bool,saw:bool)->void:
	finishes+=1
	if preset()==0:
		var color:=Color("8fdfff" if plan.ice49 else ("ffcc60" if saw else "ff6433"))
		room.flash_world.pulse(point,-forward,color,23.,.135)
		if saw:burst(METAL,point,room.eye.global_basis.x*plan.sign-forward*.25,6,1.31,"",true)
	impact.wave(point,-forward,Color("86edff" if plan.ice49 else "ff983d"),1.7+.23*plan.rank49,true)
	if plan.get("weapon54",0)==3:wave54(point,Vector3.UP)
	var dir:Vector3=room.eye.global_basis.x*plan.sign-forward*.31
	if plan.ice49:burst(ICE,point,dir,22,1.3,"",true)
	elif flames:
		burst(FIRE,point,Vector3.UP,13,1.2,"",true)
		burst(ASH,point,dir,19,1.17,"",true)
	else:
		burst(BLOOD,point,dir,34+plan.rank49*6,1.46,plan.blood,true)
		if saw or plan.act in ["cut","sweep","cross"]:burst(SPARK,point,dir,6,.86)
