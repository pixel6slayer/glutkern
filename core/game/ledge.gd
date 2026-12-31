extends RefCounted
# Ground stepping belongs to Footing. Only a deliberate airborne approach can arm this.
const REACH:=1.32
const SPAN:=.53
var active:=false
var armed:=false
var t:=0.
var origin:=Vector3.ZERO
var lift:=Vector3.ZERO
var across:=Vector3.ZERO
var support:StaticBody3D
var support_pose:=Transform3D.IDENTITY
var riding:=false
var duration:=.30
var headroom:=0.

func reset()->void:
	active=false
	armed=false
	support=null
	riding=false
	t=0.

func busy(h:Node)->bool:
	return h.fight.moves.active() or h.fight.melee.active() or h.fight.bfg_time>=0. or not h.fight.arsenal.hook.is_empty() or h.fight.arsenal.cutting or h.transit.tick>=0. or h.wheel

func probe(h:Node,d:Vector3,dashing:bool)->void:
	var p:CharacterBody3D=h.player
	if p.is_on_floor() or busy(h):
		armed=false
		return
	if dashing or p.velocity.y>4.9 or h.transit.release>0.:armed=true
	if not armed or p.velocity.y< -8. or h.eye.rotation.x< -.99:return
	var aim:Vector3=-p.global_basis.z
	if d.is_zero_approx() and dashing:d=h.fight.moves.heading
	if d.dot(aim)<.48:return
	var dir:=d.normalized()
	var here:=p.global_position
	var toe:Vector3=here+Vector3.UP*h.footing.foot
	var at:=toe+dir*SPAN
	var top:Dictionary=h.footing.ray(at+Vector3.UP*REACH,at+Vector3.UP*.13)
	if top.is_empty() or not top.collider is StaticBody3D or top.normal.y<.985:return
	var rise:float=top.position.y-toe.y
	# Keep natural jumps intact when momentum alone will clear the lip.
	var surface_v:Vector3=top.collider.get_meta("ledge_velocity",Vector3.ZERO)
	if rise<=.18+pow(maxf(0.,p.velocity.y-surface_v.y),2.)/26.:return
	var chest:=toe+Vector3.UP*(rise-.108)
	var face:Dictionary=h.footing.ray(chest,chest+dir*(SPAN+.015))
	if face.is_empty() or face.collider!=top.collider or absf(face.normal.y)>.1:return
	var inward:Vector3=-face.normal
	if inward.dot(dir)<.65 or inward.dot(aim)<.56:return
	var target:Vector3=face.position+inward*.414+Vector3.UP*.108
	var side:=inward.cross(Vector3.UP)
	for offset in [Vector3.ZERO,side*.244,-side*.244,inward*.19]:
		var sample:Vector3=target+offset
		var check:Dictionary=h.footing.ray(sample+Vector3.UP*.068,sample-Vector3.UP*.036)
		if check.is_empty() or check.collider!=top.collider or check.normal.y<.985:return
	# On the new freight shafts a moving lip can rise farther in one tick
	# than the old 36 mm clearance. Sweep the entire extra arc as well.
	headroom=top.collider.get_meta("mantle_clearance",0.)
	lift=Vector3.UP*(rise+.036+headroom)
	across=Vector3(target.x-here.x,0,target.z-here.z)
	var start:=p.global_transform
	if p.test_move(start,lift,null,.001) or p.test_move(start.translated(lift),across,null,.001):return
	origin=here
	support=top.collider
	riding=support is AnimatableBody3D or support.has_meta("iwad_floor")
	if riding:support_pose=PhysicsServer3D.body_get_state(support.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
	duration=.24+.068*rise
	active=true
	t=0.
	armed=false
	h.footing.clear()
	h.transit.release=0.
	h.fight.moves.dash_time=0.
	p.velocity=Vector3.ZERO

func advance(h:Node,dt:float)->bool:
	var p:CharacterBody3D=h.player
	if busy(h) or not is_instance_valid(support) or not support.is_inside_tree():
		reset()
		return false
	# The original path is tied to the lip, not to the location where
	# it happened to be first detected. Sample the collision transform
	# (not the visual target of sync_to_physics AnimatableBody3D).
	var follow:=Vector3.ZERO
	if riding:
		var now:Transform3D=PhysicsServer3D.body_get_state(support.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
		follow=now.origin-support_pose.origin
		if not now.is_finite() or follow.length()>1.5 or not support.is_visible_in_tree() or not now.basis.is_equal_approx(support_pose.basis):
			reset()
			return false
		origin+=follow
		support_pose=now
	t=minf(1.,t+dt/duration)
	# Retrace the preflight sweeps, including when a tick crosses the corner.
	var up:=origin+lift*smoothstep(0.,.535,t)
	var dy:=up.y-p.global_position.y
	if absf(dy)>.00001 and (riding or dy>0.) and p.move_and_collide(Vector3.UP*dy,false,.001):
		reset()
		return true
	if t>.535 or (riding and Vector2(follow.x,follow.z).length_squared()>.00000001):
		var step:=up+across*smoothstep(.535,1.,t)-p.global_position
		step.y=0.
		if p.move_and_collide(step,false,.001):
			reset()
			return true
	if t>=1.:
		p.velocity=Vector3.DOWN*(2.7+headroom/maxf(.001,dt))
		h.footing.slide53()
		if p.is_on_floor():
			h.air_jump=true
			h.floor_grace=.105
		reset()
	return true
