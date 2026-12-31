extends RefCounted
## Admission only. A committed strike, including its movement, clock,
## parry, dash and damage, is owned by the original attacker.
var reserved:=false
var owner:=-1
var life:=-1
var rest:=0.

func reset()->void:
	reserved=false
	owner=-1
	life=-1
	rest=0.

func advance(h:Node,dt:float)->bool:
	if owner>=0 and owner<h.enemies.size():
		var e:Dictionary=h.enemies[owner]
		var clear:bool=e.stun48<=0. and e.frozen<=0. and e.stagger07<=0. and not e.pinned50 and e.gulp<=0.
		if clear and e.alive and life==e.generation and (e.get("armed4",false) or e.press53 or e.commit50>0. or e.rush>0.):return true
		# The space budget starts at resolution, not at the wind-up. An
		# interrupted or recycled slot can never hold the next wave hostage.
		if not e.alive or life!=e.generation:rest=0.
	owner=-1
	rest=maxf(0.,rest-dt)
	return rest>0.

func book(c:Node,e:Dictionary)->void:
	reserved=true
	owner=e.id
	life=e.generation
	rest=0.
	var h:Node=c.h
	var p:Vector3=h.player.position
	var nearby:=[]
	var competition:=false
	for a in h.enemies:
		if not a.alive:continue
		var gap:Vector3=a.node.position-p
		var r2:=gap.length_squared()
		if r2<18. and h.crowd.overlap(a,p.y+.025,p.y+1.69):nearby.append(a)
		if competition or a.id==owner or a.pinned50 or a.frozen>0. or a.gulp>0.:continue
		var reach:float=15.6 if a.key=="SARG" else (11.45 if a.key=="BOS2" else a.step56[0]+1.5)
		if r2>reach*reach or absf(gap.y)>2.02:continue
		if not c.cast_segment(c.arsenal.centre(a),h.eye.global_position,false).wall:competition=true
	if not competition:return
	# Three or more open sectors suffice. Probe on grant only, never per
	# candidate per frame. Count ordinary lanes, not a dash through a body.
	var free:=0
	for i in 8:
		var step:=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.)*2.85
		if lane(h,p,step,nearby):
			free+=1
			if free==3:break
	# In a pocket with no walking lane, leave a grounded recovery
	# interval even between the two shortest close attacks.
	rest=[.45,.36,.19,.10][free]

static func lane(h:Node,p:Vector3,step:Vector3,nearby:Array)->bool:
	var pose:Transform3D=h.player.global_transform
	pose.origin.y+=.05
	if h.player.test_move(pose,step):return false
	for t in [.5,1.]:
		var ground:Vector3=p+step*t
		var support:Dictionary=h.footing.ray(ground+Vector3.UP*.32,ground-Vector3.UP*.64)
		if support.is_empty() or support.normal.y<.59:return false
	for a in nearby:
		var foot:Vector3=a.node.position
		foot.y=p.y
		var closest:=Geometry3D.get_closest_point_to_segment(foot,p,p+step)
		var radius:float=h.crowd.radius(a)+h.crowd.PLAYER
		if foot.distance_squared_to(closest)<radius*radius:return false
	return true
