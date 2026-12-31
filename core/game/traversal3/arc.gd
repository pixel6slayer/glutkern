extends RefCounted
## Analytic unassisted launch. Feet in stage coordinates, gravity from first_person.
const G:=13.
const FALL:=17.5
const UP:=Vector3.UP

static func finite_point(v:Variant)->bool:
	return typeof(v)==TYPE_VECTOR3 and v.is_finite()

static func positive(v:Variant)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>0.

static func solve(m:Dictionary,start:Vector3)->Dictionary:
	if not start.is_finite():return {}
	if m.has("velocity"):
		if m.has("height") or m.has("target") or m.has("speed") or not finite_point(m.velocity):return {}
		if m.velocity.y<=0. or m.velocity.length()>80.:return {}
		return {"v":m.velocity,"t":float(m.velocity.y)/G}
	var aim:Vector3=m.get("target",start) if finite_point(m.get("target",start)) else Vector3.INF
	if not aim.is_finite():return {}
	var d:=aim-start
	var dy:=d.y
	d.y=0.
	var t:float
	var vy:float
	if m.has("speed"):
		if not m.has("target") and not m.has("height") and positive(m.speed) and m.speed<=80.:return {"v":UP*m.speed,"t":float(m.speed)/G}
		if not m.has("target") or m.has("height") or not positive(m.speed) or m.speed>80.:return {}
		var sq:float=m.speed*m.speed
		var disc:=sq*sq-G*(G*d.length_squared()+2.*dy*sq)
		if disc< -1e-5:return {}
		var u:=sq-G*dy+(1. if m.get("high",true) else -1.)*sqrt(maxf(0.,disc))
		if u<=0.:return {}
		t=sqrt(2.*u)/G
		vy=dy/t+G*t*.5
	else:
		if not positive(m.get("height")) or m.height<=dy:return {}
		vy=sqrt(2.*G*m.height)
		t=vy/G+sqrt(2.*(m.height-dy)/G)
	if t<.08 or t>8. or vy<=0. or (m.has("target") and (vy-G*t>0. or vy-G*t< -FALL)):return {}
	var v:=d/t+UP*vy
	if not v.is_finite() or v.length()>80.:return {}
	return {"v":v,"t":t if m.has("target") else vy/G}

static func clear_path(p:CharacterBody3D,plan:Dictionary)->bool:
	if plan.is_empty():return false
	var start:=p.global_position
	var tr:=p.global_transform
	# Chord error < 0.5 mm. Never warp to the theoretical endpoint.
	var n:=ceili(plan.t*60.)
	for i in range(1,n+1):
		var t:float=plan.t*i/n
		var to:Vector3=start+plan.v*t-UP*(G*.5*t*t)
		if p.test_move(tr,to-tr.origin,null,.002):return false
		tr.origin=to
	return true

static func free_at(p:CharacterBody3D,feet:Vector3)->bool:
	var shape:CollisionShape3D=p.get_child(0)
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape.shape
	q.transform=shape.global_transform.translated(feet-p.global_position)
	q.exclude=[p.get_rid()]
	q.collision_mask=p.collision_mask
	q.margin=.002
	return p.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

static func supported(h:Node,to:Vector3)->bool:
	if not finite_point(to) or not free_at(h.player,to):return false
	var hit:Dictionary=h.footing.ray(to+UP*.09,to-UP*.19)
	return not hit.is_empty() and hit.normal.y>.65
