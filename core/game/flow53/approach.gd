extends RefCounted
## Only the three pilot actors use these decisions. No inventory, level or
## difficulty inputs. The arena can still supply its normal portal heading.
const Cue=preload("res://flow53/telegraph.gd")
const FLAT:=Vector3(1.,0.,1.)
const BODY:=Vector3.UP*.58
const KEYS:=["SARG","BOS2","BSPI"]

# Per life, not per slot. Never carry a strafe or blocked lane across a spawn.
static func reset(e:Dictionary)->void:
	Cue.clear_mark(e)
	e.approach=null
	if e.key in KEYS:
		e.approach={"probe":0.,"clear":true,"tangent":Vector3.ZERO,"side":0.,
			"range":0,"hold":0.,"last":Vector3.INF,"stranded":0.,"blind":0.}

static func body_lane(c:Node,e:Dictionary)->bool:
	return not c.cast_segment(e.node.position+BODY,c.h.player.position+BODY,false).wall

static func can_rush(c:Node,e:Dictionary,dir:Vector3)->bool:
	# A waist rail or door jamb can sit below an otherwise clear eye ray.
	var offset:Vector3=dir.cross(Vector3.UP)*c.h.crowd.radius(e)*.71
	var start:Vector3=e.node.position+BODY
	var end:Vector3=c.h.player.position+BODY
	for s in [Vector3.ZERO,offset,-offset]:
		if c.cast_segment(start+s,end+s,false).wall:return false
	return true

static func ranged(e:Dictionary,dy:float)->bool:
	if e.key=="SARG":return false
	# Keep the existing vertical fallback only when a climb has stalled.
	if e.key=="BOS2":return absf(dy)>2.02 and e.approach.stranded>1.25
	return true

static func port(c:Node,e:Dictionary,muzzle:Vector3,aim:Vector3)->bool:
	if e.key!="BSPI" or e.loss!=0:return true
	var source:Vector3=c.h.parts.socket(e,1)
	var ok:bool=not c.cast_segment(muzzle,source,false).wall and not c.cast_segment(source,aim,false).wall
	if not ok:e.approach.blind=.52
	return ok

static func move(c:Node,e:Dictionary,dir:Vector3,dist:float,dy:float,dt:float,pace:float)->Vector3:
	var t:Dictionary=e.approach
	var h:Node=c.h
	var pos:Vector3=e.node.position
	var stride:float=e.tempo50[1]
	var side:=Vector3(-dir.z,0.,dir.x)*float(e.side50)
	t.hold=maxf(0.,t.hold-dt)
	t.blind=maxf(0.,t.blind-dt)
	t.probe-=dt
	if t.probe<=0.:
		t.probe=.14+.015*(e.id%4)
		# A blocked path is not a blocked shot. Keep a stable wall tangent
		# until the low line clears. No alternating turns on consecutive ticks.
		var hit:Dictionary=h.footing.ray(pos+BODY,h.player.position+BODY)
		t.clear=hit.is_empty()
		if not t.clear and absf(hit.normal.y)<.59:
			var tangent:Vector3=hit.normal.cross(Vector3.UP).normalized()
			if t.tangent.length_squared()<.5:
				if tangent.dot(side)<0.:tangent=-tangent
			elif tangent.dot(t.tangent)<0.:tangent=-tangent
			t.tangent=tangent
		else:t.tangent=Vector3.ZERO
	if absf(dy)>2.02 and pos.distance_squared_to(t.last)<.16:t.stranded+=dt
	else:
		t.last=pos
		t.stranded=0.
	if dist<.90 and absf(dy)>2.02:
		# A non-zero request allows the room to supply a ramp even when the
		# player is vertically above the actor and has no horizontal bearing.
		return Vector3.RIGHT*stride*e.side50
	if not e.sight53 or absf(dy)>3.4:
		return (e.guide53 if e.guide53.length_squared()>.01 else dir)*stride
	if dist<.94:return -dir*stride
	var lead:Vector3=(h.player.velocity*FLAT*.23).limit_length(1.82)
	if e.key=="BSPI" and not e.loss:
		# Hold a firing band with separate enter/exit thresholds. Casts
		# stop movement in the director. An obstructed port forces a peek.
		if t.blind>0.:return side*stride
		if dist>11.:t.range=1
		elif dist<6.25:t.range=-1
		elif (t.range==1 and dist<9.) or (t.range==-1 and dist>7.5):t.range=0
		if t.range==1:
			if not t.clear and t.tangent.length_squared()>.5:return t.tangent*stride
			return (dir+side*.27).normalized()*pace
		if t.hold<=0.:
			t.hold=.32
			if t.side==0.:t.side=e.side50
			var flank:=Vector3(-dir.z,0.,dir.x)*float(t.side)
			if not h.footing.ray(pos+BODY,pos+BODY+flank*1.65).is_empty():t.side=-t.side
		side=Vector3(-dir.z,0.,dir.x)*float(t.side)
		var radial:=clampf((dist-8.)*.30,-.45,.42) if t.range==0 else -.94
		return (side+dir*radial).normalized()*stride
	if not t.clear and t.tangent.length_squared()>.5 and absf(dy)<.86:
		return t.tangent*stride
	if dist<1.6 and absf(dy)<1.5:return Vector3.ZERO
	if e.key=="SARG":return dir*pace
	if e.key=="BOS2":
		# Intercept a moving shoulder, then close straight in. No aim snap
		# or relocation of the player. Rearm only on the ordinary clock.
		var intercept:Vector3=(dir*dist+lead*smoothstep(1.8,5.5,dist)).normalized()
		return intercept*pace
	# Broken gun: push toward a rake. The old lob remains available.
	return (dir+side*.18).normalized()*pace
