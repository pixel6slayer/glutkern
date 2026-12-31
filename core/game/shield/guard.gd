extends RefCounted
## The only input edge eligible for a parry is a fresh press in hand.
## The dash and inventory have no access to the guard's clocks.
const Lex=preload("res://i18n/lex.gd")
const Pattern=preload("res://shield/patterns.gd")
const WINDOW=.315
const REACH=1.86
const REARM=.405
# One deflection can cover a tight cluster, but awards only one unit of
# charge and starts at most one rune. No extension from holding the trigger.
const CLUSTER=.115
const COUNTER=1.04
const Recovery=preload("res://flow53/recovery4.gd")
const Terrain=preload("res://terrain41.gd")
var telegraph:=preload("res://flow53/telegraph.gd").new()
var stream:=0.
var counter_time:=0.
var counter:Dictionary={}
var edge:=0
var cancelled:=0
var press:Dictionary={}
var melee_flash:=0.
var rune_edge:=-1
var retry:=false
var confirm:=0.
var returned:=0
const REPAIR=1.85
const CAP=72.
const NO=0
const STOP=1
const RETURN=2
var flight:=preload("res://shield/flight.gd").new()
var owned:=false
var active:=false
var held:=false
var previous:=false
var suppressed:=false
var lockout:=0.
var parry:=0.
var capacity:=CAP
var broken:=0.
var regen:=0.
var flash:=0.
var impact:=0.
var count:=0
var blocks:=0
var lift:=0.
var equip:=0.
var away:=false
var cue:=false
var age:=0.
var signal_delay:=0.
var materials:Dictionary={}

func reset(h:Node)->void:
	telegraph.clear()
	flight.clear()
	counter={}
	counter_time=0.
	melee_flash=0.
	stream=0.
	edge+=1
	cancelled=edge
	press={}
	rune_edge=-1
	retry=false
	confirm=0.
	returned=0
	owned=not h.story.on() or "s0" in h.story.ids
	active=owned and h.checkpoint.get("kit48",false)==true
	signal_delay=0.
	held=false
	previous=false
	suppressed=false
	lockout=0.
	parry=0.
	capacity=CAP
	broken=0.
	regen=0.
	flash=0.
	impact=0.
	count=0
	blocks=0
	lift=0.
	equip=0.
	away=false
	cue=false
	age=0.

func entry()->Array:
	return [capacity,broken,regen,flight.delay,lockout]

func carry(state:Array)->void:
	capacity=state[0]
	broken=state[1]
	regen=state[2]
	flight.delay=0. # 4.8/4.9 kept a post-catch delay in slot 3.
	lockout=state[4]

func lower()->void:
	telegraph.clear()
	if not press.is_empty():
		cancelled=edge
		press={}
	stream=0.
	retry=false
	held=false
	parry=0.
	cue=false

func swap(c:Node)->void:
	if not owned or c.ended<0 or c.moves.active():return
	active=not active
	c.arsenal.interrupt()
	c.alt=false
	while c.requests.has("throw48"):c.requests.erase("throw48")
	while c.requests.has("grenade"):c.requests.erase("grenade")
	while c.requests.has("ice"):c.requests.erase("ice")
	lower()
	suppressed=previous
	c.say(Lex.t("saw.on" if active else "saw.off"),1.05)
	c.beep("sh48_equip")

func ready()->bool:
	return owned and active and not away and broken<=0.

func tick(c:Node,dt:float,pressed:bool,tap:bool)->void:
	age+=dt
	telegraph.tick(c,dt)
	retry=false
	stream=maxf(0.,stream-dt)
	melee_flash=maxf(0.,melee_flash-dt)
	counter_time=maxf(0.,counter_time-dt)
	if counter_time<=0. or not c.arsenal.active(counter):counter={}
	confirm=maxf(0.,confirm-dt)
	signal_delay=maxf(0.,signal_delay-dt)
	lockout=maxf(0.,lockout-dt)
	parry=maxf(0.,parry-dt)
	flash=maxf(0.,flash-dt)
	impact=maxf(0.,impact-dt)
	regen=maxf(0.,regen-dt)
	if broken>0.:
		broken=maxf(0.,broken-dt)
		if broken==0.:capacity=CAP*.6
	elif regen<=0. and not held:capacity=minf(CAP,capacity+dt*26.)
	if not pressed and not tap:suppressed=false
	if (pressed or tap) and not previous and not suppressed and ready() and c.melee.recovering() and not c.melee.counter51:c.melee.clear()
	var allowed:=can_guard(c)
	held=allowed and (pressed or tap) and not suppressed
	if held and not previous:
		if lockout<=0. or incoming_core(c) or visible57(c):
			raise_edge(c)
		elif parry<=0.:
			# A fresh press during the miss recovery may still intercept a
			# real incoming core. Never create a window from repeated holds.
			retry=true
	if not allowed and (parry>0. or stream>0.):
		lower()
	# A tap and a held trigger have the same parry window. Releasing
	# immediately stops ordinary blocking without erasing the timed parry.
	previous=pressed or tap
	lift=move_toward(lift,float(held or parry>0.),dt*(10.2 if held else 6.3))
	equip=move_toward(equip,float(active and broken<=0.),dt*5.7)

# During recovery from a missed tap, a fresh press can still intercept
# a visible incoming core within the normal timing window. No hold refresh.
func visible57(c:Node)->bool:
	for e in c.h.enemies:
		if e.alive and e.get("lit51",false) and not e.spent56:return true
	return false

func pending_target57(c:Node)->Dictionary:
	if not ready():return {}
	for e in c.h.enemies:
		if not e.alive or e.spent56:continue
		if reserved51(e):return c.arsenal.make_target(e)
		if not e.lit51:continue
		# LT and touch are polled later in this tick. Preserve a same-frame
		# trigger + melee tap just as we do for the discrete mouse edge.
		if c.alt or parry>0. or (not previous and not suppressed and (c.read_triggers(false,not c.h.touch_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),0.,c.h.pad_axis(JOY_AXIS_TRIGGER_LEFT))&2)!=0):
			return c.arsenal.make_target(e)
	return {}

func incoming_core(c:Node)->bool:
	var centre:Vector3=c.h.player.position+Vector3.UP*1.04
	for shot in c.orbs:
		if not shot.get("green",false) or shot.get("rebound",false) or shot.time<=0.:continue
		var p:Vector3=shot.mesh.position
		if not facing(c,p) or (p-centre).dot(shot.v)>=0.:continue
		var near:=Geometry3D.get_closest_point_to_segment(centre,p,p+shot.v*minf(shot.time,WINDOW-.02))
		if near.distance_squared_to(centre)<=REACH*REACH and not c.cast_segment(centre,p,false).wall:return true
	return false

func facing(c:Node,origin:Vector3)->bool:
	var delta:Vector3=origin-(c.h.player.position+Vector3.UP*1.04)
	# Azimuth cone keeps airborne attacks readable even with a steep elevation.
	var forward:Vector3=-c.h.eye.global_basis.z
	delta.y=0.
	forward.y=0.
	return delta.length_squared()<.003 or delta.normalized().dot(forward.normalized())>=.21

func can_guard(c:Node)->bool:
	return ready() and c.ended==0 and (not c.melee.active() or c.melee.recovering()) and not c.h.ledge.active and c.bfg_time<0. and not c.moves.active() and not c.h.transit.active and not c.h.inspect_open

func raise_edge(c:Node)->void:
	edge+=1
	press={"id":edge,"paid":false}
	stream=0.
	retry=false
	c.beep("sh48_raise")
	parry=WINDOW
	telegraph.tap(c,press)
	lockout=REARM
	# Only the already displayed attack gets a reservation. It cannot
	# transfer to a different swing, generation or attacker.
	for e in c.h.enemies:
		if not e.alive or Pattern.pulse(e)<=0.:continue
		if e.get("lit51",false) or (e.get("shown51",false) and e.get("action4",0)>0 and Pattern.threat(c,e)):
			telegraph.reserve(e,press,age)

func warn(_c:Node,e:Dictionary,distance:float,dt:float)->void:
	Pattern.step(e,distance,dt)

# Simultaneously lit contacts share the same press. Staggered contacts
# retain independent presses even when the wind-ups overlap.
func reserved51(e:Dictionary)->bool:
	return e.has("claim51") and e.claim51!=null and e.claim51.id>cancelled and age<=e.until51

func signal_strength(c:Node,e:Dictionary)->float:
	var power:=Pattern.pulse(e)
	if power<=0. or reserved51(e) or c.moves.active() or c.ended!=0:return 0.
	if ready() and (previous or suppressed or not can_guard(c)):return 0.
	if c.field.freeze>0. or not facing(c,e.node.position):return 0.
	if not Pattern.threat(c,e):return 0.
	return power

# Called after (rather than before) combat resolution. Only the signal and
# its tint are updated here. Sprite poses, wounds and finishers stay intact.
func sync(c:Node)->void:
	c.falter53.sync(c)
	telegraph.sync(c)
	for e in c.h.enemies:
		if not e.alive:continue
		var was_green:bool=e.get("lit51",false) or e.get("shown51",false)
		if not was_green and not (e.get("close48",false) or e.get("dive",0.)>0. or e.get("warn50",0.)>0.):continue
		var strength:=signal_strength(c,e)
		if strength>0.:
			e.was_live4=true
			# A *new*, committed contact can re-arm a mistimed tap. The
			# same swing cannot extend its own reservation. Never auto-fire.
			lockout=0.
			cue=true
			if not e.get("lit51",false) and signal_delay<=0.:
				signal_delay=.16
				c.beep("sh48_signal")
		var spr:Sprite3D=e.sprite
		if strength<=0. and not was_green:continue
		e.shown51=strength>0.
		e.lit51=strength>0.
		spr.modulate=Color(.47,1.98,.65) if strength>0. else e.get("tone51",Color.WHITE)
		if Doom.active and spr.material_override is ShaderMaterial:
			var ink:ShaderMaterial=spr.material_override
			ink.set_shader_parameter("signal_value",2.+strength if strength>0. else e.get("base_signal51",0.))
			var light:=spr.modulate
			ink.set_shader_parameter("response",Vector3(light.r,light.g,light.b))

func award(c:Node,claim:Dictionary,contact:bool)->void:
	if claim.paid:return
	claim.paid=true
	c.tempo53.accent(c.tempo53.PARRY)
	if c.h.pad:
		for pad in Input.get_connected_joypads():Input.start_joy_vibration(pad,.42,.87,.086)
	if claim.id==edge:
		parry=0.
		lockout=0.
		stream=CLUSTER
	count+=1
	c.kit50.parry(c)
	flash=.32
	capacity=minf(CAP,capacity+11.)
	if not contact:c.beep("sh48_parry")
	c.h.flash_world.pulse(c.h.eye.global_position,-c.h.eye.global_basis.z,Color("65ffa1"),5.,.077)

func defend(c:Node,n:int,origin:Vector3,green:bool,contact:=false)->int:
	if (not held and not (green and parry>0.)) or not ready() or c.ended!=0 or c.moves.active() or not facing(c,origin):return NO
	var eye:Vector3=c.h.eye.global_position
	if green and parry>0.:
		award(c,press,contact)
		return RETURN
	blocks+=1
	impact=.16
	capacity=maxf(0.,capacity-maxf(5.,n*1.08))
	regen=1.06
	if capacity<=0.:
		broken=REPAIR
		lower()
		c.say(Lex.t("saw.break"),1.04)
		c.beep("sh48_break")
	else:
		c.beep("sh48_guard")
		c.h.flash_world.pulse(eye,-c.h.eye.global_basis.z,Color("ffc88a"),2.4,.043)
	return STOP

func melee(c:Node,e:Dictionary,n:int,origin:Vector3)->bool:
	if e.get("spent56",false):return false
	e.spent56=true
	var result:int
	if reserved51(e) and ready() and c.ended==0 and not c.moves.active():
		# A retreat can stretch a committed charge beyond the generic
		# projectile window. Honour only that telegraphed attack.
		award(c,e.claim51,true)
		result=RETURN
	elif parry>0.:result=defend(c,n,origin,true,true)
	else:result=NO
	e.claim51=null
	if result!=RETURN:
		Recovery.finish(e)
		c.injury(n,origin,true)
	elif result==RETURN:
		if e.key=="WARD":c.duel56.open_contact(c,e)
		elif e.key!="SKUL":c.falter53.apply(e,Recovery.HEAVY if e.elite or e.kind==4 else Recovery.NORMAL,true)
		Recovery.finish(e,true)
		e.firing=0.
		e.pain=.18
		e.dive=0.
		e.recoil51=.125
		flash=.32
		melee_flash=.41
		c.kick=maxf(c.kick,.79)
		c.beep("fx51_counter")
		var hand:Vector3=c.h.eye.global_position-c.h.eye.global_basis.z*.77
		var at:=hand.lerp(origin,.33)
		c.splatter53.parry(at,origin-hand,true)
		c.shot_fx.anim("PLSE","ABCDE",at,.016,.15)
		for j in 9:
			var radial:=Vector2.from_angle(j*TAU/9.)
			var velocity:Vector3=c.h.eye.global_basis*Vector3(radial.x,radial.y,-.35)
			var spark:Sprite3D=c.shot_fx.sprite("ember",at,.008,Color(1.82,1.37,.52))
			c.shot_fx.transient(spark,.14+j*.006,velocity*4.6,-.65)
		c.h.flash_world.pulse(at,c.h.eye.global_basis.z,Color("ffe7a9"),7.,.104)
		if e.key=="SKUL":
			e.recoil51=0.
			e.stagger07=0.
			counter={}
			counter_time=0.
			c.splatter53.burst(c.splatter53.EMBER,origin,origin-hand,32,1.8,"",true)
			c.splatter53.burst(c.splatter53.SPARK,origin,hand-origin,17,1.3,"",true)
			c.splatter53.wave54(origin,(origin-hand).normalized(),Color("ffbb57"),1.93)
			c.damage(e.id,maxi(1000,e.hp),"rebound",origin)
			c.beep("fx50_crack")
			return true
		if c.h.eye.global_position.distance_to(c.arsenal.centre(e))<=c.melee.REACH+.001:
			counter=c.arsenal.make_target(e)
			counter_time=COUNTER
		else:
			counter={}
			counter_time=0.
	return result==RETURN

func counter_target(c:Node)->Dictionary:
	if counter_time<=0. or not c.arsenal.active(counter):return {}
	var p:Vector3=c.arsenal.centre(counter.unit)
	if not facing(c,p) or c.h.eye.global_position.distance_to(p)>c.melee.REACH+.001:return {}
	if c.cast_segment(c.h.eye.global_position,p,false).wall:return {}
	return counter

func recoil(c:Node,e:Dictionary,dt:float)->void:
	var left:float=e.recoil51
	e.recoil51=maxf(0.,left-dt)
	var p:Vector3=e.node.position
	var eye:Vector3=c.h.eye.global_position
	var delta:Vector3=c.arsenal.centre(e)-eye
	var d:=Vector3(delta.x,0.,delta.z)
	var reach:float=c.melee.REACH-.135
	var gap:=sqrt(maxf(0.,reach*reach-delta.y*delta.y))-d.length()
	if gap<=.0 or d.length_squared()<.0001:return
	var amount:=gap*(1.-pow(e.recoil51/maxf(.00001,left),2.))
	var count:=maxi(1,ceili(amount/.16))
	var stride:=d.normalized()*amount/count
	for i in count:
		p=e.node.position
		var point:=Terrain.fit(c.h,e,p,p+stride,dt/count)
		if c.h.arch.has_method("keep_in_arena"):point=c.h.arch.keep_in_arena(p,point,e.spawn)
		var aim:Vector3=c.arsenal.centre(e)+point-p
		if point.is_equal_approx(p) or eye.distance_to(aim)>c.melee.REACH-.025 or c.cast_segment(eye,aim,false).wall:return
		for other in c.h.enemies:
			if not other.alive or other.id==e.id:continue
			var sep:float=c.h.crowd.radius(other)+c.h.crowd.radius(e)
			if point.distance_squared_to(other.node.position)<minf(sep*sep,p.distance_squared_to(other.node.position)):return
		e.node.position=point

func tint_orb(sprite:Sprite3D,mode:int,form:=0,tracking:=0)->void:
	# Amber / parry green / already reflected blue. In particular a returned
	# green plasma texture must not multiply back into its original colour.
	var key:=[sprite.texture.get_instance_id(),mode,form,tracking]
	var tint:Color=[Color(1.69,.46,.075),Color(.12,1.86,.34),Color(.24,.91,2.38)][mode]
	if not materials.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shield/surge.gdshader")
		mat.set_shader_parameter("disk",sprite.texture)
		mat.set_shader_parameter("halo",mode!=0)
		mat.set_shader_parameter("form",form)
		mat.set_shader_parameter("tracking",tracking)
		mat.set_shader_parameter("ink",Vector3(tint.r,tint.g,tint.b))
		materials[key]=mat
	sprite.material_override=materials[key]
	sprite.modulate=tint
	for child in sprite.get_children():
		if child is OmniLight3D:child.light_color=tint

func launch(c:Node,e:Dictionary,shot:Dictionary,total:=1)->void:
	if e.lane48==0:
		e.beat48=int(e.flurries48.get(e.spell,0))+1
		e.flurries48[e.spell]=e.beat48
	shot.owner=e.generation
	shot.slot=e.id
	shot.green=c.get("rules6")==null and not shot.get("lob",false) and Pattern.emerald(e.key,e.spell,e.beat48,e.lane48,total,e.loss)
	var tracking:int=c.Guidance56.launch(e,shot,total)
	e.lane48+=1
	var sprite:Sprite3D=shot.mesh
	# Never trust a source palette (including APLSA0, BAL7 and custom
	# sprites). Sprite, luminance shader and attached lights share one intent.
	var family:=0
	match e.key:
		"WHIP","PROW","GRGL":family=1
		"CYBR","FATT","BOSS","CYMA":family=2
		"DRON","VIGI","CANT","BSPI":family=3
		"SKEL","WARD","HUNT":family=4
		"HEAD","PAIN","REGN","VILE":family=5
	shot.form55=family
	tint_orb(sprite,int(shot.green),family,tracking)
	if e.lane48==1:
		c.h.flash_world.bank55.emit(sprite.global_position,Color("65ffa1" if shot.green else "ff7836"),8.+family,.096,false)
	var shape:=Vector2.ONE
	match e.key:
		"WHIP","PROW","GRGL":shape=Vector2(1.63,.65)
		"CYBR","FATT","BOSS","CYMA":shape=Vector2(1.33,1.31)
		"DRON","VIGI","CANT","BSPI":shape=Vector2(.74,1.39)
		"SKEL","WARD","HUNT":shape=Vector2(1.38,.88)
	sprite.scale=Vector3(shape.x,shape.y,1.)
	shot.trail54=0.
	shot.span54=.033 if shape.x>1.2 else .062
	for child in sprite.get_children():
		if child is OmniLight3D:child.light_energy*=1.28*maxf(shape.x,shape.y)
	if shot.green:sprite.pixel_size*=1.23
	c.orbs.append(shot)

func approach(c:Node,shot:Dictionary,p:Vector3,q:Vector3,distance:float)->bool:
	if shot.get("spent56",false) or shot.get("rebound",false) or not shot.get("green",false) or shot.get("lob",false) or shot.time<=0.:return false
	if not can_guard(c):
		if not ready() and c.moves.dash_stock>0 and distance<3.86 and facing(c,p) and not c.cast_segment(c.h.eye.global_position,p,false).wall:cue=true
		return false
	var origin:Vector3=c.h.player.position+Vector3.UP*1.04
	var incoming:Vector3=-shot.v.normalized()
	if (p-origin).dot(incoming)<-.05 or not facing(c,p):return false
	if distance>REACH:
		if cue or distance>7.8 or lockout>0. or previous or suppressed:return false
		var foot:=Geometry3D.get_closest_point_to_segment(origin,p,q+shot.v*(WINDOW-.032))
		if foot.distance_squared_to(origin)<REACH*REACH and not c.cast_segment(origin,p,false).wall:cue=true
		return false
	if parry<=0. and stream<=0. and not retry:return false
	if c.cast_segment(origin,p,false).wall:return false
	if retry:raise_edge(c)
	if stream<=0. and defend(c,shot.damage,p,true)!=RETURN:return false
	# A return is an energy echo bound to one life. It follows that life
	# even around new occluders, ignores barrels and cannot hit bystanders.
	shot.spent56=true
	shot.rebound=true
	c.duel56.reflect(c,shot)
	if rune_edge!=edge:
		rune_edge=edge
		c.kit50.runes.trigger(c,shot,c.kit50.rune)
	c.splatter53.parry(p,incoming,false)
	shot.seeker=false
	shot.slow=false
	shot.v=incoming*34.
	shot.time=1.62
	shot.damage=clampi(int(shot.damage)*4,32,84)
	tint_orb(shot.mesh,2,shot.get("form55",0))
	shot.mesh.pixel_size*=1.24
	c.shot_fx.anim("PLSE","ABCDE",p,.014,.19)
	return true

func sweep(c:Node,shot:Dictionary,p:Vector3,q:Vector3,dt:float)->bool:
	var i:int=shot.get("slot",-1)
	if i<0 or i>=c.h.enemies.size():return true
	var e:Dictionary=c.h.enemies[i]
	if not e.alive or e.generation!=shot.owner or not is_instance_valid(e.node):return true
	var aim:Vector3=c.arsenal.centre(e)
	var speed:=maxf(36.,p.distance_to(aim)/maxf(shot.time,.001))
	shot.v=p.direction_to(aim)*speed
	q=p.move_toward(aim,speed*dt)
	shot.mesh.position=q
	if q.distance_squared_to(aim)>.14 and shot.time>0.:return false
	c.damage(i,shot.damage,"rebound",aim)
	if e.alive and e.key!="WARD" and e.frozen<=0. and not e.pinned50:
		c.falter53.apply(e,Recovery.HEAVY if e.elite or e.kind==4 else Recovery.NORMAL,true)
	c.shot_fx.anim("PLSE","ABCDE",aim,.037,.24)
	c.h.flash_world.pulse(aim,Vector3.UP,Color("79dcff"),4.6,.083)
	c.beep("fx50_confirm")
	if shot.get("thunder50",false):c.kit50.runes.lightning(c,aim)
	returned+=1
	confirm=.36
	return true

func draw(s:Control)->void:
	var centre:=s.size*.5
	if melee_flash>0.:
		var t:=1.-melee_flash/.41
		var alpha:=minf(1.,melee_flash*7.)
		for j in 8:
			var dir:=Vector2.from_angle((j+.5)*PI*.25)
			var pos:=centre+dir*(18.+62.*ease(t,.47))
			s.draw_line(pos,pos+dir*(24.-18.*t),Color(1.,.77,.32,alpha),3.)
		s.txt(Lex.t("saw.counter") if not counter.is_empty() else Lex.t("saw.contact"),centre.x,centre.y-89.,20,Color(1.,.87,.55,alpha),1)
	if confirm>0.:
		var k:=minf(1.,confirm*6.)
		s.txt(Lex.t("saw.confirm"),centre.x,centre.y-64.,16,Color(.7,.95,1.,k),1)
		for i in 4:
			var d:=Vector2.from_angle(PI*.25+i*PI*.5)
			s.draw_line(centre+d*12.,centre+d*(16.+26.*confirm),Color(.46,.93,1.,k),3.)
	if flash>0. and melee_flash<=0.:
		var ratio:=flash/.32
		for i in 4:
			s.draw_arc(centre,26.+49.*(1.-ratio),PI*.5*i+.14,PI*.5*i+1.18,7,Color(.41,.98,1.,ratio),3.)
		s.txt(Lex.t("kinetic.return"),centre.x,centre.y-89.,17,Color(.61,1.,1.,ratio),1)
	elif cue and ready() and melee_flash<=0.:
		for side:float in [-1.,1.]:
			var p:=centre+Vector2(29.*side,0)
			for y:float in [-1.,1.]:
				var end:=p+Vector2(7.*side,9.*y)
				s.draw_line(p,end,Color("08101fdc"),5.)
				s.draw_line(p,end,Color("86ffe3"),2.)
		if count==0 and age>4. and not s.c.h.second.active and not held:s.txt(Lex.t("kinetic.hint"),centre.x,centre.y-92.,16,Color("92ffde"),1)
