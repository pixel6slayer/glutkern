extends RefCounted
## Low lips are a grounded movement case. Sweeps always use the real capsule.
const STEP:=.235
var max_step:=STEP
const SKIN:=.001
var p:CharacterBody3D
var foot:float
var exclude:Array[RID]=[]
var contacts:=KinematicCollision3D.new()

func setup(body:CharacterBody3D,shape:CollisionShape3D)->void:
	p=body
	foot=shape.position.y-shape.shape.height*.5
	exclude=[p.get_rid()]

func ray(a:Vector3,b:Vector3)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(a,b,p.collision_mask,exclude)
	return p.get_world_3d().direct_space_state.intersect_ray(query)

# CharacterBody3D uses the engine tick internally. Scale travel for
# that sweep only and keep the resolved velocity in world units/second.
var ratio53:=1.
func slide53()->void:
	if ratio53==1.:
		p.move_and_slide()
		return
	p.velocity*=ratio53
	p.move_and_slide()
	p.velocity/=ratio53

func move(dt:float)->void:
	if p.is_on_floor() and p.velocity.y<=0.:
		var flat:=Vector3(p.velocity.x,0,p.velocity.z)*dt
		if flat.length_squared()>.0000001 and p.test_move(p.global_transform,flat,contacts,SKIN,false,6):
			for i in contacts.get_collision_count():
				var n:=contacts.get_normal(i)
				if n.y<-.01 or n.y>=cos(p.floor_max_angle) or n.dot(flat)>=-.00001:continue
				if not contacts.get_collider(i) is StaticBody3D:continue
				if step_up(flat,i,n):break
	slide53()

func step_up(flat:Vector3,i:int,n:Vector3)->bool:
	# Test the *top* of the actual obstruction, never just the round contact
	# normal of the lower cap. This rules out climbing a tall wall in increments.
	var here:=p.global_transform
	var probe:=contacts.get_position(i)-Vector3(n.x,0,n.z).normalized()*.022
	probe.y=here.origin.y+foot
	var surface:=ray(probe+Vector3.UP*(max_step+.002),probe-Vector3.UP*.004)
	if surface.is_empty() or (max_step==STEP and surface.collider!=contacts.get_collider(i)) or surface.normal.y<cos(p.floor_max_angle):return false
	var rise:float=surface.position.y-probe.y
	if rise<=.003 or rise>max_step:return false
	var lift:=Vector3.UP*(rise+.003)
	if p.test_move(here,lift,null,SKIN):return false
	if p.test_move(here.translated(lift),flat,null,SKIN):return false
	# Only lift. The original integrator still sweeps all horizontal travel,
	# slides, and snaps back to actual support.
	p.global_position+=lift
	return true

# Retain a short trail of actual floor contact, never a global respawn point.
# A recovery can only retrace the final straight part of that trail.
const LIMIT:=.72
var trail:Array[Vector3]=[]
var origin:=Vector3.ZERO
var pending:=false
var rescues:=0
var block_dir:=Vector3.ZERO
var release_time:=0.
func filter_after_rescue(v:Vector3,dt:float)->Vector3:
	# Do not immediately walk back in if forward was held through the dash.
	if release_time<=0.:return v
	if v.dot(block_dir)<.1 or not p.is_on_floor():
		release_time=0.
		return v
	release_time-=dt
	return v.slide(block_dir)

func clear()->void:
	trail.clear()
	pending=false
	release_time=0.

func remember()->void:
	if not p.is_on_floor() or p.velocity.y>0.:
		clear()
		return
	var pos:=p.global_position
	if not trail.is_empty():
		var last:Vector3=trail.back()
		if last.distance_squared_to(pos)<.0025:return
		if absf(pos.y-last.y)>.024 or last.distance_to(pos)>.24:clear()
	trail.append(pos)
	while trail.size()>17 or trail.front().distance_to(pos)>LIMIT:trail.pop_front()

func begin()->void:
	origin=p.global_position
	pending=p.is_on_floor() and not trail.is_empty() and origin.distance_to(trail.back())<.24

func pinched(dir:Vector3)->bool:
	# A wall, even a right-angled corner, is never enough. Look for an
	# opposing pair of contacts or the underside of a narrowing overhead.
	var sides:Array[Vector3]=[]
	for a:float in [0.,1.05,-1.05]:
		var aim:=dir.rotated(Vector3.UP,a)
		if not p.test_move(p.global_transform,aim*.046,contacts,SKIN,false,6):continue
		for i in contacts.get_collision_count():
			if not contacts.get_collider(i) is StaticBody3D:continue
			var n:=contacts.get_normal(i)
			if n.dot(aim)>-.04:continue
			if n.y<-.12 and contacts.get_position(i).y>p.global_position.y+1.32:return true
			if absf(n.y)>.23:continue
			for prev in sides:
				if prev.dot(n)<-.64:return true
			sides.append(n)
	return false

func corridor(h:Node,to:Vector3)->bool:
	var start:=p.global_position
	var delta:=to-start
	var d:=delta.length()
	if d<.24 or d>LIMIT or absf(delta.y)>.012:return false
	# Verify full clearance again in the current world, including moving doors.
	var shape:CollisionShape3D=p.get_child(0)
	var check:=PhysicsShapeQueryParameters3D.new()
	check.shape=shape.shape
	check.transform=shape.global_transform
	check.exclude=exclude
	check.collide_with_areas=true
	check.collision_mask=0xffffffff
	var space:=p.get_world_3d().direct_space_state
	# A body_test_motion at the jam can report its initial penetration
	# against the floor/ceiling as an obstruction even while retreating.
	# Sweep the complete shape and check overlaps separately at both ends.
	check.motion=delta
	var fraction:=space.cast_motion(check)
	if fraction.size()!=2 or fraction[0]<1.:return false
	check.motion=Vector3.ZERO
	var n:=ceili(d/.045)
	for i in range(n+1):
		var spot:=start.lerp(to,float(i)/n)
		if h.Arena.finish(h.stage_id,spot):return false
		var ground:=ray(spot+Vector3.UP*.079,spot-Vector3.UP*.036)
		if ground.is_empty() or not ground.collider is StaticBody3D or ground.normal.y<.995:return false
		if absf(ground.position.y-start.y-foot)>.009:return false
		check.transform.origin=shape.global_position+(spot-start)+Vector3.UP*(.009 if i==n else .0018)
		check.margin=.006 if i==n else 0.
		# The start lies in contact. Reject all triggers and any new overlap.
		var hits:=space.intersect_shape(check,4)
		for hit in hits:
			if i>0 or not hit.collider is StaticBody3D:return false
	return true

func finish_dash(h:Node,dir:Vector3)->void:
	var stuck:=pending and p.global_position.distance_to(origin)<.024
	pending=false
	if stuck and not h.transit.active and not h.stage_switching and not h.inspect_open and pinched(dir):
		for j in range(trail.size()-1,-1,-1):
			var dest:=trail[j]
			var offset:=dest-p.global_position
			if absf(offset.y)>.012:break
			if offset.length()<.28:continue
			if offset.normalized().dot(dir)>-.71:break
			var follows:=true
			for k in range(j+1,trail.size()):
				if Geometry3D.get_closest_point_to_segment(trail[k],p.global_position,dest).distance_to(trail[k])>.042:
					follows=false
					break
			if not follows:break
			dest.y=p.global_position.y
			if corridor(h,dest):
				p.global_position=dest
				p.velocity=Vector3.ZERO
				rescues+=1
				clear()
				release_time=.2
				block_dir=dir
				return
	clear()
