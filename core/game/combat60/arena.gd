extends "res://architecture.gd"
## Each layout owns collision, authored spawn surfaces and traversal anchors.
## Staging coordinates are feet on solids, before the stock flying offset.
var layout:=0
var entry:=Vector3(0,.035,14)
var sites:Array[Vector3]=[]
var destination:Node3D
var blockers:Array[AABB]=[]
# A test target cannot open a sector door or advance the real map.
class Sink:
	extends RefCounted
	var next_map:=-1
	func boss(_tag:int)->void:pass
var ops:=Sink.new()

func build_shell()->void:
	var band:String=["hot","red","cool"][layout]
	var skin:String=["dark","rust","concrete"][layout]
	# Tile the deck to preserve the WAD pixel density at floor level.
	box(Vector3(0,-.52,0),Vector3(46,1.04,46),"ink",true)
	for i in range(-4,4):
		for j in range(-4,4):
			box(Vector3(i*6+3,-.033,j*6+3),Vector3(5.96,.07,5.96),"walk" if absf(i+.5)<1. or absf(j+.5)<1. else "deck")
	for i in 4:
		var frame:=Node3D.new()
		add_child(frame)
		frame.rotation.y=i*PI*.5
		box(Vector3(0,6,-23.5),Vector3(48,13,1),skin,true,0.,frame)
		for j in range(-3,4):
			var x:=float(j)*6.5
			box(Vector3(x,4.6,-22.94),Vector3(5.98,9.2,.12),"wall" if i%2 else skin,false,0.,frame)
			box(Vector3(x+3.16,6.,-22.72),Vector3(.54,12,.56),"ink",false,0.,frame)
			box(Vector3(x+3.16,5.4,-22.41),Vector3(.16,3.8,.07),band,false,0.,frame)
			box(Vector3(x,1.42,-22.78),Vector3(5.83,.17,.12),"floorline",false,0.,frame)
		for y in [0.26,9.25,10.1]:
			box(Vector3(0,y,-22.55),Vector3(46,.13,.14),band if y<10. else "trim",false,0.,frame)
		box(Vector3(0,11.4,-21),Vector3(44.,.7,2.),"dark",false,0.,frame)
		for k in range(layout+1):
			box(Vector3((k-layout*.5)*.8,6.35,-22.63),Vector3(.38,2.4,.21),"white",false,0.,frame)
		bulb(Vector3(0,5,-20.3).rotated(Vector3.UP,i*PI*.5),[Color("ffb660"),Color("ff7152"),Color("61cbff")][layout],8.,13.)
	box(Vector3(0,13.,0),Vector3(48,1.,48),"ink",true)
	for side in [-1,1]:
		for z in [-12,0,12]:
			box(Vector3(side*12.,11.3,z),Vector3(21,.48,.68),"trim")
			box(Vector3(side*13.,11.02,z),Vector3(5.,.09,.42),"white")
		for i in range(10):
			box(Vector3(side*2.35,.009,14.-i*3.),Vector3(.68,.012,.1),band if i%2==0 else "trim")
		box(Vector3(side*14.5,.008,0),Vector3(.055,.01,42.),band)
	if layout==0:
		for r in [4.,10.]:
			for i in 32:
				var p:=Vector3(0,.009,-r).rotated(Vector3.UP,TAU*i/32.)
				# Narrow interrupted distance rings leave the centre unobstructed.
				box(p,Vector3(r*.17,.01,.095),"hot" if i%4==0 else "trim",false,TAU*i/32.)
	elif layout==1:
		for side in [-1,1]:
			for z in [-6.,6.]:
				var p:=Vector3(side*9,0,z)
				var high:=4.8 if side*z>0 else 3.35
				var shape:=Vector3(4.,high,7.)
				blockers.append(AABB(p-shape*.5,shape).grow(1.05))
				box(p+Vector3.UP*high*.5,shape,"rust",true)
				for s in [-1,1]:
					box(p+Vector3(0,high*.5,s*3.51),Vector3(3.35,high*.72,.07),"dark")
					box(p+Vector3(0,high*.76,s*3.56),Vector3(2.6,.15,.08),"red")
					box(p+Vector3(s*2.02,.52,0),Vector3(.08,.38,6.85),"hazard")
				box(p+Vector3.UP*(high-.09),Vector3(4.05,.17,7.06),"hot")
		for side in [-1,1]:
			var p:=Vector3(side*3.,0.,-13.*side)
			box(p+Vector3.UP*1.12,Vector3(4.,2.24,2.8),"dark",true)
			box(p+Vector3.UP*2.19,Vector3(4.03,.1,2.86),"red")
			blockers.append(AABB(p-Vector3(2,1.1,1.4),Vector3(4.,2.2,2.8)).grow(1.05))
	else:
		deck(Vector3(0,2,-17.5),Vector3(26,4,11))
		for s in [-1,1]:
			ramp(s*9.,-12.,0.,4.,6.)
			deck(Vector3(s*18.,1,-4),Vector3(6,2,12))
			ramp(s*18.,2.,10.,2.,6.)
			deck(Vector3(s*7.,.84,10),Vector3(4.,1.68,4.))
			for j in 3:
				box(Vector3(s*10.,3.2,-11.94)+Vector3(j*.4,0,0),Vector3(.16,1.14,.07),"hot")
	make_sites()

func deck(at:Vector3,extent:Vector3)->void:
	box(at,extent,"dark",true)
	box(at+Vector3.UP*(extent.y*.5-.152),Vector3(extent.x+.028,.24,extent.z+.028),"cool")
	box(at+Vector3.UP*(extent.y*.5-.011),Vector3(extent.x,.03,extent.z),"walk")

func ramp(x:float,top:float,bottom:float,rise:float,width:float)->void:
	var angle:=atan2(rise,bottom-top)
	var mid:=Vector3(x,rise*.5,(top+bottom)*.5)
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,angle)
	var length:=Vector2(bottom-top,rise).length()
	var slope:=box(mid-normal*.16,Vector3(width,.32,length),"walk",true)
	slope.rotation.x=angle
	for s in [-1,1]:
		box(mid+Vector3.RIGHT*s*(width*.5-.14),Vector3(.18,.028,length),"hot").rotation.x=angle

func make_sites()->void:
	sites.clear()
	sites.append(Vector3(0,.02,3))
	sites.append(Vector3(1.7,.02,11.2))
	sites.append(Vector3(4,.02,6))
	for z in [-18,-14,-9,-4,1,6,11,17,20]:
		for x in [0,-5,5,-10,10,-15,15,-19,19]:
			var p:=Vector3(x,.02,z)
			if p.distance_to(entry)<4.25 or sites.any(func(q):return q.distance_to(p)<3.8):continue
			if layout==1 and blockers.any(func(b):return b.grow(.5).has_point(p)):continue
			if layout==2:
				if abs(x)==15 or (abs(x) in [5,10] and z>=-12 and z<=1):continue
				if abs(x)<=10 and z<=-14:p.y+=4.
				if abs(x)==19:
					if z>=-11 and z<11:continue
				if abs(x) in [5,10] and z in [6,11]:continue
			sites.append(p)

	if layout==2:
		for side in [-1,1]:
			for z in [-8,-4,0]:sites.append(Vector3(side*18.,2.02,z))
			sites.append(Vector3(side*9.,1.17,-3))
			sites.append(Vector3(side*9.,3.17,-9))

func build_walks()->void:pass
func build_machines()->void:pass
func detail_pass()->void:pass
func build_portal()->void:
	door=AnimatableBody3D.new()
	add_child(door)
	destination=door

func build_lighting()->void:
	warm_light=spot(Color("ffb062"),48.,true)
	opposite_light=spot(Color("7ad8ff"),44.,true)
	pool=spot(Color("a2edff") if layout==2 else Color("ff9960"),40.,true)
	var lamps:=[warm_light,opposite_light,pool]
	for i in 3:
		var lamp:SpotLight3D=lamps[i]
		lamp.position=[Vector3(-6,10,7),Vector3(7,10,-6),Vector3(0,10,-18)][i]
		lamp.look_at([Vector3(0,0,1),Vector3(0,0,4),Vector3(0,2,-10)][i],Vector3.UP)
		lamp.spot_range=28.
		lamp.spot_angle=40.
		var fixture:=fixture_for(lamp,"cool" if i==1 or (i==2 and layout==2) else "hot")
		if i==0:lamp_head=fixture
		elif i==1:cool_head=fixture
		beam(lamp.position+Vector3.UP*.38,lamp.position+Vector3.UP*2.5,.14,.14,"ink")

func build_contrast_accents()->void:
	var lens:=box(pool.position-pool.global_basis.z*.46,Vector3(1.2,.12,.27),"arc_core")
	lens.name="StegLeuchte"

func finish_exposure(g:Node)->void:
	# Use the common HDR grade and draw reflections only on actual floors.
	room_env.ambient_light_energy=.25
	ambient_fill.light_energy=.24
	if is_compat:return
	g.plane(Vector3(0,.026,0),43.,43.,.76,.39,.39 if layout==1 else .13)
	if layout==2:g.plane(Vector3(0,4.027,-17.5),25.,10.,.79,.52,.11)
	for lamp in [warm_light,pool]:
		g.haze(lamp.position,lamp.position-lamp.global_basis.z*10.,7.,lamp.light_color,.29,.12,.52)
		g.gleam(lamp.position,2.,lamp.light_color,.54,false,.72)
	g.drift(false)
func apply_contrast()->void:
	super()
	ambient_fill.light_energy=.24
	room_env.ambient_light_energy=.24
	room_env.fog_density=.005 if layout==1 else .002
	warm_light.spot_angle=43.
	opposite_light.spot_angle=42.

func mount_rails(t:RefCounted)->void:
	if layout!=2:return
	t.arena_bar(Vector3(0,3.06,5.),Vector3.FORWARD)
	t.arena_bar(Vector3(0,4.5,-4.),Vector3.FORWARD)
	for s in [-1,1]:t.arena_bar(Vector3(13.*s,4.,5.),Vector3.FORWARD)

func path_heading(pos:Vector3,dest:Vector3,desired:Vector3)->Vector3:
	# Same architecture hook as the campaign. Supply local waypoints only.
	var goal:=dest
	if layout==2:
		var side:=1 if pos.x>0 else -1
		var upper:=pos.y>3.7 and pos.z< -11.45
		var climbing:=absf(absf(pos.x)-9.)<3.12 and pos.z<.15 and pos.z>=-12. and pos.y>.07
		if upper and dest.z> -11.5:
			goal=Vector3(9.*side,0.,-13.5 if absf(absf(pos.x)-9.)>1.8 else 1.)
		elif absf(pos.x)>14.9 and pos.y>.18 and absf(dest.x-pos.x)>4.:goal=Vector3(side*18.,0,11)
		elif climbing:goal=Vector3(side*9.,0.,-13.5 if dest.y>pos.y else 1.)
		elif not upper and dest.y>3.78 and dest.z< -11.5:
			goal=Vector3(side*9.,0.,1.5 if pos.z<0. or absf(absf(pos.x)-9.)>2. else -13.6)
		elif absf(dest.x)>15. and dest.y>1.85 and dest.z<2. and pos.y<.15:
			goal=Vector3(signf(dest.x)*18.,0.,11. if pos.z<9. or absf(pos.x-dest.x)>2. else 1.)
	elif layout==1:
		var closest:=INF
		for b in blockers:
			var hit:Variant=b.intersects_segment(Vector3(pos.x,0,pos.z),Vector3(dest.x,0,dest.z))
			if hit==null or hit.distance_to(pos)>=closest:continue
			closest=hit.distance_to(pos)
			var corner:=INF
			for i in [0,1,4,5]:
				var q:Vector3=b.get_endpoint(i)
				q.y=0.
				q+=(q-b.get_center()).normalized()*.58
				if b.intersects_segment(Vector3(pos.x,0,pos.z),q)!=null:continue
				var cost:=pos.distance_to(q)+q.distance_to(dest)
				if cost<corner and pos.distance_to(q)>.38:
					goal=q
					corner=cost
	return desired if goal==dest else ((goal-pos)*Vector3(1,0,1)).normalized()

func within(p:Vector3)->bool:return p.is_finite() and absf(p.x)<23. and absf(p.z)<23. and p.y>=-1. and p.y<13.
func reached(_p:Vector3)->bool:return false
func keep_in_arena(prev:Vector3,p:Vector3,_home:Vector3)->Vector3:return p if within(p) else prev
func check_ground(h:Node)->void:
	if not within(h.player.position):h.reset_player()
func animate(_dt:float)->void:pass
