extends RefCounted
# Tactical choices are keyed only by actor and its current anatomy. The
# existing pursuit table supplies movement speeds and attack recovery.
const Recovery=preload("res://flow53/recovery4.gd")
const Lunge=preload("res://combat56/lunge.gd")
const Terrain=preload("res://terrain41.gd")
const Pursuit=preload("res://combat50/pursuit.gd")
enum { RIFLE, FLANK, HUNTER, BULWARK, CASTER, AIR, DUEL, CHARGE }
# role, contact radius, tell, power, recovery, lead (s), lateral goal,
# flight height, matching close animation
const ROLES={
"POSS":[RIFLE,2.13,.34,7,1.21,.06,.65,0.,"butt"],
"SPOS":[FLANK,2.21,.33,10,1.18,.13,.86,0.,"butt"],
"CPOS":[RIFLE,2.27,.39,10,1.43,.04,.48,0.,"butt"],
"TROO":[FLANK,2.56,.34,13,.98,.17,1.05,0.,"claw"],
"SKUL":[AIR,2.14,.30,10,.89,.24,.31,1.16,"bite"],
"GRGL":[AIR,2.45,.32,10,1.04,.18,1.23,1.83,"rake"],
"MEZB":[RIFLE,2.39,.36,10,1.19,.08,.54,0.,"maul"],
"DRON":[RIFLE,2.22,.33,9,1.23,.12,1.16,0.,"pulse"],
"SARG":[CHARGE,2.56,.33,21,.94,.04,.08,0.,"bite"],
"BOS2":[CHARGE,2.56,.315,21,.84,.21,.24,0.,"claw"],
"SKEL":[FLANK,2.56,.35,13,1.08,.24,1.24,0.,"hook"],
"HEAD":[AIR,2.55,.37,15,1.28,.13,.76,1.52,"bite"],
"FATT":[BULWARK,2.61,.43,19,1.32,.08,.43,0.,"bash"],
"BSPI":[FLANK,2.40,.34,21,1.12,.18,1.07,0.,"rake"],
"PAIN":[CASTER,2.48,.41,12,1.39,.05,.79,2.05,"bite"],
"WHIP":[HUNTER,3.12,.365,17,.89,.23,1.1,0.,"lash"],
"PROW":[HUNTER,2.42,.315,10,.84,.26,1.21,0.,"maul"],
"CANT":[CASTER,2.35,.38,12,1.42,.14,1.18,1.78,"ward"],
"BOSS":[HUNTER,2.56,.38,21,.99,.22,.46,0.,"claw"],
"WARD":[DUEL,3.0,.38,19,.91,.24,1.13,0.,"riposte"],
"HUNT":[DUEL,2.88,.41,19,1.18,.18,.84,1.04,"riposte"],
"IRON":[BULWARK,2.96,.48,24,1.19,.16,.37,0.,"hammer"],
"VILE":[CASTER,2.4,.375,14,1.33,.1,1.08,0.,"claw"],
"CYMA":[BULWARK,2.91,.46,21,1.29,.11,.44,0.,"crush"],
"VIGI":[CASTER,2.83,.43,17,1.26,.14,.81,0.,"pulse"],
"CYBR":[BULWARK,3.02,.475,21,1.31,.07,.29,0.,"stomp"],
"SPID":[BULWARK,2.93,.44,19,1.32,.06,.71,0.,"rake"],
"REGN":[CASTER,2.85,.45,18,1.3,.14,.94,1.42,"burst"]}
var probes:=0
var cursor:=0
var decision:=-1
var close_count:=0
var ranged_gap:=0.
var tick_id:=0
var cadence:=preload("res://flow53/cadence.gd").new()

func reset()->void:
	cadence.reset()
	cursor=0
	decision=-1
	close_count=0
	ranged_gap=0.
	tick_id=0

static func spawn(e:Dictionary)->void:
	Recovery.spawn(e)
	Lunge.spawn(e)
	e.brain53=ROLES.get(e.key,ROLES.TROO)
	e.probe53=0.
	e.sight53=true
	e.guide53=Vector3.ZERO
	e.sky53=INF
	e.wait53=0.
	e.queue53=false
	e.pull53=0.
	e.opens53=0
	e.ranged53=false
	e.side50=-1. if (e.generation+e.id*2)%2 else 1.

static func phase_change(e:Dictionary)->bool:
	return e.key=="REGN" and e.act40<1+int(e.hp<=e.total*.67)+int(e.hp<=e.total*.34)

func plan(c:Node,dt:float)->void:
	var h:Node=c.h
	decision=-1
	close_count=0
	tick_id+=1
	probes=6
	ranged_gap=maxf(0.,ranged_gap-dt)
	var occupied:=cadence.advance(h,dt)
	var best:=-INF
	var facing:Vector3=-h.eye.global_basis.z
	var count:int=h.enemies.size()
	var agents:=0
	for e in h.enemies:
		if not e.alive:continue
		agents+=1
		Recovery.advance(e,dt)
		e.queue53=false
		e.ranged53=false
		e.lane53=maxf(e.lane53-dt,0.)
		e.pull53=maxf(e.pull53-dt,0.)
		if e.stun48>0. or e.pinned50 or e.stagger07>0. or e.gulp>0. or e.frozen>0.:
			e.wait53=0.
			continue
		if e.lane53>0. or (e.wind>0. and e.close48):occupied=true
		if (e.dive>0. or e.commit50>0. or e.rush>0.) and e.node.position.distance_squared_to(h.player.position)<39.:occupied=true
		# After a falter, show preparation during the last part of the
		# recovery delay. Never move or strike before the old clock.
		var preview:float=Pursuit.Approach.Cue.TIMES[e.key][0] if e.approach!=null and e.guard53>0. else 0.
		if e.wind>0. or e.commit50>0. or e.rush>0. or e.recover50>0. or e.dive>0. or e.volley>0 or e.jet>0. or e.evade>0. or e.attack_delay>(dt+preview)/e.tempo50[6] or (e.key=="WARD" and e.exposed>0.) or phase_change(e):continue
		var gap:Vector3=e.node.position-h.player.position
		if not Recovery.available(e) or gap.length_squared()>63. or not Lunge.eligible(c,e):
			e.wait53=0.
			continue
		e.queue53=true
		e.wait53=minf(4.,e.wait53+dt)
		close_count+=1
		# Older requests beat position. Prefer a readable, forward approach
		# in a tie. Rotate the first slot when the group reforms.
		var score:float=e.wait53+facing.dot(gap.normalized())*.115-gap.length()*.042-.001*posmod(e.id-cursor,count)
		if score>best:
			best=score
			decision=e.id
	if occupied:decision=-1
	# Reserve the slot before iterating the actor pool. A long charge may
	# otherwise start earlier in the very tick won by a short lunge.
	cadence.reserved=occupied or decision>=0
	if decision>=0:cursor=posmod(decision+1,count)
	# Far shooters have a separate, very short spacing budget. Existing
	# casts, multi-shot volleys, charges and boss phases are never delayed.
	if agents<4:
		ranged_gap=0.
		return
	var accepted:=false
	for j in count:
		var e:Dictionary=h.enemies[(tick_id+j)%count]
		if not e.alive or e.queue53 or e.wind>0. or e.volley>0 or e.jet>0. or e.dive>0. or e.attack_delay>dt/e.tempo50[6] or e.stun48>0. or e.frozen>0. or e.stagger07>0. or e.pinned50 or e.gulp>0. or phase_change(e):continue
		if e.key in ["SARG","BOS2"] or e.node.position.distance_squared_to(h.player.position)>45.*45.:continue
		if ranged_gap<=0. and not accepted and e.sight53:accepted=true
		elif e.sight53:e.ranged53=true

static func start(c:Node,e:Dictionary,dir:Vector3)->void:
	if not Recovery.available(e):return
	Recovery.start(e)
	c.director53.cadence.book(c,e)
	var row:Array=e.brain53
	c.saw.Pattern.windup(e)
	e.press53=true
	e.queue53=false
	e.opens53+=1
	e.wait53=0.
	e.heading=atan2(dir.x,dir.z)
	e.spell="claw" if e.key=="IRON" and not e.plate else row[8]
	e.cast_time=row[2]+(.115 if dir.dot(c.h.eye.global_basis.z)<-.14 else 0.)
	Lunge.start(c,e,dir)
	e.wind=e.cast_time
	Pursuit.Approach.Cue.prepare(e)
	e.lane53=e.cast_time+.045+e.pre4
	e.aim=c.h.eye.global_position
	e.close48=true
	e.lock48=true
	e.pain=0.
	e.blocked=0.
	if e.spell=="hammer" or e.spell=="crush":
		c.encounters.warn(e.node.position,Color("ff9939"),row[1],e.wind+e.pre4)
		c.beep("SKEPCH")
	elif e.key=="SARG":c.beep("SGTATK")

static func swing(c:Node,e:Dictionary,dt:float)->void:
	Lunge.swing(c,e,dt)

# Check the firing lane periodically. If cover separates the actor from the
# player, compare traversable portals on both sides. Retain the winning side
# between queries. Terrain.fit still sweeps every physical move.
func survey(c:Node,e:Dictionary,dir:Vector3,dist:float,dt:float)->void:
	e.probe53-=dt
	if e.probe53>0. or probes<=0 or dist>55.:return
	probes-=1
	e.probe53=.15+.026*(e.id%5)+(.15 if dist>22. else 0.)
	var from:Vector3=c.arsenal.centre(e)
	var eye:Vector3=c.h.eye.global_position
	if Terrain.air(e):
		var base:Vector3=e.node.position+Vector3.UP*.075
		var roof:Dictionary=c.h.footing.ray(base,base+Vector3.UP*5.2)
		e.sky53=roof.position.y-c.h.crowd.height(e)-.10 if not roof.is_empty() and roof.normal.y<-.58 else INF
	var line:Dictionary=c.cast_segment(from,eye,false)
	e.sight53=not line.wall
	if e.sight53 and e.flank50<.16:
		e.guide53=Vector3.ZERO
		return
	if probes<=0:
		e.probe53=.05
		return
	probes-=1
	var best:=-INF
	var v:=Vector3.ZERO
	var side:=Vector3(-dir.z,0.,dir.x)
	for factor:float in [1.,-1.,.53,-.53]:
		var aim:Vector3=(side*factor+dir*(1.-absf(factor))).normalized()
		var p:=from+aim*2.35
		var lane:Dictionary=c.cast_segment(from,p,false)
		if lane.travel<.86:continue
		var candidate:Vector3=from+aim*(lane.travel-.39)
		var peek:Dictionary=c.cast_segment(candidate,eye,false)
		var value:float=lane.travel+minf(8.,peek.travel)*.36+(0. if peek.wall else 4.)+.7*e.side50*signf(factor)
		if value>best:
			best=value
			v=aim
	e.guide53=v
	if v.length_squared()>.01:e.side50=signf(v.dot(side))

static func altitude(c:Node,e:Dictionary,dist:float)->float:
	var row:Array=e.brain53
	var t:float=c.h.clock
	var phase:float=e.id*1.83
	var wave:=sin(t*(1.9 if row[0]==AIR else 1.21)+phase)
	var height:float=row[7]+wave*(.51 if e.sight53 else .66)
	if e.key=="SKUL":height=.78+wave*.38
	if e.key=="HUNT":height=.68+wave*.31
	if not e.sight53:height+=.48
	# Descend to eye level for a close attack instead of hovering directly
	# overhead. Large flying sprites need less clearance at the feet.
	var near:=maxf(.14,1.12-.81*e.size)
	var headroom:float=e.sky53-c.h.player.position.y
	if headroom<row[7]+.7:
		# Compress the orbit into the available corridor. Clamping only
		# the high half would leave a flyer scraping the ceiling for seconds.
		height=minf(height,maxf(.09,headroom)*(.54+.43*wave))
		near=minf(near,headroom)
	return c.h.player.position.y+lerpf(near,height,smoothstep(2.4,6.1,dist))

func move(c:Node,e:Dictionary,dt:float,dir:Vector3,dist:float,dy:float)->Vector3:
	var h:Node=c.h
	survey(c,e,dir,dist,dt)
	var base:=Pursuit.moving(e,dt,h.clock,dir,dist)
	if e.key=="WARD" and e.sight53 and e.exposed<=0. and not e.queue53:return c.duel56.move(e,dir,dist,h.clock)
	if e.evade>0. or (e.key=="WARD" and e.exposed>0.):return base
	var style:Array=e.brain53
	var row:Array=e.tempo50
	var role:int=style[0]
	var stride:float=row[1]
	var side:=Vector3(-dir.z,0.,dir.x)*float(e.side50)
	if e.queue53:
		# Keep space for the attacker's body while preparing another angle.
		# A runner already in the forward arc should not orbit past the
		# player's shoulder just before its cue. Approach a free shoulder,
		# then move radially. Flankers outside the arc still close in.
		var camera:Vector3=h.eye.global_basis.z
		camera.y=0.
		var facing:=camera.normalized().dot(dir)
		var lean:=side
		if facing<.77:
			# The camera's Z points back. Seek the visible shoulder while
			# queued instead of circling behind the next tell.
			if e.approach!=null:
				if lean.dot(camera)>0.:lean=-lean
			elif lean.dot(camera)<0.:lean=-lean
		var goal:float=style[1]-.34
		var radial:=clampf((dist-goal)*1.65,-1.,.75)
		var around:=.63 if facing>.75 else (.38 if facing<.53 else .18)
		return (lean*around+dir*radial).limit_length(1.)*stride*.74
	if e.approach!=null:
		return Pursuit.Approach.move(c,e,dir,dist,dy,dt,maxf(stride,base.length()))
	if not e.sight53 or absf(dy)>3.4:
		return (e.guide53 if e.guide53.length_squared()>.01 else dir)*stride
	if dist<.94:return -dir*stride
	var broken:bool=e.loss==3 or (e.loss!=0 and e.key in ["BSPI","HUNT","CYBR","WARD","MEZB","IRON","GRGL"])
	if broken and dist>2.:return (dir+side*.20).normalized()*maxf(stride,base.length())
	var pace:=maxf(base.length(),stride*.68)
	var lead:Vector3=h.player.velocity*float(style[5])
	lead.y=0.
	var chase:Vector3=(dir*dist+lead.limit_length(1.82)).normalized()
	var circle:float=style[6]
	var pulse:=sin(h.clock*TAU/float(row[4])+e.id*1.731)
	var desired:float=row[0]
	if e.pull53>0. and role not in [CHARGE,HUNTER]:
		return (side*circle-dir*.91).normalized()*stride
	if dist<=style[1] and e.attack_delay<=.19:return Vector3.ZERO
	match role:
		CHARGE:
			if dist<3.36:return dir*stride if dist>style[1] else Vector3.ZERO
			return (chase+side*circle*.45).normalized()*pace
		HUNTER:
			if dist<style[1]:return side*stride*.33
			return (chase+side*circle*pulse*smoothstep(2.6,6.,dist)).normalized()*pace
		DUEL:
			if e.key=="HUNT" and e.plate>0:desired=6.75
			else:desired=2.1 if pulse>.02 else 4.65
		FLANK:
			desired+=pulse*(1.8 if e.key=="SKEL" else 1.1)
			if dist>desired+2.:return (chase+side*circle*.59).normalized()*pace
		RIFLE:
			if dist>desired+2.:return (chase+side*circle*.24).normalized()*pace
			desired+=.69*pulse
		BULWARK:
			if e.key=="IRON" or (e.key=="CYMA" and e.plate<=0.):desired=1.94
			if dist>desired+1.:return (dir+side*circle*.24).normalized()*pace
		CASTER:
			desired+=1.35*pulse
			if e.key=="VILE" and e.firing>0.:pace*=.44
		AIR:
			if e.key=="SKUL" or (e.key=="GRGL" and not e.flying):return chase*pace
			desired+=1.54*pulse
	var forward:=clampf((dist-desired)*.62,-1.,1.)
	return (chase*forward+side*circle*(.70+.29*pulse)).normalized()*pace
