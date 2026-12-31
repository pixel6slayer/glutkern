extends Node3D
## Metro infrastructure in local world metres. Driven only by the gameplay
## clock, never by wall time. One collider per moving load or conveyor.
var a:Node
var carriers:Array[Dictionary]=[]
var threats:Array[Dictionary]=[]
var clock:=0.
var immunity:=0.
var tier:=0
const WINDOWS=[5.8,5.25,4.85,4.45]
const WARN=[1.28,1.16,1.04,.94]
const MOTION=["lift","crane","wagon","slab","crumble","belt"]
func setup(arch:Node,depth:int,cycle:int)->void:
	a=arch
	tier=clampi(int(depth>=5)+int(cycle>=2)+int(cycle>=3),0,3)
	a.mat("metal38",Color("596372"),"dark")
	a.mat("arc38",Color("58d8ff"),"",Color("22a6ff"),2.7)
	a.mat("gold38",Color("ffd660"),"",Color("ffb01d"),1.95)
	a.mat("steam38",Color("a2bed2"),"",Color("bde6ec"),.73)
	a.mat("fire38",Color("ff6521"),"",Color("ff3d09"),3.65)

func part(root:Node3D,p:Vector3,v:Vector3,k:String,solid:=false)->MeshInstance3D:
	var m:MeshInstance3D=a.box(p,v,k,solid,0.,root)
	if not solid:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func carrier(kind:String,p:Vector3,travel:Vector3,size:Vector2)->Dictionary:
	var belt:=kind=="belt"
	var body:StaticBody3D=StaticBody3D.new() if belt else AnimatableBody3D.new()
	body.position=p
	body.name=kind
	if not belt:body.set_meta("ledge_velocity",Vector3.ZERO)
	if kind=="lift":
		# All shafts, including city lifts, can rise more than 36 mm in one
		# physics step. The derivative of smoothstep peaks at 1.5.
		var speed:=1.5*travel.length()/maxf(2.35,.225*travel.length())
		body.set_meta("mantle_clearance",speed/Engine.physics_ticks_per_second)
	add_child(body)
	var w:=size.x
	var d:=size.y
	var thick:=.16 if belt else (.48 if kind!="wagon" else 2.45)
	part(body,Vector3.DOWN*thick*.5,Vector3(w,thick,d),"concrete" if kind in ["crumble","slab"] else "deck",true)
	var lamps:Array=[]
	var treads:Array=[]
	for s:float in [-1.,1.]:
		lamps.append(part(body,Vector3(s*(w*.5-.09),.014,0),Vector3(.15,.024,d),"gold38"))
		part(body,Vector3(0,-.12,s*d*.5),Vector3(w,.11,.06),"cool")
		if kind=="wagon":
			part(body,Vector3(s*w*.5,-1.34,0),Vector3(.08,1.98,d),"red")
			for j in 5:part(body,Vector3(s*(w*.5+.05),-1.,(j-2)*d*.19),Vector3(.055,.86,d*.16),"ink")
		if kind in ["crane","wagon"]:
			for t:float in [-1.,1.]:
				part(body,Vector3(s*(w*.5-.05),2.72,t*(d*.5-.05)),Vector3(.062,5.44,.062),"trim")
		if kind=="lift":
			part(body,Vector3(0,-.44,s*d*.43),Vector3(w-.1,.28,.21),"rust")
	if belt:
		body.constant_linear_velocity=travel
		for i in 12:treads.append(part(body,Vector3.ZERO,Vector3(w-.36,.025,.12),"trim" if i%3 else "gold38"))
	if kind in ["crane","wagon"]:
		part(body,Vector3(0,5.51,0),Vector3(w,.22,d),"rust")
		var rail:=Vector3(w+absf(travel.x)*2.,.38,d+absf(travel.z)*2.)
		part(self,p+Vector3.UP*6.,Vector3(rail.x,.38,.48) if travel.x!=0 else Vector3(.48,.38,rail.z),"dark")
		if kind=="crane":
			var side:=travel.normalized().cross(Vector3.UP)
			var mast:=p+side*5.
			part(self,mast+Vector3.UP*1.22,Vector3(.68,13.,.68),"rust")
			part(self,mast+Vector3.UP*7.,Vector3(.8,.33,.8),"gold38")
			var boom:=Node3D.new()
			add_child(boom)
			boom.position=mast+Vector3.UP*6.53
			boom.rotation.y=atan2(side.x,side.z)
			part(boom,Vector3(0,0,-2.8),Vector3(.62,.54,7.8),"hazard")
			part(boom,Vector3(0,-.46,1.3),Vector3(1.05,1.,1.2),"dark")
			body.set_meta("boom",boom)
			body.set_meta("bearing",boom.rotation.y)
	var record:={"body":body,"kind":kind,"home":p,"v":travel,"size":size,"elapsed":-1.,"lamps":lamps,"treads":treads}
	carriers.append(record)
	return record

func inside(pos:Vector3,b:Dictionary)->bool:
	var v:Vector3=pos-b.body.position
	return absf(v.x)<b.size.x*.5+.08 and absf(v.z)<b.size.y*.5+.08 and absf(v.y)<.2

func move_load(b:Dictionary,dt:float,p:CharacterBody3D)->void:
	var v:Vector3=b.v
	var target:Vector3=b.home
	var phase:=clock*1.16
	match b.kind:
		"belt":
			for i in b.treads.size():b.treads[i].position=Vector3(0,.022,(fposmod(i/12.+clock*v.z/b.size.y,1.)-.5)*b.size.y)
			return
		"lift":
			# Stationary dwell at each landing, bounded speed on long shafts.
			var travel:=maxf(2.35,v.length()*.225)
			var q:=fposmod(clock,2.*travel+3.6)
			var t:=clampf(minf(q-1.8,2.*travel+3.6-q)/travel,0.,1.)
			target+=v*smoothstep(0.,1.,t)
		"crane":
			var theta:=sin(phase*.72)*asin(clampf(v.length()/5.,0.,.86))
			var arm:Vector3=v.normalized().cross(Vector3.UP)*5.
			target+=arm-arm.rotated(Vector3.UP,theta)
			b.body.get_meta("boom").rotation.y=b.body.get_meta("bearing")+theta
		"wagon":target+=v*sin(phase*.77)+Vector3.DOWN*(.32*cos(phase*1.54))
		"slab":target+=v*sin(phase)
		"crumble":
			if b.elapsed<0. and p.is_on_floor() and inside(p.position,b):b.elapsed=0.
			if b.elapsed>=0.:
				b.elapsed+=dt
				var wait:=2.05-tier*.16
				for lamp in b.lamps:lamp.material_override=a.mats["red" if int(b.elapsed*9.)%2 else "gold38"]
				var fallen:=maxf(0.,b.elapsed-wait)
				target.y-=minf(8.,fallen*fallen*12.)
				if fallen>1.:b.body.hide()
				if fallen>2.6:
					var d:=p.position-target
					if absf(d.x)>b.size.x*.5+.4 or absf(d.z)>b.size.y*.5+.4 or p.position.y>b.home.y+1.:
						b.body.show()
						b.elapsed=-1.
						target=b.home
						for lamp in b.lamps:lamp.material_override=a.mats.gold38
	# A ledge probe needs velocity relative to the moving lip.
	b.body.set_meta("ledge_velocity",(target-b.body.position)/maxf(dt,.00001))
	b.body.position=target

# Each socket is authored with an unlock tier and phase offset. Hazards cannot
# displace a lift or seal a doorway. Warning stripes precede each active span.
func socket(kind:String,at:Vector3,unlock:int,offset:float)->void:
	if unlock>tier:return
	var rig:=Node3D.new()
	add_child(rig)
	rig.position=at
	var fx:=Node3D.new()
	rig.add_child(fx)
	var warn:=part(rig,Vector3(0,.04,0),Vector3(1.24,.05,1.24),"trim")
	var head:=Node3D.new()
	rig.add_child(head)
	match kind:
		"lens":
			for s:float in [-1.,1.]:
				part(rig,Vector3(s*2.27,1.72,0),Vector3(.18,3.54,.24),"rim")
			for i in 3:part(fx,Vector3(0,i*.16,0),Vector3(4.53,.125,.18),"gold38" if i!=1 else "white")
		"wave":
			for i in 16:
				var rot:=TAU*i/16.
				var p:=part(fx,Vector3(sin(rot),.29,cos(rot)),Vector3(.435,.51,.076),"arc38" if i%2 else "rim")
				p.rotation.y=rot
		"rotor","wheel":
			part(rig,Vector3(0,.51,0),Vector3(.36,1.,.36),"rust")
			for i in 9:
				part(fx,Vector3(.35+i*.34,0,0),Vector3(.39,.21+.08*(i%3),.25),"fire38" if i%2 else "arc_core")
		"press":
			part(head,Vector3.UP*.7,Vector3(2.15,1.4,2.1),"dark")
			part(head,Vector3.UP*.14,Vector3(2.21,.2,2.16),"hazard")
			part(head,Vector3.UP*2.35,Vector3(.56,2.25,.56),"trim")
			for s:float in [-1.,1.]:part(rig,Vector3(s*1.36,2.4,0),Vector3(.23,4.8,.31),"rust")
			part(rig,Vector3.UP*4.86,Vector3(3.24,.35,2.4),"dark")
		"pendulum":
			head.position.y=4.75
			part(head,Vector3.DOWN*1.9,Vector3(.095,3.8,.095),"trim")
			part(head,Vector3.DOWN*3.86,Vector3(1.36,1.3,1.16),"concrete").rotation.z=.42
			part(head,Vector3.DOWN*4.39,Vector3(1.,.18,1.26),"red")
		"arc":
			for s:float in [-1.,1.]:part(rig,Vector3(s*1.35,.87,0),Vector3(.23,1.74,.23),"metal38")
			for j in 8:part(fx,Vector3((j-3.5)*.34,1.,0),Vector3(.46,.104,.09),"arc38").rotation.z=.64*(-1 if j%2 else 1)
		_:
			for j in 10:
				var k:="steam38" if kind=="steam" else ("fire38" if j%3 else "gold38")
				var m:=part(fx,Vector3(0,.25+j*.32,0),Vector3(.74,.53,.73)*(.95-.048*j),k)
				m.rotation.y=j*.85
	var danger:={"kind":kind,"unlock":unlock,"at":at,"fx":fx,"head":head,"warn":warn,"offset":offset,"live":false,"warning":false}
	threats.append(danger)
	hit(danger,Vector3(1000,0,1000))

func hit(g:Dictionary,pos:Vector3)->bool:
	var local:Vector3=pos-g.at
	var fx:Node3D=g.fx
	var period:float=WINDOWS[tier]
	var q:=fposmod(clock+g.offset,period)
	var live:=q>=period*.59
	var warning:bool=not live and q>=period*.59-WARN[tier]
	var t:=clampf((q/period-.59)/.41,0.,1.)
	g.live=live
	g.warning=warning
	g.warn.material_override=a.mats["red" if live else ("gold38" if int(q*9.)%2 else "white") if warning else "trim"]
	fx.visible=live
	match g.kind:
		"lens":
			fx.position.y=3.23-3.1*sin(PI*t)
			return live and absf(local.x)<2.3 and absf(local.z)<.33 and local.y+1.6>fx.position.y and local.y<fx.position.y+.38
		"wave":
			var radius:=.24+3.1*t
			fx.scale=Vector3(radius,1.,radius)
			return live and absf(Vector2(local.x,local.z).length()-radius)<.45 and local.y<.56 and local.y> -1.5
		"rotor","wheel":
			fx.position.y=.76 if g.kind=="rotor" else 1.48
			fx.rotation=Vector3(0,t*TAU,0) if g.kind=="rotor" else Vector3(0,0,t*TAU)
			if not live:return false
			var tip:=fx.position+fx.basis.x*3.18
			for i in 4:
				var point:=local+Vector3.UP*(.24+i*.4)
				if point.distance_to(Geometry3D.get_closest_point_to_segment(point,fx.position,tip))<.5:return true
		"press":
			var y:=2.95-2.9*smoothstep(0.,.25,t)*(1.-smoothstep(.59,1.,t))
			g.head.position.y=y
			return live and absf(local.x)<1.24 and absf(local.z)<1.21 and local.y+1.65>y and local.y<y+1.4
		"pendulum":
			g.head.rotation.z=.87*cos(t*TAU)
			return live and (local+Vector3.UP*.92).distance_to(g.head.position-g.head.basis.y*3.86)<1.21
		"arc":
			fx.position.y=.15*sin(clock*34.)
			return live and absf(local.x)<1.56 and absf(local.z)<.32 and local.y<1.36 and local.y>-.6
		_:
			fx.scale.y=.035+(1.42 if g.kind=="lava" else 1.)*sin(t*PI)
			fx.rotation.y=clock*5.
			if g.kind=="lava":
				for i in 10:
					var droplet:Node3D=fx.get_child(i)
					droplet.position.x=.54*sin(clock*8.+i*2.4)
			return live and local.y<fx.scale.y*3.23 and local.y> -1.5 and Vector2(local.x,local.z).length()<(.96 if g.kind=="lava" else .69)
	return false

func tick(dt:float,h:Node)->void:
	clock+=dt
	immunity=maxf(0.,immunity-dt)
	for b in carriers:move_load(b,dt,h.player)
	for g in threats:
		if hit(g,h.player.position) and immunity<=0. and h.fight.moves.dash_time<=0.:
			wound(h,9 if g.kind in ["press","lava"] else 6)
			immunity=.87

func wound(h:Node,n:int,fall:=false)->void:
	var c=h.fight
	if h.god_mode or c.ended<0 or c.moves.active() or (c.invuln>0. and not fall):return
	if c.ended==0 and (not fall or c.brink59.exposed):
		c.injury(n,h.player.position+Vector3.DOWN,fall,true)
		return
	# Keep the existing nonlethal traversal penalty outside sudden death.
	var spent:=mini(n,c.armor)
	c.armor-=spent
	c.hp=maxi(1,c.hp-c.brink59.reduced(n-spent,c.hp,h.story.life()))
	c.hurt_time=.37
	c.beep("PLPAIN")
