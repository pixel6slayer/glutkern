extends "res://hell38.gd"
## Connected districts. The graph, lift mounts, floor probes, entry beacons
## and enemy sockets share metric dimensions. There is no post-arena course.
const Atlas=preload("res://places/atlas.gd")
const N=Vector3.FORWARD
const U=Vector3.UP
const X=Vector3.RIGHT
const H=Vector3(1,0,1)
const AX={"N":N,"S":-N,"E":X,"W":-X}
const BRIDGES={"p":4.,"w":8.,"r":12.,"s":9.,"a":8.,"j":6.2,"h":5.2,"t":10.,"c":15.,"g":16.,"m":15.,"l":10.,"f":12.}
const LIFT={"r":3.8,"s":2.52,"j":.45,"h":1.56,"t":.6,"c":1.35,"g":1.55,"m":1.2,"l":7.,"f":1.}
const PALETTE=[
 ["ff9b4a","67dfff","f45115","91786e","312333"],
 ["ff6d22","baffca","fe933a","8b9baf","163436"],
 ["76dffe","bc85ff","475afe","7b94da","0b1236"],
 ["ff5423","8affda","fe2607","bc7369","4e0b12"],
 ["ffe297","5bfddd","ffb349","e3d5ff","734582"]]
var zone_id:int
var local_id:int
var spec:Array
var entry:Vector3
var center:Vector3
var extent:=Rect2()
var rooms:Array[Dictionary]=[]
var links:Array[Dictionary]=[]
var guide:Array[int]=[]
var layout:Array
var kit:RefCounted
var mill:RefCounted
var cryo:RefCounted
var wreck:RefCounted
var accent:Color
var wings:Array[Dictionary]=[]
var specimens:Array=[]
var beacons:Array=[]
var active_room:=-1
var summon:=false
var next_pin:=Vector3.ZERO
var walk_samples:Array=[]
var anchors:Array[Vector3]=[]
var landings:Array=[]
var current_edge:=-1
var previous_gate:=-1
var rotors:Array=[]
var avoid:Array=[]
var upper:Array=[]
var skyline_table:Dictionary={}
var base_max:=0.
func _init(which:int)->void:
	super(which%100)
	zone_id=which/100
	local_id=which%100
	district=mini(6,local_id/3) if local_id<21 else [[3,0],[5,6],[2,6],[3,5],[4,6]][zone_id][local_id-21]
	layout=Atlas.ZONES[zone_id][local_id]
	spec=[preload("res://itinerary.gd").title(which)]
	city38=zone_id==0
	city=city38
	var pal:Array=PALETTE[zone_id]
	tint=Color(pal[2])
	trim_color=Color(pal[1])
	focus=Color(pal[0])
	accent=focus.lerp(trim_color,[.08,.46,.17][local_id%3])
	entry=preload("res://arena.gd").start(4)*H
	kit=preload("res://places/craft.gd").new()
	kit.a=self
func pad(pos:Vector3,wide:float,kind:String="ground",carrier:Dictionary={})->void:
	route.append(pos)
	pads38.append({"point":pos,"top":pos,"size":wide,"kind":kind,"motion":carrier,"vec":Vector3.ZERO})
	guide.append(rooms.size()-1)
func build_shell()->void:
	var h=get_parent()
	mat("lava",tint,"",tint,2.4)
	mat("rim",trim_color,"",trim_color,1.66)
	mat("vein",Color("ac8587"),"dark")
	mat("slate",Color("8d7884"),"wall")
	mat("lane",Color("e4b85c"),"",Color("ffb341"),.1)
	mat("district",accent,"",accent,1.54)
	mat("signal",Color("a7ffdf"),"",Color("41fccc"),1.88)
	mat("magma",Color("b83815"),"",Color("fa3810"),1.1)
	add_child(plant)
	plant.setup(self,h.route_depth(),h.endless.tour.cycle if h.endless.enabled else 1)
	kit.setup()
	var path:PackedStringArray=layout[0].split(" ")
	var prev:Dictionary
	var axis:=N
	for j in path.size():
		var word:=path[j]
		var dim:Array=Atlas.SPANS[int(word[-1])]
		var half:=Vector3(dim[0]*.5,0,dim[1]*.5)
		var token:=word[-2]
		var origin:=entry+N*(half.z-5.)
		var key:=token.to_lower()
		var lid:=token==token.to_upper()
		var ports:Array=[]
		if j>0:
			axis=AX[word[0]]
			var k:=word[1]
			var delta:float=LIFT.get(k,0.)
			if k in ["r","s"] and prev.p.y>=3.8 and (index+j)%3==1:delta=-delta
			var from:Vector3=prev.p+prev.half*axis
			var to:=from+axis*float(BRIDGES[k])+U*delta
			origin=to+axis*half
			ports.append(-axis)
			prev.ports.append(axis)
			links.append({"a":from,"b":to,"axis":axis,"k":k,"index":j,"carrier":{},"door":lid or prev.lid})
		var room:Dictionary={"p":origin,"half":half,"ports":ports,"lid":lid,"key":key,"id":j,"skin":kit.skin(key),"size":int(word[-1]),"axis":axis,"ceil":9.+float((j+index)%3)*2.5,"word":word}
		if zone_id in [3,4]:room.ceil+=4.5
		if j==0:extent=Rect2(Vector2(origin.x,origin.z),Vector2.ZERO)
		var rect:=Rect2(Vector2(origin.x-half.x,origin.z-half.z),Vector2(half.x*2,half.z*2))
		lots.append(rect)
		extent=extent.merge(rect)
		rooms.append(room)
		anchors.append(origin)
		base_max=maxf(base_max,origin.y)
		prev=room
	var pivot:=extent.get_center()
	center=v(pivot.x,pivot.y)
	skyline_y=base_max+22.
	set_meta("sky_far",clampf(ceilf(extent.size.length()+94.),134.,288.))
	var end:Vector3=prev.p+prev.half*axis-axis*5.15
	prev.ports.append(axis)
	kit.exit_axis=axis
	for r in rooms:
		if r.id>0:crossing(links[r.id-1])
		pad(r.p,8.)
		kit.space(r)
		install_sites(r)
		if r.id==0 or r.size in [4,5,6,7,8]:
			var rail:Vector3=r.p+X*(r.half.x*.48 if (r.id+index)%2==0 else -r.half.x*.48)+U*2.88
			if r.id==0:rail.z-=2.15
			combat_rails.append([rail,N])
			if rail.y>4.:
				for side in [-3.,3.]:box(rail+X*side-U*rail.y*.5,Vector3(.14,rail.y,.14),"rust")
	pad(end-axis*3.1,3.)
	pad(end,4.)
	safe=entry+U*.06
	relic_pos=banks[0]
	spawns.assign(rooms[0].sites.slice(0,8))
func crossing(e:Dictionary)->void:
	var dir:Vector3=e.axis
	var normal:=dir.cross(U)
	var a:Vector3=e.a
	var b:Vector3=e.b
	var len:float=(b-a).dot(dir)
	var pivot:Vector3=(a+b)*.5
	var yaw:=atan2(-dir.x,-dir.z)
	var k:String=e.k
	var tile:String=kit.bridge
	pad(a-dir*2.25,4.2)
	e.source=route.size()-1
	if k in ["c","m","l","g"]:
		var type:String={"c":"crane","m":"slab","g":"wagon","l":"lift"}[k]
		var low:Vector3=pivot if k!="l" else pivot*H+U*a.y
		var drift:Vector3=normal*1.72 if k!="l" else U*(b.y-a.y)
		var motion:Dictionary=plant.carrier(type,low,drift,Vector2(7.25,7.25))
		e.carrier=motion
		pad(low,7.2,type,motion)
		pads38[-1].top=low+(drift if k=="l" else Vector3.ZERO)
		if zone_id==2 and local_id==16 and e.index==2 and k=="m":
			wreck=preload("res://places/drift.gd").new()
			wreck.build(kit,e)
		else:kit.hoist(e,low,normal,len,yaw)
	elif k in ["j","t","h"]:
		kit.breaks(e,normal,yaw)
		if k=="t":
			bars.append([pivot+U*2.85,dir,[a-dir*2.25,b+dir*2.25]])
			kit.crossbeam(pivot+U*2.85,normal,yaw)
	else:
		var w:=8. if k!="f" else 4.55
		if k=="w":w=12.4
		var along:Vector3=(b-a).normalized()
		var mat_id:String=kit.timbers if k=="f" else tile
		var rise:Vector3=normal.cross(along).normalized()
		var rot:=Basis(normal,rise,-along)
		var span:=a.distance_to(b)
		# Tuck the terminal cap under the landing. The .018 m extension
		# of an inclined OBB used to expose its steep end face to a foot
		# probe on descent. Keep the walking plane and both landing areas
		# overlapping without relaxing the normal test for any other wall.
		var inset:float=.014 if absf(along.y)>.001 else 0.
		var surface:=block(pivot-rise*.23-U*inset,Vector3(w,.46,span+.036),mat_id,true,0.,.041)
		surface.basis=rot
		if k in ["s","r","f"]:
			for i in int(span/.42):
				var t:float=(i+.5)/int(span/.42)
				var tread:=block(a.lerp(b,t)+rise*.012,Vector3(w-.25,.034,.14 if k=="s" else .049),kit.edge,false)
				tread.basis=rot
		kit.passage(e,w,span,normal,rot,rise)
		pad(pivot,4.,k)
	pad(b+dir*2.25,4.2)
	e.target=route.size()-1
	if wreck!=null and e.index==2:return # Edges are marked on the actual mooring clamps.
	for lip:Vector3 in [a-dir*.28,b+dir*.28]:
		for side in [-1,1]:
			box(lip+normal*side*2.85+U*.029,Vector3(1.7,.044,.09),"signal",false,yaw)
func install_sites(r:Dictionary)->void:
	var half:Vector3=r.half
	var p:Vector3=r.p
	var sockets:Array[Vector3]=[]
	for off:Vector2 in [Vector2(0,-.35),Vector2(.33,-.43),Vector2(-.33,-.43),Vector2(.38,.27),Vector2(-.38,.27),Vector2(0,.29),Vector2(-.25,.04),Vector2(.25,.04),Vector2(0,.02),Vector2(.465,-.24),Vector2(-.465,-.24),Vector2(-.52,.46),Vector2(.52,.46)]:
		var q:=p+Vector3(off.x*half.x,0,off.y*half.z)
		if not clear_of_props(q,2.1):continue
		sockets.append(q)
	if sockets.size()<6:
		for o in [Vector2(0.,-.65),Vector2(-.23,-.17),Vector2(.23,-.17),Vector2(-.35,.61),Vector2(.35,.61),Vector2(-.1,.48),Vector2(.1,-.46)]:
			var q:Vector3=p+Vector3(o.x*half.x,0,o.y*half.z)
			if not clear_of_props(q,1.88):continue
			if sockets.any(func(site):return site.distance_squared_to(q)<6.25):continue
			sockets.append(q)
	r.sites=mill.stations() if r.id==0 and mill!=null else sockets
	if r.id==0:
		banks.append(p+v(-4.,-4.))
		banks.append(p+v(4.,-4.))
	var types:Array=[["arc","steam","pendulum"],["press","steam","fire"],["arc","wheel","steam"],["lava","pendulum","rotor"],["wheel","arc","rotor"]][zone_id]
	for j in 2:
		var pos:=p+Vector3((1-j*2)*half.x*.52,0,-half.z*.57)
		if clear_of_props(pos,1.6):
			var kind:String=types[(index+r.id+j)%3]
			if zone_id==1 and r.key=="z" and j==0:kind="press"
			plant.socket(kind,pos,0 if j==0 and r.key in ["z","g","m"] and zone_id in [1,3] else 1+j+(r.id%2),j*.87+r.id*.55)
func clear_of_props(q:Vector3,margin:float)->bool:
	for b:Rect2 in avoid:
		if b.grow(margin).has_point(Vector2(q.x,q.z)):return false
	return true
func build_portal()->void:
	super()
	preload("res://places/relief.gd").station(kit)
func build_machines()->void:kit.air()
func detail_pass()->void:kit.traces()
func skyline(t:Node)->void:kit.distance_scene(t)
func wet_streets(g:Node)->void:kit.shine(g)
func _ready()->void:
	super()
	kit.light_rig()
	focus_room(0)
	kit.bake()
func focus_room(n:int)->void:
	if n==active_room:return
	active_room=n
	var r:=rooms[n]
	var target:Vector3=r.p
	var yaw:Vector3=r.axis
	var right:=yaw.cross(U)
	warm_light.position=target-right*5.4-yaw*6.8+U*7.3
	warm_light.look_at(target+U)
	opposite_light.position=target+right*7.+yaw*5.+U*6.2
	opposite_light.look_at(target+U*.85)
	pool.position=target+yaw*4.+U*7.5
	pool.look_at(target+yaw*3.2)
	for l:SpotLight3D in sprite_lights:
		sprite_lights[l].transform=l.transform
func locate(p:Vector3)->int:
	var pos:=Vector2(p.x,p.z)
	for i in lots.size():
		if lots[i].grow(.06).has_point(pos):return i
	for wing in wings:
		if wing.bounds.grow(.07).has_point(pos):return wing.id
	return -1
func link_at(p:Vector3,walk_only:=false)->int:
	for e in links:
		var q:Vector3=p-e.a
		var range_z:float=q.dot(e.axis)
		if range_z<-.18 or range_z>(e.b-e.a).dot(e.axis)+.18:continue
		if absf(q.dot(e.axis.cross(U)))>=float({"w":6.02,"f":2.26}.get(e.k,3.94)):continue
		if walk_only and e.k not in ["s","a","p","r","w","f"]:continue
		return e.index-1
	return -1
func within(p:Vector3)->bool:return locate(p)>=0 or link_at(p,true)>=0
func keep_in_arena(prev:Vector3,p:Vector3,home:Vector3)->Vector3:
	if within(p):return p
	if not within(prev):return home
	var side:=Vector3(p.x,p.y,prev.z)
	if within(side):return side
	side=Vector3(prev.x,p.y,p.z)
	return side if within(side) else prev
func room_for(w:int)->int:
	var h=get_parent()
	var count:int=h.fight.maxwaves if is_instance_valid(h.fight) else 3
	var j:=mini(3,maxi(0,w-1))
	if count==2 and w==2 and local_id<21:j=2
	if count==3 and w==3:j=3
	return int(layout[1][j])
func spawn_site(i:int,w:int,avatar:Vector3)->Vector3:
	var h=get_parent()
	var goal:=maxi(room_for(w),locate(avatar))
	var r:=rooms[goal]
	if previous_wave!=w:
		previous_wave=w
		spawn_order.clear()
		var back:Array=[]
		for j in r.sites.size():
			var spot:Vector3=r.sites[(j+2*w-2)%r.sites.size()]
			if spot.distance_to(avatar)<5.4:back.append(spot)
			else:spawn_order.append(spot)
		spawn_order.append_array(back)
		assert(spawn_order.size()>=6)
	return spawn_order[i%spawn_order.size()]+U*.014
# A ray toward the player alone jams monsters into the wrong side of
# L-corners. Steer between portal mouths, retaining sight and weapon logic.
func path_heading(pos:Vector3,dest:Vector3,desired:Vector3)->Vector3:
	var i:=locate(pos)
	var end:=locate(dest)
	if i==0 and cryo!=null:
		if end==0:return cryo.heading(pos,dest,desired)
		var steer:Vector3=cryo.heading(pos,links[0].a,Vector3.ZERO)
		if steer!=Vector3.ZERO:return steer
	if i==0 and mill!=null:
		if end==0:return mill.heading(pos,dest,desired)
		# An early retreat into the store must not strand an upper pursuer.
		var descent:Vector3=mill.heading(pos,links[0].a,Vector3.ZERO)
		if descent!=Vector3.ZERO:return descent
	if i==end and i>=0:
		if rooms[i].has("wing"):
			var annex:Dictionary=rooms[i].wing
			var out:Vector3=annex.out
			var start:Vector3=pos-annex.p
			var q:Vector3=dest-annex.p
			if (start.dot(out)>.2)!=(q.dot(out)>.2):
				var side:=out.cross(U)
				var opening:float=annex.x*signf(start.dot(side)+q.dot(side)+.001)
				var aim:Vector3=annex.p+side*opening+out*(1.71 if start.dot(out)>0 else -1.71)
				if absf(start.dot(side)-opening)<1.9:aim=annex.p+side*opening+out*(-1.91 if start.dot(out)>0 else 1.91)
				return ((aim-pos)*H).normalized()
		return desired
	if end<0:return desired
	var j:=link_at(pos,true) if i<0 else (i if i<end else i-1)
	if j<0 or j>=links.size():return desired
	var e:=links[j]
	var way:=1. if end>j else -1.
	var near_end:Vector3=e.a if way>0 else e.b
	var far_end:Vector3=e.b if way>0 else e.a
	var lateral:Vector3=e.axis.cross(U)
	var shift:=0.
	if e.k=="w":shift=3.28*(1. if (pos-near_end).dot(lateral)>=0 else -1.)
	var portal:Vector3=near_end-e.axis*1.52*way+lateral*shift
	if i<0 or absf((pos-portal).dot(lateral))<1.09:portal=far_end+e.axis*2.*way+lateral*shift
	return ((portal-pos)*H).normalized()
func target_gate(n:int)->Vector3:
	var h=get_parent()
	var where:=locate(h.player.position)
	if where<0:where=active_room
	if where==n:return rooms[n].p+U
	return links[where].a+U if where<n else links[where-1].b+U
func waiting(w:int,p:Vector3)->bool:
	var n:=room_for(w)
	var r:=locate(p)
	if w==1 and get_parent().enemies.any(func(unit):return unit.alive and unit.hp<unit.total):return false
	if r==n:return false
	if r>n:return false
	if n==0:return false
	var d:Vector3=p-links[n-1].b
	if absf(d.y)<6. and (d*H).length()<6.7:return false
	next_pin=target_gate(n)
	return true
func waymark(p:Vector3)->Vector3:
	var i:=locate(p)
	if i<0:i=active_room
	if i>=links.size():return Vector3.ZERO
	var e:=links[i]
	if (p-e.a).dot(e.axis)>-2.85:
		if not e.carrier.is_empty():return e.carrier.body.position+U*.84 if absf(p.y-e.b.y)>2. or (p-e.a).dot(e.axis)<2. else e.b+U
		return e.b+U
	return e.a+U
func check_ground(h:Node)->void:
	var p:Vector3=h.player.position
	var r:=locate(p)
	if r>=0 and h.player.is_on_floor():
		if absf(p.y-rooms[r].p.y)<.22:
			focus_room(r)
			last=0 if r==0 else links[r-1].target
			checkpoint=last
			safe=rooms[r].p+U*.072
			if wreck!=null:wreck.shore(self,r,p)
		return
	if wreck!=null:wreck.support(self,h)
	if p.y< -3.2:super(h)
func update_art(clock:float)->void:
	var last_frame:int=time_key
	super(clock)
	if last_frame==time_key:return
	for s in specimens:
		var row:Array=Doom.lib.bank[s[1]+s[2][posmod(time_key+s[3],s[2].length())]+"1"]
		s[0].texture=row[0]
func mount_rails(t:RefCounted)->void:
	super(t)
	previous_gate=-1
	summon=false
	focus_room(0)
	safe=entry+U*.064
	if wreck!=null:wreck.aboard=false
func animate(dt:float)->void:
	age+=dt
	var h=get_parent()
	if not is_instance_valid(h.fight) or h.fight.moves.active() or h.fight.ended<0:return
	plant.tick(dt,h)
	restart_lock=maxf(0.,restart_lock-dt)
	kit.motion(h,dt)
func supplies(c:Node,story:bool)->void:
	var n:=rooms.size()
	var late:Dictionary=rooms[room_for(c.maxwaves)]
	c.drop(banks[0]+X*1.5,2,1)
	c.drop(banks[1]-X*1.4,1,35)
	c.drop(rooms[n/2].p-X*4,2,1)
	c.drop(late.p+X*3,0,28)
	c.drop(late.p-X*3,2,1)
	var extra:Vector3=upper[0] if not upper.is_empty() else rooms[0].p+X*5.
	if wings and local_id%2==0:extra=wings[0].p+wings[0].out*wings[0].d*.56
	c.drop(extra,2 if story else 1,25)

func refresh_language()->void:
	spec[0]=preload("res://itinerary.gd").title(zone_id*100+local_id)
	if is_instance_valid(kit):kit.refresh_plates()
