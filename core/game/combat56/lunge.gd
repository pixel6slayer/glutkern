extends RefCounted
## One wind clock for the committed step, visible pose and hit. The two
## long charges share steering and terrain sweeps but keep their weak spots.
const Recovery=preload("res://flow53/recovery4.gd")
const Approach=preload("res://flow53/approach.gd")
const Terrain=preload("res://terrain41.gd")
# start radius, peak m/s, plant fraction, early turn deg/s, lock seconds,
# planted contact range, half arc cosine, lift in metres at mid stride
const PROFILE={
 "POSS":[3.50,13.,.32,174.,.132,1.58,.44,0.],
 "SPOS":[3.94,15.,.26,212.,.117,1.62,.45,.06],
 "CPOS":[3.60,12.,.32,156.,.14,1.74,.37,0.],
 "TROO":[4.92,19.,.26,254.,.121,1.72,.35,.17],
 "SKUL":[7.62,25.,.19,184.,.12,1.68,.55,.09],
 "GRGL":[5.86,21.,.19,233.,.12,1.61,.39,.19],
 "MEZB":[3.86,14.,.28,188.,.14,1.67,.43,0.],
 "DRON":[3.82,14.,.25,187.,.124,1.56,.36,.09],
 "SARG":[3.35,15.,.21,126.,.155,1.65,.47,.04],
 "BOS2":[3.35,16.,.24,182.,.126,1.83,.39,.21],
 "SKEL":[5.45,19.,.21,264.,.123,1.90,.32,.11],
 "HEAD":[4.77,17.,.25,169.,.13,1.87,.42,.06],
 "FATT":[4.22,12.,.31,140.,.165,2.1,.29,0.],
 "BSPI":[4.83,17.,.24,224.,.124,2.0,.38,.07],
 "PAIN":[4.67,15.,.28,140.,.146,2.08,.41,.06],
 "WHIP":[6.28,22.,.21,269.,.115,2.27,.26,.12],
 "PROW":[5.72,24.,.20,294.,.113,1.72,.34,.34],
 "CANT":[4.41,15.,.26,213.,.136,1.86,.42,.09],
 "BOSS":[5.12,20.,.23,243.,.13,2.08,.33,.32],
 "WARD":[7.52,25.,.21,302.,.134,2.12,.34,.31],
 "HUNT":[5.77,19.,.24,235.,.147,2.10,.28,.12],
 "IRON":[5.86,16.,.31,172.,.166,2.34,.23,.26],
 "VILE":[4.40,16.,.23,220.,.14,1.7,.34,.05],
 "CYMA":[4.98,14.,.32,142.,.165,2.26,.25,0.],
 "VIGI":[4.45,14.,.24,181.,.146,2.1,.32,.07],
 "CYBR":[5.33,15.,.29,156.,.17,2.3,.27,.12],
 "SPID":[5.15,15.,.30,136.,.15,2.46,.25,0.],
 "REGN":[5.46,17.,.29,196.,.15,2.18,.32,.13]}
const CUT=[5.32,23.,.18,328.,.109,1.98,.23,.05]
const CHARGE={"SARG":[62.,.165,13.7,1.18],"BOS2":[129.,.134,11.85,1.64]}
const WARN=.285

static func spawn(e:Dictionary)->void:
	e.step56=PROFILE.get(e.key,PROFILE.TROO)
	e.dir56=Vector3.ZERO
	e.lock56=false
	e.hop56=0.
	e.travel56=0.
	e.left56=0.
	e.phase56=0.
	e.end_pose56=""

static func eligible(c:Node,e:Dictionary)->bool:
	var d:Vector3=c.h.player.position-e.node.position
	var r:float=PROFILE.get(e.key,PROFILE.TROO)[0]
	if d.x*d.x+d.z*d.z>r*r or absf(d.y)>2.02:return false
	if not Approach.body_lane(c,e):return false
	if e.key=="WARD" and e.immune56>0.:return false
	var center:Vector3=c.arsenal.centre(e)
	var eye:Vector3=c.h.eye.global_position
	return absf(eye.y-center.y)<1.76 and not c.cast_segment(center,eye,false).wall

static func start(c:Node,e:Dictionary,dir:Vector3)->void:
	var d:Vector3=c.h.crowd.flat(c.h.player.position-e.node.position)
	var dist:=d.length()
	e.step56=PROFILE.get(e.key,PROFILE.TROO)
	if e.key=="WARD":
		var fast:bool=dist<=CUT[0] and (dist<2.35 if e.combo56==0 else not e.fast56)
		e.fast56=fast
		e.step56=CUT if fast else PROFILE.WARD
		e.spell="riposte" if fast else "duel"
		e.cast_time=.387 if fast else .564
		e.combo56=(e.combo56+1)%3
		e.ranged56=0
		c.beep("SKEPCH")
	var row:Array=e.step56
	e.dir56=dir if dir.length_squared()>.1 else Vector3.FORWARD
	e.lock56=false
	e.hop56=0.
	e.travel56=0.
	e.phase56=0.
	e.end_pose56=""
	e.left56=0.
	# Integral of the drive curve. Long reaches pay for their extra travel
	# in wind time instead of acquiring an unbounded last-frame velocity.
	var travel:=maxf(0.,dist-stop(c,e))
	e.budget56=travel+1.01
	e.blocked57=false
	var minimum:float=travel/(row[1]*.77*(1.-row[2]))
	e.cast_time=maxf(maxf(e.cast_time,minimum+.028),Approach.Cue.window(e))
	e.firing=0.

# Measure how much distance the player added after a charge was
# committed. Only retreating targets require this additional acceleration.
static func speed57(e:Dictionary,dist:float)->float:
	var travel:float=e.travel56 if e.rush>0. else 0.
	var away:float=maxf(0.,dist+travel-e.get("start57",dist))
	return CHARGE[e.key][2]+minf(8.5,away*3.1)

static func stop(c:Node,e:Dictionary)->float:
	return maxf(1.09,c.h.crowd.radius(e)+.45)

static func steer(dir:Vector3,aim:Vector3,rate:float,dt:float)->Vector3:
	if aim.length_squared()<.0001:return dir
	var yaw:=dir.signed_angle_to(aim,Vector3.UP)
	var limit:=deg_to_rad(rate)*dt
	return dir.rotated(Vector3.UP,clampf(yaw,-limit,limit)).normalized()

# Plant, accelerate, then drive through contact. The pose follows the same
# curve as the physical sweep, not the current walk cycle.
static func drive(t:float,row:Array)->float:
	var x:=clampf((t-row[2])/(1.-row[2]),0.,1.)
	return x*x/.92 if x<=.46 else x-.23

static func pose_time(e:Dictionary)->float:
	# Use early poses for anticipation. Advance cleanly into contact only
	# during the last part of the actual drive, even on a long step.
	var phase:float=e.phase56
	return .52*phase+.48*drive(phase,e.step56)/.77

static func predict(c:Node,e:Dictionary,contact:=false)->bool:
	var row:Array=e.step56
	var window:float=Approach.Cue.window(e)
	if not contact and (e.wind<=0. or e.wind>window or e.spent56 or Approach.Cue.early(e)):return false
	var d:Vector3=c.h.crowd.flat(c.h.player.position-e.node.position)
	var along:float=d.dot(e.dir56)
	var ahead:=0.
	if e.get("blocked57",false):return false
	if not contact:
		ahead=(.77-drive(e.phase56,row))*(row[1]+16.)*(1.-row[2])*e.cast_time
		ahead=minf(ahead,maxf(0.,along-stop(c,e)))
	if d.length_squared()>.01 and along<d.length()*row[6]:return false
	if (d-e.dir56*ahead).length_squared()>row[5]*row[5]:return false
	var center:Vector3=c.arsenal.centre(e)
	var eye:Vector3=c.h.eye.global_position
	# A rising strike catches a jumping player. Geometry still separates floors.
	if absf(eye.y-center.y)>3.36 or absf(e.node.position.y-c.h.player.position.y)>2.79:return false
	if not Approach.body_lane(c,e):return false
	return not c.cast_segment(center,eye,false).wall

static func sweep(c:Node,e:Dictionary,dir:Vector3,amount:float,dt:float)->bool:
	if amount<=.00001:return true
	var h:Node=c.h
	var n:Node3D=e.node
	var count:=maxi(1,ceili(amount/.193))
	var span:=amount/count
	for i in count:
		var old:=n.position
		var goal:=old+dir*span
		var next:=Terrain.fit(h,e,old,goal,dt/count)
		if h.arch.has_method("keep_in_arena"):next=h.arch.keep_in_arena(old,next,e.spawn)
		if h.stage_id==4 and not h.arch.has_method("reached"):next.z=maxf(-12.2,next.z)
		var step:=next-old
		if step.dot(dir)<span*.58 or h.crowd.flat(step).length_squared()>(span+.018)*(span+.018) or absf(step.y)>(.89 if h.second.active else .37):return false
		n.position=next
		e.travel56+=step.dot(dir)
		if h.second.active:
			h.arch.roster.cross(e,old,n)
			if not n.position.is_equal_approx(next):return false
	return true

static func swing(c:Node,e:Dictionary,dt:float)->void:
	var h:Node=c.h
	var row:Array=e.step56
	var gap:Vector3=h.crowd.flat(h.player.position-e.node.position)
	# Keep the original drive curve and contact pose. The additional
	# anticipation is before it, never a slow-down of a running lunge.
	if e.get("pre4",0.)>0.:
		var wait:=minf(dt,e.pre4)
		e.pre4=maxf(0.,e.pre4-wait)
		e.dir56=steer(e.dir56,gap.normalized(),row[3],wait)
		e.heading=atan2(e.dir56.x,e.dir56.z)
		# Take a walking step only for space the target actually gave up
		# during the new wind-up. Keep the planted drive and its speed cap.
		var added:=gap.dot(e.dir56)-stop(c,e)-(float(e.budget56)-1.01)
		if added>.001 and not e.blocked57 and not e.spent56:
			var prior:float=e.travel56
			if not sweep(c,e,e.dir56,minf(added,wait*h.WALK_SPEED),wait):e.blocked57=true
			e.travel56=prior
			gap=h.crowd.flat(h.player.position-e.node.position)
		dt-=wait
		if dt<=0.:return
	var remaining:float=maxf(0.,e.wind-dt)
	var next:float=1.-remaining/e.cast_time
	# The final plant lasts at most one short stride. Recompute the distance
	# from the live target, preserving both the drive curve and a speed cap.
	# Retreat adds catch-up speed only after the original stride is exceeded.
	if not e.lock56:
		if not e.spent56:
			var steer_time:=minf(dt,maxf(0.,e.wind-.035))
			e.dir56=steer(e.dir56,gap.normalized(),maxf(435.,row[3]),steer_time)
		e.lock56=remaining<=.035 or e.spent56
	e.left56=maxf(0.,gap.dot(e.dir56)-stop(c,e))
	e.heading=atan2(e.dir56.x,e.dir56.z)
	var extra:=clampf((e.travel56+e.left56-e.budget56+1.01)*10.,0.,16.)
	var span:float=(1.-row[2])*e.cast_time*(row[1]+extra)
	var done:=drive(e.phase56,row)
	var gain:float=drive(next,row)-done
	var amount:=minf(span*gain,e.left56*gain/maxf(.000001,.77-done))
	if e.blocked57 or e.spent56:amount=0.
	if not sweep(c,e,e.dir56,amount,dt):
		e.lock56=true
		e.blocked57=true
		e.left56=0.
	else:e.left56=maxf(0.,e.left56-amount)
	e.phase56=next
	e.wind=remaining
	var arc:float=sin(PI*clampf((next-row[2])/(1.-row[2]),0.,1.))
	e.hop56=row[7]*arc-.045*sin(minf(1.,next/row[2])*PI)
	if e.wind>0.:return
	e.hop56=0.
	var hit:bool=not e.spent56 and predict(c,e,true)
	e.end_pose56=e.spell
	e.attack_delay=e.brain53[4]*(.84 if e.elite else .68)
	if e.key=="WARD":
		e.attack_delay=[.79,.245,.37][e.combo56]
		e.side50=-e.side50
		if e.combo56==0:e.evade=.24
	e.pull53=.115
	e.firing=.155
	if hit:
		var power:int=18 if e.key=="IRON" and not e.plate else e.brain53[3]
		if e.key=="WARD" and e.spell=="duel":power=24
		var at:Vector3=c.arsenal.centre(e)
		if not c.saw.melee(c,e,power,at):
			c.splatter53.burst(c.splatter53.ASH,e.node.position+Vector3.UP*.13,Vector3.UP,8)
			c.splatter53.burst(c.splatter53.SPARK,at,h.eye.global_position-at,7)
			c.beep("SGTATK" if e.key=="SARG" else "CLAW")
	else:e.claim51=null
	Recovery.finish(e)
	e.press53=false
	e.close48=false
	e.lock48=false
	e.spell=""
