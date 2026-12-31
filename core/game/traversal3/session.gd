extends "res://level_lab/session.gd"
const T3=preload("res://ui62/theme.gd")
const L3=preload("res://i18n/lex.gd")
const Route=preload("res://traversal3/route.gd")
var lane:=0
var fingers3:Dictionary={}
var elapsed:=0.

func build()->Node3D:
	Doom.zone=4
	var room:=preload("res://traversal3/workshop.gd").new()
	room.lane=lane
	return room

func consume(event:InputEvent)->bool:
	if active and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		if event is InputEventScreenDrag:return paused or fingers3.has(event.index)
		if not event.pressed:
			if fingers3.erase(event.index):return true
			return paused
		var zoom:=minf(strip.size.x/1240.,strip.size.y/740.)
		var local:Vector2=(event.position-strip.size*.5)/zoom
		if paused:
			fingers3[event.index]=true
			if absf(local.x)<305. and local.y> -45. and local.y<145.:
				if local.y<5.:unpause()
				elif local.y<52.:swap()
				elif local.y<89.:again()
				else:leave()
			return true
		if h.field3!=null and not h.field3.relics.tool.is_empty() and absf(local.x)<210. and absf(local.y+strip.size.y*.30/zoom)<25.:
			fingers3[event.index]=true
			h.field3.relics.use_tool()
			return true
	return super(event)

func restart(rebuild:bool)->void:
	if h.field3!=null:h.field3.remove()
	base=cfg.clean({"map":0,"seed":base.seed,"gun":4,"saw":1,"a0":36,"cap0":36,"armor":25})
	super(rebuild)
	elapsed=0.
	var route:=Route.new()
	route.authored_modules=true
	if not route.install(h,h.arch,h.arch.defs,lane==1):push_error("A3 "+route.error)
	strip.queue_redraw()

func swap()->void:
	lane=(lane+1)%5
	restart(true)

func refresh(_redraw:=false)->void:
	strip.queue_redraw()

func after_step()->void:
	if not active or paused or h.field3==null:return
	if h.fight.ended==0:replenish()
	if not trial.complete:
		elapsed+=1./Engine.physics_ticks_per_second
		trial.complete=h.field3.flags.has("exit")
		if trial.complete:show_panel()
	strip.queue_redraw()

func leave()->void:
	if h.field3!=null:h.field3.remove()
	super()

func draw_course(s:Control)->void:
	var zoom:=minf(s.size.x/1240.,s.size.y/740.)
	var objective:String=L3.t("a3."+str(lane))
	var hint:String=[s.tr07("R3 / X (PC) • A lösen • B Dash","R3 / X (PC) • A jump off • B dash"),
		s.tr07("A • SSG + LT / RMB • A lösen","A • SSG + LT / RMB • A release"),
		s.tr07("R3 / X (PC) • am Schalter seitlich vorbei","R3 / X (PC) • strafe around switch"),
		s.tr07("Abwärts blicken • A halten zum Auftauchen","Look down • hold A to surface"),
		s.tr07("SSG • L3 Schild / Mods","SSG • L3 shield / mods")][lane]
	if paused:s.draw_rect(Rect2(Vector2.ZERO,s.size),Color(.01,.02,.03,.69))
	s.draw_set_transform(s.size*.5 if paused else Vector2(s.size.x*.5,12.*zoom),0,Vector2.ONE*zoom)
	var y:=-143 if paused else 0
	s.draw_rect(Rect2(-316,y,632,300 if paused else 83),Color(.027,.051,.073,.95))
	s.draw_rect(Rect2(-316,y,5,300 if paused else 83),T3.COOL)
	s.line("%s   /   0%d   •   %.1f s   •   START / ESC"%[L3.t("a3.title").to_upper(),lane+1,elapsed],y+22,17,T3.WARM)
	s.line(objective,y+49,23,T3.LIGHT)
	if h.touch_active():
		hint=[s.tr07("Faust • Sprung • Dash","Fist • Jump • Dash"),s.tr07("Sprung • SSG + Mod","Jump • SSG + mod"),
			s.tr07("Faust • am Schalter vorbei","Fist • move past switch"),s.tr07("Abwärts blicken • Sprung","Look down • jump"),
			s.tr07("SSG • Schild / Mods","SSG • shield / mods")][lane]
	s.line(hint,y+72,18,T3.DIM)
	if paused:
		s.line(s.tr07("ZIEL ERREICHT","FINISHED") if trial.complete else s.tr07("A / ESC   Weiter","A / ESC   Resume"),-8,25,T3.COOL)
		s.line(s.tr07("X / F2   Nächste Strecke","X / F2   Next lane"),37,24,T3.LIGHT)
		s.line(s.tr07("View / R   Wiederholen","View / R   Retry"),74,22,T3.LIGHT)
		s.line(s.tr07("Y / Q   Labor verlassen","Y / Q   Leave lab"),116,21,T3.WARM)
