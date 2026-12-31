extends "res://level_lab/session.gd"
## The stock lab owns real input, player, pause, RNG snapshot and restore.
const Theme5=preload("res://ui62/theme.gd")
const Route5=preload("res://traversal3/route.gd")
var shield:=false
var fingers:Dictionary={}
var log5:Array=[]
var elapsed:=0.

func snapshot()->void:
	super()
	h.story=preload("res://city_court/starter.gd").new()

func build()->Node3D:
	Doom.zone=4
	return preload("res://city_court/garage.gd").new()

func restart(rebuild:bool)->void:
	if h.field3!=null:h.field3.remove()
	var data:={"map":0,"seed":base.seed,"level":1,"life":70,"hp":70,"armor":0,"shield":70,
		"cap0":10,"cap1":34,"cap2":56,"cap3":7,"a0":9,"a1":0,"a2":0,"a3":0,"a4":0,
		"gun":0,"slot0":4,"slot1":1,"i":0,"g":0,"saw":2 if shield else 0,
		"c1":0,"c2":0,"c3":0,"c4":1}
	for i in 8:
		data["m"+str(i)]=0
		if i>=1 and i<=6:data["w"+str(i)]=0
	base=cfg.clean(data)
	super(rebuild)
	expand(8)
	log5.clear()
	elapsed=0.
	var route:=Route5.new()
	route.fired.connect(on_signal)
	if not route.install(h,h.arch,h.arch.plan(base.seed)):
		push_error("P3 "+route.error)
		leave()
		return
	h.arch.signal_state({})
	# A short detour pays for the next engagement. No passive refills or
	# automatic armour. Normal pickup radius, capacity and line of sight.
	for cache in [h.arch.PIT,h.arch.TARGET,Vector3(11,0,-4),Vector3(-.2,0,-13)]:
		h.fight.drop(cache,2,1)
	for at in [Vector3(-13.6,0,-5.7),Vector3(18,4,1.8)]:
		h.fight.drop(at,0,12)
	strip.queue_redraw()

func on_signal(id:String,what:String)->void:
	if what=="trigger" and log5.any(func(row):return row[1]==id):return
	log5.append([trial.steps,id,what])

func swap()->void:
	shield=not shield
	again()

func refresh(_redraw:=false)->void:
	if is_instance_valid(strip):strip.queue_redraw()

func after_step()->void:
	if not active or paused or h.field3==null or trial.complete or h.fight.ended!=0:return
	trial.steps+=1
	elapsed=trial.steps/float(Engine.physics_ticks_per_second)
	var flags:Dictionary=h.field3.flags
	h.arch.signal_state(flags)
	if flags.has("exit"):
		trial.complete=true
		previous_run={"seed":base.seed,"shield":shield,"steps":trial.steps,"hp":h.fight.hp,
			"events":log5.duplicate(true),"rescues":h.field3.rescues,"resets":h.arch.resets}
		print("P3_RESULT ",JSON.stringify(previous_run))
		show_panel()
	if trial.steps%5==0:strip.queue_redraw()

func leave()->void:
	if h.field3!=null:h.field3.remove()
	fingers.clear()
	super()

func unpause()->void:
	if trial.complete:again()
	else:super()

func consume(event:InputEvent)->bool:
	if active and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		if event is InputEventScreenDrag:return paused or fingers.has(event.index)
		if not event.pressed:return fingers.erase(event.index) or paused
		var zoom:=minf(strip.size.x/1240.,strip.size.y/740.)
		var local:Vector2=(event.position-strip.size*.5)/zoom
		if paused:
			fingers[event.index]=true
			if absf(local.x)<305. and local.y> -45. and local.y<145.:
				if local.y<5.:unpause()
				elif local.y<52.:swap()
				elif local.y<89.:again()
				else:leave()
			return true
	return super(event)

func site_title()->String:
	return strip.tr07("Hafenring P3","Harbor Loop P3").to_upper()

func sector_name()->String:
	var p:Vector3=h.player.position
	if p.z< -23. and absf(p.x)<4.:return strip.tr07("Nordschleuse","North lock")
	if p.x< -7. and p.z<12.5 and p.z> -7.52:return strip.tr07("01 Werkstatt","01 Workshop")
	if p.x< -6. and p.z<= -7.52 and p.z> -15.:return strip.tr07("Pumpenhaus","Pump house")
	if p.x>2. and p.z<4.2 and p.z> -12.1:
		if p.y>3.:return strip.tr07("02 Ladedeck","02 Cargo deck")
		return strip.tr07("Unterbau","Undercroft")
	if p.z<= -12.1:return strip.tr07("Nordkai","North quay")
	return strip.tr07("Kranbahn","Crane bay")

func draw_course(s:Control)->void:
	if h.field3==null:return
	var f:Dictionary=h.field3.flags
	var zoom:=minf(s.size.x/1240.,s.size.y/740.)
	var objective:String
	if trial.complete:objective=s.tr07("P3  •  Sektor gesichert","P3  •  Sector clear")
	elif not f.has("shortcut") and h.eye.global_position.distance_to(h.arch.HATCH)<3.45:
		objective=s.tr07("Gitter • Dash oder Nahkampf","Grating • Dash or melee")
	elif f.has("call") and not f.has("alarm"):
		objective=s.tr07("Alarm • Wachablösung","Alarm • Incoming patrol")
	elif not f.has("pit") or not f.has("roof"):
		var west:String=s.tr07("01 Werkstatt","01 Workshop")
		var deck:String=s.tr07("02 Ladedeck","02 Cargo deck")
		objective=s.tr07("Kontaktfeld betreten   ","Step on   ")+(deck if f.has("pit") else west if f.has("roof") else west+" + "+deck)
	elif not f.has("power"):objective=s.tr07("Zufahrten sichern","Clear the approaches")
	else:objective=s.tr07("P3 Nordschleuse  •  Tunnel durchqueren","P3 North lock  •  Cross the tunnel")
	if paused:s.draw_rect(Rect2(Vector2.ZERO,s.size),Color(.01,.02,.03,.69))
	s.draw_set_transform(s.size*.5 if paused else Vector2(s.size.x*.5,12.*zoom),0,Vector2.ONE*zoom)
	var y:=-143 if paused else 0
	s.draw_rect(Rect2(-316,y,632,300 if paused else 57),Color(.027,.051,.073,.92))
	s.draw_rect(Rect2(-316,y,5,300 if paused else 57),Theme5.COOL)
	var kit:String=s.tr07("Schild","Shield") if shield else s.tr07("Ohne Schild","No shield")
	s.line("01   /   02     •     %s     •     %.1f s     •     %06d"%[kit,elapsed,base.seed],y+21,17,Theme5.DIM)
	s.line(objective,y+46,21,Theme5.LIGHT)
	if paused:
		s.line(s.tr07("Rampe • Sprungfeld • Kletterwand R3 / X (PC)","Ramp • Pad • Climb R3 / X (PC)"),y+77,18,Theme5.WARM)
		s.line(s.tr07("A   Nochmal","A   Again") if trial.complete else s.tr07("A / ESC   Weiter","A / ESC   Resume"),-8,25,Theme5.COOL)
		s.line(s.tr07("X / F2   Neustart ohne Schild","X / F2   Restart without shield") if shield else s.tr07("X / F2   Neustart mit Schild","X / F2   Restart with shield"),37,23,Theme5.LIGHT)
		s.line(s.tr07("View / R   Wiederholen","View / R   Retry"),74,22,Theme5.LIGHT)
		s.line(s.tr07("Y / Q   Labor verlassen","Y / Q   Leave lab"),116,21,Theme5.WARM)
