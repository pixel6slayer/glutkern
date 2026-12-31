extends RefCounted
## Planar service lanes with deliberately chosen aprons. No slot ownership,
## velocities, attack decisions or relocation. Only turn into a blocked lane.
const GROUND:=[
	Vector2(-15,14.4),Vector2(-14.55,1.3),Vector2(-14.45,-5.64),
	Vector2(-6.48,-5.64),Vector2(-6.68,1.35),Vector2(-6.7,7.36),Vector2(-6.4,14.4),
	Vector2(-1.78,-.52),Vector2(-1.75,7.36),Vector2(.44,5.7),
	Vector2(-13.5,-5.58),Vector2(-13.50,-16.65),Vector2(-20.2,-16.6),Vector2(-4.39,-16.2),Vector2(.48,-16.8),Vector2(.4,-23.48),Vector2(5,-23.48),
	Vector2(9.4,-23.48),Vector2(9.4,-13),Vector2(9.4,-7.65),Vector2(9.5,1.68),
	Vector2(9.5,6.),Vector2(13.45,14.4),Vector2(13.5,18.7),Vector2(18,18.7),
	Vector2(.65,-6.),Vector2(17.65,-7.52),Vector2(17.65,1.2)]
var ports:Array
var walls:Array[AABB]=[]
var distance:Array[PackedFloat32Array]=[]
var cost:=PackedFloat32Array()
var endpoint:=Vector2.INF

func _init(blocks:Array[Rect2],points:Array=[])->void:
	ports=GROUND if points.is_empty() else points
	for rect in blocks:add_wall(rect.grow(.86))
	# Keep ground traffic out of the shallow wedge under a sloping slab.
	if points.is_empty():
		add_wall(Rect2(14.68,3.98,6.64,13.78))
		add_wall(Rect2(1.7,-22.77,6.6,10.77))
	var n:=ports.size()
	cost.resize(n)
	for a:Vector2 in ports:
		var row:=PackedFloat32Array()
		for b:Vector2 in ports:row.append(a.distance_to(b) if clear(a,b) else INF)
		distance.append(row)
	for k in n:
		for i in n:
			if is_inf(distance[i][k]):continue
			for j in n:
				distance[i][j]=minf(distance[i][j],distance[i][k]+distance[k][j])

func add_wall(r:Rect2)->void:
	walls.append(AABB(Vector3(r.position.x,-1.,r.position.y),Vector3(r.size.x,2.,r.size.y)))

func clear(p:Vector2,q:Vector2)->bool:
	var a:=Vector3(p.x,0,p.y)
	var b:=Vector3(q.x,0,q.y)
	for w in walls:
		if w.intersects_segment(a,b)==null:continue
		if w.has_point(a) and w.grow(-.49).intersects_segment(a,b)==null:continue
		if w.has_point(b) and w.grow(-.56).intersects_segment(a,b)==null:continue
		return false
	return true

func price(to:Vector2)->void:
	if to.distance_squared_to(endpoint)<.32:return
	endpoint=to
	cost.fill(INF)
	var any:=false
	var near:=0
	for j in ports.size():
		if to.distance_squared_to(ports[j])<to.distance_squared_to(ports[near]):near=j
		if not clear(ports[j],to):continue
		var additional:=to.distance_to(ports[j])
		for i in ports.size():cost[i]=minf(cost[i],distance[i][j]+additional)
		any=true
	if not any:
		for i in ports.size():cost[i]=distance[i][near]

func route(a:Vector3,b:Vector3,desired:Vector3)->Vector3:
	var p:=Vector2(a.x,a.z)
	var q:=Vector2(b.x,b.z)
	if p.distance_squared_to(q)<2.45 or clear(p,q):return desired
	price(q)
	var best:=INF
	var via:=Vector2.INF
	for i in ports.size():
		var length:=p.distance_to(ports[i])
		if length<.115 or length+cost[i]>=best or not clear(p,ports[i]):continue
		best=length+cost[i]
		via=ports[i]
	if not via.is_finite():return desired
	return Vector3(via.x-p.x,0,via.y-p.y).normalized()
