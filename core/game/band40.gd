extends RefCounted
const Lex=preload("res://i18n/lex.gd")
# Combat state lives on the reusable enemy slot and must be cleared on every spawn.
const CHOIR=["DRON","CANT","VIGI","REGN"]
const Raiders=preload("res://raiders41.gd")
const ACTIVE=["WHIP","GRGL","PROW","MEZB","DRON","CANT","VIGI","REGN","SKUL","PAIN","WARD","HUNT","IRON"]
var c:Node
var h:Node
func bind(owner:RefCounted)->void:
	# Do not retain the encounter dispatcher across a level change.
	c=owner.c
	h=owner.h
func reset(e:Dictionary)->void:
	e.special40=e.key in ACTIVE
	e.flying=e.key in ["PAIN","SKUL","GRGL","CANT","REGN"]
	e.guard41=0.
	e.evade=0.
	e.weave=false
	e.warp41=Vector3.INF
	e.jet=0.
	e.hollow=false
	e.act40=1
	e.anchors=[]
	if e.key=="REGN":e.plate=105
	e.exposed=0.
	e.repair40=0.
	e.dive=0.
	e.velocity40=Vector3.ZERO
	e.plate=240 if e.key=="IRON" else (160 if e.key=="HUNT" else e.plate)
	e.calls=3 if e.key=="PAIN" else e.calls
func broken(e:Dictionary)->void:
	e.wind=0.
	if e.key!="WARD":e.exposed=1.3
	e.attack_delay=1.27
	e.plate=0
	e.repair40=0.
	e.jet=0.
	if e.key=="WARD":e.guard41=0.
	if e.key=="HUNT":
		e.flying=true
		e.act40=2
		e.sequence=0
	if e.key=="GRGL":e.flying=false
	if e.key=="WHIP":e.weave=false
	if e.key=="IRON":e.repair40=7.6
	c.say(Lex.t("part."+e.key)+Lex.t("boss.00"),.95)
func incoming(e:Dictionary,n:int,source:String)->int:
	if c.duel56.blocked(e):return 0
	if n>=9000 or e.hp<=0 or e.stagger07>0. or (c.moves.active() and c.moves.target==e.id):return n
	if e.key=="CANT":
		# A personal parry allows one riposte without opening the veil
		# to stray rounds, nearby splash damage or passive rune shots.
		if source in ["melee","punch"] and c.melee.active() and c.melee.counter51 and c.melee.connected and c.melee.tether.get("generation",-1)==e.generation:return n
		return roundi(n*1.12) if open_veil(e) else 0
	if e.key=="REGN":
		if e.plate>0:
			e.plate=maxi(0,e.plate-n*(c.melee.metal_multiplier() if source=="punch" else 1))
			if not e.plate:
				e.exposed=1.36
				e.wind=0.
				e.attack_delay=1.48
				c.say(Lex.t("boss.01"),.78)
				c.beep("BAREXP")
				c.loot58.reward(c,e,2,1,source in ["punch","melee"])
			return maxi(1,roundi(n*.29))
		if e.exposed>0.:return roundi(n*1.18)
	if e.plate>0 and e.key in ["IRON","HUNT"]:
		var factor:=4 if source in ["plasma","heat"] else 1
		if source=="punch":factor=c.melee.metal_multiplier()
		var drain:int=mini(n*factor,e.plate)
		e.plate-=drain
		if e.plate==0:
			e.repair40=7.6 if e.key=="IRON" else 5.2
			e.wind=0.
			e.exposed=1.
			e.attack_delay=1.18
			c.beep("BAREXP")
			c.say(Lex.t("boss.02") if e.key=="IRON" else Lex.t("boss.03"),.78)
		return 0 if e.key=="HUNT" else maxi(1,n-roundi(.78*drain/factor))
	return n

static func open_veil(e:Dictionary)->bool:
	return ((e.wind>0. and e.spell in ["hymn","spear"]) or e.get("veil53",0.)>0.) and e.frozen<=0.


# A Pain Elemental borrows existing free slots, including on death. No extra
# actor pool, no recursion. Three souls over its life and two live per arena.
func birth(e:Dictionary)->bool:
	if e.calls<=0:return false
	var slot:Dictionary={}
	var active:=0
	for q in h.enemies:
		if q.alive:
			if q.key=="SKUL":active+=1
		elif q.id!=e.id and slot.is_empty() and not (c.moves.active() and q.id==c.moves.target):slot=q
	if active>=2 or slot.is_empty():return false
	var p:Vector3=e.node.position+Vector3.UP*.96
	var dir:Vector3=(h.eye.global_position-p).normalized()
	for yaw:float in [.58,-.58,1.31,-1.31]:
		var place:=p+dir.rotated(Vector3.UP,yaw)*2.12
		if c.cast_segment(p,place,false).wall or place.distance_to(h.eye.global_position)<1.9:continue
		if h.arch.has_method("within") and not h.arch.within(place):continue
		var base:Dictionary=c.cast_segment(place+Vector3.UP*.2,place-Vector3.UP*5.,false)
		if not base.wall or absf(base.point.y-place.y)>4.:continue
		if c.cast_segment(base.point+Vector3.UP*.09,base.point+Vector3.UP*2.7,false).wall:continue
		e.calls-=1
		c.spawn(slot.id,c.wave,"SKUL",base.point)
		slot.attack_delay=.75
		c.beep("SKLATK")
		return true
	return false
func tick(e:Dictionary,p:Vector3,dist:float,dt:float)->void:
	var dispatcher:RefCounted=c.encounters
	if e.key!="WARD":e.exposed=maxf(0.,e.exposed-dt)
	elif e.exposed>0.:return
	if e.key in Raiders.IDS:
		Raiders.tick(c,e,p,dist,dt)
		return
	e.evade=maxf(0.,e.evade-dt)
	e.guard41=maxf(0.,e.guard41-dt)
	if e.key in CHOIR:
		sing(e,p,dist,dt)
		return
	if e.repair40>0.:
		e.repair40=maxf(0.,e.repair40-dt)
		if e.repair40==0. and (not e.loss or e.key=="IRON"):
			e.loss=0
			e.hardpoints=h.parts.hp(e.key)
			e.plate=240 if e.key=="IRON" else 160
			c.shot_fx.anim("TFOG","ABCDE",p,.029,.26)
	var player:Vector3=h.eye.global_position
	if e.dive>0.:
		if e.spent56:
			e.dive=0.
			return
		var dir:=p.direction_to(player)
		var angle:float=e.velocity40.angle_to(dir)
		if angle>.0001:e.velocity40=e.velocity40.normalized().slerp(dir,minf(1.,5.4*dt/angle))*14.
		var next:Vector3=p+e.velocity40*dt
		var hit:Dictionary=c.cast_segment(p,next,false)
		e.dive=maxf(0.,e.dive-dt)
		if hit.wall or not preload("res://flow53/approach.gd").body_lane(c,e):e.dive=0.
		elif Geometry3D.get_closest_point_to_segment(player,p,next).distance_to(player)<.82:
			c.saw.melee(c,e,10,p)
			e.dive=0.
		elif not h.arch.has_method("within") or h.arch.within(next):
			var old:Vector3=e.node.position
			e.node.position=preload("res://terrain41.gd").fit(h,e,old,old+e.velocity40*dt,dt)
			if old.is_equal_approx(e.node.position):e.dive=0.
		else:e.dive=0.
		e.firing=.14
		return
	if e.wind>0.:
		e.wind=maxf(0.,e.wind-dt)
		if e.wind>0.:return
		var dir:Vector3=(e.aim-p).normalized()
		var clear:bool=not c.cast_segment(p,player,false).wall
		e.firing=.25
		e.attack_delay=.79 if e.loss and e.key=="HUNT" else 1.47
		match e.spell:
			"hatch":
				if not birth(e):dispatcher.shoot(e,p,dir,9.,9,true)
				e.attack_delay=2.49
			"swoop":
				e.dive=.69
				e.velocity40=dir*14.
				c.beep("SKLATK")
			"duel":
				if e.close48 and clear and dist<3.12 and absf(player.y-p.y)<1.8:c.saw.melee(c,e,22,p)
				elif not e.close48:
					dispatcher.shoot(e,p,dir,14.4,18,true)
					e.attack_delay=.56
					e.evade=.195
			"fan":
				if e.key=="WARD":e.attack_delay=.65
				for yaw:float in [-.17,0.,.17]:dispatcher.shoot(e,p,dir.rotated(Vector3.UP,yaw),10.,9,false,3)
			"salvo":
				for i in 2:
					var v:=dir.rotated(Vector3.UP,(-.17 if i==0 else .17))
					dispatcher.shoot(e,p,v,7.9+i,14,true,3)
					c.orbs.back().seeker=true
				dispatcher.shoot(e,p,dir,12.,11,false,3)
			"riposte":
				if e.close48 and dist<3. and clear:c.saw.melee(c,e,19,p)
				elif not e.close48:dispatcher.shoot(e,p,dir,15.,14,false)
				e.attack_delay=.91
			"hammer":
				dispatcher.warn(e.aim-Vector3.UP,Color("ff7937"),2.55,.18)
				c.shot_fx.anim("MISL","BCD",e.aim-Vector3.UP*.7,.056,.21)
				if clear and (e.aim-Vector3.UP*.56).distance_to(player)<2.57:c.saw.melee(c,e,24,p)
				c.beep("BAREXP")
			"claw":
				if e.close48 and clear and dist<3.:c.saw.melee(c,e,18,p)
				elif not e.close48:dispatcher.shoot(e,p,dir,11.3,14,true)
		return
	if e.attack_delay>0. or dist>44.:return
	if c.cast_segment(p,player,false).wall:
		e.blocked+=.27
		e.attack_delay=.26
		return
	e.blocked=0.
	match e.key:
		"PAIN":dispatcher.prepare(e,"hatch",.8)
		"SKUL":
			if dist>9.9:return
			dispatcher.prepare(e,"swoop",.63)
			e.aim=player-Vector3.UP*.26
		"WARD":c.duel56.ranged(c,e,dist)
		"HUNT":
			dispatcher.prepare(e,("riposte" if dist<3. or e.sequence%2==0 else "fan") if e.loss else ("salvo" if e.sequence%2==0 else "fan"),.45 if e.loss else .83)
		"IRON":
			if e.plate<=0 or dist>5.86:dispatcher.prepare(e,"claw",.49)
			else:
				dispatcher.prepare(e,"hammer",1.01)
				dispatcher.warn(h.player.position,Color("ff8733"),2.56,e.wind)
				c.beep("SKEPCH")

# Three vows. Cut each finite seal with any primary fire, then break a
# constellation of fixed strike zones. No target demands a particular unlock.
func sing(e:Dictionary,p:Vector3,dist:float,dt:float)->void:
	var gate:RefCounted=c.encounters
	var eye:Vector3=h.eye.global_position
	var clear:bool=not c.cast_segment(p,eye,false).wall
	if e.key=="REGN":
		var phase:=1+int(e.hp<=e.total*.67)+int(e.hp<=e.total*.34)
		if phase>e.act40:
			e.act40=phase
			e.sequence=0
			e.spell=""
			e.wind=0.
			e.plate=90 if phase==2 else 68
			e.attack_delay=1.12
			e.exposed=0.
			c.say(Lex.t("boss.05") if phase==2 else Lex.t("boss.06"),1.27)
			c.beep("VILSIT")
			var gift:Vector3=h.player.position
			c.drop(gift,2,1)
			c.drop(gift,0,10)
			return
	if e.wind>0.:
		e.wind=maxf(0.,e.wind-dt)
		if e.wind>0.:return
		e.firing=.28
		e.attack_delay=1.76 if e.key=="DRON" else (1.45 if e.key=="CANT" else 1.31-e.act40*.12)
		var aim:Vector3=(e.aim-p).normalized()
		match e.spell:
			"hymn":
				for yaw:float in [-.14,0.,.14]:gate.shoot(e,p,aim.rotated(Vector3.UP,yaw),10.7,10,true,3)
				e.exposed=0.
			"spear":
				gate.shoot(e,p,aim,18.,17,false)
				c.orbs.back().slow=true
				c.orbs.back().mesh.scale=Vector3(.58,2.6,.58)
				c.beep("FIRSHT")
			"spark":gate.shoot(e,p,aim,11.8,8,false)
			"zenith","cross","orbit":
				var hurt:=false
				for at:Vector3 in e.anchors:
					gate.warn(at,Color("ffe194"),1.95,.28)
					c.shot_fx.anim("BAL1","CDE",at+Vector3.UP*.94,.069,.29)
					if clear and at.distance_to(h.player.position)<1.9:hurt=true
				if hurt:c.hostile(17,p)
				c.beep("BAREXP")
				if e.act40==3:
					for side:float in [-.24,.24]:gate.shoot(e,p,aim.rotated(Vector3.UP,side),9.2,9,false)
			"vortex":
				for i in 12:gate.shoot(e,p,Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12.+e.sequence*.17)-Vector3.UP*.153,8.6,11,false)
			"flare":
				for j in 5:gate.shoot(e,p,aim.rotated(Vector3.UP,(j-2.)*.18),9.2+float(j%2)*2.12,12,false,5)
			"lance":
				gate.line_attack(e,p,aim,16,.47)
		return
	if e.attack_delay>0. or dist>48.:return
	if not clear:
		e.blocked+=.27
		e.attack_delay=.26
		return
	e.blocked=0.
	var spell:String
	match e.key:
		"DRON":spell="spark"
		"CANT":
			spell="spear" if e.sequence%2==0 else "hymn"
			c.beep("VILSIT")
			c.shot_fx.anim("BAL1","CDE",p+Vector3.UP*.56,.037,.27)
		"VIGI":spell=["orbit","vortex","lance"][e.sequence%3]
		_:spell=[["flare","zenith","lance"],["cross","lance","flare"],["vortex","cross","flare","zenith"]][e.act40-1][e.sequence%(4 if e.act40==3 else 3)]
	gate.prepare(e,spell,.58 if spell=="spark" else (1.18 if spell in ["cross","orbit"] else .9))
	if spell in ["orbit","cross","zenith","lance"]:
		var here:Vector3=h.player.position
		var forward:Vector3=(eye-p)*Vector3(1.,0.,1.)
		var side:=forward.normalized().cross(Vector3.UP)
		e.anchors.assign([here])
		if spell=="cross":e.anchors.append_array([here+side*3.35,here-side*3.35])
		if spell=="orbit":
			for i in 4:e.anchors.append(here+side.rotated(Vector3.UP,i*PI*.5)*4.88)
		for point:Vector3 in e.anchors:gate.warn(point,Color("ff7533"),1.92 if spell!="lance" else .85,e.wind)
		c.beep("SKEPCH")
