extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Physical gauntlets in isolated transfer chambers, outside combat sight lines.
## Each row gives clear span, lateral change, rise, and a suggested move.
const ORIGIN=Vector3(154,0,0)
const HALF=3.15
const WIDTH=7.4
const NAMES=["MAGNETSCHLEUSE","DRUCKVENTILE","GUSSRINNE","RELAISKAMMER","DACHFLUCHT","DER LETZTE RING","KESSELKRAN","SENDERICHTER","TROCKENDOCK","GLOCKENSTUHL"]
const TINT=["38cfff","78ffb4","ff6636","648dff","ffb049","fb3722","ff9039","56e8ff","9a86ff","ff4364"]
const LINES=[
 [[9.45,0.,0.,"bar"],[3.15,0.,.16,"jump"]],
 [[3.3,1.65,.18,"jump"],[9.6,-1.8,.14,"bar"],[5.62,1.4,.28,"double"]],
 [[9.75,-1.6,.15,"bar"],[5.65,2.7,.76,"double"],[9.68,1.2,-.44,"bar"]],
 [[5.86,-2.16,.5,"double"],[9.62,2.42,.03,"bar"],[7.45,1.28,-.48,"dash"]],
 [[9.42,2.3,.46,"bar"],[7.62,-2.4,-.17,"dash"],[3.36,-1.,.17,"jump"],[9.88,1.72,.24,"bar"]],
 [[9.92,1.6,.35,"bar"],[5.8,-2.7,.62,"double"],[9.58,-1.4,-.66,"bar"],[7.75,2.1,.08,"dash"],[9.89,1.65,.35,"bar"],[5.95,-1.25,.38,"double"]],
 [[9.48,-1.65,-.3,"bar"],[9.67,2.48,.5,"bar"],[5.9,1.65,.86,"double"],[7.56,-2.,-.8,"dash"]],
 [[7.65,1.4,-.63,"dash"],[9.71,1.45,.31,"bar"],[5.35,-3.15,.84,"double"],[9.65,-1.9,-.05,"bar"]],
 [[3.21,-1.5,-.4,"jump"],[9.8,2.8,.14,"bar"],[7.56,1.3,.09,"dash"],[9.85,-2.25,.37,"bar"],[5.54,-2.,.28,"double"]],
 [[5.54,-1.2,.72,"double"],[9.6,2.4,.46,"bar"],[7.8,1.15,-.44,"dash"],[5.68,-2.6,.82,"double"],[9.89,-1.2,.4,"bar"]]
]
var world:Node
var room:Node3D
var active:=false
var done:=false
var enabled:=false
var pad:=0
var pads:Array[Vector3]=[]
var grips:Dictionary={}
var drops:=0
var grabbed:=0
var release:=0.
var tick:=-1.
var carry:=Vector3.ZERO
var takeoff:=Vector3.ZERO
var pivot:=Vector3.ZERO
var axis:=Vector3.FORWARD
var landing:=Vector3.ZERO
var aimed:=false
var rails:Array=[]
var rack:Node3D
var lock:=0.
var buffered:=false
var passed:=false
var beacon:Node3D
var glow:OmniLight3D
var time:=0.
var portal:=0.
func before()->bool:return world.stage_id in [0,8]
func reset(h:Node)->void:
	world=h
	if is_instance_valid(room):room.queue_free()
	room=null
	active=false
	done=false
	drops=0
	grabbed=0
	tick=-1.
	release=0.
	portal=0.
	pad=0
	var args:=OS.get_cmdline_user_args()
	# Isolated test fixtures (weapons, lab etc.) start directly in the arena.
	enabled=not h.fight.test_mode and not h.qa_mobile
	for flag in ["--bot","--journey","--runplay","--reel","--courses","--pilot","--sequence","--depth","--crossinput"]:
		if args.has(flag):enabled=true
	enabled=enabled and h.stage_id!=4 and h.stage_id<LINES.size()
	lock=0.
	passed=false
	rails.clear()
	if is_instance_valid(rack):rack.free()
	rack=Node3D.new()
	h.arch.add_child(rack)
	rack.top_level=true
	rack.global_transform=Transform3D.IDENTITY
	h.arch.mat("rail_gold",Color("ffb632"),"",Color("ffad15"),2.25)
	if h.arch.has_method("mount_rails"):h.arch.mount_rails(self)
	else:
		# The entrance boulevard stays clear in the three legacy layouts.
		arena_bar(Vector3(0,2.95,h.Arena.start(h.stage_id).z*.69),Vector3.FORWARD)

func arena_bar(at:Vector3,along:Vector3,ends:Array=[])->void:
	var frame:=Node3D.new()
	rack.add_child(frame)
	frame.position=at
	frame.rotation.y=atan2(-along.x,-along.z)
	var a=world.arch
	a.box(Vector3.ZERO,Vector3(6.,.17,.17),"rail_gold",false,0.,frame)
	a.box(Vector3(0,.04,.09),Vector3(5.,.04,.02),"arc_core",false,0.,frame)
	for side:float in [-1.,1.]:
		a.box(Vector3(side*3.,0,0),Vector3(.45,.44,.47),"ink",false,0.,frame)
		a.box(Vector3(side*2.7,0,0),Vector3(.1,.32,.32),"rail_gold",false,0.,frame)
		if at.y>4. and a.has_method("reached"):
			a.box(Vector3(side*3.,1.47,0),Vector3(.12,3.,.12),"rust",false,0.,frame)
			if side>0:a.box(Vector3(0,2.94,0),Vector3(6.6,.24,.44),"ink",false,0.,frame)
		else:a.box(Vector3(side*3.,-at.y*.5,0),Vector3(.14,at.y,.14),"rust",false,0.,frame)
	rails.append([at,along.normalized(),ends])

func line()->Array:return LINES[world.stage_id]
func enter()->void:
	if not enabled or active or done:return
	active=true
	world.wheel=false
	world.clear_pad_gesture()
	world.fight.arsenal.interrupt(true)
	world.fight.kick=0.
	world.eye.h_offset=0.
	world.eye.v_offset=0.
	time=0.
	pad=0
	build()
	recover(false)
func recover(miss:bool)->void:
	world.ledge.reset()
	if miss:drops+=1
	var p:CharacterBody3D=world.player
	tick=-1.
	lock=0.
	release=0.
	passed=false
	carry=Vector3.ZERO
	p.position=ORIGIN+pads[pad]+Vector3(0,.035,1.42)
	p.rotation=Vector3(0,heading(),0)
	world.eye.rotation=Vector3(-.052,0,0)
	world.eye.fov=75.
	world.air_jump=true
	world.floor_grace=.105
	if world.web_gyro!=null:world.web_gyro.reset()
	if is_instance_valid(world.touch_ui):world.touch_ui.clear()
	p.velocity=Vector3.ZERO
	var m=world.fight.moves
	m.dash_time=0.
	m.dash_stock=2
	m.dash_recharge=0.
	if miss:
		portal=.2
		world.fight.beep("refill")
func heading()->float:
	if pad==pads.size()-1:return 0.
	var to:=pads[pad+1]-pads[pad]
	return atan2(-to.x,-to.z)
func finish()->void:
	if not active:return
	done=true
	active=false
	portal=.26
	room.queue_free()
	room=null
	world.fight.beep("arrive")
	world.reset_player()
	if not before():
		world.stage_switching=true
		world.advance.call_deferred()
func help()->String:
	if tick>=0.:return Lex.t("jump.00")
	if passed:return Lex.t("jump.01")
	var jump:String=Lex.t("jump.02") if world.touch_active() else ("A" if world.pad else Lex.t("jump.03"))
	var dash:String="DASH" if world.touch_active() else ("B" if world.pad else Lex.t("jump.04"))
	if pad==pads.size()-1:return Lex.t("jump.05")
	match line()[pad][3]:
		"bar":return Lex.t("jump.06")
		"dash":return Lex.t("jump.07")+jump+" × 2 + "+dash
		"double":return Lex.t("jump.08")+jump+" × 2"
	return Lex.t("jump.09")+jump
# Both directions share one world-space arc. Lock its direction at capture,
# so turning to fire cannot reverse a swing or snap to a neighbouring bar.
func catch(at:Vector3,along:Vector3,to:Vector3,width:float,targeted:=true)->bool:
	var p:CharacterBody3D=world.player
	var diff:=p.position-at
	if absf(diff.dot(along.cross(Vector3.UP)))>width or absf(diff.dot(along))>1.52:return false
	if diff.y< -3.55 or diff.y>(.46 if active else -1.02):return false
	if not active:
		if p.is_on_floor() or diff.y<(-3.55 if targeted and world.arch.has_method("reached") else -2.63):return false
		var ray:=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*1.25,at,1,[p.get_rid()])
		if not p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return false
	takeoff=p.position
	pivot=at
	landing=to
	aimed=targeted
	axis=along
	tick=0.
	world.fight.moves.dash_time=0.
	buffered=false
	grabbed+=1
	world.fight.beep("sticky")
	return true

func steer(dt:float,d:Vector3)->bool:
	var p:CharacterBody3D=world.player
	var m=world.fight.moves
	lock=maxf(0.,lock-dt)
	if active:
		time+=dt
		glow.light_energy=2.3+sin(time*4.)*.4
		if is_instance_valid(beacon):
			beacon.position=pads[mini(pad+1,pads.size()-1)]+Vector3.UP*(.88+.09*sin(time*4.))+Vector3.BACK*1.35
	elif m.active() or not world.fight.arsenal.hook.is_empty() or world.fight.arsenal.cutting:
		tick=-1.
		release=0.
		lock=.22
		return false
	var chain:bool=release>0. and not active and world.arch.has_method("reached")
	if tick<0. and (release<=0. or chain) and lock<=0.:
		var intent:=d if d.length_squared()>.04 else p.velocity*Vector3(1,0,1)/6.35
		if active and not passed:
			var forward:=intent.z<0.
			var index:=pad if forward else pad-1
			if absf(intent.z)>.08 and grips.has(index):
				catch(ORIGIN+grips[index],Vector3.FORWARD if forward else Vector3.BACK,ORIGIN+pads[index+int(forward)],3.54)
		elif not active and not p.is_on_floor():
			for pair in rails:
				if chain and (pair[0]==pivot or pair[2].is_empty()):continue
				var dir:Vector3=pair[1]
				var sense:=intent.dot(dir)
				if absf(sense)<.42:continue
				dir*=signf(sense)
				var anchored:bool=not pair[2].is_empty()
				var to:Vector3=pair[2][int(sense>0.)] if anchored else pair[0]+dir*9.
				if catch(pair[0],dir,to,2.69,anchored):break
	if tick>=0.:
		tick+=dt
		if tick>.065 and Input.is_action_just_pressed("jump_small"):buffered=true
		var t:=clampf(tick/.314,0.,1.)
		var arc:=lerpf(-.82,.74,t)
		var lateral:=axis.cross(Vector3.UP)
		var dest:=pivot+lateral*clampf((takeoff-pivot).dot(lateral),-2.25,2.25)+Vector3.DOWN*2.42*cos(arc)+axis*1.49*sin(arc)
		var goal:=takeoff.lerp(dest,smoothstep(0.,.51,t))
		p.move_and_collide(goal-p.position)
		p.velocity=Vector3.ZERO
		world.eye.fov=75.+6.*sin(t*PI)
		if t>=1. or (buffered and t>=.84):
			var dir:=landing-goal
			dir.y=0.
			var speed:=9.35
			if aimed:
				# Drop close to the centre even on a downhill return.
				var flight:=(5.15+sqrt(maxf(0.,26.5225+26.*(goal.y-landing.y))))/13.
				speed=clampf(dir.length()/flight,7. if active else 5.2,9.35)
			carry=dir.normalized()*speed
			p.velocity=carry+Vector3.UP*5.15
			release=1.16
			world.air_jump=true
			world.floor_grace=0.
			passed=active
			lock=.42
			tick=-1.
			world.fight.beep("dash")
		return true
	if release>0.:
		release=maxf(0.,release-dt)
		if Input.is_action_just_pressed("dash07") or p.is_on_floor():release=0.
		else:
			var dir:=carry.normalized()
			var desired:=carry+3.4*(d-dir*maxf(0.,dir.dot(d)))
			p.velocity.x=move_toward(p.velocity.x,desired.x,dt*16.)
			p.velocity.z=move_toward(p.velocity.z,desired.z,dt*16.)
			if world.air_jump and Input.is_action_just_pressed("jump_small"):
				world.air_jump=false
				p.velocity.y=5.45
			else:p.velocity.y-=13.*dt
			world.footing.slide53()
			return true
	return false
func land()->void:
	var p:CharacterBody3D=world.player
	var pos:=p.position-ORIGIN
	if pos.y<minf(pads[pad].y,pads[mini(pad+1,pads.size()-1)].y)-3.25 or absf(pos.x)>11.8 or pos.z>5.5 or pos.z<pads.back().z-4.:
		recover(true)
		return
	if tick>=0. or not p.is_on_floor():return
	for i in pads.size():
		var delta:=pos-pads[i]
		if absf(delta.x)>WIDTH*.5+.1 or absf(delta.z)>HALF+.12 or absf(delta.y)>.15:continue
		if i==pads.size()-1:
			if delta.z<(-1.72 if grips.has(i-1) else 1.46) and not done:finish()
			else:
				pad=i
				passed=false
				release=0.
			return
		if i!=pad:
			pad=i
			passed=false
			release=0.
			world.fight.beep("refill")
		elif i==pad:passed=false
		return
func box(p:Vector3,size:Vector3,key:String,solid:bool=false,yaw:float=0.,parent:Node3D=null)->MeshInstance3D:
	return world.arch.box(p,size,key,solid,yaw,room if parent==null else parent)
func lamp(p:Vector3,col:Color,energy:float,radius:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=p
	l.light_color=col
	l.light_energy=energy
	l.omni_range=radius
	l.shadow_enabled=false
	room.add_child(l)
	return l
func build()->void:
	var id:int=world.stage_id
	var theme:=Color(TINT[id])
	var arch=world.arch
	arch.mat("rail_gold",Color("ffb632"),"",Color("ffad15"),2.25)
	arch.mat("rail_edge",theme,"",theme,1.75)
	arch.mat("rail_dust",theme*.15,"",theme,.35)
	arch.mat("rail_black",Color("0c0f16"))
	room=Node3D.new()
	world.add_child(room)
	room.position=ORIGIN
	pads=[Vector3.ZERO]
	grips.clear()
	for i in line().size():
		var leg:Array=line()[i]
		var next:=pads[i]+Vector3(leg[1],leg[2],-leg[0]-HALF*2.)
		if leg[3]=="bar":
			var pivot:=pads[i].lerp(next,.5)+Vector3.UP*2.83
			grips[i]=pivot
			bar(pivot)
		pads.append(next)
	var end:Vector3=pads.back()
	var long:float=-end.z+10.
	var mid:=Vector3(0,0,end.z*.5)
	box(mid+Vector3.DOWN*5.5,Vector3(27,.25,long),"rail_dust")
	box(mid+Vector3.UP*11.,Vector3(27,.38,long),"dark")
	for z:float in [4.5,end.z-4.5]:
		box(Vector3(0,3,z),Vector3(26,17,.4),"wall")
	for signx:float in [-1.,1.]:
		box(mid+Vector3(signx*12.6,2.6,0),Vector3(.32,18,long),"wall")
		for height:float in [8.8,-1.7]:
			box(mid+Vector3(signx*10.6,height,0),Vector3(.6,.64,long),"rust")
			box(mid+Vector3(signx*10.24,height,0),Vector3(.09,.145,long),"rail_edge")
		for j in range(ceili(long/5.)):
			var at:=Vector3(signx*11.4,0,3.-j*5.)
			box(at+Vector3.UP*2.7,Vector3(1.,16.,1.3),"dark")
			box(at+Vector3(-signx*.56,3,0),Vector3(.18,5.,.32),"rail_edge")
			box(at+Vector3(-signx*.88,7,0),Vector3(1.6,.67,2.),"rust")
			if j%2==0:
				box(at+Vector3(-signx*1.73,2.,-1.68),Vector3(.9,13.,1.),"ink")
				box(at+Vector3(-signx*2.24,2.,-1.68),Vector3(.12,6.,.6),"red")
	for j in range(ceili(long/5.)):
		box(Vector3(0,-5.24,3.-j*5.),Vector3(25,.12,.17),"rail_edge")
		box(Vector3(0,10.2,3.-j*5.),Vector3(25,.84,.9),"rust")
		box(Vector3(0,9.7,3.-j*5.),Vector3(6,.12,.28),"cool")
	for i in pads.size():
		var p:=pads[i]
		box(p-Vector3.UP*.39,Vector3(WIDTH,.78,HALF*2.),"deck",true)
		box(p-Vector3.UP*.91,Vector3(WIDTH+.08,.28,HALF*2.+.04),"ink")
		box(p-Vector3.UP*3.7,Vector3(3.2,6.,3.2),"dark")
		for side:float in [-1.,1.]:
			box(p+Vector3(side*(WIDTH*.5-.19),.017,0),Vector3(.19,.035,HALF*2.),"rail_edge")
			box(p+Vector3(side*3.35,-.73,0),Vector3(.41,.44,HALF*2.+.18),"rust")
			box(p+Vector3(0,-.17,side*HALF),Vector3(WIDTH,.19,.076),"rail_edge")
			for j in 3:
				box(p+Vector3(.31*side,.026,-1.24-j*.44),Vector3(.76,.044,.14),"rail_gold" if grips.has(i) else "white",-.52*side)
		if i<pads.size()-1:
			box(p+Vector3(0,.026,-HALF+.08),Vector3(WIDTH,.054,.15),"rail_gold" if grips.has(i) else "cool")
			var light=lamp(p+Vector3(0,4.7,-.4),theme.lerp(Color.WHITE,.54),2.65,9.)
			if i==0:glow=light
			lamp(p+Vector3(0,-2.1,-HALF-2.7),theme,3.8,8.4)
	landmarks(id,long)
	create_exit(end)
	beacon=Node3D.new()
	room.add_child(beacon)
	for side:float in [-1.,1.]:
		box(Vector3(side*.24,0,0),Vector3(.62,.10,.10),"white",false,0.,beacon).rotation.z=side*.55
func bar(p:Vector3)->void:
	for side:float in [-1.,1.]:
		box(p+Vector3(side*3.81,3.3,0),Vector3(.28,6.6,.4),"ink")
		box(p+Vector3(side*3.81,1.84,.21),Vector3(.08,3.28,.07),"rail_gold")
		box(p+Vector3(side*3.86,0,0),Vector3(.72,.74,.72),"rust")
		box(p+Vector3(side*3.86,0,.37),Vector3(.42,.42,.12),"red")
		box(p+Vector3(side*3.24,0,0),Vector3(.53,.36,.38),"ink")
		for i in 3:box(p+Vector3(side*(3.03+i*.17),0,0),Vector3(.07,.38,.4),"rail_gold")
	box(p+Vector3.UP*6.66,Vector3(9.3,.52,.78),"dark")
	box(p,Vector3(7.5,.203,.20),"rail_gold")
	box(p+Vector3(0,.06,.105),Vector3(5.96,.04,.025),"arc_core")
	lamp(p+Vector3.UP*.48,Color("ff9c26"),2.8,5.2)
func create_exit(p:Vector3)->void:
	p.z-=2.34
	for side:float in [-1.,1.]:
		box(p+Vector3(side*2.95,2.65,0),Vector3(.98,5.65,1.18),"dark")
		box(p+Vector3(side*2.62,2.5,.68),Vector3(.19,4.88,.18),"rail_edge")
		box(p+Vector3(side*3.,.5,.25),Vector3(1.42,1.,1.52),"rust")
	box(p+Vector3.UP*5.23,Vector3(7.,.82,1.45),"ink")
	box(p+Vector3.UP*2.4,Vector3(5.,4.8,.4),"rail_dust")
	for i in 9:
		box(p+Vector3(0,.4+i*.48,.24),Vector3(4.86,.058,.07),"rail_edge")
	var label:=Label3D.new()
	label.position=p+Vector3(0,5.2,.78)
	label.font=world.FACE
	label.font_size=68
	label.pixel_size=.008
	var id:="gate.0" if before() else ("gate.1" if world.endless.enabled else "gate.2")
	label.text=Lex.t(id)
	label.set_meta("ui_key",id)
	label.no_depth_test=false
	label.modulate=Color("fff1cb")
	room.add_child(label)
	lamp(p+Vector3(0,3.,2.),Color(TINT[world.stage_id]),4.,9.)

func landmarks(id:int,length:float)->void:
	# The foundry and the chasm open onto furnace mouths. The pump hall has
	# three vertical risers per bank, Deimos and the shipyard have antennae.
	for i in range(ceili(length/13.)):
		var z:=1.-i*13.
		for s:float in [-1.,1.]:
			var base:=Vector3(s*8.9,0,z)
			match id:
				1,6:
					for j in 3:
						var p:=base+Vector3(0,0,-1.4*j)
						box(p,Vector3(1.,18.,1.2),"rust")
						for y:float in [-2.,1.,5.]:
							box(p+Vector3.UP*y,Vector3(1.16,.34,1.32),"trim")
						box(p+Vector3(-s*.6,2.65,0),Vector3(.1,2.8,.24),"rail_edge")
				2,5,9:
					box(base+Vector3.UP*2.,Vector3(1.32,15.,4.7),"wall")
					for j in 4:
						box(base+Vector3(-s*.69,2.,-1.6+j*1.07),Vector3(.17,6.,.4),"rail_dust")
					for j in 3:
						box(base+Vector3(-s*.88,4.8+j*.52,0),Vector3(.56+j*.5,.51,5.1),"dark")
					if id==9:
						box(base+Vector3(-s*1.,3.,0),Vector3(.28,.28,4.8),"rail_edge")
						box(base+Vector3(-s*1.,2.,0),Vector3(.28,6.6,.28),"rail_edge")
				3,7,8:
					for j in 4:
						var p:=base+Vector3(-s*(j*.25),6.-j*.56,-1.)
						box(p,Vector3(1.6,.17,4.8-j*.7),"rail_edge" if j==3 else "trim")
					box(base+Vector3(0,0,-1.),Vector3(.3,15.,.26),"rust")
				4:
					box(base,Vector3(1.5,15.,7.),"wall")
					for k in 4:
						for j in 3:
							box(base+Vector3(-s*.77,6.-k*2.7,2.3-j*2.3),Vector3(.05,1.18,1.22),"rail_dust" if (k+j+i)%3==0 else "rail_black")
