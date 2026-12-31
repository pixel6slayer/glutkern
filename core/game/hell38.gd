extends "res://blocks38.gd"
## Landings are [x,z,boarding height,kind,optional travel].
## A lift's next launch height is its upper stop. Bounds and wayfinding
## come from the same world data as the colliders.
var steps:Array=[]
var pads38:Array=[]
var bars:Array=[]
var last:=0
var checkpoint:=0
var high_water:=0.
var destination:Node3D
var encounter:Array=[]
var ledge_sites:Array=[]
var restart_lock:=0.
var previous_wave:=-1
var spawn_order:Array=[]
var city38:=true
func _init(which:int)->void:super(which)
func build_shell()->void:
	var h=get_parent()
	focus=Color(["ff8450","49dbed","efa267","a8bcff","52bae8","ffe48b","ff5728"][district])
	mat("lava",tint,"",tint,2.4)
	mat("rim",trim_color,"",trim_color,1.66)
	mat("vein",Color("ac8587"),"dark")
	mat("slate",Color("8d7884"),"wall")
	mat("lane",Color("e4b85c"),"",Color("ffb341"),.1)
	mat("arc_core",trim_color,"",trim_color,2.8)
	mat("district",focus,"",focus,1.64)
	add_child(plant)
	plant.setup(self,h.route_depth(),h.endless.tour.cycle if h.endless.enabled else 1)
	preload("res://streets38.gd").assemble(self,index)
	build_route()
	safe=route[0]+Vector3.UP*.06
	relic_pos=banks[0]+Vector3.UP*.79

func floor_plan(footprint:Array,caches:Array,points:Array)->void:
	lots_build(footprint)
	for p in caches:banks.append(Vector3(p[0],p[2] if p.size()>2 else 0.,p[1]))
	for p in points:spawns.append(Vector3(p[0],p[2] if p.size()>2 else 0.,p[1]))
func ascent(path:Array,sockets:Array)->void:
	steps=path
	encounter=sockets
func build_route()->void:
	for i in steps.size():
		var row:Array=steps[i]
		var at:=Vector3(row[0],row[2],row[1])
		var k:String=row[3] if row.size()>3 else "ledge"
		var dist:float=row[4] if row.size()>4 else 0.
		var size:=6. if i<steps.size()-1 else 8.
		var record:={}
		if k in plant.MOTION:
			var vec:=Vector3.UP*dist if k=="lift" else (Vector3.RIGHT*dist if dist>=0. else Vector3.FORWARD*dist)
			record=plant.carrier(k,at,vec,Vector2(size,size))
			if k=="lift":
				for s:float in [-1.,1.]:
					box(at+Vector3(s*3.,dist*.5,-2.95),Vector3(.15,dist+1.,.15),"trim")
					box(at+Vector3(s*3.,dist,-2.95),Vector3(.28,.29,.28),"arc38")
		elif k!="ground" and k!="roof":
			var thick:=at.y+.18 if k=="house" else .45
			deck(at.x,at.z,at.y,size,size,skin(i) if k=="house" else "METAL3",thick)
			if k=="house" and Doom.active and at.y>2.75:
				panel(at+v(0,size*.5+.055,-1.7),size*.88,1.95,SHOPFRONT[district],.32)
			if k in ["ledge","bar","chain","beam","dash"]:
				var side:=1. if at.x>=0 else -1.
				for z:float in [-2.49,2.49]:
					var anchor:=at+Vector3(side*2.7,-.45,z)
					if k=="beam":block(anchor-Vector3.UP*at.y*.5,Vector3(.69,at.y,.69),"CEMENT4",true)
					else:beam(anchor,anchor+Vector3(side*2.,-2.8,0),.21,.21,"rust")
		var top:=at+Vector3.UP*(dist if k=="lift" else 0.)
		skyline_y=maxf(top.y,skyline_y)
		route.append(at)
		pads38.append({"point":at,"top":top,"motion":record,"size":size,"kind":k})
		if i>0 and k in ["bar","chain"]:
			var start:Vector3=pads38[i-1].top
			var axis:=((at-start)*Vector3(1,0,1)).normalized()
			var count:=2 if k=="chain" else 1
			for b in count:
				var point:=start.lerp(at,(b+1.)/(count+1.))+Vector3.UP*2.92
				bars.append([point,axis,[start,at]])
	for i in route.size()-1:
		var obj:Node3D=self if pads38[i].motion.is_empty() else pads38[i].motion.body
		var center:=route[i] if obj==self else Vector3.ZERO
		var dir:=route[i+1]-route[i]
		var angle:=atan2(-dir.x,-dir.z)
		for s:float in [-1.,1.]:
			box(center+Vector3(s*.43,.065,-.54).rotated(Vector3.UP,angle),Vector3(1.13,.052,.21),"gold38",false,angle-s*.58,obj)
			if i>0:box(center+Vector3(s*2.8,.032,0),Vector3(.075,.04,5.75),"district",false,0.,obj)
	for g in encounter:
		# [kind,landing,offset x,offset z,tier,phase] or a world-space hardpoint.
		var pos:=Vector3(g[2],0,g[3])
		if g[1]>=0:pos+=route[g[1]]
		plant.socket(g[0],pos,g[4],g[5])
func build_portal()->void:
	destination=local_frame(route.back(),0.)
	var axis:Vector3=route.back()-pads38[-2].top
	destination.rotation.y=atan2(-axis.x,-axis.z)
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,-1.2)
	destination.add_child(door)
	if Doom.active:slab(Vector3(0,1.85,0),Vector3(4.,3.7,.32),"BIGDOOR4",true,0.,0.,.26,door)
	else:box(Vector3(0,1.85,0),Vector3(4.,3.7,.32),"rust",true,0.,door)
	for s:float in [-1.,1.]:
		box(Vector3(2.42*s,1.95,-1.2),Vector3(.82,3.9,.95),"rust",true,0.,destination)
		indicators.append(box(Vector3(2.14*s,1.85,-.68),Vector3(.18,3.7,.12),"red",false,0.,destination))
	box(Vector3(0,4.23,-1.2),Vector3(5.8,1.04,.98),"dark",true,0.,destination)
	if Doom.active:panel(Vector3(0,4.19,-.66),3.62,.82,"EXITSIGN",1.33,0.,destination)
	bulb(route.back()+Vector3.UP*3.1,focus,6.,7.)
func reached(p:Vector3)->bool:
	var local:=destination.to_local(p)
	return absf(local.x)<2. and local.z< -1.36 and local.z> -4.6 and local.y>-.36 and local.y<3.65
func build_walks()->void:pass
func mount_rails(t:RefCounted)->void:
	last=0
	checkpoint=0
	high_water=0.
	previous_wave=-1
	plant.clock=0.
	plant.immunity=0.
	for b in plant.carriers:
		b.elapsed=-1.
		b.body.show()
		if b.kind!="belt":b.body.position=b.home
	for pair in combat_rails:t.arena_bar(pair[0],pair[1])
	for pair in bars:t.arena_bar(pair[0],pair[1],pair[2])
func build_machines()->void:
	build_motes()
	for i in faces.size():
		if i%6!=1:continue
		var f:Array=faces[i]
		var p:Vector3=f[0]+f[1]*.85
		lamps.append(p+Vector3.UP*4.68)
		box(p+Vector3.UP*2.34,Vector3(.15,4.68,.15),"trim")
		box(p+Vector3.UP*4.65,Vector3(.77,.24,.77),"district")
		if lamps.size()<7:bulb(lamps.back(),focus,5.,9.)
		if i%12==1:flame(p+f[1]*1.3,.046,lamps.size()<5)
	bulb(route[0]+Vector3.UP*2.,Color("ffac2a"),5.,6.8)
func detail_pass()->void:
	for j in faces.size():
		var f:Array=faces[j]
		if f[2]<4. or j%3==1:continue
		var prop_id:String=["TRE2","POL5","COLU","FCAN","TLP2","ELEC","POL1","CBRA","TRE1"][(index+j)%9]
		prop(f[0]+f[1]*.58+Vector3.UP.cross(f[1])*1.44,prop_id,"ABC" if prop_id=="FCAN" else ("ABCD" if prop_id=="TLP2" else "A"),.045)
func skyline(t:Node)->void:
	t.rng.seed=8913+index
	for f in faces:
		var base:Vector3=f[0]
		var n:Vector3=f[1]
		var right:=Vector3.UP.cross(n)
		var rot:=Basis(Vector3.UP,atan2(n.x,n.z))
		var w:float=f[2]
		var height:float=f[3]
		t.span(base+Vector3.UP*height,Vector3(w,.4,.85),"metal",rot)
		var cols:=maxi(1,int(w/1.94))
		for y in range(5,int(height)-1,3):
			var band:=base+Vector3.UP*y
			t.span(band+Vector3.UP*.8,Vector3(w,.14,.56),"metal",rot)
			for k in cols:
				var at:=band+right*w*((k+.5)/cols-.5)+n*.06
				t.span(at,Vector3(1.43,1.55,.14),"ink",rot)
				if t.rng.randf()<.35:t.span(at+n*.09,Vector3(1.21,1.31,.04),"gold" if k%3 else "blood",rot)
		if height>8. and w>=5. and int(base.x+base.z)%3==0:
			# Broken antennae and loose feeder cables above the parapet.
			var tip:=base+Vector3.UP*(height+3.1)
			t.strut(tip-Vector3.UP*3.1,tip,.11,"metal")
			t.strut(tip-right*1.07,tip+right*1.07,.084,"rust")
			t.span(tip+Vector3.UP*.13,Vector3(.19,.28,.19),"blood")
			t.catenary(tip,base+right*w*.4+Vector3.UP*height,1.53,.041)
		if district in [1,5,6]:
			t.span(base+n*.26+Vector3.UP*4.7,Vector3(w,.21,.53),"rust",rot)
			for k in 3:t.span(base+right*(w*.42-k*.38)+Vector3.UP*height*.5,Vector3(.18,height,.31),"brass",rot)
		if district==2 and w>=6.:
			for y in range(5,int(height)-2,3):
				t.span(base+Vector3.UP*(y-.74)+n*.56,Vector3(4.44,.22,1.39),"rock",rot)
				t.span(base+Vector3.UP*y+n*1.27,Vector3(4.44,.09,.08),"ink",rot)
	# Jagged distant silhouettes and a broken tower behind the block.
	for j in 40:
		var angle:=TAU*j/40.
		var center:=Vector3(sin(angle),0,cos(angle))*72.
		var height:float=t.rng.randf_range(14.,42.)+skyline_y*.42
		t.span(center+Vector3.UP*height*.5,Vector3(8.,height,9.),"ink")
		t.span(center+Vector3.UP*(height+1.),Vector3(6.,3.5,6.),"metal",Basis(Vector3.FORWARD,.28 if j%3 else -.44))
		for k in range(11,int(height),4):t.span(center- center.normalized()*5.+Vector3.UP*k,Vector3(3.,.37,3.),"blood" if j%3 else "gold")
func wet_streets(g:Node)->void:
	for rect in puddles:g.plane(rect[0]+Vector3.UP*.044,rect[1]-.05,rect[2]-.05,1.11,.46,.59)
	for p in lamps:
		g.gleam(p,2.6,focus,.64,false,.62)
		g.haze(p,p-Vector3.UP*5.,3.3,focus,.33,.15)
	for i in range(1,route.size(),3):
		if pads38[i].motion.is_empty():g.plane(route[i]+Vector3.UP*.032,5.6,5.6,.87,.36,.19)
func _ready()->void:
	super()
	room_env.fog_light_color=room_env.fog_light_color.lerp(focus,.22)
	room_env.fog_density=.0095
	warm_light.light_color=focus.lerp(Color.WHITE,.23)
	opposite_light.light_color=Color("f64b23") if district in [1,3,4,5] else Color("49cbff")
	pool.position=route[0]+Vector3.UP*7.
	pool.look_at(route[0]+Vector3.FORWARD)
func animate(dt:float)->void:
	super(dt)
	var h=get_parent()
	if not is_instance_valid(h.fight) or h.fight.moves.active() or h.fight.ended<0:return
	plant.tick(dt,h)
	restart_lock=maxf(0.,restart_lock-dt)

func spawn_site(i:int,w:int,avatar:Vector3)->Vector3:
	if previous_wave!=w:
		previous_wave=w
		spawn_order.clear()
		var rest:Array=[]
		for j in spawns.size():
			var spot:=spawns[(j+2*w-2)%spawns.size()]
			if spot.distance_to(avatar)<3.25:rest.append(spot)
			else:spawn_order.append(spot)
		spawn_order.append_array(rest)
	return spawn_order[i]+Vector3.UP*.014
func supplies(c:Node,story:bool)->void:
	c.drop(banks[0]+Vector3.RIGHT*1.5,2,1)
	c.drop(banks[1]+Vector3.LEFT*1.4,1,35)
	c.drop(spawns[0],2,1)
	c.drop(spawns[2],0,28)
	c.drop(spawns[3],2,1)
	c.drop(spawns[4],2 if story else 1,25)
func point(i:int)->Vector3:
	var d:Dictionary=pads38[i]
	return d.point if d.motion.is_empty() else d.motion.body.position
func waymark(p:Vector3)->Vector3:
	if last==0 and ((p-route[0])*Vector3(1,0,1)).length()>3.8:return route[0]+Vector3.UP*.78
	if last>=route.size()-1:return Vector3.ZERO
	if pads38[last].kind=="lift" and p.y<pads38[last].top.y-.85:return pads38[last].top+Vector3.UP
	return point(last+1)+Vector3.UP*.74
func check_ground(h:Node)->void:
	var p:CharacterBody3D=h.player
	if h.fight.moves.active() or h.fight.ended<0 or restart_lock>0.:return
	# The city has a playable street floor at y=0. Landing on any
	# lower roof or on the arena is legitimate, not a traversal failure.
	# Only the out-of-world death plane (below the physical street floor)
	# warrants teleportation. Do not interrupt a mid-air descent above it.
	if p.position.y>=-3.2:
		if p.is_on_floor():
			var matched:=false
			for i in range(route.size()-1,-1,-1):
				var delta:=p.position-point(i)
				var radius:float=pads38[i].size*.5+.08
				if absf(delta.y)<.22 and absf(delta.x)<radius and absf(delta.z)<radius:
					last=i
					matched=true
					if pads38[i].motion.is_empty():
						checkpoint=i
						safe=route[i]+Vector3.UP*.06
						high_water=route[i].y
					break
			# Falling back to a walkable street starts the route again.
			# Keep the visual waypoint coherent without repositioning the player.
			if not matched and p.position.y<.35 and within(p.position):
				last=0
				checkpoint=0
				high_water=0.
				safe=p.position+Vector3.UP*.06
			elif not matched and last>0 and p.position.y<point(last).y-.85:
				# Lower, unmarked roofs remain walkable. Guide toward the entry
				# unless the player lands on an actual route landing above.
				last=0
		return
	# None of the 21 city routes has a viable floor below y=-3.2.
	p.position=safe
	p.velocity=Vector3.ZERO
	last=checkpoint
	high_water=route[last].y
	h.ledge.reset()
	h.footing.clear()
	h.transit.tick=-1.
	h.transit.release=0.
	h.transit.lock=.22
	h.fight.moves.dash_time=0.
	h.floor_grace=.1
	h.air_jump=true
	h.transit.drops+=1
	restart_lock=.45
	plant.wound(h,7,true)
	plant.immunity=1.2
