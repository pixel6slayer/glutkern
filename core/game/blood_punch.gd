extends RefCounted
# One rising edge commits at most one contact. No tween, animation event
# or deferred timer can spend a second pip or target a recycled actor.
const Book=preload("res://glory49/book.gd")
const REACH=5.30
const CHAIN_REACH=11.20
const IMPACT=.105
const TONES=[Color("ff6632"),Color("67e7ff"),Color("ff933f"),Color("dea4ff"),Color("ffb331")]
# contact, recovery end, direct force, lateral and vertical contact in body space
const MOVES=[
 [[IMPACT,.29,3,0.,0.]],
 [[.166,.415,44,.16,.13],[.20,.475,53,-.19,.01],[.25,.57,76,.07,-.18],[.31,.68,112,-.04,.31]],
 [[.28,.67,78,-.2,.09],[.32,.742,96,.2,-.08],[.375,.86,121,.04,.32]],
 [[.418,.94,425,0.,.1],[.37,.85,425,-.15,-.03]],
 [[.209,.964,29,-.16,-.16]]]
const REACTION=[[],
	[Vector3(-.085,.02,.155),Vector3(.108,.03,.17),Vector3(-.02,.135,.215),Vector3(-.08,.16,.24)],
	[Vector3(-.16,.035,.23),Vector3(.165,.065,.235),Vector3(-.05,.10,.26)],
	[Vector3(-.028,.17,.285),Vector3(.13,.135,.26)],
	[Vector3(.042,.014,.093)]]
const SWING=["dash","fx52_air","fx52_chain","fx52_rise","saw"]
const IMPACTS=[["strike"],["fx52_jab","fx52_cross","fx52_lift","fx52_drive"],["fx52_shear","fx52_rake","fx52_break"],["fx52_quake","fx52_fall"],["strike"]]
var age:=-1.
var charged:=false
var connected:=false
var tether:Dictionary={}
const Impulse=preload("res://melee52/impulse.gd")
var impulse:=Impulse.new()
# Independent of the deliberately shorter execution token (link55).
var follow:Dictionary={}
var follow_time:=0.
var following:=false
var grounded_pull:=false
var tooth_contact:=-1.
var reserved8:=false

var counter51:=false
var style:=0
var rank50:=0
var impact_time:=IMPACT
var end_time:=.39
var next:=0
var strikes:=0
var epicentre:=Vector3.ZERO
var force:=0
var last_point:=Vector3.ZERO
var rings:Array[MeshInstance3D]=[]
var pose:=preload("res://strike.gd").new()
var chain:=0
var chain_left:=0.
var queued:=false
var queued57:=0
var pull57:=0.
var tool57:=0
var deferred57:=0
var ticket57:Dictionary={}
var remaining57:=0.
var extra:=false
var finisher:=false
# Only the uninterrupted direct execution uses the final swing's visual
# track. Damage, chain index, tier and loot stay on the original action.
var breaker10:=-1
var electric:=false
var landed:=false
var confirmed:=0
var link_generation:=-1
var link_weapon:=0
var link_time:=0.
var teeth:=0
var slices:=0
var budget55:=0
const TOOTH_INTERVAL=.107
const COAST=.22

func remember8(c:Node,e:Dictionary)->void:
	follow=c.arsenal.make_target(e)
	follow_time=end_time-age+(.86 if style==1 else .78)

func valid8(c:Node)->bool:
	if follow_time<=0. or not c.arsenal.can_see(follow,.70,REACH+.001):return false
	var id:int=follow.unit.id
	return id>=0 and id<c.h.enemies.size() and is_same(c.h.enemies[id],follow.unit)

func forget8()->void:
	follow={}
	follow_time=0.
	chain=0
	chain_left=0.

func unlink55()->void:
	link_generation=-1
	link_weapon=0
	link_time=0.

func transition55(c:Node,e:Dictionary)->int:
	if link_time<=0. or link_weapon!=c.kit50.path or e.generation!=link_generation:return 0
	if not active() and chain_left<=0.:return 0
	if active() and (not landed or tether.is_empty() or tether.generation!=link_generation):return 0
	return link_weapon

func link55(e:Dictionary)->void:
	link_generation=e.generation
	link_weapon=style
	link_time=maxf(end_time-age+.045,.35)


func active()->bool:return age>=0.
func recovering()->bool:return active() and age>=impact_time+.018

func reset_chain()->void:
	unlink55()
	forget8()
	queued=false
	reserved8=false
	queued57=0
	deferred57=0
	ticket57={}

func clear()->void:
	breaker10=-1
	impulse.clear()
	following=false
	grounded_pull=false
	for ring in rings:
		if is_instance_valid(ring):ring.queue_free()
	rings.clear()
	age=-1.
	counter51=false
	queued=false
	reserved8=false
	queued57=0
	deferred57=0
	ticket57={}
	tether={}
	connected=false

static func fodder57(e:Dictionary)->bool:
	return e.key!="SKUL" and Book.CAST.has(e.key) and Book.CAST[e.key][0]==0

# Only a paid secondary saw can select a separate live victim while a
# Glory Kill is highlighted. Keep the actual reach, cone and capsule checks.
func saw_target10(c:Node)->Dictionary:
	if c.rules6!=null or c.kit50.slots[1]!=4 or c.kit50.stock[4]<1.:return {}
	var eye:Camera3D=c.h.eye
	var best:Dictionary={}
	var score:=INF
	for e in c.h.enemies:
		if not e.alive or e.stagger07>0. or e.paid57 or e.key=="SKUL" or c.duel56.blocked(e):continue
		var gap:Vector3=c.arsenal.centre(e)-eye.global_position
		var dist:=gap.length()
		if dist<.15 or dist>=REACH+.001:continue
		var facing:float=-eye.global_basis.z.dot(gap/dist)
		var rank:=1.-facing+dist*.00058+(0. if fodder57(e) else 1.)
		if facing<.70 or rank>=score or not c.moves.chain58.route(c.moves,c.h.player.global_position,e):continue
		score=rank
		best=c.arsenal.make_target(e)
	return best

# A follow-up made during wind-up owns its weapon until the next legal
# contact. It cannot change the active rig or inherit another weapon's chain.
func request57(c:Node,w:int,hook:Dictionary={})->void:
	if c.ended!=0 or c.moves.active() or c.h.ledge.active or c.h.transit.active or c.h.inspect_open or c.bfg_time>=0.:return
	if w<=0 or w not in c.kit50.slots:return
	if active():
		queued=true
		queued57=w
		# A dry press can still take a valid Glory Kill. It cannot bank
		# an attack against a pip which only recharges after that press.
		var due:=int(charged and not landed and not extra)
		reserved8=w!=tool57 or c.kit50.count()>due or (not extra and c.kit50.bonus())
		if w==tool57 and (landed or age>=impact_time):execute54(c)
		return
	var t:Dictionary=hook if not hook.is_empty() else c.saw.counter_target(c)
	if w==4 and hook.is_empty() and c.kit50.slots[1]==4 and c.moves.eligible()>=0:
		var other:=saw_target10(c)
		if not other.is_empty():t=other
	if t.is_empty():
		var waiting:Dictionary=c.saw.pending_target57(c)
		if not waiting.is_empty():
			deferred57=w
			ticket57=waiting
			remaining57=.94 if waiting.unit.rush>0. or waiting.unit.dive>0. else .52
			return
	if not c.kit50.use57(c,w):return
	# A single staggered victim is always free. A hook keeps its target.
	if execute54(c,t.unit.id if not t.is_empty() else -1):return
	if t.is_empty() and c.kit50.usable() and valid8(c):t=follow
	if t.is_empty():t=c.arsenal.target(REACH+.001,.70)
	begin(c,t)

func execute54(c:Node,only:=-1)->bool:
	if c.h.ledge.active or c.h.transit.active or c.h.inspect_open or c.bfg_time>=0.:return false
	var id:int=c.moves.eligible(only)
	if id<0:return false
	var w:=transition55(c,c.h.enemies[id])
	if not c.moves.begin_close_action(id,-1,w):return false
	clear()
	reset_chain()
	return true

# Sweep the character capsule and separately respect sprite torso radii.
func approach54(c:Node,dt:float)->bool:
	if not c.arsenal.active(tether):return false
	var h:Node=c.h
	var p:Vector3=h.player.position
	var dest:Vector3=c.arsenal.centre(tether.unit)
	var gap:Vector3=dest-h.eye.global_position
	if gap.length()>REACH+.72 or c.cast_segment(h.eye.global_position,dest,false).wall:return false
	# Meet the retreating actor, never push it another full reach each tick.
	if counter51 and tether.unit.recoil51>0.:
		# Once a riposte is committed, resolve recoil on the motor clock.
		c.saw.recoil(c,tether.unit,minf(dt,float(tether.unit.recoil51)))
		dest=c.arsenal.centre(tether.unit)
		gap=dest-h.eye.global_position
		if tether.unit.recoil51>.045 and age+pull57<.08:return false
	var stop:=maxf(1.37,h.crowd.radius(tether.unit)+.43)
	var horizontal:Vector3=h.crowd.flat(gap)
	var step:=horizontal.limit_length(maxf(0.,horizontal.length()-stop))
	if absf(gap.y)>1.1:step.y=gap.y-signf(gap.y)*1.1
	# Follow the same actor with a readable second drive. Keep the end of
	# the draw free to meet a moving target, still under the A4 speed cap.
	var speed:=32.
	if following:
		var t:=clampf(age/impact_time,0.,1.)
		var remaining:=maxf(dt,impact_time*.78-age)
		var acceleration:=lerpf(.64,1.58,smoothstep(.0,.68,t))
		speed=clampf(step.length()*acceleration/remaining,3.,32.)
	step=step.limit_length(dt*speed)
	var along:Vector3=h.crowd.flat(step).normalized()
	for e in h.enemies:
		if not e.alive or is_same(e,tether.unit) or not h.crowd.overlap(e,p.y,p.y+1.72):continue
		var d:Vector3=h.crowd.flat(e.node.position-p)
		var ahead:=d.dot(along)
		if ahead<=0.:continue
		var radius:float=h.crowd.radius(e)+h.crowd.PLAYER
		var chord:=radius*radius-(d-along*ahead).length_squared()
		if chord>0.:step=step.limit_length(maxf(0.,ahead-sqrt(chord)-.01))
	if following and grounded_pull and not Impulse.supported(h,step):return false
	var collision:KinematicCollision3D=h.player.move_and_collide(step)
	if collision and collision.get_normal().y>.64:
		h.player.move_and_collide(collision.get_remainder().slide(collision.get_normal()))
	var aim:Vector3=dest-h.eye.global_position
	if aim.length()>.1:
		h.eye.rotation.x=move_toward(h.eye.rotation.x,asin(clampf(aim.normalized().y,-1.,1.)),dt*1.6)
	return h.crowd.flat(aim).length()<=stop+.21 and absf(aim.y)<=1.58

func begin(c:Node,locked:Dictionary={})->void:
	if c.ended!=0 or c.moves.active() or c.h.ledge.active or c.h.transit.active or c.h.inspect_open or c.bfg_time>=0.:return
	if active():
		if locked.is_empty():queued=true
		return
	var k=c.kit50
	tether=locked if not locked.is_empty() else c.saw.counter_target(c)
	if tether.is_empty() and k.usable() and valid8(c):tether=follow
	following=k.usable() and not tether.is_empty() and not follow.is_empty() and tether.generation==follow.generation and valid8(c)
	grounded_pull=following and Impulse.supported(c.h,Vector3.ZERO)
	if not following:forget8()
	counter51=not tether.is_empty() and c.arsenal.active(c.saw.counter) and c.saw.counter.generation==tether.generation
	tool57=k.path
	k.last57=tool57
	pull57=0.
	if tether.is_empty():tether=c.arsenal.target(REACH+.001,.70)
	# Riposte is a timed heavy attack, never a stored fodder charge.
	var execution:=not tether.is_empty() and fodder57(tether.unit)
	charged=k.count()>0 if execution else k.usable()
	if k.path!=0 and not charged and not counter51:
		k.empty=.31
		reset_chain()
	if counter51:
		c.saw.counter={}
		c.saw.counter_time=0.
	unlink55()
	style=k.path if charged else 0
	rank50=k.tier if charged else 0
	extra=style==3 and not execution and k.bonus()
	next=chain if chain_left>0. else 0
	if style==4:next=0
	elif style==3:next=int(extra)
	elif style==0 or (next>=3 and (style!=1 or k.encore<=0.)):next=0
	finisher=style==1 and (next==3 or (next==2 and k.encore<=0.))
	if style==0:reset_chain()
	var move:Array=MOVES[style][next]
	impact_time=move[0]
	end_time=move[1]
	breaker10=-1
	if execution and style in [1,2,3] and c.rules6==null:
		breaker10=[-1,3,2,0][style]
		impact_time=[0.,.26,.347,.418][style]
		end_time=impact_time+[0.,.275,.36,.404][style]
	force=move[2]
	tooth_contact=-1.
	slices=0
	budget55=3
	if style==4:
		teeth=6 if rank50>=2 else 4
		end_time=impact_time+(teeth-1)*TOOTH_INTERVAL+COAST
	if style==1:
		if finisher and rank50>=1:force+=48
		if k.fist_rank(c)>=2:force=roundi(force*1.22)
	age=0.
	strikes=0
	connected=false
	electric=false
	landed=false
	c.beep(SWING[style])

func tick(c:Node,dt:float)->void:
	link_time=maxf(0.,link_time-dt)
	if follow_time>0.:
		follow_time=maxf(0.,follow_time-dt)
		if follow_time==0.:forget8()
	if chain_left>0.:
		chain_left=maxf(0.,chain_left-dt)
		if chain_left==0.:chain=0
	if deferred57>0:
		remaining57-=dt
		if remaining57<=0. or not c.arsenal.active(ticket57) or c.moves.active() or c.ended!=0 or c.moves.dash_time>0.:
			deferred57=0
			ticket57={}
		elif c.arsenal.active(c.saw.counter) and c.saw.counter.generation==ticket57.generation:
			var w:=deferred57
			deferred57=0
			ticket57={}
			request57(c,w)
	if not active():return
	if c.ended<0 or c.moves.active() or c.h.ledge.active or c.h.transit.active:
		clear()
		reset_chain()
		return
	if queued and queued57 in [0,tool57] and landed and execute54(c):return
	impulse.tick(c,dt)
	var ready:=true
	if age<impact_time and not tether.is_empty():ready=approach54(c,dt)
	var before:=age
	age+=dt
	if before<impact_time and age>=impact_time and not ready and pull57<.184 and c.arsenal.active(tether):
		pull57+=dt
		age=impact_time-.0001
		return
	if before<impact_time and age>=impact_time and c.ended==0:
		if ready:impact(c)
		else:reset_chain()
	if style==4 and landed:
		while slices<teeth and age>=impact_time+slices*TOOTH_INTERVAL:
			if not in_reach(c,.68) or c.kit50.path!=4 or tether.unit.stagger07>0. or c.moves.dash_time>0.:
				slices=teeth
				break
			if c.h.eye.global_position.distance_to(c.arsenal.centre(tether.unit))>2.55 or not cut55(c,tether.unit):
				slices=teeth
				break
		if queued and queued57 in [0,tool57] and landed and execute54(c):return
	for i in rings.size():
		var ring:=rings[i]
		var f:=clampf((age-impact_time-i*.022)/.24,0.,1.)
		var r:=.11+(1.-pow(1.-f,2.))*(3.46 if i==0 else 2.76)
		ring.scale=Vector3(r,.55+f,r)
		ring.visible=f>0. and f<1.
		ring.material_override.albedo_color.a=.9*(1.-f*f)
	# A buffered strike may leave recovery after the contact has been shown.
	# Let the saw finish its last tooth and preserve both mace recoveries.
	var linked:=queued and reserved8 and landed and queued57 in [0,tool57]
	var until:=end_time
	if linked and style==1 and not finisher:until=impact_time+.166+.032*next
	if linked and style==2 and next<2:until=impact_time+.265+.054*next
	if linked and style==4 and slices>=teeth:until=end_time-.084
	if age>=until:
		var repeat:=queued
		var next_tool:=queued57 if queued57>0 else tool57
		# A same-slot buffer belongs to this life, never to the nearest
		# replacement or to a dry lunge. GK was checked above, even at 0 pips.
		var same:=next_tool==tool57
		if repeat and same and (not reserved8 or not landed or not c.kit50.usable() or not valid8(c)):repeat=false
		clear()
		if repeat:
			if same:begin(c,follow)
			else:request57(c,next_tool)

func in_reach(c:Node,cone:float)->bool:
	if not c.arsenal.active(tether):return false
	if not counter51:
		var delta:Vector3=c.arsenal.centre(tether.unit)-c.h.eye.global_position
		var facing:Vector3=-c.h.eye.global_basis.z
		return delta.length()<=REACH+.001 and (facing.dot(delta.normalized())>cone or (delta.length()<2.28 and facing.dot(delta.normalized())>.29)) and not c.cast_segment(c.h.eye.global_position,c.arsenal.centre(tether.unit),false).wall
	var eye:Vector3=c.h.eye.global_position
	var p:Vector3=c.arsenal.centre(tether.unit)
	return c.saw.facing(c,p) and eye.distance_to(p)<=REACH and not c.cast_segment(eye,p,false).wall

func metal_multiplier()->int:
	if style!=2:return 1
	return 4 if rank50>=3 else 2

func impact(c:Node)->void:
	if tether.is_empty() or not in_reach(c,.69):
		reset_chain()
		return
	var h:Node=c.h
	var eye:Vector3=h.eye.global_position
	var basis:Basis=h.eye.global_basis
	var target:Dictionary=tether.unit
	# The impact footprint is instantaneous. A Pain Elemental can spawn a
	# new actor inside damage(), possibly into a free slot later in the loop.
	var generation_at_contact:int=c.generation
	var move:Array=MOVES[style][next]
	epicentre=c.arsenal.centre(target)
	last_point=epicentre+(basis.x*float(move[3])+Vector3.UP*float(move[4]))*float(target.size)
	if c.cast_segment(eye,last_point,false).wall:last_point=epicentre
	connected=true
	strikes=1
	if target.stagger07>0. and execute54(c,target.id):return
	if charged and fodder57(target) and tool57>0 and tool57==c.kit50.path:
		if c.moves.begin_close_action(target.id,-1,tool57,true):
			style=tool57
			rank50=c.kit50.tier
			pay55(c,target,true)
			if charged and style==2 and rank50>=2 and target.frozen<=0. and target.fire<=0.:
				c.loot58.direct(c,last_point,1,14 if rank50>=4 else 10)
				target.wounds.ignite(target,h.eye.global_position,last_point)
			if charged and style==3 and rank50>=1:c.moves.plan.reap57=true
			# Commit once at the paid contact. No second approach, damage
			# delay or second wind-up between this rig and the finish pose.
			if style!=4:c.moves.step_clip61(0.)
			confirmed+=1
			clear()
			reset_chain()
			landed=true
			connected=true
		return
	if not charged:
		c.beep("strike")
		var before_hp:int=target.hp
		var before_plate:int=target.plate
		c.damage(target.id,3,"melee",last_point)
		if target.hp<before_hp or target.plate<before_plate:
			if target.alive:h.present_enemies8([target])
			impulse.start(c,target,eye,0,0,false,true)
			c.tempo53.accent(c.tempo53.JAB)
		return
	if style!=c.kit50.path or (not extra and not c.kit50.usable()):return
	if style==4:
		if cut55(c,target):
			landed=true
			c.kit50.spend(c,false)
			c.invuln=maxf(c.invuln,.085)
		else:
			c.beep("fx50_bounce")
			reset_chain()
		return
	var n:=force
	if style==3 and Book.CAST.get(target.key,[0])[0]>=2:n=roundi(n*.72)
	electric=style==1 and rank50>=3 and (next==0 or target.get("shock52",0.)>0.)
	if not hit(c,target,n,last_point,true):
		c.beep("fx50_bounce")
		reset_chain()
		return
	landed=true
	link55(target)
	remember8(c,target)
	c.tempo53.strike8(style,next,finisher)
	confirmed+=1
	c.kit50.spend(c,extra)
	if style==1 and next==3:c.kit50.encore=0.
	chain=next+1 if (style==1 and not finisher) or (style==2 and next<2) else 0
	chain_left=end_time-impact_time+(.86 if style==1 else .78) if chain else 0.
	var weight:float=[0.,.52+.17*next+(.36 if finisher else 0.),1.59+.24*next,2.34 if not extra else 2.14][style]
	c.kick=maxf(c.kick,weight)
	c.invuln=maxf(c.invuln,[0.,.072,.108,.19][style])
	c.beep(IMPACTS[style][next])
	if style in [1,2]:
		var heavy:=finisher or (style==2 and next==2)
		c.beep("fx61_drive" if heavy else ("fx61_knuckle" if style==1 else "fx61_links"))
		if heavy or next==1:c.splatter53.wave54(last_point,-basis.z,TONES[style],(2.42 if heavy else 1.15)+next*.21)
	var origin:=last_point.lerp(eye,.13)
	h.flash_world.pulse(origin,-basis.z,TONES[style],[0.,12.+next*4. if not finisher else 26.,23.+next*5.,39.][style],.15)
	if style==3 or finisher:
		shock(c,origin,basis)
		c.splatter53.wave54(last_point,Vector3.UP if style==3 else -basis.z,TONES[style],3.72 if style==3 else 2.2)
	elif style==2:c.splatter53.impact.wave(last_point,basis.y+basis.x*.46,TONES[2],1.22 if next<2 else 2.11)
	if electric:
		c.beep("fx50_arc")
		for i in 4:
			var a:=origin+basis.x*(i-1.5)*.11
			var b:=a+basis.x*(.12 if i%2 else -.11)+Vector3.UP*.15
			c.trace(a,b,TONES[1],.019)
			c.trace(b,a+Vector3.UP*.35,Color("d6ffff"),.013)
	if style==2 or style==3:
		for j in 9:
			var ember:Sprite3D=c.shot_fx.sprite("ember",origin,.011,TONES[style]*1.65)
			c.shot_fx.transient(ember,.16+.018*j,(basis.x*(j-4)*.24+basis.z*.27+Vector3.UP*(.2+.22*(j%3)))*5.,-.9)
	var reach:=0.
	var splash:=0
	if style==1 and finisher:
		reach=4.5 if c.kit50.fist_rank(c)>=3 else 3.55
		splash=64 if rank50>=1 else 42
	elif style==2:
		reach=3.5 if rank50>=4 else 2.25
		splash=32+next*9
	elif style==3:
		reach=5.6
		splash=230 if rank50>=2 else 148
	c.hit_time=.24
	if reach<=0.:return
	for e in h.enemies:
		if not e.alive or e.id==target.id or e.generation>generation_at_contact:continue
		var point:Vector3=c.arsenal.centre(e)
		if epicentre.distance_squared_to(point)>reach*reach:continue
		if c.cast_segment(epicentre,point,false).wall or c.cast_segment(eye,point,false).wall:continue
		var value:=splash
		if style==3 and e.key in ["BOS2","TROO","PROW"]:value=roundi(value*.64)
		hit(c,e,value,c.exposure(e,epicentre),false)

# A physical tooth has one rising edge, never one award per rendered frame.
# Target generation, sight and range are revalidated before every subsequent edge.
func cut55(c:Node,e:Dictionary)->bool:
	var basis:Basis=c.h.eye.global_basis
	var u:=float(slices)/float(teeth-1)
	epicentre=c.arsenal.centre(e)
	last_point=epicentre+(basis.x*(u-.5)*.49+Vector3.UP*(.33-u*.74))*float(e.size)
	# Near a door jamb the outer tooth may be behind cover even though
	# the chest is clear. Never use a blocked point for damage or sparks.
	if c.cast_segment(c.h.eye.global_position,last_point,false).wall:
		if c.cast_segment(c.h.eye.global_position,epicentre,false).wall:return false
		last_point=epicentre
	finisher=slices==teeth-1
	var serial:int=c.generation
	if not hit(c,e,force+(18 if finisher else 0),last_point,true):return false
	link55(e)
	slices+=1
	strikes=slices
	confirmed+=1
	if not e.alive:c.saws+=1
	c.kick=maxf(c.kick,.27+.056*slices if not finisher else .93)
	c.hit_time=.135
	remember8(c,e)
	tooth_contact=age
	c.tempo53.strike8(4,slices-1,finisher)
	if slices%2 or finisher:c.beep("strike" if finisher else "saw")
	else:c.beep("fx61_teeth")
	if finisher:
		c.beep("fx61_drive")
		c.splatter53.wave54(last_point,basis.z,TONES[4],2.17)
	c.h.flash_world.pulse(last_point,basis.z,TONES[4],12. if finisher else 6.,.074)
	c.splatter53.burst(c.splatter53.SPARK,last_point,basis.x+Vector3.UP,7,1.14,"",true)
	if rank50>=3 and (slices==2 or finisher):
		for other in c.h.enemies:
			if other.id==e.id or not other.alive or other.generation>serial:continue
			var p:Vector3=c.arsenal.centre(other)
			if p.distance_to(epicentre)>1.8 or p.distance_to(c.h.eye.global_position)>REACH:continue
			if c.cast_segment(epicentre,p,false).wall or c.cast_segment(c.h.eye.global_position,p,false).wall:continue
			if hit(c,other,22,p,false):
				if not other.alive:c.saws+=1
				break
	return true

func pay55(c:Node,e:Dictionary,direct:bool)->void:
	var h:Node=c.h
	# A resurrected actor or a boss pinned to its HP floor must not be farmable.
	var limit:=clampi(2+int(e.total)/18,4,256)
	var paid:int=e.get("yield55",0)
	if paid>=limit:return
	e.yield55=paid+1
	var pack:Array
	match style:
		1:pack=[1,4+int(rank50>=2),5+int(finisher),1]
		2:pack=[2,7+int(rank50>=2),9+rank50,1]
		3:pack=[14,48,80,10]
		4:pack=[3+int(rank50>=4) if slices==0 else 1, (10 if slices==0 else 4)+int(rank50>=4)*2, (16 if slices==0 else 6)+int(rank50>=4)*3,2 if slices==0 else int(slices%2==1)]
		_:return
	if not direct:pack=[1,2,2,0]
	var gained:=0
	var emitted:=0
	for i in 4:
		var allowed:bool=h.story.supply(i) if h.story.on() else (c.slot_unlocked(i) or (i==1 and c.slot_unlocked(7)) or (i==2 and c.slot_unlocked(6)))
		if not allowed:continue
		emitted+=pack[i]
		var amount:=mini(h.story.cap(i)-c.ammo[i],pack[i])
		if amount>0:
			c.ammo[i]+=amount
			gained+=amount
	if gained>0:c.kit50.loot_flash=.34
	c.loot58.stream(c,c.arsenal.centre(e),2,emitted,gained)

func hit(c:Node,e:Dictionary,n:int,point:Vector3,direct:bool)->bool:
	var hp:int=e.hp
	var plate:int=e.plate
	var jolt:bool=e.get("shock52",0.)>0.
	if jolt and e.get("volt61",0.)<=0.:n=roundi(n*1.30)
	var flame:bool=style==2 and rank50>=2 and (direct or rank50>=4) and e.frozen<=0.
	var element:=4 if flame else (5 if jolt or (electric and direct) else style)
	e.hit52={"style":style,"step":next,"kind":element,"major":finisher or style==3 or (style==2 and next==2),"splash":not direct}
	# Reuse the wound compositor's integer growth, never replace an
	# existing cut. Arc and impact point remain weapon/step specific.
	if direct:e.hit52.extra55=[0,mini(2,next),1+next,3-next,(2 if finisher else 0)][style]
	c.damage(e.id,n,"punch",point,0,Vector3.ZERO if direct else point-epicentre)
	e.erase("hit52")
	if hp<=e.hp and plate<=e.plate:return false
	if direct or budget55>0:
		pay55(c,e,direct)
		if not direct:budget55-=1
	if style==2 and rank50>=3 and plate>e.plate:c.loot58.direct(c,point,1,8 if direct else 4)
	if flame:
		if direct or e.fire<=0.:c.loot58.direct(c,point,1,(14 if rank50>=4 else 10) if direct else 4)
		if e.alive:
			e.fire=maxf(e.fire,2.3)
			e.wounds.ignite(e,c.h.eye.global_position,point)
			c.shot_fx.anim("FIRE","ABCDEFG",point,.024,.17)
	if not e.alive:
		return true
	# Keep the original secondary sprite reaction over the physical blow.
	impulse.start(c,e,c.h.eye.global_position if direct else epicentre,style,slices if style==4 else next,finisher,direct)
	if e.frozen<=0. and not e.pinned50:
		var reaction:Vector3=REACTION[style][next]
		var strength:float=(1. if direct else .52)*(.49 if e.kind==4 or e.plate>0 else 1.)
		if direct:
			strength*=1.24+.12*next+.25*float(finisher)
			if style==4:
				reaction.x*=(-1. if slices%2 else 1.)*(1.+.21*slices)
				reaction.y*=2.6 if finisher else 1.
		e.reaction52=Vector3(reaction.x*strength,reaction.y*strength,reaction.z)
		e.reaction_time52=reaction.z
	if direct and style==1 and rank50>=3 and next==0 and e.frozen<=0.:
		e.shock52=2.2
		c.shot_fx.anim("PLSE","ABCDE",point,.026,.17)
	if not e.elite and e.plate<=0 and e.kind!=4 and e.frozen<=0. and not e.pinned50:
		c.falter53.apply(e,[0.,.23 if finisher else .115,.17,.42,.092][style])
	if direct:c.h.present_enemies8([e])
	return true

func offset()->Vector2:
	if not active() or not charged:return Vector2.ZERO
	var v:=age-impact_time
	# Small view recoil only after confirmed contact. The pull uses the true aim.
	var move:Array=MOVES[style][next]
	var mass:float=[0.,.54+.18*next,1.22+.15*next,1.85,.56][style]
	var recoil:=1.-smoothstep(.012,.205,v) if landed else 0.
	var draw:=sin(PI*smoothstep(-impact_time,0.,v))
	return Vector2(float(move[3])*.062,(-.014 if style==3 else float(move[4])*.041))*mass*(recoil-.32*draw)

func shock(c:Node,at:Vector3,basis:Basis)->void:
	for i in 2:
		var mesh:=TorusMesh.new()
		mesh.rings=32
		mesh.ring_segments=5
		mesh.inner_radius=.93 if i==0 else .96
		mesh.outer_radius=1.
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color=TONES[style] if i==0 else TONES[style].lightened(.38)
		mat.emission_enabled=true
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=2.4
		var m:=MeshInstance3D.new()
		m.mesh=mesh
		m.material_override=mat
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.shot_fx.add_child(m)
		m.global_transform=Transform3D(basis*Basis(Vector3.RIGHT,1.42 if i==0 else .48),at)
		rings.append(m)
	var n:=12 if c.h.web_build else 22
	for j in n:
		var a:=TAU*j/n
		var dir:=basis*Vector3(cos(a),sin(a),-.2-.15*(j%4))
		var ember:Sprite3D=c.shot_fx.sprite("ember",at,.009+.003*(j%3),Color(2.4,1.04,.26) if j%2 else Color(2.3,.32,.11))
		c.shot_fx.transient(ember,.16+.026*(j%5),dir*(6.+j%7),-.72)

var rig52:=preload("res://melee52/rig.gd").new()
func paint(ui:Control,c:Node,arms:Array[TextureRect])->void:
	if charged and style==4:
		var f:=smoothstep(.0,impact_time,age)*(1.-smoothstep(end_time-.158,end_time,age))
		var u:=clampf((age-impact_time)/(end_time-impact_time-COAST),0.,1.)
		var dest:=ui.size*.5
		if landed and not c.h.eye.is_position_behind(last_point):
			dest=c.h.eye.unproject_position(last_point).clamp(ui.size*Vector2(.33,.31),ui.size*Vector2(.67,.62))
		saw_pose(arms[0],ui,dest,age,u,f,true)
		return
	if charged:
		rig52.pose(self,ui,arms[0],c.rules6==null)
		return
	# Keep the unpowered fallback on the established right hand.
	pose.px=ui.size.y/800.
	var pull:=smoothstep(.012,impact_time,age)*(1.-smoothstep(impact_time+.013,end_time,age))
	var enter:=smoothstep(0.,.064,age)
	var knuckle:=ui.size*.5+Vector2(374.-275.*pull,542.-258.*enter-195.*pull+315.*smoothstep(.13,end_time,age))*pose.px
	pose.pulse=0.
	if c.moves.hands.forearm:pose.put(arms[0],c.moves.hands.forearm,Vector2(201,19),knuckle,3.8+1.47*pull,-1.,.41*enter-.56*pull)

func saw_pose(arm:TextureRect,ui:Control,dest:Vector2,t:float,u:float,f:float,cutting:=false)->void:
	var live:=f>.8
	var frame:="ABCD"[posmod(int(t*38.),2)+(2 if live else 0)]
	var tex:Texture2D=Doom.gfx("SAWG"+frame+"0")
	if tex==null:tex=Doom.gfx("SAWGA0")
	if tex==null:tex=ui.c.moves.hands.forearm
	if tex==null:return
	pose.px=ui.size.y/800.
	pose.pulse=.3*f
	# Outside this combat swing the original scripted saw executions
	# have their own poses. A missed tooth can never make a contact kick.
	var bite:=1.-smoothstep(0.,.042,fposmod(t-MOVES[4][0][0],TOOTH_INTERVAL))
	var tooth_kick:=Vector2(7.,-9.)
	if cutting:
		bite=(1.-smoothstep(0.,.063,t-tooth_contact)) if landed and tooth_contact>=0. else 0.
		tooth_kick=Vector2(8.,-10.)*(1.+.55*u+float(finisher)*.51)
	var jitter:=Vector2(sin(t*194.),cos(t*163.))*(3.+bite*3.)
	jitter+=Vector2(-39.,48.)*(u-.5)+tooth_kick*bite*f
	var at:=dest+(jitter+Vector2(94.,518.)*(1.-f))*pose.px
	var pivot:=Vector2(105.,7.) if live else Vector2(107.,5.)
	arm.self_modulate=Color.WHITE
	pose.put(arm,tex,pivot,at.round(),5.3+.74*f,1.,-.51+.63*u+sin(t*122.)*.019)
