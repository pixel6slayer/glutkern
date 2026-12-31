extends RefCounted
## Profile columns in world units: preferred reach, stride, lateral movement,
## stride on the burst, period, duty, recovery multiplier, withdrawal distance.
## No map, campaign or inventory input. Rolls are phase-offset by actor slot.
const PROFILE={
 "POSS":[6.7,2.28,.72,3.54,3.3,.24,1.,2.8],
 "SPOS":[3.9,2.85,.45,4.27,2.7,.31,1.,1.45],
 "CPOS":[8.1,2.06,1.04,3.48,4.1,.22,1.06,4.2],
 "TROO":[4.1,2.83,.87,4.36,2.49,.28,.98,1.38],
 "SKUL":[3.4,3.85,1.13,5.64,1.88,.41,.98,.92],
 "GRGL":[4.7,3.6,1.4,5.32,2.03,.39,.96,2.1],
 "MEZB":[3.8,2.46,.53,3.66,3.85,.23,.96,1.32],
 "DRON":[7.2,2.46,.84,3.88,3.7,.28,1.,3.2],
 "SARG":[1.25,4.15,.18,5.27,2.82,.33,.92,.72],
 "BOS2":[1.69,4.45,.26,6.21,2.17,.43,.85,.82],
 "SKEL":[5.9,3.45,.93,5.39,3.45,.29,.93,2.25],
 "HEAD":[3.72,3.19,.67,4.62,3.86,.34,.92,1.2],
 "FATT":[6.45,2.22,.42,3.18,4.09,.27,.95,2.8],
 "BSPI":[5.68,3.52,1.17,5.33,2.88,.36,.91,2.36],
 "PAIN":[8.5,2.91,.86,4.05,3.68,.37,.98,4.9],
 "WHIP":[1.65,4.33,1.26,6.51,2.37,.35,.92,.95],
 "PROW":[1.78,4.18,1.08,6.36,2.27,.41,.94,.87],
 "CANT":[8.6,3.07,.72,4.91,3.98,.33,.96,4.26],
 "BOSS":[2.15,3.88,.43,5.54,2.77,.42,.89,1.02],
 "WARD":[4.38,4.17,1.22,6.18,2.19,.32,.94,2.36],
 "HUNT":[6.37,3.61,.91,5.69,3.52,.38,.95,2.81],
 "IRON":[2.31,3.91,.35,5.24,2.94,.39,.95,1.18],
 "VILE":[9.18,3.58,1.02,5.8,3.67,.43,.98,5.5],
 "CYMA":[4.19,2.84,.47,3.89,3.78,.41,.93,1.94],
 "VIGI":[5.59,3.37,1.15,5.23,3.16,.45,.95,2.32],
 "CYBR":[5.42,2.31,.53,3.85,4.35,.31,.96,1.56],
 "SPID":[7.95,2.71,1.25,4.14,3.73,.34,.96,3.69],
 "REGN":[8.21,3.17,1.1,5.11,4.25,.4,.94,3.76]}
const Recovery=preload("res://flow53/recovery4.gd")
const Lunge=preload("res://combat56/lunge.gd")
const Approach=preload("res://flow53/approach.gd")
const Terrain=preload("res://terrain41.gd")

static func init(e:Dictionary)->void:
	e.tempo50=PROFILE.get(e.key,[4.,2.6,.64,3.5,3.,.3,1.,1.2])
	e.commit50=0.
	e.recover50=0.
	e.next50=0.
	e.rush50=0.
	e.flank50=0.
	e.side50=1.
	e.warn50=0.
	e.weak50=0.
	e.charges50=0
	Approach.reset(e)

static func phase(e:Dictionary)->int:
	if e.kind!=4:return 0
	return 2 if e.hp<e.total*.333 else (1 if e.hp<e.total*.67 else 0)

static func moving(e:Dictionary,dt:float,t:float,dir:Vector3,dist:float)->Vector3:
	var row:Array=e.tempo50
	var reach:float=row[0]
	var retreat:float=row[7]
	var stride:float=row[1]
	var weave:float=row[2]
	var cycle:=fposmod((t+e.id*.683)/row[4],1.)
	var burst:bool=cycle<row[5]
	var sign50:=1. if posmod(floori((t+e.id*.683)/row[4])+e.id,2)==0 else -1.
	var side:=Vector3(-dir.z,0.,dir.x)*sign50
	if burst:stride=lerpf(row[1],row[3],sin(PI*cycle/row[5]))
	var broken:bool=e.loss==3 or (e.loss!=0 and e.key in ["HUNT","CYBR","BSPI","WARD","MEZB","IRON"])
	if broken or e.blocked>1.3:
		reach=1.48
		retreat=.67
		weave=.27
		if broken:stride=maxf(stride,4.14)
	if e.key=="WHIP":
		e.weave=dist>3.1 and not e.loss
		if e.loss:weave=.18
	if e.key=="SKEL" and e.loss==1:side=-side
	if e.key=="SKEL" and burst:reach=2.1
	if e.key=="GRGL" and not e.flying:reach=1.68
	if e.key=="WARD" and e.exposed>0.:return Vector3.ZERO
	if e.key=="VILE" and e.firing>0.:stride*=.44
	if e.key=="CYMA" and not e.plate:reach=2.31
	if e.key=="HUNT" and e.loss and burst:stride*=1.24
	if e.evade>0.:return Vector3(-dir.z,0.,dir.x)*(8.3 if e.sequence%2 else -8.3)
	if dist<.94:return -dir*stride
	if dist<=reach:
		# Contact fighters commit instead of orbiting out of striking range.
		if reach<2.8:return Vector3.ZERO
		if dist<retreat:return (side*.68-dir).normalized()*stride
		if e.key in ["POSS","CPOS","FATT","CYBR","DRON"] and not burst and e.firing<=0.:return Vector3.ZERO
		var cross:=.19 if not burst else -.14
		return (side*weave-dir*cross).normalized()*stride*(.9 if burst else .58)
	var bias:float=weave*(.72 if burst and dist<reach+6. else .22)
	if e.weave:bias=sin(t*7.7+e.id)*1.57
	if e.blocked>.65:bias=.9*e.side50
	if e.key in ["SARG","BOS2"] and dist<3.:bias=0.
	return (dir+side*bias).normalized()*stride

static func interrupt(e:Dictionary)->void:
	if e.get("commit50",0.)<=0. and e.get("rush",0.)<=0.:return
	Recovery.finish(e)
	e.commit50=0.
	e.rush=0.
	e.warn50=0.
	e.claim51=null
	e.next50=1.3
	e.recover50=0.
	e.attack_delay=maxf(e.attack_delay,.46)

static func stop(e:Dictionary,pinky:bool,miss:bool)->void:
	Recovery.finish(e)
	e.commit50=0.
	e.rush=0.
	e.warn50=0.
	e.firing=.18
	e.claim51=null
	e.next50=3.35 if pinky else 2.45
	e.recover50=(.92 if miss else .53) if pinky else (.44 if miss else .26)
	e.attack_delay=e.recover50+(.33 if pinky else .15)
	if pinky:e.weak50=1.25 if miss else .79

static func charge(c:Node,e:Dictionary,dir:Vector3,dist:float,dy:float,dt:float)->bool:
	var pinky:bool=e.key=="SARG"
	e.next50=maxf(0.,e.next50-dt)
	e.weak50=maxf(0.,e.weak50-dt)
	if e.recover50>0.:
		e.recover50=maxf(0.,e.recover50-dt)
		return true
	var h:Node=c.h
	var n:Node3D=e.node
	if e.commit50<=0. and e.rush<=0.:
		if not Recovery.available(e) or c.director53.cadence.reserved:return false
		if e.attack_delay>0. or e.wind>0. or e.next50>0. or dist<3.36 or dist>(15.6 if pinky else 11.45) or absf(dy)>.86:return false
		if c.cast_segment(n.position+Vector3.UP,h.eye.global_position,false).wall:return false
		if not Approach.can_rush(c,e,dir):
			e.next50=.19
			return false
		# Stagger starts in a pack. Players always have a lane to side-step.
		for other in h.enemies:
			if other.id!=e.id and other.alive and (other.get("commit50",0.)>.01 or other.get("rush",0.)>0.):
				e.next50=.33
				return false
		Recovery.start(e)
		c.director53.cadence.book(c,e)
		e.claim51=null
		e.spent56=false
		e.travel56=0.
		e.rush_dir=dir
		e.heading=atan2(dir.x,dir.z)
		e.commit50=.76 if pinky else .69
		e.total4=e.commit50
		e.start57=dist
		e.rush50=dist+12.
		e.warn50=0.
		e.charges50+=1
		c.beep("SGTATK" if pinky else "BGSIT1")
		c.encounters.warn(n.position+dir*minf(dist,2.),Color("ff993a"),.86,e.commit50)
		return true
	var profile:Array=Lunge.CHARGE[e.key]
	var velocity:float=Lunge.speed57(e,dist)
	var contact:float=profile[3]
	if e.commit50>0.:
		var steer_time:=minf(dt,e.commit50)
		e.rush_dir=Lunge.steer(e.rush_dir,dir,275.,steer_time)
		e.heading=atan2(e.rush_dir.x,e.rush_dir.z)
		e.commit50=maxf(0.,e.commit50-dt)
		# A charge from very close range also needs a full readable tell.
		var until:float=e.commit50+maxf(0.,dist-contact)/velocity
		if until<=Approach.Cue.TIMES[e.key][2] and e.warn50<=0.:
			e.warn50=1.
		if e.commit50<=0.:
			e.rush=e.rush50
			c.beep("dash")
		return true
	if not e.spent56:
		# The Pinky commits to a line. The Knight tracks a wider arc.
		# Honour the last readable bearing instead of turning through a sidestep.
		if dist>contact+velocity*profile[1]:
			e.rush_dir=Lunge.steer(e.rush_dir,dir,profile[0],dt)
		e.heading=atan2(e.rush_dir.x,e.rush_dir.z)
	else:
		stop(e,pinky,true)
		return true
	# First physical step starts the full signal on long charges.
	e.warn50=1.
	var travel:Vector3=e.rush_dir
	var delta:=minf(e.rush,velocity*dt)
	var start:Vector3=n.position
	var floor_target:Vector3=h.player.position
	floor_target.y=start.y
	var closest:Vector3=Geometry3D.get_closest_point_to_segment(floor_target,start,start+travel*delta)
	var gap:Vector3=floor_target-closest
	var along:float=(h.player.position-start).dot(travel)
	if absf(dy)<2.79 and gap.length_squared()<=contact*contact and along>=-.04:
		var at:=start+Vector3.UP*1.14
		if not c.cast_segment(at,h.eye.global_position,false).wall and Approach.body_lane(c,e):
			var touch:=minf(delta,maxf(0.,along-sqrt(maxf(0.,contact*contact-(floor_target-start-travel*along).length_squared()))))
			if not Lunge.sweep(c,e,travel,touch,dt):
				stop(e,pinky,true)
				return true
			c.saw.melee(c,e,25 if pinky else 22,n.position+Vector3.UP*1.14)
			stop(e,pinky,false)
			return true
	if not Lunge.sweep(c,e,travel,delta,dt):
		stop(e,pinky,true)
		c.beep("fx50_crack")
		return true
	e.gait+=dt*(18. if pinky else 21.)
	e.rush-=delta
	h.crowd.player_contact(h,e,h.player.position,false,dt)
	if e.rush<=.001:stop(e,pinky,true)
	return true

static func rear(e:Dictionary,origin:Vector3)->bool:
	if e.key!="SARG":return false
	var d:Vector3=(origin-e.node.position)*Vector3(1.,0.,1.)
	return d.normalized().dot(Vector3(sin(e.heading),0.,cos(e.heading)))<-.36
