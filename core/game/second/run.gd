extends RefCounted
const Lex=preload("res://i18n/lex.gd")
const Map=preload("res://second/map.gd")
const SAVE="user://glutkern-doom2-43.cfg"
const NAMES=["","Entryway","Underhalls","The Gantlet","The Focus","The Waste Tunnels","The Crusher","Dead Simple","Tricks and Traps","The Pit","Refueling Base","Circle of Death","The Factory","Downtown","The Inmost Dens","Industrial Zone","Suburbs","Tenements","The Courtyard","The Citadel","Gotcha!","Nirvana","The Catacombs","Barrels o’ Fun","The Chasm","Bloodfalls","The Abandoned Mines","Monster Condo","The Spirit World","The Living End","Icon of Sin","Wolfenstein","Grosse"]
# The WAD cue sheet is in score47/catalog.gd. Its indices match the map numbers.
const PLAN=[[],["m0"],["w1","g1"],["m1","h1","s0"],["p1","t01","u1"],["w4","r1"],["m4","a1","t11"],["w2","g2"],["m2","x01"],["i1","t41","m8"],["x11","f2"],["w3","x41","m9"],["m3","p2"],["t21","m6"],["i2","x21","m10"],["w6","u2"],["m5","t31"],["t61","x31","m7"],["x61","t02","t71"],["h2","x51","g3"],["t12","x71","t72"],["a2","t42","x81"],["x02","i3","x82"],["f3","x12"],["x42","t22","r2"],["t32","x32","x91"],["p3","t62","x62"],["u3","x52","x92"],["w5","x22","x101"],["x72","x102"],[],[],[]]
var active:=false
var single:=false
var number:=1
var h:Node
var modal:ColorRect
var tab:Button
var resume:Button
var fresh:Button
var line:Label
var focus_map:=1
var pending:=false
var reel:Node
func showing()->bool:return is_instance_valid(reel)
func present(code:int,dest:=-1)->bool:
	if single or not active or showing() or not preload("res://second/script44.gd").CHAPTERS.has(code):return false
	reel=preload("res://second/serial44.gd").new()
	h.arch.add_child(reel)
	if reel.open(h,code,dest):return true
	cancel()
	return false

func cancel():
	if showing():
		reel.close()
		reel.queue_free()
		reel=null
func release(movie:Node,dest:int):
	if movie!=reel:return
	cancel()
	if dest>=0 and active and pending:
		h.stage_switching=true
		advance.call_deferred(dest,h.arch.get_instance_id())

var ready_map
var saved:Dictionary={}
var replacing:=false
var buttons:Array=[]
func label()->String:return "MAP%02d   /   "%number+map_title(number)
func finds()->Array:
	var out:=[]
	if single:return out
	# Missed permanent items travel to the next armory, also after both secret maps.
	var end:=15 if number>=31 else number
	for k in range(1,end+1):
		for code in PLAN[k]:
			if code not in h.story.ids:out.append(code)
	return out

func install(host:Node,container:Control):
	h=host
	var ui=h.directory
	tab=h.make_button("DOOM II HD-2D",Color("753219"))
	tab.add_theme_font_size_override("font_size",16)
	container.add_child(tab)
	tab.pressed.connect(open)
	modal=ColorRect.new()
	modal.color=Color("050910fc")
	h.title.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.hide()
	var center:=CenterContainer.new()
	modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	panel.add_theme_stylebox_override("panel",h.skin(Color("0b161f"),Color("875238"),18))
	var col:=VBoxContainer.new()
	col.custom_minimum_size.x=1110
	col.add_theme_constant_override("separation",7)
	panel.add_child(col)
	var title=ui.row(col,42)
	ui.text(title,"DOOM II    /    HD-2D",30,ui.amber).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ui.text(title,"@doom.entry",17,ui.ice)
	var bar=ui.row(col,46)
	resume=ui.button(bar,Lex.t("menu.continue"),"874329")
	fresh=ui.button(bar,Lex.t("doom.start"),"373037")
	var back=ui.button(bar,"@menu.back","152633")
	resume.pressed.connect(continue_game)
	fresh.pressed.connect(new_game)
	back.pressed.connect(close)
	line=ui.text(col,"",17,ui.ice)
	col.add_child(HSeparator.new())
	ui.text(col,"@doom.single",18,ui.amber)
	for y in 8:
		var row=ui.row(col,48)
		for x in 4:
			var k:=1+x+4*y
			var b=ui.button(row,"%02d   "%k+map_title(k),"152836" if y%2==0 else "10202c")
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size",16)
			b.clip_text=false
			b.pressed.connect(start.bind(k,true))
			buttons.append(b)
func opened()->bool:return is_instance_valid(modal) and modal.visible
func refresh_saved():
	saved={}
	var cfg:=ConfigFile.new()
	if cfg.load(SAVE)==OK and cfg.get_value("run","schema",0)==1:
		var d=cfg.get_value("run","entry",{})
		if d is Dictionary and d.get("map",0) in range(1,33) and d.get("ids") is Array and d.get("inv") is Dictionary:
			if d.inv.is_empty() or (d.inv.has_all(["hp","gear","ammo","rage","armor","kills","saws","finishes","elapsed"]) and d.inv.ammo is Array and d.inv.ammo.size()==4):saved=d

func open():
	if h.endless.enabled or h.stage_switching:return
	refresh_saved()
	replacing=false
	fresh.text=Lex.t("doom.start")
	resume.disabled=saved.is_empty() or saved.get("done",false)
	resume.text=Lex.t("menu.continue") if resume.disabled else Lex.t("doom.resume")%saved.map
	line.text=Lex.t("doom.complete") if saved.get("done",false) else Lex.t("doom.hint")
	if h.practice and not active:h.return_campaign()
	h.menu.hide()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.hide()
	modal.show()
	if active and single:buttons[number-1].grab_focus()
	elif not resume.disabled:resume.grab_focus()
	else:fresh.grab_focus()
func close():
	modal.hide()
	h.menu.show()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.show()
	h.update_labels()
	if tab.is_visible_in_tree():tab.grab_focus()
	else:h.play_button.grab_focus()
func continue_game():
	if not saved.is_empty():start(saved.map,false,saved)
func new_game():
	if not saved.is_empty() and not replacing:
		replacing=true
		fresh.text=Lex.t("menu.replace")
		line.text=Lex.t("doom.confirm")
		return
	start(1,false)
func write(done:=false):
	if not active or single:return
	var cfg:=ConfigFile.new()
	cfg.set_value("run","schema",1)
	cfg.set_value("run","entry",{"map":number,"done":done,"ids":h.story.ids.duplicate(),"inv":h.checkpoint.duplicate(true),"difficulty":h.difficulty,"legacy":h.fight.arsenal.legacy.duplicate(),"ice":h.fight.ice_selected})
	h.save_error=cfg.save(SAVE+".tmp")!=OK
	if not h.save_error:h.save_error=DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))!=OK
func start(k:int,test:bool,resume_data:Dictionary={},travel:=false)->bool:
	if not Doom.ii:
		line.text=Lex.t("doom.wad")
		return false
	if h.endless.enabled:return false
	var parsed:=Map.new()
	var error:=parsed.read(Doom.lib.source,k)
	if not error.is_empty():
		line.text=error
		h.menu_status.text=error
		return false
	if opened():close()
	if h.practice and not active:h.return_campaign()
	if not active:
		h.held_state={"entry":h.restart.entry.duplicate(true),"stage":h.stage_id,"checkpoint":h.checkpoint.duplicate(true),
			"badges":h.badges,"victory":h.victory,"playing":h.playing,"active":h.fixed.active,"index":h.fixed.step,
			"legacy":h.fight.arsenal.legacy.duplicate(),"ice":h.fight.ice_selected,"difficulty":h.difficulty,
			"ids":h.story.ids.duplicate(),"aim":h.aim_sens,"god":h.god_mode,"record":h.was_record}
	h.lab.leave()
	h.practice=true
	h.playing=false
	h.start_confirm=false
	h.victory=false
	h.badges=0
	h.fixed.active=false
	active=true
	single=test
	number=k
	pending=false
	ready_map=parsed
	h.difficulty=clampi(resume_data.get("difficulty",h.difficulty),0,2)
	h.story.restore(resume_data)
	h.checkpoint=resume_data.get("inv",{}).duplicate(true)
	h.fight.arsenal.legacy.assign(resume_data.get("legacy",[false,false]))
	h.fight.ice_selected=resume_data.get("ice",false)
	h.change_stage(4)
	write()
	h.set_menu(false)
	if travel or resume_data.is_empty():present(k)
	return true

func build()->Node3D:
	var level=preload("res://second/world.gd").new()
	if ready_map==null:
		ready_map=Map.new()
		var msg=ready_map.read(Doom.lib.source,number)
		if msg!="":push_error(msg)
	level.m=ready_map
	level.h=h
	ready_map=null
	return level
func finish(k:int):
	if pending or showing():return
	pending=true
	if present(-number,k):return
	h.stage_switching=true
	advance.call_deferred(k,h.arch.get_instance_id())
func advance(k:int,instance:int):
	if not active or h.arch.get_instance_id()!=instance:return
	pending=false
	h.stage_switching=false
	if single or k==0:
		if not single:write(true)
		var message:=Lex.t("doom.map")+label()+Lex.t("doom.cleared") if single else Lex.t("doom.finished")
		var result_music:=35 if single else 31
		h.return_campaign()
		h.fight.score.strict47.after=result_music
		h.fight.score.strict47.result_label=message
		h.menu_status.text=message
		h.bench.panel.notify(message)
		return
	var c=h.fight
	var ck:={"brink59":c.brink59.save(),"combat50":c.kit50.state(),"kit48":c.saw.active,"selected":c.current_slot(),"guns9":c.shared9(),"cores":c.bfg_cells,"ssg":c.double_barrel,"badges":0,"hp":maxi(1,c.hp),"armor":c.armor,"ammo":c.ammo.duplicate(),"gear":c.gear,"rage":c.rage,"kills":c.kills,"saws":c.saws,"finishes":c.finishes,"elapsed":c.elapsed}
	if not start(k,false,{"inv":ck,"ids":h.story.ids.duplicate(),"legacy":c.arsenal.legacy.duplicate(),"ice":c.ice_selected},true):h.set_menu(true)

static func map_title(k:int)->String:
	return Lex.t("doom.map%02d"%k).to_upper().replace("ß","SS")

func retranslate()->void:
	for i in buttons.size():
		buttons[i].text="%02d   "%(i+1)+map_title(i+1)
