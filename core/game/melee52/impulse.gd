extends RefCounted
## Only successful, ordinary Glutkern contacts enter here. No AI, stun, damage,
## spawn, reward or time-scale writes. Distances are in level metres.
const Terrain=preload("res://terrain41.gd")
const STEP=.105
const UP=Vector3.UP
const DISTANCE=[[.14],[1.16,2.10,2.42,2.73],[2.12,2.78,3.14],[3.22,2.76],[.046]]
var moving:Dictionary={}
var hull:=CylinderShape3D.new()
var query:=PhysicsShapeQueryParameters3D.new()

func clear()->void:moving.clear()

static func mobile(c:Node,e:Dictionary)->bool:
	return e.alive and not e.pinned50 and e.frozen<=0. and e.gulp<=0. and not (c.arsenal.active(c.arsenal.hook) and is_same(c.arsenal.hook.unit,e))

static func response(e:Dictionary)->float:
	if e.kind==4:return .21
	if e.elite or e.plate>0 or e.key=="WARD":return .39
	if e.key in ["SARG","BOSS","FATT","BSPI","PAIN"]:return .68
	if e.key in ["PROW","WHIP","SKUL","TROO","POSS","SPOS","CPOS","GRGL","DRON"]:return 1.16
	return 1.

func start(c:Node,e:Dictionary,source:Vector3,w:int,index:int,last:bool,direct:bool)->void:
	if c.rules6!=null or not mobile(c,e):return
	var dir:Vector3=c.h.crowd.flat(e.node.position-source).normalized()
	if dir.is_zero_approx():return
	var distance:float=DISTANCE[w][index if w!=4 else 0]
	var span:float=[.082,.141+.021*index,.216+.019*index,.262,.074][w]
	if w==1 and last:distance+=.42
	if w==4:
		# A tooth must leave the next one in reach. Only the exit tooth ejects.
		distance=1.61 if last else distance+.011*index
		if last:span=.128
	distance*=response(e)*(1. if direct else .29)
	# Replace, never accumulate, the remaining impulse on this actor.
	moving[e.id]={"target":c.arsenal.make_target(e),"dir":dir,"age":0.,"duration":span,
		"distance":distance,"reach":(2.40 if w==4 and not last else c.melee.REACH-.19) if direct else INF}

func tick(c:Node,dt:float)->void:
	if moving.is_empty() or dt<=0.:return
	for id in moving.keys():
		var m:Dictionary=moving[id]
		var t:Dictionary=m.target
		if not c.arsenal.active(t) or id>=c.h.enemies.size() or not is_same(c.h.enemies[id],t.unit) or not mobile(c,t.unit):
			moving.erase(id)
			continue
		var time:float=m.duration
		var from:float=m.age
		var to:=minf(from+dt,time)
		m.age=to
		# Integral of linear deceleration, not one translation per rendered frame.
		var amount:float=m.distance*(to-from)/time*(2.-(to+from)/time)
		var count:=maxi(1,ceili(amount/STEP))
		var delta:Vector3=m.dir*amount/count
		for i in count:
			if not step(c,t.unit,delta,(to-from)/count,m.reach):
				moving.erase(id)
				break
		if to>=time:moving.erase(id)

func step(c:Node,e:Dictionary,delta:Vector3,dt:float,reach:float)->bool:
	var h:Node=c.h
	var p:Vector3=e.node.position
	var dest:=Terrain.fit(h,e,p,p+delta,dt)
	if h.crowd.flat(dest-p).length_squared()<.000000001:return false
	# Some maps return a spawn point as a recovery hint. Never use that as motion.
	if h.arch.has_method("keep_in_arena") and not h.arch.keep_in_arena(p,dest,e.spawn).is_equal_approx(dest):return false
	var radius:float=h.crowd.radius(e)
	var height:float=h.crowd.height(e)
	if not Terrain.air(e):
		if dest.y-p.y>h.footing.max_step+.003:return false
		var toe:=dest+delta.normalized()*radius*.81
		for foot:Vector3 in [dest,toe]:
			var ground:Dictionary=h.footing.ray(foot+UP*.35,foot-UP*(.39 if foot==dest else .44+.66*radius))
			if ground.is_empty() or ground.normal.y<.64:return false
	# Billboard actors lack physics bodies. Test full width at the waist,
	# including oblique door posts outside Terrain's centre and shoulder rays.
	var low:=minf(height*.4,.26+radius*.47)
	hull.height=height-low
	hull.radius=radius
	query.shape=hull
	query.collision_mask=h.player.collision_mask
	query.exclude=h.footing.exclude
	query.transform=Transform3D(Basis.IDENTITY,dest+UP*((low+height)*.5))
	if not h.player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return false
	# A splash may travel toward the player instead of away from them.
	var player:Vector3=h.player.position
	if h.crowd.overlap(e,player.y,player.y+1.72):
		var clearance:float=radius+h.crowd.PLAYER
		var centre:Vector3=h.crowd.flat(p-player)
		if (centre+delta).length_squared()<minf(clearance*clearance,centre.length_squared()):return false
	for other in h.enemies:
		if not other.alive or is_same(e,other) or not h.crowd.overlap(other,dest.y,dest.y+height):continue
		var limit:float=h.crowd.radius(other)+radius
		var gap:Vector3=h.crowd.flat(p-other.node.position)
		if (gap+delta).length_squared()<minf(limit*limit,gap.length_squared()):return false
	var eye:Vector3=h.eye.global_position
	var aim:Vector3=c.arsenal.centre(e)+dest-p
	if eye.distance_to(aim)>reach or c.cast_segment(eye,aim,false).wall:return false
	e.node.position=dest
	return true

# A grounded follow-through cannot carry the player over an unsupported gap.
# Leave air attacks and the initial A4 approach to the normal player motor.
static func supported(h:Node,step:Vector3)->bool:
	var p:Vector3=h.player.position+UP*h.footing.foot
	var flat:Vector3=h.crowd.flat(step)
	var count:=maxi(1,ceili(flat.length()/.12))
	for j in count:
		p+=flat/count
		var floor_hit:Dictionary=h.footing.ray(p+UP*.27,p-UP*.34)
		if floor_hit.is_empty() or floor_hit.normal.y<.65:return false
		p.y=floor_hit.position.y
	return true
