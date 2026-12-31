extends RefCounted
## A small, opt-in phase of the existing controller. No input owner or physics loop.
const Arc=preload("res://traversal3/arc.gd")
const UP=Vector3.UP
var h:Node
var p:CharacterBody3D
var c:Node
var markers:Array=[]
var wall:Dictionary={}
var tether:Dictionary={}
var climbing:=false
var stride:=0.
var reach:=0.
var release:=0.
var flying:=false
var steer:=Vector3.ZERO
var pace:=0.
var wet:Dictionary={}
var sludge:=false
var flags:Dictionary={}
var launches:=0
var rejected:=0
var grabs:=0
var swings:=0

func ready_for(m:Dictionary)->bool:
	for key in m.get("needs",[]):
		if not flags.has(key):return false
	return not m.has("unless") or not flags.has(m.unless)

func clear_motion()->void:
	wall={}
	climbing=false
	tether={}
	flying=false
	steer=Vector3.ZERO
	wet={}
	sludge=false
	release=0.

func launch(m:Dictionary)->bool:
	var plan:=Arc.solve(m,p.global_position)
	if plan.is_empty() or (m.has("target") and not Arc.supported(h,m.target)) or not Arc.clear_path(p,plan):
		rejected+=1
		return false
	clear_motion()
	c.moves.dash_time=0.
	h.transit.release=0.
	h.footing.clear()
	h.floor_grace=0.
	h.air_jump=m.get("jump",true)
	p.velocity=plan.v
	flying=true
	launches+=1
	c.beep("dash")
	return true

func face(m:Dictionary,feet:Vector3)->bool:
	# Two independent samples on the actual contacted face, not the marker plane alone.
	if m.has("body") and not is_instance_valid(m.body):return false
	var n:Vector3=m.normal
	var d:=feet+UP*.87-Vector3(m.at)
	var side:=UP.cross(n)
	if absf(side.dot(d))>m.span.x*.5-.24 or absf(d.y)>m.span.y*.5-.10:return false
	if d.dot(n)<.26 or d.dot(n)>m.get("reach",.86):return false
	for x in [-.16,.16]:
		var a:Vector3=feet+UP*.87+side*x
		var hit:Dictionary=h.footing.ray(a,a-n*(d.dot(n)+.07))
		if hit.is_empty() or hit.normal.dot(n)<.96 or absf(n.dot(hit.position-m.at))>.055:return false
		if m.has("body") and hit.collider!=m.body:return false
	return true

func grab()->bool:
	if release>0. or c.saw.held or c.wait_fire>0. or h.ledge.busy(h) or h.ledge.active or not tether.is_empty():return false
	for m in markers:
		if m.kind!="wall" or not ready_for(m) or p.global_basis.z.dot(m.normal)<.46:continue
		if not face(m,p.global_position):continue
		var n:Vector3=m.normal
		var shift:=n*(.319-n.dot(p.global_position-m.at))
		if p.test_move(p.global_transform,shift,null,.001):continue
		p.move_and_collide(shift)
		wall=m
		climbing=true
		stride=0.
		reach=0.
		flying=false
		grabs+=1
		c.moves.dash_time=0.
		h.transit.release=0.
		h.floor_grace=0.
		h.air_jump=true
		h.footing.clear()
		p.velocity=Vector3.ZERO
		return true
	return false

func drop()->void:
	wall={}
	climbing=false
	release=.22

func climb_step(dt:float,stick:Vector2,d:Vector3)->bool:
	var n:Vector3=wall.normal
	if not ready_for(wall) or not face(wall,p.global_position):
		drop()
		return false
	if Input.is_action_just_pressed("jump_small"):
		drop()
		p.velocity=(n*4.9+d.slide(n)*3.+UP*5.45)
		h.floor_grace=0.
		flying=true
		return true
	if Input.is_action_just_pressed("dash07") and c.moves.dash_stock>0:
		drop()
		c.moves.begin_dash(d if d.dot(n)>=-.1 and d.length()>.3 else n)
		return false
	var at:Vector3=wall.at
	var u:=UP.cross(n)
	var offset:=p.global_position-at
	var limit:float=wall.span.x*.5-.245
	var x:=clampf(offset.dot(u)+stick.x*dt*3.48,-limit,limit)
	var high:float=wall.span.y*.5-1.08
	var low:float=-wall.span.y*.5-.76
	var y:=clampf(offset.y-stick.y*dt*3.68,low,high)
	var dest:=at+n*.319+u*x+UP*y
	var prev:=p.global_position
	if face(wall,dest):p.move_and_collide(dest-prev)
	var ds:=prev.distance_to(p.global_position)
	stride+=ds*4.6
	reach=move_toward(reach,minf(1.,ds/dt),dt*10.)
	p.velocity=Vector3.ZERO
	# Clear the stale grounded flag after a standing grab without floor snap.
	if p.is_on_floor():
		var snap:=p.floor_snap_length
		p.floor_snap_length=0.
		h.footing.slide53()
		p.floor_snap_length=snap
	if stick.y<-.15 and y>=high-.01 and wall.get("mantle",true):
		h.ledge.armed=true
		h.ledge.probe(h,-n,false)
		if h.ledge.active:drop()
	elif stick.y>.15 and (y<=low+.01 or ds<.0001):drop()
	return true

func sight(m:Dictionary)->bool:
	var start:Vector3=h.eye.global_position
	var aim:Vector3=m.at-start
	if aim.length()>m.get("range",26.) or aim.length()<.6 or -h.eye.global_basis.z.dot(aim.normalized())<m.get("dot",.962):return false
	var hit:Dictionary=h.footing.ray(start,m.at)
	return hit.is_empty() or (m.has("body") and hit.collider==m.body)

func start_hook()->bool:
	if not tether.is_empty() or h.ledge.active or climbing or h.transit.tick>=0.:return false
	var best:=0.
	for m in markers:
		if m.kind!="hook" or not ready_for(m) or not sight(m):continue
		var score:float=-h.eye.global_basis.z.dot(h.eye.global_position.direction_to(m.at))
		if score>best:
			tether=m
			best=score
	if tether.is_empty():return false
	pace=7.
	swings+=1
	flying=false
	h.floor_grace=0.
	c.beep("SAWUP")
	return true

func hook_step(dt:float,d:Vector3)->bool:
	var diff:Vector3=tether.at-p.global_position-UP*1.12
	var pull:=diff.normalized()
	var jump:=Input.is_action_just_pressed("jump_small")
	if diff.length()<1.35 or jump:
		tether={}
		p.velocity=p.velocity.slide(UP).limit_length(8. if jump else 4.7)+UP*(5.45 if jump else 2.45)
		flying=true
		h.air_jump=true
		return true
	if c.current_slot()!=4 or c.saw.active or not ready_for(tether) or not h.footing.ray(p.global_position+UP*1.12,tether.at-pull*.15).is_empty():
		tether={}
		return false
	pace=minf(22.,pace+dt*(34.+18.*maxf(0.,-d.dot(pull))))
	var tangent:=UP.cross(pull).normalized()
	p.velocity=pull*pace+tangent*d.dot(tangent)*9.
	if p.move_and_collide(p.velocity*dt,false,.0001)!=null:
		tether={}
		p.velocity=Vector3.ZERO
	return true

func air_step(dt:float,d:Vector3)->bool:
	if Input.is_action_just_pressed("jump_small") and h.air_jump:
		p.velocity.y=5.45
		h.air_jump=false
	var correction:=steer.move_toward(d*2.85,dt*11.)
	p.velocity+=correction-steer
	steer=correction
	p.velocity.y=maxf(-Arc.FALL,p.velocity.y-Arc.G*.5*dt)
	h.footing.slide53()
	if p.is_on_floor() or p.is_on_ceiling() or p.is_on_wall():
		flying=false
		steer=Vector3.ZERO
	else:p.velocity.y=maxf(-Arc.FALL,p.velocity.y-Arc.G*.5*dt)
	return true

func move(dt:float,stick:Vector2,d:Vector3)->bool:
	release=maxf(0.,release-dt)
	if c.moves.active() or h.ledge.active or h.transit.tick>=0. or not c.arsenal.hook.is_empty() or c.arsenal.cutting:
		clear_motion()
		return false
	if climbing:return climb_step(dt,stick,d)
	if sludge:
		p.velocity=d*2.05+UP*maxf(-Arc.FALL,p.velocity.y-Arc.G*dt)
		h.footing.slide53()
		return true
	var dash:bool=Input.is_action_just_pressed("dash07") and c.moves.dash_stock>0
	if dash or c.moves.dash_time>0.:
		flying=false
		steer=Vector3.ZERO
		tether={}
		return false
	if not tether.is_empty():return hook_step(dt,d)
	if not wet.is_empty():
		var swim:Vector3=h.eye.global_basis*Vector3(stick.x,0,stick.y)
		if Input.is_action_pressed("jump_small"):swim+=UP
		var flow:Vector3=wet.get("flow",Vector3.ZERO)
		p.velocity=p.velocity.move_toward(swim.limit_length()*4.7+flow,dt*24.)
		h.footing.slide53()
		h.air_jump=true
		return true
	if flying:return air_step(dt,d)
	return false
