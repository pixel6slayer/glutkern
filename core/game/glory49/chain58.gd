extends RefCounted
## The first target comes from the reticle. The remaining targets are a
## frozen set of actor generations around the original, safe player position.
## Animation time can advance faster here. Physics and loot use real steps.
const Lex=preload("res://i18n/lex.gd")
var pending:Array[Vector2i]=[]
var total:=0
var done:=0
var anchor:=Vector3.ZERO
var home:=Vector3.ZERO
var crossing:=false
var elapsed:=0.
var duration:=0.
var origin:=Vector3.ZERO
var goal:=Vector3.ZERO
var yaw:=0.
var pitch:=0.
var roll:=0.
var fov:=0.
var shift:=Vector2.ZERO
var aim:=Vector3.ZERO
var next:=Vector2i(-1,-1)
var blend:=0.
var arc:=0.

# Presentation only. The original chase, impact, target turn and release
# clocks keep running. A confirmed terminal pose can settle over the first
# part of the pan, without another damage, protection or input-lock tick.
var age10:=-1.
var carry10:=0.

func present10()->bool:
	return not crossing or (age10>=0. and age10<carry10)

func pose10(m:Node)->float:
	if age10<0.:return m.timer
	# Keep the point of contact at normal speed. Then ease out into the
	# existing reaching hand before the pan reaches its midpoint.
	var drive:=minf(.060,carry10*.55)
	var tail:float=m.finish-m.impact
	var t:=clampf((age10-drive)/maxf(.001,carry10-drive),0.,1.)
	return m.impact+minf(tail,age10+maxf(0.,tail-carry10)*t*t)

func reset()->void:
	age10=-1.
	carry10=0.
	pending.clear()
	total=0
	done=0
	crossing=false
	next=Vector2i(-1,-1)
	blend=0.

func active()->bool:return total>1

static func sight(m:Node,at:Vector3,e:Dictionary)->bool:
	var eye:Vector3=at+m.h.eye.global_position-m.h.player.global_position
	var dest:Vector3=m.fight.arsenal.centre(e)
	var distance:=eye.distance_to(dest)
	if not dest.is_finite() or distance<.15 or distance>m.fight.melee.CHAIN_REACH+.001:return false
	return m.fight.cast_segment(eye,dest,false).travel>=distance-.06

# A visible head on the other side of a fence isn't a traversable route.
# Only the travel up to the actor's framing radius needs a clear capsule.
static func route(m:Node,at:Vector3,e:Dictionary)->bool:
	if not sight(m,at,e):return false
	var p:CharacterBody3D=m.h.player
	var gap:Vector3=e.node.global_position-at
	gap.y=0.
	var move:float=gap.length()-m.lock_distance58(e)
	if move<=.1:return true
	var collision:=KinematicCollision3D.new()
	var xform:=p.global_transform
	xform.origin=at
	var step:Vector3=gap.normalized()*move
	if not p.test_move(xform,step,collision):return true
	if collision.get_remainder().length()<.13:return true
	if collision.get_normal().y<.65:return false
	xform.origin+=collision.get_travel()
	return not p.test_move(xform,collision.get_remainder().slide(collision.get_normal()))

func capture(m:Node,i:int)->void:
	reset()
	var h:Node=m.h
	anchor=h.player.global_position
	home=Vector3(m.old_yaw,m.old_pitch,m.old_fov)
	for e in h.enemies:
		if e.id==i or not e.alive or e.stagger07<=0. or e.key=="SKUL":continue
		if m.fight.duel56.blocked(e) or not is_instance_valid(e.node):continue
		if route(m,anchor,e):pending.append(Vector2i(e.id,e.generation))
	if not pending.is_empty():total=1+pending.size()

func valid(m:Node,token:Vector2i,at:Vector3)->bool:
	if token.x<0 or token.x>=m.h.enemies.size():return false
	var e:Dictionary=m.h.enemies[token.x]
	if not e.alive or e.generation!=token.y or e.stagger07<=0. or e.key=="SKUL":return false
	if m.fight.duel56.blocked(e) or not is_instance_valid(e.node):return false
	return route(m,at,e)

func speed(m:Node)->float:
	if not active():return 1.
	return clampf(1.25+m.impact*.43,1.32,2.18)

# Prefer a neighbouring target in the current pan direction. If a column
# occludes that path, retrace the previous swept approach to the common origin.
func transition(m:Node)->void:
	var h:Node=m.h
	var eye:Camera3D=h.eye
	origin=h.player.global_position
	goal=origin
	yaw=h.player.rotation.y
	pitch=eye.rotation.x
	roll=eye.rotation.z
	shift=Vector2(eye.h_offset,eye.v_offset)
	fov=eye.fov
	next=Vector2i(-1,-1)
	aim=home
	var cost:=INF
	var found:=false
	for i in range(pending.size()-1,-1,-1):
		var token:=pending[i]
		var at:=origin
		if not valid(m,token,origin):
			if not valid(m,token,anchor):
				pending.remove_at(i)
				continue
			at=anchor
		var point:Vector3=m.fight.arsenal.centre(h.enemies[token.x])
		var gap:Vector3=point-(eye.global_position+at-origin)
		var heading:=atan2(-gap.x,-gap.z)
		var turn:=absf(wrapf(heading-yaw,-PI,PI))
		var height:=asin(clampf(gap.normalized().y,-1.,1.))
		var score:=turn+absf(height-pitch)*.52+gap.length()*.15+origin.distance_to(at)*.34
		if score>=cost:continue
		cost=score
		next=token
		goal=at
		aim=Vector3(heading,height,lerpf(fov,74.,.72))
		found=true
	if found:pending.erase(next)
	arc=wrapf(aim.x-yaw,-PI,PI)
	# FOV and roll are also sampled, including the last authored recoil.
	duration=maxf(.14+absf(arc)*.078,.075+goal.distance_to(origin)/20.)
	if age10>=0.:carry10=minf(carry10,age10+duration*.46)
	elapsed=0.
	blend=0.
	crossing=true

func step(m:Node,dt:float)->void:
	var h:Node=m.h
	var eye:Camera3D=h.eye
	elapsed+=dt
	blend=smoothstep(0.,duration,elapsed)
	var sweep:=sin(blend*PI)
	if goal!=origin:
		var step:Vector3=origin.lerp(goal,blend)-h.player.global_position
		var col:KinematicCollision3D=h.player.move_and_collide(step.limit_length(dt*31.))
		if col and col.get_normal().y>.65:h.player.move_and_collide(col.get_remainder().slide(col.get_normal()))
	h.player.rotation.y=yaw+arc*blend
	eye.rotation.x=lerpf(pitch,aim.y,blend)-.033*sweep
	eye.rotation.z=lerpf(roll,0.,blend)-clampf(arc,-1.,1.)*.053*sweep
	eye.h_offset=shift.x*(1.-blend)
	eye.v_offset=shift.y*(1.-blend)-.023*sweep
	eye.fov=lerpf(fov,aim.z,blend)+4.2*sweep
	if elapsed<duration:return
	crossing=false
	if next.x<0:
		m.cancel()
		return
	if valid(m,next,h.player.global_position) and m.continue58(next.x):return
	age10=-1.
	# A door closed or an actor disappeared during the turn. No reward,
	# no retries of this generation, and a smooth exit even with no targets.
	transition(m)

func bridge_hands(m:Node)->void:
	var hand=m.hands
	hand.clear()
	if next.x<0 or not hand.grip:return
	var view:Vector2=hand.a.get_viewport_rect().size
	var side:=1. if arc>=0. else -1.
	var sweep:=sin(blend*PI)
	hand.px=view.y/800.
	hand.focal=view*.5
	hand.pulse=sweep*.17
	hand.out=0.
	hand.grasp(side,Vector2(side*(280.-blend*185.),482.-206.*sweep),-.29+.52*blend,3.2+.49*sweep)

func hud(ui:Control)->void:
	if not active():return
	var x:=ui.size.x*.5
	var y:=maxf(44.,ui.size.y*.102)
	var index:=mini(total,done+int(not crossing and not ui.c.moves.inflicted))
	var title:=Lex.t("chain58.count")%[index,total]
	var w:float=ui.FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	ui.strip(x-w*.5-17.,y-20.,w+26.,29.,Color("160e0fbc"))
	ui.txt(title,x,y,18,Color("ffdf99"),1)
	ui.bar(x-w*.5,y+7.,w,float(done)/total,ui.GOLD,mini(total,12))

