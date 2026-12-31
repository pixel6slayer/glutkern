extends RefCounted
## This is the only writer of a positive Marauder window. Generation and
## timer must agree, even on a recycled slot or while a part is missing.
const Lex=preload("res://i18n/lex.gd")
const WINDOW=1.52
const DEFENSE=.48

static func spawn(e:Dictionary)->void:
	e.open_life56=-1
	e.immune56=0.
	e.combo56=0
	e.fast56=false
	e.ranged56=0

static func blocked(e:Dictionary)->bool:
	return e.key=="WARD" and (e.get("exposed",0.)<=0. or e.get("open_life56",-1)!=e.get("generation",-2))

static func open_contact(c:Node,e:Dictionary,parried:=true)->void:
	if e.key!="WARD" or not e.alive or not e.spent56:return
	if e.id>=0 and e.id<c.h.enemies.size() and is_same(e,c.h.enemies[e.id]):_open(c,e,parried)

static func reflect(c:Node,shot:Dictionary)->void:
	var slot:int=shot.get("slot",-1)
	if slot<0 or slot>=c.h.enemies.size() or not shot.get("green",false) or not shot.get("rebound",false):return
	var e:Dictionary=c.h.enemies[slot]
	if e.alive and e.key=="WARD" and e.generation==shot.get("owner",-1):_open(c,e)

static func _open(c:Node,e:Dictionary,parried:=true)->void:
	if not blocked(e):return
	e.open_life56=e.generation
	e.exposed=WINDOW
	e.guard41=0.
	e.evade=0.
	e.combo56=0
	e.fast56=false
	e.ranged56=0
	c.falter53.apply(e,preload("res://flow53/recovery4.gd").HEAVY if parried else .57,true)
	e.pain=.33
	e.attack_delay=.22
	e.reaction52=Vector3(.14*e.side50,.115,.39)
	e.reaction_time52=.39
	var p:Vector3=c.arsenal.centre(e)
	var axis:Vector3=p.direction_to(c.h.eye.global_position)
	c.splatter53.burst(c.splatter53.METAL,p,axis,23,1.45,"",true)
	c.splatter53.impact.wave(p,axis,Color("ffd068"),1.42,true)
	c.h.flash_world.pulse(p,axis,Color("ffb649"),13.,.11)
	c.beep("fx50_crack")

static func tick(e:Dictionary,dt:float)->void:
	e.immune56=maxf(0.,e.immune56-dt)
	if e.exposed<=0.:return
	e.exposed=maxf(0.,e.exposed-dt)
	if e.exposed>0.:return
	# Recovery is not an interruptible cast. Status effects, lingering
	# fire, near-death and repeated low-power hits cannot bank more time.
	e.open_life56=-1
	e.stun48=0.
	e.stagger07=0.
	e.frozen=0.
	e.fire=0.
	e.shock52=0.
	e.reaction_time52=0.
	e.pain=0.
	e.immune56=DEFENSE
	e.evade=.205
	e.side50=-e.side50
	e.attack_delay=.245
	e.guard41=.38

static func move(e:Dictionary,dir:Vector3,dist:float,time:float)->Vector3:
	var side:=Vector3(-dir.z,0.,dir.x)*float(e.side50)
	if e.evade>0.:return (side-dir*.24).normalized()*8.35
	if dist>6.2:return (dir+side*.46*sin(time*4.+e.id)).normalized()*6.68
	if e.combo56==1:return (dir*clampf(dist-1.62,-.54,1.)+side*.64).normalized()*5.2
	return (side*.84+dir*clampf(dist-2.8,-1.,1.)).normalized()*4.6

static func ranged(c:Node,e:Dictionary,dist:float)->void:
	# Two patterns, then make an approach instead of staying at range.
	if e.immune56>0. or (e.ranged56>=2 and dist<15.):
		e.attack_delay=.25
		return
	var axe:bool=e.sequence%3!=1
	c.encounters.prepare(e,"duel" if axe else "fan",.56 if axe else .44)
	e.lock48=true
	e.ranged56+=1
	c.beep("SKEPCH" if axe else "SGTATK")

static func draw(s:Control,e:Dictionary,center:float,y:float)->void:
	var open:=not blocked(e)
	var color:=Color("ffcb69" if open else "c3d7e4")
	s.draw_rect(Rect2(center-143.,y,286.,4.),Color("211b20"))
	s.draw_rect(Rect2(center-143.,y,286.*(e.exposed/WINDOW if open else 1.),4.),color)
	var text:=Lex.t("enemy.WARD").to_upper()+"   /   "+Lex.t("boss.04" if open else "slip56.guard")
	s.txt(text,center,y-18.,s.fit(text,20,343.),color,1)
