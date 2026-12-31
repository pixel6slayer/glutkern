extends RefCounted
## Low-rate arena supervision. Never completes a wave by deleting enemies.
## Sector maps own a separate roster and teleport graph. They retain these
## semantics and only restore invalid coordinates to their last known sector.
const Terrain=preload("res://terrain41.gd")
const LIGHT=["POSS","SPOS","TROO","CPOS","MEZB","PROW","GRGL","SKUL","DRON"]
const INTERVAL=.43
var clock:=0.
var reserve:=0.
var pointer:=Vector3.INF
var restored:=0
var helped:=0
var samples:=0
var capsule:=CapsuleShape3D.new()

func reset()->void:
	clock=0.
	reserve=0.
	pointer=Vector3.INF
	samples=0

static func track(e:Dictionary)->void:
	e.safe55=e.node.position
	e.last55=e.node.position
	e.invalid55=0.
	e.unseen55=0.
	e.still55=0.
	e.aid55=false

static func inside(h:Node,p:Vector3)->bool:
	if not p.is_finite() or absf(p.x)>512. or absf(p.z)>512. or p.y>110.:return false
	if h.second.active:return h.arch.within(p)
	if p.y< -4.:return false
	return not h.arch.has_method("within") or h.arch.within(p)

func spot(h:Node,e:Dictionary,p:Vector3,reach:bool)->Vector3:
	if not inside(h,p):return Vector3.INF
	var floor_hit:Dictionary=h.footing.ray(p+Vector3.UP*1.12,p-Vector3.UP*2.7)
	if floor_hit.is_empty() or floor_hit.normal.y<.72:return Vector3.INF
	var at:Vector3=floor_hit.position+Vector3.UP*.021
	if not inside(h,at) or absf(at.y-p.y)>1.24:return Vector3.INF
	if h.arch.has_method("open_floor") and not h.arch.open_floor(at):return Vector3.INF
	var radius:float=h.crowd.radius(e)
	var tall:float=h.crowd.height(e)
	if at.distance_to(h.player.position)<maxf(2.15,radius+1.25):return Vector3.INF
	if reach:
		if absf(at.y-h.player.position.y)>1.09:return Vector3.INF
		if not h.footing.ray(h.eye.global_position,at+Vector3.UP*minf(1.,tall*.7)).is_empty():return Vector3.INF
		# Reject a spot across a pit or beyond a waist-high railing.
		for u in [.25,.5,.75]:
			var sample:Vector3=h.player.position.lerp(at,u)
			var ground:Dictionary=h.footing.ray(sample+Vector3.UP*.69,sample-Vector3.UP*.61)
			if ground.is_empty() or ground.normal.y<.62:return Vector3.INF
	for other in h.enemies:
		if not other.alive or other.id==e.id:continue
		if h.crowd.overlap(other,at.y,at.y+tall) and h.crowd.flat(other.node.position-at).length()<h.crowd.radius(other)+radius+.25:return Vector3.INF
	capsule.radius=minf(tall*.46,radius*.98)
	capsule.height=tall
	var query:=PhysicsShapeQueryParameters3D.new()
	query.collision_mask=h.player.collision_mask
	query.exclude=[h.player.get_rid()]
	query.shape=capsule
	query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(.5*tall+.06))
	if not h.player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return Vector3.INF
	return at

func nearby(h:Node,e:Dictionary,aid:bool)->Vector3:
	var d:Vector3=-h.player.global_basis.z
	var count:=12
	for i in count:
		var step:=i/2
		var theta:float=(.79+step*.51)*(1. if i%2==0 else -1.)*(1. if samples%2==0 else -1.)
		var dist:float=([3.19,3.8,2.78][(step+samples)%3] if aid else 5.2+float((step+samples)%4)*.85)
		var p:Vector3=h.player.position+d.rotated(Vector3.UP,theta)*dist
		var result:=spot(h,e,p,true)
		if result.is_finite():return result
	return Vector3.INF

func recover(c:Node,e:Dictionary,broken:bool)->bool:
	var h:Node=c.h
	var at:=Vector3.INF
	if broken:
		for home:Vector3 in [e.safe55,e.spawn]:
			at=spot(h,e,home,false)
			if at.is_finite():break
	if not at.is_finite() and not h.second.active:at=nearby(h,e,false)
	if not at.is_finite():
		# Retry on the next sample. Non-finite positions cannot enter AI math.
		if not e.node.position.is_finite():e.node.position=e.safe55 if e.safe55.is_finite() else h.player.position
		return false
	if c.arsenal.hook.get("generation",-1)==e.generation:c.arsenal.detach()
	if c.melee.tether.get("generation",-1)==e.generation:
		c.melee.clear()
		c.melee.reset_chain()
	if e.pinned50:c.saw.flight.recall(c)
	c.falter53.interrupt(e)
	e.attack_delay=maxf(e.attack_delay,.84)
	e.blocked=0.
	e.node.position=at
	e.node.show()
	e.sprite.show()
	e.safe55=at
	e.last55=at
	e.invalid55=0.
	e.still55=0.
	e.unseen55=0.
	restored+=1
	if Doom.active:c.shot_fx.anim("TFOG","ABCDEFGHIJ",at+Vector3.UP,.035,.39)
	return true

func tick(c:Node,dt:float)->void:
	var h:Node=c.h
	if c.ended!=0 or c.moves.active() or h.transit.active or h.lab.active or h.stage_switching or c.field.freeze>0.:return
	clock+=dt
	if clock<INTERVAL:return
	var elapsed:=minf(clock,.62)
	clock=0.
	samples+=1
	pointer=Vector3.INF
	var count:=0
	var heavy:=false
	var reachable:=false
	var free:=-1
	var closest:=INF
	for actor in h.enemies:
		if actor.alive:count+=1
		elif free<0 and not actor.get("remains",false):free=actor.id
	if count==0:
		reserve=0.
		return
	if free<0:
		for actor in h.enemies:
			if not actor.alive:
				free=actor.id
				break
	for e in h.enemies:
		if not e.alive:continue
		if not e.has("last55"):track(e)
		var p:Vector3=e.node.position
		if not e.node.visible:e.node.show()
		if not e.sprite.visible:e.sprite.show()
		if not p.is_finite() or p.distance_squared_to(h.player.position)>400.*400.:
			recover(c,e,true)
			continue
		var suspended:bool=e.stun48>0. or e.stagger07>0. or e.frozen>0. or e.pinned50 or e.gulp>0. or e.dive>0. or e.jet>0.
		var gap:float=h.player.position.distance_to(p)
		var n:Vector3=c.arsenal.centre(e)
		var clear:bool=h.footing.ray(h.eye.global_position,n).is_empty()
		var in_front:bool=clear and not h.eye.is_position_behind(n) and h.eye.is_position_in_frustum(n)
		var terrain_ok:=inside(h,p)
		if terrain_ok and not Terrain.air(e) and not suspended:
			var floor_hit:Dictionary=h.footing.ray(p+Vector3.UP*.39,p-Vector3.UP*1.04)
			terrain_ok=not floor_hit.is_empty() and floor_hit.normal.y>.54
		if terrain_ok:
			e.invalid55=0.
			e.safe55=p
		else:e.invalid55+=elapsed
		if h.second.active:
			if e.invalid55>2.8 and not suspended and not in_front:recover(c,e,true)
			continue
		var stopped:bool=p.distance_squared_to(e.last55)<.045
		e.last55=p
		if not clear and not suspended and e.wind<=0. and e.firing<=0.:
			e.still55=e.still55+elapsed if stopped else maxf(0.,e.still55-elapsed*.57)
		else:e.still55=0.
		e.unseen55=e.unseen55+elapsed if not in_front else 0.
		if not suspended:
			if e.invalid55>1.6:
				recover(c,e,true)
			elif not clear and e.still55>8. and e.unseen55>10. and (e.blocked>1. or count<=2):
				recover(c,e,false)
			elif count<=2 and not clear and e.unseen55>22. and e.blocked>1.:
				recover(c,e,false)
		if count<=2 and e.unseen55>3.5 and gap<closest:
			pointer=c.arsenal.centre(e)
			closest=gap
		if e.key not in LIGHT:heavy=true
		elif clear and gap<10. and absf(p.y-h.player.position.y)<1.32:reachable=true
	if h.second.active or (h.bench.active and not h.bench.base.aid):return
	if reachable or not heavy:
		reserve=0.
		return
	reserve+=elapsed
	if reserve<4.2 or h.ledge.active or not h.player.is_on_floor():return
	# Rotation is deterministic. A full roster never overwrites a live actor.
	if free>=0:
		var dummy:={"id":free,"key":"POSS","size":1.}
		var at:=nearby(h,dummy,true)
		if at.is_finite():
			c.spawn(free,c.wave,"POSS",at)
			h.enemies[free].aid55=true
			h.enemies[free].attack_delay=1.28
			helped+=1
			reserve=0.
			return
	if reserve>6. and c.ammo[0]<=1 and not c.drops.any(func(v):return v.k==2 and v.p.distance_to(h.player.position)<2.):
		c.drop(h.player.position,2,1)
		reserve=0.

func hint(s:Control)->void:
	var c:Node=s.c
	if not pointer.is_finite() or c.moves.active() or c.ended!=0 or c.h.transit.active or c.h.wheel:return
	var cam:Camera3D=c.h.eye
	var v:Vector3=cam.global_basis.inverse()*(pointer-cam.global_position)
	var dir:=Vector2(v.x,-v.y)
	if v.z>0.:dir=Vector2(signf(v.x) if absf(v.x)>.1 else 0.,.77)
	if dir.length_squared()<.001:dir=Vector2.DOWN
	dir=dir.normalized()
	var u:=minf(s.size.x/1280.,s.size.y/800.)
	var centre:=s.size*.5+Vector2(dir.x*.405*s.size.x,dir.y*.299*s.size.y)
	var fade:=.52+.19*sin(c.h.clock*4.)
	for j in 3:
		var tip:=centre+dir*(10.-float(j)*6.)*u
		s.draw_rect(Rect2((tip-Vector2.ONE*3.*u).round(),Vector2.ONE*6.*u),Color(1.,.66,.31,fade*(1.-j*.26)))
