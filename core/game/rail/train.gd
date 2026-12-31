extends "res://architecture.gd"
## Collision stays in world metres. External stock moves, not the physics space.
const Lex=preload("res://i18n/lex.gd")
const Track=preload("res://rail/horizon.gd")
const Ramp=preload("res://arena.gd")
const CARGO=[
	[[-6,12,4,7,2.4],[6,-4,4,8,2.4],[-5,-15,6,6,1.3]],
	[[-6,4,5,20,3.2],[6,4,5,20,3.2],[0,-14,5,5,1.25]],
	[[0,9,7,6,2.6],[0,-10,7,6,2.6],[-8,-2,2,6,1.15],[8,-2,2,6,1.15]],
	[[-5,10,5,6,2.2],[5,0,5,7,2.6],[-5,-10,5,6,3.1],[6,-17,4,5,1.1]],
	[[-7,12,5,8,2.65],[7,12,5,8,2.65],[-7,-11,5,8,2.65],[7,-11,5,8,2.65]]]
const TILES=["CRATE2","COMPBLUE","METAL3","CEMENT2","TEKWALL4"]
const PICKS=[[6,2.4,-5],[-6,3.2,0],[0,2.6,-10],[-5,3.1,-10],[7,2.65,-11]]
var sector:int
var route:RefCounted
var relic_pos:Vector3
var entry:=Vector3(0,.09,21.5)
var destination:=Node3D.new()
var view:=Track.new()
var detail:=Track.new()
var ramps:Array[Rect2]=[]
var births:Array[Vector3]=[]
var ready_wave:=-1
var opened:=false
var clock46:=0.
var rotors:Array[Node3D]=[]
var relay:=preload("res://rail/relay.gd").new()
var side_gate:Array=[]
var safe:=Vector3.ZERO

func _init(dispatch:RefCounted)->void:
	route=dispatch
	sector=route.sector
	set_meta("sky_far",176.)
	var coord:Array=PICKS[sector]
	relic_pos=Vector3(coord[0],coord[1]+.81,coord[2])
	safe=entry

func _ready()->void:
	super()
	for light in local_fills:light.light_volumetric_fog_energy=.19

func build_shell()->void:
	mat("lava",Color("ee6d35"),"",Color("fb4816"),1.1)
	mat("sea",Color("51d4c3"),"",Color("23eabe"),1.6)
	mat("brass",Color("bf7926"),"",Color("b94c14"),.21)
	mats.casing=material(TILES[sector],.034) if Doom.active else mats.wall
	mats.plating=material("FLAT5_4",.032) if Doom.active else mats.walk
	mats.hatch=material("BIGDOOR2",.0,.07) if Doom.active else mats.dark
	detail.paint=mats
	var deck:=StaticBody3D.new()
	add_child(deck)
	# Four articulated sections, with overlapping steel plates over the couplings.
	for k in 4:
		var z:=18.-k*13.
		box(Vector3(0,-.58,z),Vector3(21,1.16,12.88),"plating" if k%2==0 else "walk",true)
		for edge:float in [-1.,1.]:
			var seam:=z+edge*6.19
			detail.put("dark",Vector3(0,.026,seam),Vector3(20.8,.041,.37))
			for n in 19:
				detail.put("brass" if abs(n-9)<3 else "floorline",Vector3((n-9.)*1.08,.052,seam),Vector3(.5,.018,.29))
		# Two protected channels carry the cooling lines end to end.
		for sign46:float in [-1.,1.]:
			var conduit:=sign46*8.46
			detail.put("ink",Vector3(conduit,.021,z),Vector3(.56,.042,11.86))
			detail.put("cool" if k%2==0 else "brass",Vector3(conduit,.047,z),Vector3(.085,.021,11.81))
			for j in 10:detail.put("trim",Vector3(conduit,.061,z-5.4+j*1.2),Vector3(.71,.03,.13))
		if k>0:box(Vector3(0,-.13,z+6.5),Vector3(21,.26,.35),"hazard",true)
		for s:float in [-1.,1.]:
			var x:float=s*10.35
			detail.put("rust",Vector3(x,.26,z),Vector3(.28,.59,12.7))
			detail.put("brass",Vector3(x,.58,z),Vector3(.27,.08,12.7))
			detail.put("ink",Vector3(x,.88,z),Vector3(.15,.16,12.7))
			for j in 6:
				detail.put("dark",Vector3(x,.68,z-5.+2.*j),Vector3(.22,.56,.27))
				detail.put("cool" if k%2 else "hot",Vector3(s*10.19,.36,z-5.+2.*j),Vector3(.052,.09,.63))
			for d in [1.9,9.2]:
				detail.put("trim",Vector3(s*d,.012,z),Vector3(.16,.025,12.87))
			for i in 14:
				detail.put("ink",Vector3(s*9.72,.017,z-5.8+i*.88),Vector3(.58,.025,.53))
				detail.put("floorline",Vector3(s*9.72,.032,z-5.8+i*.88),Vector3(.4,.014,.1))
			for i in 4:
				detail.put("brass",Vector3(s*1.52,.025,z-4.9+i*3.),Vector3(.18,.024,1.86))
			box(Vector3(s*.36,.036,z+4.),Vector3(.92,.032,.13),"sea",false,-s*.55)
	# Small rails stop walking. Jumping beyond them invokes the onboard winch.
	for s:float in [-1.,1.]:
		var surf:=CollisionShape3D.new()
		surf.shape=BoxShape3D.new()
		surf.shape.size=Vector3(.32,.96,52.)
		surf.position=Vector3(10.35*s,.48,-1.5)
		deck.add_child(surf)
		for z in [-17.,0.,17.]:
			box(Vector3(s*10.,3.84,z),Vector3(.31,7.68,.37),"dark",true)
			detail.put("hot",Vector3(s*9.8,3.9,z),Vector3(.1,2.4,.15))
			beam(Vector3(s*10.,5.34,z),Vector3(s*7.9,7.55,z),.25,.25,"trim")
			if s<0.:
				box(Vector3(0,7.68,z),Vector3(20.4,.45,.6),"rust")
				detail.put("white",Vector3(0,7.4,z),Vector3(4.3,.12,.19))
	# Streamlined tail with exhaust stacks and twin rotating cooling fans.
	box(Vector3(0,1.73,24.34),Vector3(20.96,3.46,.65),"dark",true)
	for s:float in [-1.,1.]:
		box(Vector3(s*7.7,2.,24.),Vector3(1.,5.,1.),"rust",true)
		detail.put("red",Vector3(s*7.7,4.52,24.),Vector3(.88,.16,.89))
		fan(Vector3(4.*s,1.76,23.86))
	view.start(self)

func fan(pos:Vector3)->void:
	var hub:=Node3D.new()
	hub.position=pos
	add_child(hub)
	rotors.append(hub)
	box(Vector3.ZERO,Vector3(.57,.57,.45),"brass",false,0,hub)
	for j in 5:
		var a:=TAU*j/5.
		var part:=box(Vector3(cos(a),sin(a),0)*.79,Vector3(1.09,.29,.12),"trim",false,0,hub)
		part.rotation.z=a+.23
	for j in 16:
		var a:=TAU*j/16.
		box(pos+Vector3(cos(a),sin(a),0)*1.44,Vector3(.21,.6,.32),"ink" if j%4 else "hot").rotation.z=a

func build_portal()->void:
	add_child(destination)
	destination.position=Vector3(0,0,-26.2)
	box(Vector3(0,-.41,-28.9),Vector3(20.95,.82,3.1),"walk",true)
	box(Vector3(0,2.,-30.3),Vector3(21.,5.,.67),"dark",true)
	door=AnimatableBody3D.new()
	door.sync_to_physics=false
	add_child(door)
	for side:float in [-1.,1.]:
		var x:=side*3.
		box(Vector3(side*9.,2.47,-26.),Vector3(3.,4.94,3.5),"casing",true)
		box(Vector3(side*6.4,2.65,-26.),Vector3(2.2,5.3,1.7),"rust",true)
		box(Vector3(x,1.82,-26.),Vector3(4.64,3.64,.52),"hatch",true,0.,door)
		var lamp:=box(Vector3(x,3.86,-25.58),Vector3(4.5,.15,.28),"red")
		side_gate.append(lamp)
		var panel:=Label3D.new()
		panel.set_meta("ui_key",route.gate(side))
		panel.text=Lex.t(panel.get_meta("ui_key"))
		panel.position=Vector3(x,4.48,-25.39)
		panel.font=preload("res://core52.tres")
		panel.font_size=64
		panel.pixel_size=.0076
		panel.modulate=Color("f6dcab")
		add_child(panel)
	box(Vector3(0,2.,-26.),Vector3(1.36,4.,1.2),"dark",true)
	box(Vector3(0,4.64,-26.1),Vector3(13.4,1.38,1.),"ink",true)
	box(Vector3(0,3.81,-26.),Vector3(12.,.38,.88),"dark",true)
	for j in 6:
		detail.put("trim",Vector3(0,.33+j*.55,-25.35),Vector3(1.,.19,.15))
	bulb(Vector3(0,4.42,-22.3),Color("ffb454"),7.,10.)

func build_walks()->void:
	for d in CARGO[sector]:
		var x:=float(d[0])
		var z:=float(d[1])
		var y:=float(d[4])
		var w:=float(d[2])
		var len_z:=float(d[3])
		box(Vector3(x,y*.5,z),Vector3(w,y,len_z),"casing",true)
		for s:float in [-1.,1.]:
			var side:=x+s*(w*.5-.07)
			detail.put("trim",Vector3(side,y,z),Vector3(.24,.08,len_z))
			for j in ceili(len_z/2.):
				detail.put("brass",Vector3(side,y+.046,z-len_z*.5+.43+2.*j),Vector3(.16,.02,.79))
			for edge:float in [-1.,1.]:
				detail.put("ink",Vector3(side,y*.5,z+edge*(len_z*.5-.06)),Vector3(.25,y+.11,.23))
				detail.put("cool",Vector3(side,y*.72,z+edge*(len_z*.5+.076)),Vector3(.13,.41,.054))
		for side:float in [-1.,1.]:
			# Tie-downs and hazard boards on container ends in whole pixels.
			for n in 2:
				var stud:=x+(n-.5)*(w-.98)
				detail.put("trim",Vector3(stud,y*.5,z+side*(len_z*.5+.02)),Vector3(.095,y*.98,.088))
				detail.put("brass",Vector3(stud,y*.64,z+side*(len_z*.5+.098)),Vector3(.19,.168,.088))
			detail.put("dark",Vector3(x,.23,z+side*(len_z*.5+.045)),Vector3(w*.74,.19,.09))
			if y>1.4:
				detail.put("ink",Vector3(x,y*.63,z+side*(len_z*.5+.042)),Vector3(1.36,.74,.1))
				for j in sector+1:
					detail.put("hot",Vector3(x-.44+j*.21,y*.63,z+side*(len_z*.5+.12)),Vector3(.084,.37,.036))
		if y>1.5:
			var dir:=1. if z>=0 else -1.
			var end:=z+dir*len_z*.5
			if absf(end+dir*y*1.65)<22.:
				Ramp.slope(self,x,end+dir*y*1.65,end,0.,y,minf(w,3.4))
				ramps.append(Rect2(x-1.7,minf(end,end+dir*y*1.65),3.4,y*1.65).grow(1.25))
	if sector==1:
		box(Vector3(0,3.04,3.),Vector3(7,.32,4.),"walk",true)
		for side in [-1.,1.]:box(Vector3(0,3.18,3.+side*1.9),Vector3(7.,.07,.23),"hot")
	if sector==4:
		for s:float in [-1.,1.]:
			box(Vector3(s*7,2.51,.5),Vector3(4.97,.28,15.2),"walk",true)
			detail.put("hot",Vector3(s*4.55,2.68,.5),Vector3(.095,.06,15.))
	detail.flush(self)
	map_lanes()

func build_machines()->void:relay.attach(self)
func detail_pass()->void:pass
func build_lighting()->void:
	warm_light=spot(Color("ffb376"),38.,true)
	opposite_light=spot(Color("6ddcff"),33.,true)
	for lamp in [warm_light,opposite_light]:
		var side:=1. if lamp==warm_light else -1.
		lamp.position=Vector3(side*4.,7.14,17.*side)
		lamp.look_at(Vector3(-2.*side,.2,side*9.),Vector3.UP)
		lamp.spot_range=28.
	lamp_head=fixture_for(warm_light,"hot")
	cool_head=fixture_for(opposite_light,"cool")
	for z in [-13.,13.]:
		bulb(Vector3(-6.*signf(z),4.,z),Color("5aeaec") if z>0 else Color("ff6c30"),9.,12.)
func build_contrast_accents()->void:
	box(Vector3(0,7.14,0),Vector3(1.6,.24,.64),"arc_core").name="StegLeuchte"
	pool=spot(Color("8beeff"),40.,true)
	pool.position=Vector3(0,6.85,0.)
	pool.look_at(Vector3(0,.1,-2.),Vector3.UP)
func finish_exposure(design:Node)->void:
	room_env.fog_density=.009 if sector!=1 else .018
	room_env.fog_light_color=Color(["515790","14748a","ca3c1b","984368","e08b48"][sector])
	room_env.fog_light_energy=.39
	room_env.ambient_light_energy=.43
	ambient_fill.light_energy=.45
	ambient_fill.light_color=Color(["89bcff","6fccfb","ffac70","aeaeff","ffd791"][sector])
	var sky:ShaderMaterial=room_env.sky.sky_material
	sky.set_shader_parameter("sun_axis",Vector3(.16,.25,-1.))
	sky.set_shader_parameter("radius",.147 if sector==4 else .098)
	if sector==4:
		sky.set_shader_parameter("ash",Vector3(.072,.245,.37))
		sky.set_shader_parameter("sun_axis",Vector3(.52,.17,-1.))
	sky.set_shader_parameter("ember",Vector3(1.1,.56,.20) if sector!=3 else Vector3(.38,.72,1.))
	if not is_compat:
		design.plane(Vector3(0,.009,-1.),20.,49.,.82,.38,.27)
		design.drift(sector==0 or sector==3)
		for z in [-17.,0.,17.]:
			design.haze(Vector3(0,7.2,z),Vector3(0,.04,z-2.),3.,Color("ffb863") if z else Color("61ddf1"),.32)
func mount_rails(t:RefCounted)->void:
	for z in [8.,-6.]:
		var height:=5.6 if sector==2 else 3.53
		t.arena_bar(Vector3(0,height,z),Vector3.FORWARD,[Vector3(0,0,z+7.),Vector3(0,0,z-7.)])

func supplies(c:Node,_story:bool)->void:
	for s:float in [-1.,1.]:
		c.drop(Vector3(s*3.,.02,18.),2,1)
		c.drop(Vector3(s*3.,.02,-20.),0 if s<0. else 1,32)
	if sector==4:c.drop(Vector3(0,.02,-17.),4,1)
func animate(dt:float)->void:
	clock46+=dt
	view.scroll(dt)
	for hub in rotors:hub.rotation.z=clock46*3.4
func unlock_station()->void:
	if opened:return
	opened=true
	for lamp in side_gate:lamp.material_override=mats.sea
func reached(p:Vector3)->bool:return opened and p.z< -26.44 and absf(p.x)>.68 and absf(p.x)<5.33 and p.y<3.6
func waymark(_p:Vector3)->Vector3:return Vector3.ZERO
func within(p:Vector3)->bool:return absf(p.x)<9.78 and p.z>=-23.9 and p.z<23.2
func keep_in_arena(prev:Vector3,p:Vector3,home:Vector3)->Vector3:
	if p.y< -1.5:return home
	if within(p):return p
	return Vector3(clampf(p.x,-9.6,9.6),maxf(0.,prev.y),clampf(p.z,-23.5,23.))
func check_ground(h:Node)->void:
	var p:Vector3=h.player.position
	if h.player.is_on_floor() and within(p):safe=p+Vector3.UP*.08
	if p.y< -2. or absf(p.x)>13. or p.z>25. or p.z< -30.4:
		h.ledge.reset()
		h.fight.arsenal.hook.clear()
		h.player.position=safe
		h.player.velocity=Vector3.ZERO
		h.fight.moves.dash_time=0.
		h.fight.say(Lex.t("rail.catch"),1.5)

func open_floor(p:Vector3)->bool:
	if sector==4 and absf(p.x)>3.2 and absf(p.z)<17.:return false
	if sector==1 and absf(p.z-3.)<3.6:return false
	for rect in ramps:
		if rect.has_point(Vector2(p.x,p.z)):return false
	for d in CARGO[sector]:
		if absf(p.x-d[0])<d[2]*.5+1.6 and absf(p.z-d[1])<d[3]*.5+1.8:return false
	return true

func spawn_site(i:int,w:int,avatar:Vector3)->Vector3:
	if ready_wave!=w or i==0:
		ready_wave=w
		births.clear()
		var pool46:Array[Vector3]=[]
		for z:float in [-21.,-17.,-13.,-9.,-5.,-1.,3.,7.,11.,15.,19.]:
			for x:float in [0.,-7.,7.,-2.7,2.7]:
				var p:=Vector3(x,.04,z)
				if open_floor(p) and p.distance_to(avatar)>6.:pool46.append(p)
		# Alternate flanks and avoid stacking melee enemies on the same ramp.
		for index in 6:
			var choice:=0
			var best:=-INF
			for n in pool46.size():
				var p:Vector3=pool46[n]
				var separation:=10.
				for used in births:separation=minf(separation,used.distance_to(p))
				var score:=separation-absf(p.distance_to(avatar)-15.)*.31+signf(p.x)*(-1 if (index+w)%2 else 1)
				if score>best:
					best=score
					choice=n
			births.append(pool46[choice])
			pool46.remove_at(choice)
	return births[i]

# Only the flat running lanes need a detour. The common movement system
# still owns acceleration, spacing, hover height, collision and attacks.
var lanes:=AStarGrid2D.new()
var blockers:Array[AABB]=[]
func map_lanes()->void:
	lanes.region=Rect2i(-9,-23,19,47)
	lanes.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	lanes.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	lanes.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	lanes.update()
	for d in CARGO[sector]:
		var origin:=Vector3(d[0]-d[2]*.5,0.,d[1]-d[3]*.5)
		blockers.append(AABB(origin,Vector3(d[2],d[4],d[3])).grow(.55))
	for rect in ramps:
		var r:=rect.grow(-.56)
		blockers.append(AABB(Vector3(r.position.x,-.4,r.position.y),Vector3(r.size.x,1.12,r.size.y)))
	for z in range(-23,24):
		for x in range(-9,10):
			for block in blockers:
				if block.has_point(Vector3(x,.23,z)):
					lanes.set_point_solid(Vector2i(x,z),true)
					break

func lane(p:Vector3)->Vector2i:
	var cell:=Vector2i(clampi(roundi(p.x),-9,9),clampi(roundi(p.z),-23,23))
	if not lanes.is_point_solid(cell):return cell
	var best:=cell
	var dist:=INF
	for x in range(cell.x-2,cell.x+3):
		for y in range(cell.y-2,cell.y+3):
			var q:=Vector2i(x,y)
			if not lanes.region.has_point(q) or lanes.is_point_solid(q):continue
			var value:=Vector2(x-p.x,y-p.z).length_squared()
			if value<dist:
				dist=value
				best=q
	return best

func path_heading(pos:Vector3,dest:Vector3,desired:Vector3)->Vector3:
	if pos.y>.58 or dest.y>1.31 or pos.distance_squared_to(dest)<8.:return desired
	var from:=Vector3(pos.x,.3,pos.z)
	var to:=Vector3(dest.x,.3,dest.z)
	for block in blockers:
		if block.intersects_segment(from,to)==null:continue
		var start:=lane(from)
		var end:=lane(to)
		if lanes.is_point_solid(start) or lanes.is_point_solid(end):return desired
		var path:=lanes.get_id_path(start,end)
		if path.size()<2:return desired
		var next:=path[1]
		var v:=Vector3(next.x,0.,next.y)-Vector3(pos.x,0.,pos.z)
		if v.length_squared()<.18 and path.size()>2:
			next=path[2]
			v=Vector3(next.x-pos.x,0.,next.y-pos.z)
		return v.normalized()
	return desired
