extends RefCounted
## Simulated by the attacker, never by the spectator, difficulty, RNG or loadout.
## A lane is an actual muzzle discharge, not a monster's index in the live pool.
const ARC=[ "duel","riposte","claw" ]
const CONTACT=[ "crush","rake","lash","maul","swoop","hammer" ]
const WARN=.285
const CLASSIC={"BSPI":2.4,"CYBR":3.1,"SARG":2.56,"BOSS":2.56,"BOS2":2.56,"SKEL":2.56,"TROO":2.56}

static func spawn(e:Dictionary)->void:
	e.flurries48={}
	e.lit51=false
	e.recoil51=0.
	e.claim51=null
	e.spent56=false
	e.pinned50=false
	e.stun48=0.
	e.lock48=false
	e.close48=false
	e.lane48=0
	e.beat48=0

static func windup(e:Dictionary)->void:
	e.claim51=null
	e.lit51=false
	e.spent56=false
	e.lock48=false
	e.close48=false
	e.lane48=0

static func step(e:Dictionary,distance:float,dt:float)->void:
	if e.wind<=0. or e.wind-dt>WARN or e.lock48:return
	e.lock48=true
	var reach:=0.
	if e.spell in CONTACT:
		e.close48=true
		return
	if e.spell in ARC:reach=3.12 if e.spell=="duel" else 3.
	elif e.spell=="": 
		if e.loss==3:reach=2.8
		elif e.key in ["CYBR","BSPI"] and not e.loss:return
		elif not Doom.active and e.kind==3:reach=2.6
		else:reach=CLASSIC.get(e.key,0.)
	# Commit before contact. Entering a ranged cast late cannot turn it
	# into an unannounced swipe. Stepping back still evades a committed swing.
	e.close48=reach>0. and distance<reach+.48

static func pulse(e:Dictionary)->float:
	if e.get("spent56",false) or e.get("pinned50",false) or e.get("stun48",0.)>0. or e.get("frozen",0.)>0. or e.get("gulp",0.)>0. or e.get("stagger07",0.)>0.:return 0.
	if e.has("action4") and preload("res://flow53/telegraph.gd").early(e):return 0.
	if e.get("warn50",0.)>0. and (e.get("rush",0.)>0. or e.get("commit50",0.)>0.):return 1.
	if e.get("dive",0.)>0.:return .96
	if e.get("wind",0.)<=0. or not e.get("close48",false):return 0.
	return .68+.32*smoothstep(.0,WARN,WARN-e.wind)

# Is contact imminent for this trajectory, including the actual dive after
# a Lost Soul wind-up? Raw wind-up remains useful for animation, even unarmed.
static func threat(c:Node,e:Dictionary)->bool:
	if e.get("spent56",false):return false
	if e.get("press53",false):return preload("res://combat56/lunge.gd").predict(c,e)
	var player:Vector3=c.h.player.position
	var eye:Vector3=c.h.eye.global_position
	var n:Vector3=e.node.position
	var p:Vector3=n+Vector3.UP*1.12*float(e.size)
	var gap:=player-n
	var dist:float=Vector2(gap.x,gap.z).length()
	if e.rush>0. or e.commit50>0.:
		if not preload("res://flow53/approach.gd").body_lane(c,e):return false
		var profile:Array=preload("res://combat56/lunge.gd").CHARGE[e.key]
		var r:float=profile[3]
		var v:float=preload("res://combat56/lunge.gd").speed57(e,dist)
		var along:float=gap.dot(e.rush_dir)
		var chord:=r*r-maxf(0.,gap.x*gap.x+gap.z*gap.z-along*along)
		if chord<0. or along<-.04 or absf(gap.y)>=2.79:return false
		var travel:=maxf(0.,along-sqrt(chord))
		if travel>(e.rush if e.rush>0. else e.rush50) or (e.warn50<=0. and e.commit50+travel/v>WARN):return false
	elif e.spell=="swoop":
		var dir:Vector3=e.velocity40.normalized() if e.dive>0. else p.direction_to(e.aim)
		var along:float=(eye-p).dot(dir)
		var chord:=.82*.82-maxf(0.,eye.distance_squared_to(p)-along*along)
		if chord<=0. or along<0.:return false
		var travel:=maxf(0.,along-sqrt(chord))/14.
		if travel>(e.dive if e.dive>0. else .69) or (e.dive<=0. and e.wind<=0.):return false
		if not e.get("armed4",false) and e.wind+travel>WARN:return false
	else:
		if e.wind<=0. or e.wind>WARN:return false
		match e.spell:
			"hammer":
				if (e.aim-Vector3.UP*.56).distance_to(eye)>=2.57:return false
			"crush":
				if gap.length()>=3.58:return false
				eye=player+Vector3.UP*1.02
			"duel":
				if dist>=3.12 or absf(eye.y-p.y)>=1.8:return false
			"claw","riposte":
				if dist>=3.:return false
			"lash","rake","maul":
				if dist>=(3.32 if e.spell=="lash" else 2.45) or absf(eye.y-p.y)>=1.65:return false
			_:
				if dist>=(2.8 if e.loss==3 else CLASSIC.get(e.key,2.6)):return false
				if e.key=="CYBR" and absf(gap.y)>=1.28:return false
				if e.key!="CYBR" and e.loss!=3 and absf(eye.y-p.y)>=1.9:return false
	return not c.cast_segment(p,eye,false).wall

static func emerald(id:String,spell:String,beat:int,lane:int,count:int,loss:int)->bool:
	# Positive beats, zero-based lanes. One returnable core per aimed spread.
	match id:
		"TROO":return beat%3==2
		"HEAD":return lane==1 and beat%2==1
		"BOS2":return beat%3==1
		"BOSS":return beat%2==0
		"SKEL":return beat%2==1 and lane==(int(beat/2)%count)
		"FATT":return beat%2==0 and lane==count/2
		"BSPI":return not loss and beat%3==2 and lane==1
		"CYBR":return not loss and lane==count/2 and beat%2==1
		"WHIP":return spell=="scythe" and lane==(beat-1)%2
		"GRGL":return beat%3==1
		"PROW":return spell=="spray" and lane==1
		"MEZB":return spell=="cannon" and beat%2==0
		"PAIN":return spell=="hatch" and beat%2==1
		"WARD":return spell=="duel" or (spell=="fan" and lane==1 and beat%2==1)
		"HUNT":return (spell=="salvo" and lane==2) or (loss!=0 and spell=="riposte")
		"IRON":return spell=="claw" and beat%2==1
		"CYMA":return spell=="spit" or (spell=="acid" and lane==0 and beat%2==1)
		"SPID":return spell=="pods" and lane==1
		"DRON":return beat%3==2
		"CANT":return spell=="hymn" and lane==1
		"VIGI":return spell=="vortex" and lane%4==beat%4
		"REGN":return (spell=="flare" and lane==2) or (spell=="vortex" and lane%4==1)
	# Soldiers use hitscan, the Pinky and Lost Soul use contact, the
	# Arch-vile tracks a floor position. None fires a green hitscan.
	return false
