extends "res://combat60/arena.gd"
## Hafenring P3. A3 actions and lab-only room geometry on the I8 controller.
var stock5:=preload("res://hd2d_kit03/stock.gd").new()
var press5:RefCounted
var yard7:=preload("res://hd2d_shared/catalog.gd").new(stock5)
var weighbridge:=preload("res://city_court/weighbridge.gd").new()
var east_wall7:MeshInstance3D
const Props=preload("res://hd2d_kit/props.gd")
var fittings=Props.new()
const HIGH=4.0
const TARGET=Vector3(11,4,-4)
const GROUND_EXIT=Vector3(0,0,-20)
const EAST_BASE=Vector3(18,0,17)
const EAST_TOP=Vector3(18,4,4)
const NORTH_BASE=Vector3(5,0,-22)
const NORTH_TOP=Vector3(5,4,-12)

func _init()->void:
	entry=Vector3(0,.035,20)
	sites.assign([Vector3(-3,.02,8),Vector3(5,.02,-6),Vector3(14,4.02,-7),
		Vector3(0,.02,-16),Vector3(13,.02,4),Vector3(5,4.02,-3),
		Vector3(-13,.02,-16),Vector3(17,.02,-18)])

const Trim=preload("res://traversal3/trim.gd")
const Works=preload("res://hd2d_kit02/props.gd")
const PIT:=Vector3(-15,0,1.3)
const PAD:=Vector3(10.9,0,9.7)
const FACE:=Vector3(5,2,4.10)
var resets:=0
var door5:AnimatableBody3D
var climb:MeshInstance3D
var beacons:Array=[]
var indication:=-1
var works:=Works.new()
var lanes:RefCounted
var breach_lanes:RefCounted
var upper_lanes:RefCounted
var shutter:MeshInstance3D
var sockets:Array[MeshInstance3D]=[]
const HATCH:=Vector3(-13.5,1.98,-7.72)
const CARS:=[Vector3(17.16,4,-7.55),Vector3(16.93,0,-16.29)]
const CONTACT:=Vector3(4.14,.86,1.66)
const CAB:=Vector3(2.42,1.4,1.61)
var obstacles:Array[Rect2]=[]
# Deployed tow plates. Keep a playable route on and off the cover even
# after the last ranged attacker has been killed.
const TRUCK:=Vector3(-4.3,0,3.35)
func plate(a:Vector3,b:Vector3,width:float)->void:
	var v:=(b-a).normalized()
	var side:=Vector3.UP.cross(v).normalized()
	var up:=v.cross(side)
	var basis:=Basis(side,up,v)
	var length:=a.distance_to(b)
	var mid:=(a+b)*.5
	box(mid-up*.07,Vector3(width,.14,length),"maintenance_grate",true).basis=basis
	for sign5 in [-1,1]:
		box(mid+side*(width*.5-.065)*sign5+up*.012,Vector3(.1,.024,length),"edge").basis=basis


# Author structural solids and 2D route exclusions in the same coordinates.
func solid(x:float,z:float,w:float,d:float,h:float,skin:String)->MeshInstance3D:
	obstacles.append(Rect2(x-w*.5,z-d*.5,w,d))
	return box(Vector3(x,h*.5,z),Vector3(w,h,d),skin,true)

func build_shell()->void:
	stock5.register(mats,["cast_concrete","maintenance_grate","service_panels","caution_band","station_ceramic",
		"cast_flange","pressure_bulkhead","deck_tread","observation_panel","rain_asphalt","kiln_brick","ramp_groove",
		"tie_holes","storm_drain","dock_glass","coil_bank","fire_main","satin_shutter","freight_fins","night_offices"])
	mat("tar",Color("1c252d"))
	mat("chalk",Color("d4c8ae"))
	mat("edge",Color("e3923e"))
	mat("oxide",Color("894039"))
	mat("signal",Color("83def5"),"",Color("55c3ff"),1.15)
	mat("lamp5",Color("ffe5a0"),"",Color("ffb258"),1.3)
	box(Vector3(0,-.3,0),Vector3(44,.6,50),"rain_asphalt",true)
	# Service hall. Three actual exits around two parts stores.
	solid(-20.,4.,4.,16.,12.,"kiln_brick")
	solid(-10.,-2.45,4.,3.1,12.,"kiln_brick")
	solid(-10.,7.85,4.,8.3,12.,"kiln_brick")
	box(Vector3(-15,8.35,4),Vector3(14,7.3,16),"cast_concrete",true)
	# Optional workshop shortcut. Dash or hit the grating from either side.
	solid(-18.86,-11.,6.28,7.,11.,"cast_concrete")
	solid(-8.64,-11.,5.28,7.,11.,"cast_concrete")
	box(Vector3(-13.5,7.48,-11.),Vector3(4.44,7.04,7.),"cast_concrete",true)
	shutter=box(HATCH,Vector3(4.44,3.96,.29),"freight_fins",true)
	for side in [-1,1]:
		for twist in [-1,1]:
			var bar:=box(Vector3(0,0,.17*side),Vector3(.138,4.41,.054),"edge",false,0.,shutter)
			bar.rotation.z=.78*twist
		box(Vector3(0,0,.21*side),Vector3(.45,.45,.064),"lamp5",false,0.,shutter).rotation.z=PI*.25
	# Upper storey is a bridge, not an inaccessible second arena.
	var slab:=box(Vector3(11.5,HIGH-.35,-4),Vector3(19,.7,16),"cast_concrete",true)
	weighbridge.surface(slab,stock5,mobile_render_trim or is_compat)
	for x in [3.,20.]:
		for z in [-10.,0.]:
			solid(x,z,.65,.65,3.32,"cast_concrete")
	climb=solid(5,3.66,4.,.88,4.0,"service_panels")
	slope(18.,4.,17.,4.,0.,5.)
	slope(5.,-12.,-22.,4.,0.,5.)
	for spec in [[11.3,-11.63,6.8],[14.,3.63,2.4],[8.,3.63,1.9]]:
		var v:=Vector3(spec[0],4.49,spec[1])
		box(v,Vector3(spec[2],.98,.25),"cast_concrete",true)
		box(v+Vector3.UP*.43,Vector3(spec[2]+.025,.12,.27),"caution_band")
	for x in [2.26,20.72]:
		for z in [-9.1,1.1]:
			box(Vector3(x,4.47,z),Vector3(.23,.94,5.25),"cast_concrete",true)
	# Parked saloons provide very different cover for a torso vs a turret.
	var roof_blocks:Array[Rect2]=[]
	for p:Vector3 in CARS:
		var chassis:=box(p+Vector3.UP*.43,CONTACT,"tar",true)
		var cabin:=box(p+Vector3(.16,.7,0),CAB,"dock_glass",true)
		# Deck 02 has a fitted outer skin. Keep both solids and the original plate.
		if p==CARS[0]:
			chassis.visible=false
			cabin.visible=false
		plate(p-Vector3.RIGHT*3.72,p+Vector3(-.84,1.43,0),1.71)
		var footprint:=Rect2(p.x-3.72,p.z-.86,5.79,1.72)
		if p.y>0.:roof_blocks.append(footprint)
		else:obstacles.append(footprint)
	upper_lanes=preload("res://city_court/links.gd").new(roof_blocks,[
		Vector2(13.45,-9.93),Vector2(13.7,-5.27),Vector2(19.62,-9.9),
		Vector2(19.5,-5.17),Vector2(11,-4),Vector2(17,1.5)])
	# Narrow kerbs and service islands do not seal the lateral drop.
	fittings.spawn("traction_cabinet",self,Vector3(-19.33,0,-7.12))
	works.spawn("thermal_unit",self,Vector3(-17.09,0,-6.92))
	works.spawn("monitor_station",self,Vector3(-17.54,0,7.),PI*.5)
	# Conduits rise to the actual soffit. No one-person ledge between cabinet and ceiling.
	box(Vector3(-17.54,3.4,7.),Vector3(.88,2.6,1.74),"coil_bank",true)
	box(Vector3(-18.04,6.51,-6.92),Vector3(4.1,8.94,1.16),"fire_main",true)
	obstacles.append_array([Rect2(-20.03,-7.5,4.08,1.18),Rect2(-18,6,.94,2)])
	# Sight break: the power recovery truck, actual window and wheel geometry in detail_pass.
	solid(-4.3,3.35,2.04,4.9,1.14,"service_panels")
	solid(-4.3,4.68,2.04,1.94,1.90,"dock_glass")
	plate(Vector3(-4.3,0,-1.62),Vector3(-4.3,1.16,.94),1.93)
	plate(Vector3(-4.3,1.14,2.15),Vector3(-4.3,1.92,3.75),1.92)
	obstacles.append(Rect2(-5.27,-1.62,1.94,2.52))
	for side in [-1,1]:
		var perimeter:=box(Vector3(22.4*side,6.,0),Vector3(.8,12.,50),"kiln_brick",true)
		if side==1:east_wall7=perimeter
		box(Vector3(12.12*side,6.,-25.4),Vector3(19.76,12.,.8),"cast_concrete",true)
		box(Vector3(2.64*side,2.,-28.8),Vector3(.8,4.,6.8),"station_ceramic",true)
	box(Vector3(0,6.,25.4),Vector3(44,12.,.8),"cast_concrete",true)
	# Sliding shutter pocket, free of both lintel and tunnel ceiling.
	box(Vector3(0,8.,-24.9),Vector3(4.5,8.,.18),"cast_concrete",true)
	box(Vector3(0,-.27,-28.5),Vector3(5,.54,7),"deck_tread",true)
	box(Vector3(0,4.25,-28.7),Vector3(5,.5,6.6),"service_panels",true)
	box(Vector3(0,2.,-32.),Vector3(5,4.,.45),"satin_shutter",true)
	door5=AnimatableBody3D.new()
	door5.position=Vector3(0,2.,-25.166)
	add_child(door5)
	box(Vector3.ZERO,Vector3(4.34,3.98,.17),"satin_shutter",true,0.,door5)
	for y in [-1.85,.96]:
		box(Vector3(0,y,.10),Vector3(4.31,.14,.056),"caution_band",false,0.,door5)
	for s in [-1,1]:
		box(Vector3(s*1.78,-.46,.11),Vector3(.1,2.52,.07),"cast_flange",false,0.,door5)
	Trim.new().plate(self,PAD,Vector2(3.6,2.85))
	Trim.new().grips(self,FACE,Vector3.BACK,Vector2(3.8,4.))
	for q in [PIT,TARGET]:
		box(q+Vector3.UP*.011,Vector3(3.4,.022,3.4),"maintenance_grate")
		for i in 4:
			var dir:=Vector3.FORWARD.rotated(Vector3.UP,i*PI*.5)
			beacons.append(box(q+dir*1.6+Vector3.UP*.029,Vector3(3.32,.024,.16),"lamp5",false,i*PI*.5))
	for sign5 in [-1,1]:
		beacons.append(box(Vector3(sign5*2.35,1.97,-24.94),Vector3(.15,3.94,.1),"red"))
	bulb(Vector3(11,2.88,-4),Color("74d2f3"),4.5,12.)
	bulb(Vector3(-15,3.98,3),Color("ffb667"),5.85,10.)
	# Shielded inspection lamp below the scale's existing cool overhead spot.
	bulb(Vector3(11,5.08,-10.51),Color("ffc385"),2.45,6.4)
	bulb(Vector3(0,3.4,-28.8),Color("73d6ff"),3.2,7.)
	bulb(Vector3(10.9,.65,9.7),Color("62d3fb"),1.7,4.)

	# Precompute both topologies once. Opening and retry use the same
	# physical state as the actual A3 collider, even on a hot retry.
	breach_lanes=preload("res://city_court/links.gd").new(obstacles)
	var closed:=obstacles.duplicate()
	closed.append(Rect2(-15.72,-7.87,4.44,.31))
	lanes=preload("res://city_court/links.gd").new(closed)
	for i in 2:
		sockets.append(box(Vector3(-1.39+i*2.78,4.32,-24.53),Vector3(.88,.16,.13),"red"))

func signal_state(flags:Dictionary)->void:
	var status:=int(flags.has("pit"))+2*int(flags.has("roof"))+4*int(flags.has("power"))
	if indication==status:return
	indication=status
	for i in beacons.size():
		var lamp:MeshInstance3D=beacons[i]
		var bit:=1 if i<4 else 2 if i<8 else 4
		var cold:="lamp5" if i<4 else "signal" if i<8 else "red"
		lamp.material_override=mats["signal" if i>=8 else "white"] if status&bit else mats[cold]
	for j in 2:sockets[j].material_override=mats["white" if status&(j+1) else "red"]
	weighbridge.indicate(mats,flags)

func zone5(id:String,at:Vector3,size:Vector3)->Dictionary:
	return {"id":id,"kind":"trigger","zone":AABB(at-size*.5,size)}

func plan(number:int)->Array:
	# Leave the south staging pocket in any direction. Both groups retry
	# supported spawn points via A3 (no fabricated warps or sector callbacks).
	var all:=AABB(Vector3(-24,-2,-33),Vector3(48,18,60))
	var roll:=RandomNumberGenerator.new()
	roll.seed=number
	var flip:=roll.randi_range(0,1)
	var arrive:=[{"key":"SARG","at":Vector3(-1,.03,4.2)},
		{"key":"POSS" if flip else "TROO","at":Vector3(-14.6,.03,7.8)},
		{"key":"TROO" if flip else "POSS","at":Vector3(15.2,4.03,-5.7)}]
	var response:=[{"key":"BOS2","at":Vector3(9.8,.03,12.7)},
		{"key":"BSPI","at":Vector3(-1.3,.03,-16.8)},
		{"key":"POSS","at":Vector3(14.,.03,-6.2)}]
	return [zone5("street",Vector3(0,6,-6.8),Vector3(46,16,48)),
		zone5("east",Vector3(13,6,21),Vector3(20,16,10)),zone5("west",Vector3(-13,6,21),Vector3(20,16,10)),
		{"id":"in","kind":"counter","needs":["street","east","west"],"count":1},
		{"id":"watch","kind":"encounter","zone":all,"needs":["in"],"actors":arrive},
		{"id":"shortcut","kind":"break","body":shutter.get_child(0),"view":shutter},
		{"id":"lift","kind":"pad","zone":AABB(PAD-Vector3(1.8,.12,1.425),Vector3(3.6,.48,2.85)),
			"height":6.2,"target":Vector3(11,4.04,.7),"cooldown":.38},
		{"id":"wall","kind":"wall","at":FACE,"normal":Vector3.BACK,"span":Vector2(3.8,4.),"body":climb.get_child(0)},
		zone5("pit",PIT+Vector3.UP*.23,Vector3(3.4,.78,3.4)),
		zone5("roof",TARGET+Vector3.UP*.23,Vector3(3.4,.78,3.4)),
		{"id":"call","kind":"counter","needs":["pit","roof"],"count":1},
		{"id":"alarm","kind":"timer","needs":["call"],"duration":.92},
		{"id":"relief","kind":"encounter","needs":["alarm"],"actors":response,"zone":all},
		{"id":"power","kind":"timer","needs":["pit","roof","watch","relief"],"duration":.48},
		{"id":"lock","kind":"lift","body":door5,"needs":["power"],"offset":Vector3(0,4.08,0),"speed":5.3},
		zone5("exit",Vector3(0,2,-30),Vector3(4.5,5,4)).merged({"needs":["power"]})]

func within(p:Vector3)->bool:
	return p.is_finite() and p.y>=-1. and p.y<15. and ((absf(p.x)<22.2 and absf(p.z)<25.2) or (absf(p.x)<2.44 and p.z>=-32. and p.z< -24.))
func check_ground(host:Node)->void:
	if not within(host.player.position):
		resets+=1
		host.reset_player()

func slope(x:float,top:float,bottom:float,hi:float,lo:float,width:float)->void:
	var angle:=atan((hi-lo)/(bottom-top))
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,angle)
	var midpoint:=Vector3(x,(hi+lo)*.5,(top+bottom)*.5)
	var length:=Vector2(bottom-top,hi-lo).length()
	box(midpoint-normal*.18,Vector3(width,.36,length),"ramp_groove",true).rotation.x=angle
	for side in [-1.,1.]:
		box(midpoint+Vector3.RIGHT*side*(width*.5-.12)+normal*.12,Vector3(.20,.24,length),"caution_band",true).rotation.x=angle

func build_lighting()->void:
	warm_light=spot(Color("ffb473"),46.,true)
	opposite_light=spot(Color("7ad8ff"),42.,true)
	pool=spot(Color("ffad70"),36.,true)
	var lamps:=[warm_light,opposite_light,pool]
	for i in 3:
		var lamp:SpotLight3D=lamps[i]
		lamp.position=[Vector3(-5,12,17),Vector3(17,11,-7),Vector3(3,10,-20)][i]
		lamp.look_at([Vector3(-6,2.4,6),Vector3(11,4,-4),Vector3(0,4.7,-24.71)][i])
		lamp.spot_range=28.
		lamp.spot_angle=40.
		var mount:=fixture_for(lamp,"cool" if i==1 else "hot")
		if i==0:lamp_head=mount
		elif i==1:cool_head=mount

func detail_pass()->void:
	press5=preload("res://hd2d_kit03/press.gd").new(self,stock5,mats)
	preload("res://city_court/quay.gd").new(press5).fit()
	yard7.register_lod(self)
	yard7.quality(mobile_render_trim or is_compat)

func set_mobile_render_trim(enabled:bool)->void:
	super(enabled)
	yard7.quality(enabled or is_compat)
	weighbridge.quality(enabled or is_compat)

func finish_exposure(g:Node)->void:
	stock5.restore(mats)
	room_env.background_color=Color("694846")
	room_env.ambient_light_energy=.31
	room_env.ambient_light_color=Color("abbde1")
	room_env.fog_density=.008
	ambient_fill.light_color=Color("a2bef4")
	ambient_fill.light_energy=.27
	# Keep both stamped gate numbers inside the focal range. World only.
	for node in get_children():
		if node is WorldEnvironment and node.camera_attributes is CameraAttributesPractical:
			node.camera_attributes.dof_blur_far_distance=54.
			node.camera_attributes.dof_blur_far_transition=24.
			node.camera_attributes.dof_blur_amount=.042
	if is_compat:return
	# Restrict reflectors to real, flat surfaces. No plane across the ramp.
	g.plane(Vector3(-.85,.006,18.3),31.4,11.8,.51,.385,.19)
	# Runoff at the east ramp only. Leave the switch and decision point dry.
	g.plane(Vector3(17.84,4.006,-.73),4.86,8.94,.53,.535,.08)
	g.drift(false)

func mount_rails(_t:RefCounted)->void:pass

const FLAT5:=Vector3(1.,0.,1.)
func deck5(p:Vector3)->bool:
	return p.y>3.70 and p.x>1.8 and p.z>=-12.15 and p.z<=4.2
func ramp5(p:Vector3)->int:
	if p.y<.09:return 0
	if absf(p.x-18.)<2.61 and p.z>=4. and p.z<17.15 and absf(p.y-(17.-p.z)*(4./13.))<.64:return 1
	if absf(p.x-5.)<2.61 and p.z<=-12. and p.z> -22.15 and absf(p.y-(p.z+22.)*.4)<.64:return -1
	return 0
func bearing(a:Vector3,b:Vector3)->Vector3:return ((b-a)*FLAT5).normalized()

func perch(p:Vector3)->int:
	if p.y>.08 and p.y<2.58 and absf(p.x-TRUCK.x)<1.17 and p.z>=-1.6 and p.z<=5.99:return 1
	for k in 2:
		var gap:Vector3=p-CARS[k]
		if gap.y>.08 and gap.y<2.1 and absf(gap.z)<.99 and gap.x>=-3.72 and gap.x<=2.26:return k+2
	return 0

func path_heading(pos:Vector3,dest:Vector3,desired:Vector3)->Vector3:
	var start:=perch(pos)
	var end:=perch(dest)
	if start or end:
		var id:=start if start else end
		var axis:=Vector3.BACK if id==1 else Vector3.RIGHT
		var toe:Vector3=Vector3(-4.3,0,-1.62) if id==1 else CARS[id-2]-axis*3.72
		var lane:=toe-axis*.92
		if start:
			if start!=end:return bearing(pos,lane)
			return bearing(pos,dest)
		var d:=pos-toe
		if absf(d.y)<.8 and absf(d.dot(axis.cross(Vector3.UP)))<.78 and d.dot(axis)<.22:
			return bearing(pos,toe+axis*1.35)
		return road(pos,lane,bearing(pos,lane))
	# Leave the rear plate completely before turning down the side of
	# the truck. Its low end still overlaps the inflated traffic envelope.
	if absf(pos.x-TRUCK.x)<1.91 and pos.y<.35 and pos.z> -2.75 and pos.z< -1.52 and dest.z> -.86:
		return bearing(pos,Vector3(-1.78 if dest.x>TRUCK.x else -6.68,0.,-2.86))
	return road(pos,dest,desired)

func road(pos:Vector3,dest:Vector3,desired:Vector3)->Vector3:
	# Two physical ramps from the Dot prototype. The player can also stop
	# halfway up either incline. Pick the actual approach level, not just Z.
	var streets:RefCounted=lanes if shutter.visible else breach_lanes
	var high:=deck5(pos)
	var upper:=deck5(dest)
	var now:=ramp5(pos)
	var goal:=ramp5(dest)
	if now!=0 and now==goal:return desired
	if high and upper:
		# A destination on the lip is reached from within the parking bays.
		if pos.z>2.1 and absf(pos.x-dest.x)>2.04:return bearing(pos,Vector3(clampf(dest.x,pos.x-1.,pos.x+1.),4.,1.24))
		if dest.z>2.56 and absf(pos.x-dest.x)>1.24:return bearing(pos,Vector3(dest.x,4.,1.52))
		for lip:Vector3 in [NORTH_TOP,EAST_TOP]:
			var s:=signf(lip.z)
			if absf(pos.x-lip.x)<2.78 and (pos.z-lip.z)*s> -1.26 and absf(dest.z-lip.z)>1.35:
				return bearing(pos,lip-Vector3.BACK*s*1.64)
		return upper_lanes.route(pos,dest,desired)
	if not high and not upper and not now and not goal:
		for toe:Vector3 in [NORTH_BASE,EAST_BASE]:
			var s:=signf(toe.z)
			var away:float=(pos.z-toe.z)*s
			if absf(pos.x-toe.x)<3.36 and away>=-.60:
				if away<1.18:return Vector3.BACK*s
				if (dest.z-toe.z)*s<.84:
					var direction:float=-1. if s>0. or dest.x<toe.x else 1.
					return bearing(pos,toe+Vector3(direction*4.,0.,s*1.58))
		return streets.route(pos,dest,desired)
	var east:=pos.z>0.
	if high:east=dest.z>0.
	if goal:east=goal>0
	if now:east=now>0
	var bottom:=EAST_BASE if east else NORTH_BASE
	var top:=EAST_TOP if east else NORTH_TOP
	var sign5:=1. if east else -1.
	var apron:=bottom+Vector3.BACK*sign5*1.63
	if now:
		return bearing(pos,top-Vector3.BACK*sign5*1.83 if upper else apron)
	if high:
		if pos.distance_to(top)<1.17:return bearing(pos,apron)
		return upper_lanes.route(pos,top,bearing(pos,top))
	if absf(pos.x-bottom.x)<1.18 and (pos.z-bottom.z)*sign5>-.72:
		return bearing(pos,top-Vector3.BACK*sign5*1.88)
	return streets.route(pos,apron,bearing(pos,apron))
