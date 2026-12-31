extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## One state machine per elite, advanced on the same clock as ordinary enemies.
## Windups lock an aim point. Frozen, staggered and finished actors cannot cast.
const TITLES={"VIGI":"SPHÄRENHÜTER","REGN":"AURELIA","WARD":"MARAUDER","HUNT":"DOOM HUNTER","IRON":"ARMORED BARON","VILE":"ARCH-VILE","CYMA":"CYBER-MANCUBUS","SPID":"SPIDER MASTERMIND"}
const FODDER=["POSS","SPOS","TROO","CPOS"]
const PLATE=260
var band:=preload("res://band40.gd").new()
var c:Node
var h:Node

func _init(fight:Node)->void:
	c=fight
	h=c.h
	band.bind(self)

func init(e:Dictionary)->void:
	e.elite=e.key in TITLES
	e.plate=PLATE if e.key=="CYMA" else 0
	e.spell=""
	e.cast_time=0.
	e.sequence=0
	e.volley=0
	e.pulse=0.
	e.calls=2
	e.raises=2
	e.remains=false
	e.returned=false
	e.raise_id=-1
	e.guard_clock=0.
	e.base_aim=Vector3.ZERO
	band.reset(e)
	c.saw.Pattern.spawn(e)
	if e.elite:
		e.attack_delay=1.12
		if e.key=="VILE":e.attack_delay=.84

func intercept(e:Dictionary,amount:int,source:String)->int:
	if e.key in band.ACTIVE:return band.incoming(e,amount,source)
	if e.key!="CYMA" or e.plate<=0 or amount>=9000:return amount
	var drain:=amount
	if source=="punch":drain=amount*c.melee.metal_multiplier()
	elif source in ["bolt","ballista","rocket","blade"]:drain=roundi(amount*1.6)
	var durability:int=e.plate
	e.plate=maxi(0,e.plate-drain)
	if e.plate==0:
		e.wind=0.
		e.attack_delay=1.05
		c.beep("BAREXP")
		c.say(Lex.t("elite.00"),.87)
		var p:Vector3=e.node.position+Vector3.UP*e.size
		c.shot_fx.anim("MISL","BCD",p,.032,.24)
		for j in 9:
			var chip:Sprite3D=c.shot_fx.sprite("dust",p,.018,Color("98ca4e"))
			c.shot_fx.transient(chip,.31,Vector3(randf_range(-4.,4.),randf_range(1.,4.),randf_range(-4.,4.)),.78)
	# Absorption ends on this very shot. All weapons, including buckshot, wear it out.
	return maxi(1,amount-roundi(mini(amount,durability)*.58))

func supply()->void:
	if not (h.fixed.active and h.fixed.boss or h.endless.enabled and h.endless.tour.leg in [3,7]):return
	var final_wave:Array=h.fixed.waves.back() if h.fixed.active else h.endless.waves.back()
	if not final_wave[0] in TITLES:return
	var start:Vector3=h.Arena.start(h.stage_id)
	for side in [-1,1]:
		c.drop(start+Vector3(side*3.1,0.,-3.1),2,1)
	c.drop(start+Vector3(-1.9,0.,-7.7),0,24)

func shoot(e:Dictionary,from:Vector3,dir:Vector3,speed:float,dmg:int,acid:bool,lanes:=1)->void:
	var projectile:Sprite3D=c.shot_fx.sprite("BAL7A1A5" if acid else "APLSA0",from,.024 if acid else .02)
	c.saw.launch(c,e,{"mesh":projectile,"v":dir*speed,"damage":dmg,"time":3.55,"splash":"BAL7" if acid else "APBX","acid":acid,"owner":e.generation},lanes)

func warn(p:Vector3,clr:Color,radius:float,duration:float)->void:
	var ring:=MeshInstance3D.new()
	var shape:=TorusMesh.new()
	shape.ring_segments=4
	shape.rings=32
	shape.outer_radius=radius
	shape.inner_radius=radius-.085
	ring.mesh=shape
	ring.material_override=c.fx_material(clr)
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(ring)
	ring.global_position=p+Vector3.UP*.11
	c.fx.append({"mesh":ring,"time":duration,"scale":false})

func prepare(e:Dictionary,spell:String,delay:float)->void:
	# Only intentional contact casts can compete with the director.
	var contact:bool=spell in c.saw.Pattern.CONTACT
	if contact:
		if not c.director53.Recovery.available(e) or c.director53.cadence.reserved or not c.Pursuit.Approach.body_lane(c,e):
			e.attack_delay=.17
			return
		c.director53.cadence.book(c,e)
		c.director53.Recovery.start(e)
		delay=maxf(delay,.285+c.Pursuit.Approach.Cue.POSE[e.key][0])
		e.total4=delay
	e.end_pose56=""
	e.spell=spell
	c.saw.Pattern.windup(e)
	e.lock48=true
	e.close48=contact
	e.wind=delay
	e.cast_time=delay
	e.aim=h.player.position+Vector3.UP*1.02
	e.sequence+=1

func corpse(e:Dictionary)->int:
	for q in h.enemies:
		if q.alive or not q.get("remains",false) or q.get("returned",false) or q.key not in FODDER:continue
		if q.node.position.distance_to(e.node.position)>21.:continue
		if c.cast_segment(e.node.position+Vector3.UP,q.node.position+Vector3.UP,false).wall:continue
		return q.id
	return -1

func call_ally(e:Dictionary,revive:bool)->bool:
	if revive and e.raises<=0 or not revive and e.calls<=0:return false
	for q in h.enemies:
		if q.alive or (revive and (q.id!=e.raise_id or not q.get("remains",false) or q.get("returned",false))):continue
		var place:Vector3=q.node.position
		var species:String=q.key if revive else ("TROO" if e.calls==2 else "SPOS")
		if not revive:
			var side:=Vector3(cos(e.heading),0.,-sin(e.heading))*(1. if e.calls==2 else -1.)
			var found:=false
			for axis:Vector3 in [side,-side,side.rotated(Vector3.UP,PI*.5)]:
				var p:Vector3=e.node.position+axis*2.35+Vector3.UP*.86
				if c.cast_segment(e.node.position+Vector3.UP*.86,p,false).wall:continue
				var floor_hit:Dictionary=c.cast_segment(p,p-Vector3.UP*2.,false)
				if not floor_hit.wall:continue
				place=floor_hit.point+Vector3.UP*.012
				if place.distance_to(h.player.position)<2.:continue
				if c.cast_segment(place+Vector3.UP*.05,place+Vector3.UP*1.96,false).wall:continue
				found=true
				break
			if not found:return false
		elif place.distance_to(h.player.position)<1.85:return false
		if revive:
			e.raises-=1
			for i in range(c.corpses.size()-1,-1,-1):
				var remains:Dictionary=c.corpses[i]
				if remains.get("unit",-1)==q.generation:
					remains.sprite.queue_free()
					c.corpses.remove_at(i)
		else:e.calls-=1
		c.spawn(q.id,c.wave,species,place)
		q.returned=revive
		q.attack_delay=1.18
		c.beep("ITMBK")
		return true
	return false

func announce(e:Dictionary,p:Vector3,distance:float)->void:
	var hero:Vector3=h.player.position
	var clear:bool=not c.cast_segment(p,h.eye.global_position,false).wall
	var limit:=2.75
	if e.key=="VILE":
		var fallen:=corpse(e)
		if e.sequence%2==1 and e.raises>0 and fallen>=0:
			prepare(e,"raise",1.14)
			e.raise_id=fallen
			var q:Vector3=h.enemies[fallen].node.position
			warn(q,Color("ff9140"),.92,e.wind)
			c.shot_fx.anim("TFOG","ABCDEFGHIJ",q+Vector3.UP*.54,.047,e.wind)
			c.say(Lex.t("elite.01"),.82)
		elif e.sequence%2==1 and e.calls>0 and h.enemies.any(func(q):return not q.alive):
			prepare(e,"summon",.94)
			c.shot_fx.anim("TFOG","ABCDEFGHIJ",p,.041,e.wind)
		elif clear:
			e.blocked=0.
			prepare(e,"fire",1.22)
			warn(hero,Color("ff501a"),2.12,e.wind)
			c.shot_fx.anim("FIRE","ABCDEFGH",hero+Vector3.UP*.36,.026,e.wind)
			c.beep("VILATK")
			c.say(Lex.t("elite.02"),.75)
		else:
			e.blocked+=.24
			e.attack_delay=.24
		return
	if not clear:
		e.attack_delay=.28
		e.blocked+=.28
		return
	e.blocked=0.
	if e.key=="CYMA":
		if distance<limit:
			prepare(e,"crush",.73)
			warn(e.node.position,Color("ff9939"),3.58,e.wind)
		elif e.loss==3 or e.sequence%3==2:
			prepare(e,"spit",.74)
			warn(hero,Color("ff9939"),1.96,e.wind)
		else:prepare(e,"acid",.56)
		c.beep("MANATK")
		return
	var pattern:int=e.sequence%3
	if pattern==0:prepare(e,"sweep",.85)
	elif pattern==1 and e.loss!=3:prepare(e,"pods",.72)
	else:prepare(e,"rail",1.)
	e.base_aim=e.aim
	c.beep("BSPACT")
	c.say({"sweep":Lex.t("elite.03"),"pods":Lex.t("elite.04"),"rail":Lex.t("elite.05")}[e.spell],.61)

func cast(e:Dictionary,p:Vector3)->void:
	var high:Vector3=h.player.position+Vector3.UP*1.02
	var exposed:bool=not c.cast_segment(p,high,false).wall
	var v:Vector3=(e.aim-p).normalized()
	e.firing=.24
	e.attack_delay=1.22
	match e.spell:
		"fire":
			c.shot_fx.anim("FIRE","HGFEDCBA",e.aim,.045,.45)
			c.beep("BAREXP")
			if exposed and high.distance_to(e.aim)<2.12:c.hostile(26,p)
		"summon","raise":
			call_ally(e,e.spell=="raise")
			e.attack_delay=1.85
		"crush":
			c.shot_fx.anim("BAL1","CDE",p,.074,.29)
			c.beep("RXPLOD")
			if exposed and h.player.position.distance_to(e.node.position)<3.58:c.saw.melee(c,e,21,p)
		"spit":
			c.shot_fx.anim("BAL1","CDE",e.aim,.08,.42)
			c.beep("FIRXPL")
			if exposed and high.distance_to(e.aim)<1.96:c.hostile(16,p)
			shoot(e,p,v,10.,11,true)
		"acid","pods":
			var acid:bool=e.spell=="acid"
			for bit in [1,2]:
				if e.loss&bit:continue
				var muzzle:Vector3=h.parts.socket(e,bit)
				if c.cast_segment(p,muzzle,false).wall:continue
				var dir:Vector3=(e.aim-muzzle).normalized()
				for n in (2 if acid else 3):
					var yaw:float=([0.,.21][n] if acid else [-.21,0.,.21][n])*(1. if bit==1 else -1.)
					shoot(e,muzzle,dir.rotated(Vector3.UP,yaw),10.8+n,12 if acid else 9,acid)
			c.beep("FIRSHT" if acid else "PLASMA")
		"sweep":
			e.volley=8 if e.loss==0 else (6 if e.loss!=3 else 4)
			e.burst=e.volley
			e.pulse=0.
			e.attack_delay=1.98
		"rail":
			line_attack(e,p,v,25,.72)
			e.attack_delay=1.45 if e.loss!=3 else 1.94

func line_attack(e:Dictionary,p:Vector3,v:Vector3,dmg:int,radius:float)->void:
	var stop:Vector3=c.cast_segment(p,p+v*54.,false).point
	var target:Vector3=h.player.position+Vector3.UP*1.02
	c.trace(p,stop,Color("64dcff") if dmg>10 else Color("ffae52"),.085 if dmg>10 else .026)
	c.shot_fx.anim("PLSE","ABCDE",p,.024,.15)
	var closest:=Geometry3D.get_closest_point_to_segment(target,p,stop)
	if target.distance_to(closest)<radius and not c.cast_segment(p,target,false).wall:c.hostile(dmg,p)
	c.beep("PLASMA" if dmg>10 else "SHOTGN")
	e.firing=.15

func tick(e:Dictionary,p:Vector3,distance:float,dt:float)->void:
	if e.volley>0:
		e.pulse-=dt
		if e.pulse<=0.:
			e.pulse=.113
			var v:Vector3=(e.base_aim-p).normalized()
			var arc:=lerpf(-.26,.26,(e.burst-e.volley)/float(e.burst-1))
			line_attack(e,p,v.rotated(Vector3.UP,arc),7,.59)
			e.volley-=1
		return
	if e.wind>0.:
		e.wind=maxf(0.,e.wind-dt)
		if e.spell=="rail" and e.guard_clock<=0.:
			e.guard_clock=.058
			var ray:Vector3=(e.aim-p).normalized()
			c.trace(p,c.cast_segment(p,p+ray*48.,false).point,Color("f85225"),.018)
		e.guard_clock-=dt
		if e.wind<=0.:cast(e,p)
		return
	if distance<45. and e.attack_delay<=0.:announce(e,p,distance)
