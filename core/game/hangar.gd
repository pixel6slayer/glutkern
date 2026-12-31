extends "res://first_person.gd"
const Lex=preload("res://i18n/lex.gd")
## Independent combat branch of the Hangar light prototype. No game data bundled.
const NEW_MAP:=preload("res://sectors.gd")
const Arena=preload("res://arena.gd")
const NAMES:=["HANGAR","PUMPWERK","GIESSEREI","DEIMOS","INFERNO CITY","ASCHENTOR","KESSELSCHACHT","SIGNALSCHLUCHT","NACHTWERFT","BLUTDOM"]
var film_button:Button
var director:CanvasLayer
var mission_btn:Button
var directory:=preload("res://map_directory.gd").new()
var fixed:=preload("res://itinerary.gd").new()
var transit:=preload("res://traversal.gd").new()
var practice:=false
var endless:=preload("res://endless.gd").new()
var second:=preload("res://second/run.gd").new()
var story:=preload("res://progression.gd").new()
var modes:Array[Button]=[]
var parts:=preload("res://parts.gd").new()
var bench:=preload("res://combat60/session.gd").new()
var lab:=preload("res://theatre.gd").new()
var held_state:Dictionary={}
const SAVE_PATH:="user://glutkern.cfg"
const WEB_SAVE_PATH:="user://glutkern25-mobile.cfg"
const FACE=preload("res://core52.tres")
var checkpoint:Dictionary={}
var victory:=false
var difficulty:=1
var field3:RefCounted # Optional, owned by a single installed stage.
var ledge:=preload("res://ledge.gd").new()
var crowd:=preload("res://crowd.gd").new()
var playing:=false
var title:Control
var load_btn:Button
var play_button:Button
var diff_button:Button
var music_button:Button
var fresh_button:Button
var saved_music:=false
var qa_campaign:=false
var qa_spot:=false
var cinematic:=false
var start_confirm:=false
var restart:=preload("res://level_restart.gd").new()
var aim_sens:=1.
var wheel:=false
var pad_wheel:=false
var pad_wheel_down:=false
var pad_wheel_time:=0.
var pad_wheel_choice:=-1
var pad_look_filtered:=Vector2.ZERO
var web_gyro:JavaScriptObject
var web_lifecycle:JavaScriptObject
var deck_gyro:=preload("res://deck_gyro.gd").new()
var deck_gyro_button:Button
var deck_gyro_gain:Button
var deck_gyro_axes:Button
var hardware:=preload("res://handheld.gd").new()
var web_layout:JavaScriptObject
var web_log:JavaScriptObject
var web_log_elapsed:=0.
var web_layout_serial:=-1
var safe_normalized:=Vector4.ZERO

var pad_wheel_device:=-1
const WHEEL_DELAY:=.18
const PAD_LAYOUT:={"shield48":JOY_BUTTON_LEFT_STICK,"jump_small":JOY_BUTTON_A,"dash07":JOY_BUTTON_B,
	"punch2":JOY_BUTTON_X,"flame":JOY_BUTTON_Y,
	"controller_equipment":JOY_BUTTON_LEFT_SHOULDER,"controller_wheel":JOY_BUTTON_RIGHT_SHOULDER,
	"setup_menu":JOY_BUTTON_START,"controller_melee":JOY_BUTTON_RIGHT_STICK,
	"controller_mod_swap":JOY_BUTTON_DPAD_UP,"controller_equipment_swap":JOY_BUTTON_DPAD_LEFT,
	"controller_crucible":JOY_BUTTON_DPAD_RIGHT}
var wheel_dir:=Vector2.ZERO
var choice:=0
var pad:=false
var pad59:=preload("res://brink59/pad.gd").new()
var closing:=false
var external_sprites:=false
var badges:=0
var best:=0.
var was_record:=false
var sens_button:Button
var exit_beacon:Node3D
var save_error:=false
const COMBAT := preload("res://combat.gd")
const ARCH := preload("res://architecture.gd")

const PREFS := "user://setup.cfg"
const PLAYER_START := Vector3(0,0.07,9.3)
const TEST_FRAMES := "ABCD"

var arch: Node3D
var rules6:RefCounted
var fight: Node
var qa_combat:=false
var qa_combat_shot:=false
var qa_strike_hp:=0
var qa_pos:=Vector3.ZERO
var hud: CanvasLayer
var status: Label
var hint: Label
var build_badge: Label
var context: Label
var menu: PanelContainer
var menu_status: Label
var pick: FileDialog
var setup_title: Label
var enemies: Array[Dictionary] = []
var bank: Dictionary = {}
const PUMP := preload("res://pumpwerk.gd")
var rail46:=preload("res://rail/dispatch.gd").new()
var stage_id:=0
var stage_switching:=false
var qa_stage:=false
var qa_pump_shot:=false
const MUZZLE := preload("res://muzzle07.gd")
var flash_world: Node3D
var qa_shotlight := ""
var qa_glory := false
var qa_saw := false
var qa_moves := false
var qa_dash_start := Vector3.ZERO
var original_count: int = 0
var inspect_open := false
var door_open := false
var shadow_on := true
var sprite_proxy_test := false
var motion_on := true
var source_state := 0
var clock := 0.0
var motion_clock := 0.0
var qa := false
var qa_frame := 0
var qa_lights: Array[Transform3D] = []
var qa_actor := Vector3.ZERO
var qa_shot := ""
var shadow_track := ""
var can_fps := true
var render_stats := false
var last_fps_update := 0.0
var qa_require_sprites := false
var qa_failed := false
var shafts_on := true
var qa_mask := PackedByteArray()

var web_build:=false
var web_mobile_render_trim:=false
var touch_enabled:=false
var touch_ui:Node2D
var god_mode:=false
var god_button:Button
var qa_mobile:=false

func map_layout()->int:
	return endless.layout if endless.enabled else (fixed.layout if fixed.active else 0)

func route_depth()->int:
	return endless.depth if endless.enabled else (fixed.step+1 if fixed.active else 1)

func in_progress()->bool:
	return playing or (fixed.step>0 if fixed.active else stage_id>0) or not story.ids.is_empty()

var compact_ui:=OS.has_feature("web")

func _ready() -> void:
	configure_menu_pad()
	deck_gyro.setup()
	hardware.setup(self)
	story.h=self
	get_tree().auto_accept_quit=false
	var args := OS.get_cmdline_user_args()
	web_build=OS.has_feature("web")
	qa_mobile=args.has("--qa-mobile")
	touch_enabled=(web_build and bool(JavaScriptBridge.eval("window.matchMedia('(pointer:coarse)').matches || navigator.maxTouchPoints > 0"))) or qa_mobile
	web_mobile_render_trim=web_build and touch_enabled
	if web_build:
		max_fps_web()
		web_layout=JavaScriptBridge.get_interface("GlutViewport")
		web_log=JavaScriptBridge.get_interface("GlutGameLog")
		sync_web_layout()
		get_viewport().size_changed.connect(apply_safe_interface)

		get_viewport().positional_shadow_atlas_size=2048
		get_viewport().scaling_3d_scale=.75
		if not Doom.active and not Doom.mount("/glut-user.wad"):
			JavaScriptBridge.eval("window.glutBootError="+JSON.stringify(Doom.error_pair()))
			return
	if args.has("--switch-tests"):
		switch_test(args)
		return
	if not Doom.active:
		var explicit_path:=opt(args,"--wad")
		if not explicit_path.is_empty():
			if not Doom.mount(explicit_path):
				printerr(Doom.error)
				get_tree().quit(2)
				return
		else:
			var cfg:=ConfigFile.new()
			if cfg.load(PREFS)==OK:
				var stored:String=cfg.get_value("doom","wad","")
				if not stored.is_empty() and FileAccess.file_exists(stored):Doom.mount(stored)
			if not Doom.active:
				var bin:=OS.get_executable_path().get_base_dir()
				if OS.get_name()=="macOS":bin=bin.path_join("../../..").simplify_path()
				for filename in DirAccess.get_files_at(bin):
					if filename.to_lower()=="doom2.wad" and Doom.mount(bin.path_join(filename)):break
	if not Doom.active:
		if DisplayServer.get_name()=="headless":
			printerr(Lex.t("wad.06"))
			get_tree().quit(2)
			return
		set_physics_process(false)
		set_process_unhandled_input(false)
		set_process_input(false)
		var loader:=preload("res://load_archive.gd").new()
		add_child(loader)
		loader.confirmed.connect(swap_wad)
		return
	qa_campaign=args.has("--qa-campaign")
	qa_spot=args.has("--qa-spot")
	cinematic=args.has("--title")
	if args.has("--sector"): stage_id=Arena.ORDER[clampi(int(opt(args,"--sector"))-1,0,NAMES.size()-1)]
	if web_build or normal_launch(args):read_save()
	qa = args.has("--qa-check")
	qa_combat=args.has("--qa-combat")
	qa_moves=args.has("--qa-moves")
	qa_stage=args.has("--qa-stage")
	qa_pump_shot=args.has("--qa-pump-shot")
	if qa_pump_shot: stage_id=1
	qa_glory=args.has("--qa-glory-shot")
	qa_saw=args.has("--qa-saw-shot")
	qa_require_sprites = args.has("--qa-original")
	qa_shot = opt(args,"--qa-shot")
	qa_shotlight = opt(args,"--qa-shotlight")
	var combat_shot:=opt(args,"--qa-kampf-shot")
	qa_combat_shot=not combat_shot.is_empty()
	if qa_combat_shot: qa_shot=combat_shot
	shadow_track = opt(args,"--qa-mode")
	can_fps = DisplayServer.get_name() != "headless"
	configure_input()
	Doom.zone=Arena.ZONE[stage_id]
	arch=second.build() if second.active else Arena.build(stage_id,map_layout())
	add_child(arch)
	if not second.active and not bench.active:Arena.widen(arch,stage_id)
	if web_mobile_render_trim or hardware.trim():arch.set_mobile_render_trim(true)
	create_player()
	player.position=Arena.start(stage_id)
	flash_world=MUZZLE.new()
	add_child(flash_world)
	if web_mobile_render_trim or hardware.trim():flash_world.set_mobile_render_trim(true)
	build_interface()
	if web_build:apply_safe_interface()
	build_bank()
	create_enemies()
	if not qa and (qa_shot.is_empty() or qa_combat_shot):
		fight=COMBAT.new()
		add_child(fight)
		fight.music_on=saved_music
		endless.setup(self)
		fight.setup(self,qa_combat or qa_combat_shot or qa_moves or qa_stage or qa_campaign or qa_spot)
		restart.capture(self)
		lab.setup(self)
		bench.install(self)
		if touch_enabled:
			var overlay:=CanvasLayer.new()
			overlay.layer=20
			add_child(overlay)
			touch_ui=preload("res://touch_glut.gd").new()
			touch_ui.h=self
			touch_ui.enabled=true
			overlay.add_child(touch_ui)
		Input.joy_connection_changed.connect(controller_changed)
		controller_changed(-1,false)
		if qa_mobile:
			var test:=preload("res://mobile_test.gd").new()
			add_child(test)
			test.run.call_deferred(self)
		if qa_campaign or qa_spot:
			var runner:=preload("res://verify.gd").new()
			add_child(runner)
			runner.run(self,args)
		if args.has("--weapon"):
			var slot_id:=int(opt(args,"--weapon"))-1
			if slot_id==4 and Doom.ii:fight.toggle_double(true)
			else:fight.select_gear(slot_id)
		if qa_combat_shot:
			fight.quiet=100.0
			fight.toast_time=0.0
			if args.has("--qa-cannon"): fight.select_gear(1)
	if shadow_track == "ohne": toggle_shadows()
	if shadow_track == "proxy": toggle_proxy_test()
	if shadow_track == "kalt":
		switch_light()
		switch_light()
	if not qa_shot.is_empty():
		player.position=Vector3(0,0.07,6.65) if qa_pump_shot else Vector3(0,0.07,5.25)
		motion_clock=2.2
		motion_on=false
	if can_fps and not qa and not qa_combat and not qa_moves and not qa_stage and qa_shot.is_empty():
		set_menu(not qa_campaign and not qa_spot)
	elif qa:
		qa_lights = [arch.warm_light.transform, arch.opposite_light.transform, arch.pool.transform]
		qa_actor = enemies[0]["node"].position
	if cinematic:set_menu(true)
	update_labels()
	if web_build:
		web_gyro=JavaScriptBridge.get_interface("GlutGyro")
		web_lifecycle=JavaScriptBridge.get_interface("GlutVisibility")
		if web_gyro!=null:web_gyro.setMenu(inspect_open)
		JavaScriptBridge.eval("window.glutMainReady=true")

func web_log_tick(dt:float)->void:
	if web_log==null:return
	web_log_elapsed+=dt
	if web_log_elapsed<8.:return
	web_log_elapsed=0.
	var mode:=2 if endless.enabled else (1 if story.enabled else 0)
	var wave:int=fight.wave if is_instance_valid(fight) else 0
	var live:=0
	for enemy in enemies:
		if enemy.get("alive",false):live+=1
	web_log.sample(stage_id,mode,endless.depth if endless.enabled else 0,wave,live,
		Engine.get_frames_per_second(),int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),inspect_open)

func mobile_safe_rect(view:Vector2)->Rect2:
	var v:=safe_normalized
	var p:=view*Vector2(v.x,v.y)
	return Rect2(p,view*Vector2(1.-v.x-v.z,1.-v.y-v.w))

func sync_web_layout()->void:
	if web_layout==null:return
	var serial:=int(web_layout.serial)
	if serial==web_layout_serial:return
	web_layout_serial=serial
	var old:=safe_normalized
	safe_normalized=Vector4(clampf(float(web_layout.left),0.,.24),clampf(float(web_layout.top),0.,.24),
		clampf(float(web_layout.right),0.,.24),clampf(float(web_layout.bottom),0.,.24))
	if old!=safe_normalized:apply_safe_interface()

func apply_safe_interface()->void:
	var s:=get_viewport().get_visible_rect().size
	var safe:=mobile_safe_rect(s)
	if is_instance_valid(status):status.position=safe.position+Vector2(25,60)
	if is_instance_valid(menu):
		var dx:=safe.position.x+(safe.size.x-s.x)*.065
		var dy:=safe.get_center().y-s.y*.5
		menu.offset_left=dx
		menu.offset_right=552.+dx
		menu.offset_top=-158.+dy
		menu.offset_bottom=110.+dy
	if is_instance_valid(touch_ui):touch_ui.relayout()
	if is_instance_valid(title):title.queue_redraw()
	rail46.refresh()

func max_fps_web()->void:
	Engine.max_fps=60

func controller_changed(_device:int,_connected:bool)->void:
	held10.clear()
	if is_instance_valid(fight) and fight.arsenal: fight.arsenal.interrupt(true)
	if web_gyro!=null:web_gyro.reset()
	clear_pad_gesture()
	var connected:=Input.get_connected_joypads()
	var present:=not connected.is_empty()
	pad59.select(connected[0] if present else -1)
	pad=present
	if is_instance_valid(title):title.queue_redraw()
	if is_instance_valid(touch_ui):touch_ui.set_controller(present)
	if is_instance_valid(bench.panel):
		bench.panel.release_keys()
		bench.panel.rebuild()
	if is_instance_valid(sens_button):update_labels()

func touch_active()->bool:
	return is_instance_valid(touch_ui) and touch_ui.touch_active()

func set_god_mode(on:bool)->void:
	god_mode=on
	if is_instance_valid(god_button):
		god_button.text=Lex.t("menu.god")+(Lex.t("menu.on") if god_mode else Lex.t("menu.off"))

func opt(a: PackedStringArray, name: String) -> String:
	var i := a.find(name)
	if i < 0 or i+1 >= a.size(): return ""
	return a[i+1]

func configure_menu_pad()->void:
	# The built-in UI directions include the D-pad. Godot can ship
	# ui_accept / ui_cancel with keyboard events only. Keep gameplay
	# bindings separate and let the focused GUI handle a single press.
	for action:String in ["ui_accept","ui_cancel"]:
		var button:=InputEventJoypadButton.new()
		button.device=-1
		button.button_index=JOY_BUTTON_A if action=="ui_accept" else JOY_BUTTON_B
		if not InputMap.action_has_event(action,button):
			InputMap.action_add_event(action,button)

func normal_launch(args:PackedStringArray)->bool:
	# Presentation switches and an optional IWAD path must not bypass
	# the user's normal profile. Keep test, capture and practice launches isolated.
	if args.has("--resume"):return true
	var i:=0
	while i<args.size():
		if args[i]=="--wad" and i+1<args.size():
			i+=2
			continue
		if args[i] not in ["--deck","--glut-hdr","--glut-sdr","--hdr-meter","--output-report"]:return false
		i+=1
	return true

func configure_input() -> void:
	bind("walk_forward",[KEY_W,KEY_UP])
	bind("walk_back",[KEY_S,KEY_DOWN])
	bind("walk_left",[KEY_A,KEY_LEFT])
	bind("walk_right",[KEY_D,KEY_RIGHT])
	bind("walk_slow",[KEY_ALT])
	bind("jump_small",[KEY_SPACE])
	bind("flame",[KEY_E])
	bind("punch",[KEY_X])
	bind("punch2",[KEY_Q])
	bind("shield48",[KEY_M])
	var middle:=InputEventMouseButton.new()
	middle.button_index=MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("shield48",middle)
	bind("grenade",[KEY_G])
	bind("ice",[KEY_T])
	bind("gear_three",[KEY_3,KEY_KP_3])
	bind("gear_four",[KEY_4,KEY_KP_4])
	bind("bfg",[KEY_6,KEY_KP_6,KEY_B])
	bind("ballista_slot",[KEY_8,KEY_KP_8])
	bind("bfg_slot",[KEY_7,KEY_KP_7])
	bind("mod_change",[KEY_Z])
	bind("shadow_flip",[KEY_F6])
	bind("weapon_wheel",[KEY_TAB])
	bind("proxy_flip",[KEY_H])
	bind("light_freeze",[KEY_F])
	bind("light_flip",[KEY_L])
	bind("return_now",[KEY_R])
	bind("setup_menu",[KEY_ESCAPE])
	bind("counter",[KEY_F3])
	bind("shafts",[KEY_V])
	bind("gear_one",[KEY_1,KEY_KP_1])
	bind("double_barrel",[KEY_5,KEY_KP_5])
	bind("gear_two",[KEY_2,KEY_KP_2])
	bind("gear_swap",[KEY_C])
	bind("chaingun_slot",[KEY_0,KEY_KP_0])
	bind("dash07",[KEY_SHIFT])
	bind("glory07",[KEY_F])

	for key:String in ["walk_left","walk_right","walk_forward","walk_back"]:
		var motion:=InputEventJoypadMotion.new()
		motion.device=-1
		motion.axis=JOY_AXIS_LEFT_X if key in ["walk_left","walk_right"] else JOY_AXIS_LEFT_Y
		motion.axis_value=-1. if key in ["walk_left","walk_forward"] else 1.
		InputMap.action_set_deadzone(key,.18)
		InputMap.action_add_event(key,motion)
	for key:String in PAD_LAYOUT:
		if not InputMap.has_action(key):InputMap.add_action(key)
		# A configured action already has a controller binding. In particular
		# don't re-add X on top of a user's swapped X/Y assignment.
		if key in ["punch2","flame","controller_melee"] and InputMap.action_get_events(key).any(func(ev):return ev is InputEventJoypadButton):continue
		var b:=InputEventJoypadButton.new()
		b.device=-1
		b.button_index=PAD_LAYOUT[key]
		InputMap.action_add_event(key,b)
	var pads:=Input.get_connected_joypads()
	pad=not pads.is_empty()
	pad59.select(pads[0] if pad else -1)

func bind(name: String, keys: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	if name in ["punch","punch2","flame","glory07"] and InputMap.action_get_events(name).any(func(ev):return ev is InputEventKey):return
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode=int(k)
		InputMap.action_add_event(name,e)

func create_player() -> void:
	setup_first_person(PLAYER_START,float(arch.get_meta("sky_far",264. if map_layout()>=400 else 102.)))

func _exit_tree() -> void:
	if is_instance_valid(fight):fight.score.strict47.shutdown()
	deck_gyro.shutdown()

func close_game() -> void:
	if closing:return
	closing=true
	set_physics_process(false)
	if is_instance_valid(fight):
		fight.song.stop()
		for n in fight.get_children():
			if n is AudioStreamPlayer:n.stop()
		await get_tree().create_timer(.12).timeout
	get_tree().quit()

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		close_game()
		return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		held10.clear()
		if rail46.reel:
			rail46.reel.suspended=true
			return
		if second.showing():
			second.reel.paused=true
			return
		clear_pad_gesture()
		if is_instance_valid(bench.panel):bench.panel.release_keys()
		deck_gyro.suspend()
	if what==NOTIFICATION_APPLICATION_FOCUS_IN:
		deck_gyro.suspend()
		if rail46.reel:rail46.reel.suspended=false
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(fight) and not fight.test_mode and not inspect_open:
		set_menu(true)

# See releases here even if gameplay is suspended, a menu owns focus or a
# finisher ignores combat events. Key echo already fails is_action_pressed.
var held10:Dictionary={}
func _input(event:InputEvent) -> void:
	if event is InputEventJoypadButton and rules6==null:
		var identity:=Vector2i(event.device,event.button_index)
		if not event.pressed:held10.erase(identity)
		elif event.is_action("punch2") or event.is_action("controller_melee") or event.is_action("flame"):
			if held10.has(identity):
				get_viewport().set_input_as_handled()
				return
			held10[identity]=true
			pad59.bindings10()
	if is_instance_valid(bench.panel) and bench.panel.route(event):
		get_viewport().set_input_as_handled()
		return
	if bench.consume(event):
		get_viewport().set_input_as_handled()
		return
	if rail46.reel:
		rail46.reel.consume(event)
		get_viewport().set_input_as_handled()
		return
	if second.showing():
		second.reel.input(event)
		get_viewport().set_input_as_handled()
		return
	if second.opened():
		if event.is_action_pressed("setup_menu") or event.is_action_pressed("ui_cancel"):
			second.close()
			get_viewport().set_input_as_handled()
		return
	if directory.opened():
		if event.is_action_pressed("setup_menu") or event.is_action_pressed("ui_cancel"):
			directory.close()
			get_viewport().set_input_as_handled()
		return
	if hardware.consume(event):return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.48):
		if event.device!=pad59.device:
			pad59.select(event.device)
			if is_instance_valid(title):title.queue_redraw()
		pad=true
	elif (event is InputEventMouseButton or event is InputEventKey) and not (touch_enabled and not Input.get_connected_joypads().is_empty()):pad=false
	if not inspect_open and not endless.choosing and is_instance_valid(fight) and fight.kit50.menu.event(fight,event):
		get_viewport().set_input_as_handled()
		return
	if inspect_open and is_instance_valid(restart.shade) and restart.shade.visible:
		if event.is_action_pressed("setup_menu") or event.is_action_pressed("ui_cancel"):
			restart.dismiss()
			get_viewport().set_input_as_handled()
		return
	if endless.choosing:
		endless.input(event)
		if not endless.choosing and is_instance_valid(bench.panel):bench.panel.gate()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and not inspect_open and is_instance_valid(fight) and fight.ended<0 and event.button_index==JOY_BUTTON_A:
		retry()
		get_viewport().set_input_as_handled()

func pad_axis(axis:int) -> float:
	var pads:=Input.get_connected_joypads()
	return Input.get_joy_axis(pads[0],axis) if not pads.is_empty() else 0.

func clear_pad_gesture()->void:
	if pad_wheel:wheel=false
	pad_wheel=false
	pad_wheel_down=false
	pad_wheel_time=0.
	pad_wheel_choice=-1
	pad_wheel_device=-1
	pad_look_filtered=Vector2.ZERO

func wheel_ready()->bool:
	return not lab.active and not inspect_open and not stage_switching and is_instance_valid(fight) and fight.ended>=0 and not fight.moves.active() and fight.bfg_time<0.

func pad_wheel_event(down:bool,device:int)->void:
	if down:
		if not wheel_ready() or pad_wheel_down or wheel:return
		pad_wheel_down=true
		pad_wheel_time=0.
		pad_wheel_choice=-1
		pad_wheel_device=device
		return
	if not pad_wheel_down or device!=pad_wheel_device:return
	var was_open:=pad_wheel
	var picked:=pad_wheel_choice
	clear_pad_gesture()
	if not wheel_ready():return
	if was_open:
		if picked>=0:fight.equip_slot(picked)
	else:fight.equip_slot(fight.last_slot)
	fight.screen.queue_redraw()

func advance_pad_wheel(dt:float,v:Vector2)->void:
	if not pad_wheel_down:return
	if not wheel_ready():
		clear_pad_gesture()
		return
	pad_wheel_time+=dt
	if pad_wheel_time>=WHEEL_DELAY and not pad_wheel:
		pad_wheel=true
		wheel=true
		wheel_dir=Vector2.ZERO
		choice=fight.current_slot()
		fight.fired=false
		fight.alt=false
		fight.requests.clear()
		fight.pad_melee_requested=false
		fight.glory_requested=false
		fight.screen.queue_redraw()
	if pad_wheel:wheel_step(v)

func wheel_step(v:Vector2) -> void:
	if v.length()<.28:
		wheel_dir=v
		return
	wheel_dir=v.limit_length(1.)
	var slots:int=fight.wheel_count9()
	var k:=posmod(roundi((v.angle()+PI*.5)/(TAU/slots)),slots)
	if fight.slot_unlocked(k):
		choice=k
		if pad_wheel:pad_wheel_choice=k
	elif pad_wheel:
		pad_wheel_choice=-1
		choice=fight.current_slot()
	fight.screen.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if bench.opened():return
	if second.showing():return
	if directory.opened() or second.opened():return
	if is_instance_valid(hardware.expanded) and hardware.expanded.is_visible_in_tree():return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if event.is_action_pressed("setup_menu"):
		if victory:return
		set_menu(not inspect_open)
		get_viewport().set_input_as_handled()
		return
	if lab.active and not inspect_open:
		if touch_enabled and event is InputEventMouseButton:return
		lab.event(event)
		return
	if event is InputEventJoypadButton and event.is_action("controller_wheel"):
		pad_wheel_event(event.pressed,event.device)
		get_viewport().set_input_as_handled()
		return
	if inspect_open or (not can_fps and not qa_mobile): return
	if field3!=null and not wheel and (event.is_action_pressed("controller_crucible") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_9)):
		if not field3.relics.tool.is_empty():
			field3.relics.use_tool()
			return
	if event is InputEventJoypadButton and event.pressed and not wheel and is_instance_valid(fight) and fight.ended>=0:
		if event.is_action_pressed("controller_equipment_swap"):
			if fight.saw.active:return
			if not story.has_ice():
				fight.ice_selected=false
				fight.say(Lex.t("gear.ice_locked"),1.)
				return
			fight.ice_selected=not story.has_frag() or not fight.ice_selected
			fight.say(Lex.t("gear.ice") if fight.ice_selected else Lex.t("gear.frag"),1.3)
			return
		if event.is_action_pressed("controller_mod_swap"):
			fight.arsenal.toggle()
			return
		if event.is_action_pressed("controller_crucible"):
			fight.say(Lex.t("gear.crucible"),1.)
			return
	if touch_enabled and (event is InputEventMouseButton or event is InputEventMouseMotion):return
	if is_instance_valid(fight):
		if event.is_action_pressed("weapon_wheel") and fight.ended>=0 and not fight.moves.active():
			wheel=true
			wheel_dir=Vector2.ZERO
			choice=fight.current_slot()
			fight.screen.queue_redraw()
		if wheel:
			if event is InputEventMouseMotion:wheel_step(wheel_dir+event.relative*.018)
			if not pad_wheel and event.is_action_released("weapon_wheel"):
				fight.equip_slot(choice)
				wheel=false
			return
		fight.input_event(event)
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and (not is_instance_valid(fight) or not fight.moves.active()):
		player.rotate_y(-event.relative.x*0.00225*aim_sens)
		eye.rotation.x=clampf(eye.rotation.x-event.relative.y*0.00225*aim_sens,deg_to_rad(-83.0),deg_to_rad(83.0))
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("shadow_flip"):
		toggle_shadows()
	if event.is_action_pressed("proxy_flip"):
		toggle_proxy_test()
	if event.is_action_pressed("light_freeze") and not is_instance_valid(fight):
		motion_on=not motion_on
		update_labels()
	if event.is_action_pressed("light_flip"):
		switch_light()
	if event.is_action_pressed("return_now"):
		retry()
	if event.is_action_pressed("shafts"):
		shafts_on=not shafts_on
		arch.set_shafts(shafts_on)
		hardware.apply_room()
	if event.is_action_pressed("counter"):
		render_stats = not render_stats
		update_labels()

func shape_pad_look(raw:Vector2)->Vector2:
	var strength:=clampf((raw.length()-.13)/.87,0.,1.)
	return raw.normalized()*pow(strength,1.72)

func near_door() -> bool:
	if arch.has_method("reached"):return player.position.distance_to(arch.destination.position)<3.35
	return player.position.distance_to(Arena.exit(stage_id)+Vector3.BACK*2.35) <= 3.35

func apply_web_gyro(allowed:bool) -> void:
	if web_gyro==null:return
	var motion:JavaScriptObject=web_gyro.sample(allowed)
	if not allowed or motion==null:return
	var dx:=float(motion.yaw)
	var dy:=float(motion.pitch)
	if not is_finite(dx) or not is_finite(dy):return
	var zoom:=.56 if eye.fov<60. else 1.
	player.rotate_y(clampf(dx,-.28,.28)*zoom)
	eye.rotation.x=clampf(eye.rotation.x+clampf(dy,-.28,.28)*zoom,-1.44,1.44)

func apply_deck_gyro(dt:float,allow:bool) -> void:
	var turn:Vector2=deck_gyro.sample(dt,allow)
	if is_instance_valid(deck_gyro_button) and inspect_open:
		var caption:String=deck_gyro.status_label()
		if deck_gyro_button.text!=caption:deck_gyro_button.text=caption
	if not allow or turn.is_zero_approx():return
	var zoom:=.56 if eye.fov<60. else 1.
	player.rotate_y(clampf(turn.x,-.20,.20)*zoom)
	eye.rotation.x=clampf(eye.rotation.x+clampf(turn.y,-.20,.20)*zoom,-1.44,1.44)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player): return
	if is_instance_valid(fight):fight.score.tick47(dt)
	if web_build:
		sync_web_layout()
		web_log_tick(dt)
	if bench.opened():return
	var just_closed62:bool=is_instance_valid(bench.panel) and bench.panel.gated
	if just_closed62:bench.panel.gated=false
	if bench.active and bench.block_frames>0:
		bench.block_frames-=1
		bench.prepare_frame()
		return
	if rail46.reel:
		rail46.reel.step(dt)
		return
	if second.showing():
		if web_lifecycle!=null and web_lifecycle.pending:
			web_lifecycle.pending=false
			second.reel.paused=true
		second.reel.tick(dt)
		return
	# A hidden tab may stop delivering frames before the blur reaches Godot.
	if web_lifecycle!=null and web_lifecycle.pending:
		web_lifecycle.pending=false
		if not inspect_open and is_instance_valid(fight):set_menu(true)
	if is_instance_valid(fight) and fight.kit50.menu.opened:
		fight.tempo53.clear()
		apply_deck_gyro(dt,false)
		apply_web_gyro(false)
		return
	if inspect_open and not cinematic:
		hardware.refresh(dt)
		apply_deck_gyro(dt,false)
		apply_web_gyro(false)
		return
	var free_look:bool=not lab.active and not inspect_open and not stage_switching and is_instance_valid(fight) and fight.ended>=0 and not fight.moves.active()
	if not free_look:pad_look_filtered=Vector2.ZERO
	if is_instance_valid(touch_ui):
		var drag:Vector2=touch_ui.consume_look()
		if touch_active() and free_look and not wheel:
			var gain:=3.15*aim_sens*(.58 if eye.fov<60. else 1.)
			player.rotate_y(-drag.x*gain)
			eye.rotation.x=clampf(eye.rotation.x-drag.y*gain*.80,-1.44,1.44)
	var look:=Vector2(pad_axis(JOY_AXIS_RIGHT_X),pad_axis(JOY_AXIS_RIGHT_Y))
	advance_pad_wheel(dt,look)
	if wheel:
		fight.arsenal.interrupt(true)
		pad_look_filtered=Vector2.ZERO
		if not pad_wheel and look.length()>.35:wheel_step(look)
		free_look=false
	var target_look:=shape_pad_look(look) if free_look else Vector2.ZERO
	pad_look_filtered=pad_look_filtered.lerp(target_look,1.-exp(-dt*(27. if target_look.length()<.48 else 44.)))
	if target_look.is_zero_approx() and pad_look_filtered.length()<.008:pad_look_filtered=Vector2.ZERO
	if free_look and not pad_look_filtered.is_zero_approx():
		var rate:=dt*3.85*aim_sens*(.56 if eye.fov<60. else 1.)
		player.rotate_y(-pad_look_filtered.x*rate)
		eye.rotation.x=clampf(eye.rotation.x-pad_look_filtered.y*rate*.73,-1.44,1.44)
	apply_deck_gyro(dt,free_look and not endless.choosing and transit.tick<0.)
	apply_web_gyro(free_look)
	var realtime53:=dt
	footing.ratio53=1.
	if is_instance_valid(fight):
		if fight.ended<0 or (fight.moves.active() and not fight.moves.impact_hold61()) or lab.active or transit.active:
			fight.tempo53.clear()
		else:
			dt=fight.tempo53.advance(realtime53,wheel)
			footing.ratio53=fight.tempo53.rate
	clock +=dt
	transit.portal=maxf(0.,transit.portal-dt)
	if transit.enabled and transit.before() and not transit.active and not transit.done and not lab.active:transit.enter()
	if stage_id>=2:arch.animate(dt)
	if Doom.active:arch.update_art(clock)
	if not inspect_open: flash_world.step(dt)
	if lab.active:
		move_enemies()
		lab.step(dt)
		return
	if motion_on:
		motion_clock+=dt
	var target_y:=3.74 if door_open else 0.0
	arch.door.position.y=move_toward(arch.door.position.y,target_y,dt*2.7)
	move_enemies()
	if not inspect_open and (not is_instance_valid(fight) or fight.ended!=-1):
		# One simulation clock. Look and input have already sampled real time.
		var input_vec:=Input.get_vector("walk_left","walk_right","walk_forward","walk_back")
		if touch_active() and not touch_ui.move.is_zero_approx():input_vec=touch_ui.move
		if is_instance_valid(bench.panel) and bench.panel.center_stick:
			if input_vec.length()<.15:bench.panel.center_stick=false
			else:input_vec=Vector2.ZERO
		var d:=player.basis*Vector3(input_vec.x,0,input_vec.y)
		var old_position:=player.position
		var hooked:bool=is_instance_valid(fight) and not fight.arsenal.hook.is_empty()
		var pulling:=ledge.active
		var dashing:bool=is_instance_valid(fight) and fight.moves.dash_time>0.
		var overridden:bool=ledge.advance(self,dt) if pulling else transit.steer(dt,d)
		if field3!=null:
			if field3.owner!=arch:field3.remove()
			elif fight.ended==0:overridden=field3.before(dt,input_vec,d,overridden) or overridden
		if not overridden and is_instance_valid(fight):
			overridden=fight.moves.walk_override(dt,d)
			dashing=dashing or (overridden and not fight.moves.active())
		if not overridden and is_instance_valid(fight):overridden=fight.arsenal.pull(dt,d)
		if not overridden:
			d=footing.filter_after_rescue(d,dt)
			var speed:=SLOW_SPEED if Input.is_action_pressed("walk_slow") else WALK_SPEED
			if is_instance_valid(fight) and fight.slow41>0.:speed*=.56
			if field3!=null and field3.boost=="overdrive":speed*=1.35
			var accel:=24.
			if is_instance_valid(fight):
				if fight.arsenal.impulse>0. and not player.is_on_floor():accel=8.7
				if fight.modules9.deployed():speed*=.81
				if fight.modules9.mobile9():speed*=1.15
				if fight.arsenal.cutting:speed*=.03 if fight.arsenal.cut>=fight.arsenal.BLADE_TIME else .36
			walk_first_person(dt,d,speed,accel,not just_closed62 and Input.is_action_just_pressed("jump_small"))
		if is_instance_valid(fight) and fight.ended==0 and not (pulling or transit.active or fight.moves.active() or lab.active):
			crowd.resolve(self,old_position,dashing or hooked,dt)
		if field3!=null and not pulling:field3.after(dt,old_position,dashing)
		if not pulling and is_instance_valid(fight) and (field3==null or (not field3.climbing and field3.wet.is_empty() and not field3.sludge and field3.tether.is_empty())):ledge.probe(self,d,dashing)
		if transit.active:
			transit.land()
			if not transit.active:return
		elif stage_id==4:
			arch.check_ground(self)
			if second.showing():return
		elif player.position.y < -5.0:
			reset_player()
	if is_instance_valid(fight):
		fight.step(dt,inspect_open)
		if bench.active:bench.after_step()
		fight.saw.sync(fight)
		if rail46.active:arch.relay.update(fight,dt)
		if endless.enabled:endless.signal46.tick(fight,dt)
		if ledge.active or (field3!=null and field3.climbing):fight.arms.hide()
		fight.score.step(realtime53)
	if is_instance_valid(fight) and not inspect_open and not fight.moves.active():
		eye.h_offset=sin(clock*122.)*fight.kick*.009
		eye.v_offset=cos(clock*111.)*fight.kick*.013
		var impulse:Vector2=fight.melee.offset()
		eye.h_offset+=impulse.x
		eye.v_offset+=impulse.y
		if fight.muzzle57.after_kick:fight.muzzle57.late_pose(fight)
	if not inspect_open:
		context.visible=false
		if is_instance_valid(fight):
			if fight.ended==1 and door_open and arch.door.position.y>2.32 and (arch.reached(player.position) if arch.has_method("reached") else Arena.finish(stage_id,player.position)) and not stage_switching and not transit.active:
				if transit.enabled and not transit.done:transit.enter()
				else:
					stage_switching=true
					advance.call_deferred()
		if render_stats and clock-last_fps_update > 0.7:
			last_fps_update=clock
			update_labels()
	if qa or not qa_shot.is_empty(): test_step()
	if qa_combat: test_combat(dt)
	if qa_moves: test_moves()
	if qa_stage: test_stage()

func reset_player() -> void:
	if field3!=null:
		if field3.owner==arch:field3.reset()
		else:field3.remove()
	ledge.reset()
	deck_gyro.suspend()
	footing.clear()
	if web_gyro!=null:web_gyro.reset()
	clear_pad_gesture()
	if is_instance_valid(touch_ui):touch_ui.clear()
	flash_world.stop()
	if is_instance_valid(fight):
		fight.moves.reset()
		fight.melee.clear()
		fight.melee.reset_chain()
		fight.arsenal.detach()
		fight.requests.clear()
		fight.glory_requested=false
		fight.pad_melee_requested=false
	air_jump=true
	floor_grace=.14
	player.position=endless.route.start if endless.enabled else Arena.start(stage_id)
	player.velocity=Vector3.ZERO
	player.rotation=Vector3.ZERO
	eye.rotation=Vector3.ZERO
	footing.max_step=.868 if second.active else footing.STEP
	if bench.active or rail46.active:player.position=arch.entry
	if second.active:
		player.position=arch.entry
		player.rotation.y=arch.yaw

func change_stage(next: int) -> void:
	second.cancel()
	if web_log!=null:web_log.arena("leave",stage_id,next,endless.depth if endless.enabled else 0)
	var from_stage:=stage_id
	stage_id=next
	if next!=4 or endless.enabled:fixed.active=false
	remove_child(arch)
	# Web: release scene ownership before constructing the replacement arena.
	# GPU reclamation still depends on the renderer.
	if web_build:arch.free()
	else:arch.queue_free()
	Doom.zone=Arena.ZONE[stage_id]
	# Skyline
	arch=bench.build() if bench.active else (rail46.build() if rail46.active else (second.build() if second.active else Arena.build(stage_id,map_layout())))
	add_child(arch)
	# Resolve after the arena has submitted its skyline, also on a cold load.
	eye.far=float(arch.get_meta("sky_far",264. if map_layout()>=400 else 102.))
	if not second.active and not bench.active:Arena.widen(arch,stage_id)
	if web_mobile_render_trim or hardware.trim():arch.set_mobile_render_trim(true)
	if endless.enabled:endless.route.build(self,endless.layout)
	arch.set_all_shadows(shadow_on)
	arch.set_rig_on_sprites(sprite_proxy_test)
	arch.set_source(source_state)
	arch.set_shafts(shafts_on)
	hardware.apply_room()
	door_open=false
	reset_player()
	fight.round_reset()
	restart.capture(self)
	move_enemies()
	if web_log!=null:web_log.arena("ready",from_stage,next,endless.depth if endless.enabled else 0)
	stage_switching=false
	update_labels()

func retry()->void:
	if bench.active:
		bench.again()
		return
	if rail46.active:
		change_stage(4)
		return
	if second.active:
		story.ids.assign(restart.entry.ids)
		fight.arsenal.legacy.assign(restart.entry.legacy)
		fight.ice_selected=restart.entry.ice
		change_stage(4)
		return
	if transit.active:
		transit.recover(true)
		return
	if endless.enabled:
		if fight.ended<0:
			endless.start()
			set_menu(false)
		else:
			set_menu(true)
			bench.panel.activate({"id":"new","locked":false,"edit":false})
		return
	reset_player()
	if is_instance_valid(fight):fight.round_reset()

func select_mode(campaign:bool,rogue:bool=false)->void:
	var requested:=2 if rogue else int(campaign)
	if practice or requested==(2 if endless.enabled else int(story.enabled)) or not is_instance_valid(fight) or endless.choosing:return
	if endless.enabled:
		if playing and not endless.dead and requested!=endless.switch_guard:
			endless.switch_guard=requested
			menu_status.text=Lex.t("menu.run_switch")
			return
		endless.enabled=false
		endless.teardown()
		set_god_mode(endless.previous_god)
	if rogue:
		endless.previous_god=god_mode
		story.enabled=true
		endless.enabled=true
		best=0.
		was_record=false
		endless.start()
		set_menu(true)
		return
	# Changes are committed on exit, pickup or settings change. Switching
	# modes alone must never reserialize the original save.
	story.enabled=campaign
	story.restore({})
	checkpoint={}
	stage_id=0
	best=0.
	badges=0
	playing=false
	victory=false
	was_record=false
	start_confirm=false
	difficulty=1
	saved_music=fight.music_on
	fight.arsenal.legacy.assign([false,false])
	fight.ice_selected=false
	read_save()
	if not fight.score.calibration.has_section_key("mix","percent"):fight.music_on=saved_music
	change_stage(stage_id)
	set_menu(true)

func new_campaign() -> void:
	if not is_instance_valid(fight): return
	if practice:
		return_campaign()
		return
	if endless.enabled:
		if playing and not endless.dead and not start_confirm:
			bench.panel.activate({"id":"new","locked":false,"edit":false})
			return
		endless.start()
		set_menu(false)
		return
	if in_progress() and not victory and not start_confirm:
		start_confirm=true
		fresh_button.text=Lex.t("menu.replace")
		return
	checkpoint.clear()
	if story.enabled:story.restore({})
	badges=0
	was_record=false
	victory=false
	fight.arsenal.legacy.assign([false,false])
	fight.ice_selected=false
	fixed.select(0,story.enabled)
	change_stage(4)
	save_run()
	set_menu(false)

func build_bank() -> void:
	external_sprites=true
	bank=Doom.lib.bank
	original_count=Doom.lib.count

func create_enemies() -> void:
	for i in range(3 if qa else 6):
		var actor:=Node3D.new()
		actor.name="Patrol"+str(i+1)
		add_child(actor)
		var s := Sprite3D.new()
		s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		s.centered=true
		s.pixel_size=0.032
		s.shaded=false
		s.layers=ARCH.SPRITE_LAYER
		s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		s.alpha_scissor_threshold=0.5
		s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.add_child(s)
		var sheen:=ShaderMaterial.new()
		sheen.shader=preload("res://figure_mobile.gdshader") if web_mobile_render_trim else preload("res://figure.gdshader")
		s.material_override=sheen
		var occlusion:=MeshInstance3D.new()
		var sole:=PlaneMesh.new()
		sole.size=Vector2(1.8,1.14)
		occlusion.mesh=sole
		occlusion.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var foot:=ShaderMaterial.new()
		foot.shader=preload("res://foot.gdshader")
		foot.render_priority=3
		occlusion.material_override=foot
		occlusion.name="Occlusion"
		actor.add_child(occlusion)
		if Doom.active:
			# Alpha-tested shadow pass follows the actual WAD animation,
			# including floating monsters and the cyberdemon's wide stance.
			var silhouette:=Sprite3D.new()
			silhouette.name="Silhouette"
			silhouette.layers=ARCH.RIG_LAYER
			silhouette.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			silhouette.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			silhouette.double_sided=true
			actor.add_child(silhouette)
		# Invisible volumetric limbs animate with the patrol, independent of camera yaw.
		var caster:=Node3D.new()
		caster.name="ShadowRig"
		actor.add_child(caster)
		caster.visible=not Doom.active
		proxy(caster,Vector3(0,1.06,0),0.29,0.83)
		proxy(caster,Vector3(0,1.62,0.015),0.19,0.43)
		var joints: Array[Node3D]=[]
		for side in [-1.0,1.0]:
			joints.append(shadow_joint(caster,Vector3(side*0.15,0.77,0),0.123,0.79))
			joints.append(shadow_joint(caster,Vector3(side*0.29,1.40,0),0.105,0.62))
		if i!=1:
			for side in [-1.0,1.0]:
				var horn:=proxy(caster,Vector3(side*0.142,1.84,0.02),0.076,0.29)
				horn.rotation.z=side*-0.4
		enemies.append({"id":i,"node":actor,"sprite":s,"caster":caster,"joints":joints,"key":"POSS" if i==1 else "TROO",
			"base":Vector3(-0.62,0.008,-1.3) if i==0 else (Vector3(1.3,0.008,-4.65) if i==1 else Vector3(-1.6,1.905,-11.2)),
			"rx":2.35 if i!=1 else 2.8,"rz":0.95 if i!=2 else 0.12,"phase":float(i)*2.12})
	move_enemies()

func proxy(actor: Node3D, at: Vector3, rad: float, h: float) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.position=at
	var msh:=CapsuleMesh.new()
	msh.radius=rad
	msh.height=h
	msh.radial_segments=7
	msh.rings=2
	n.mesh=msh
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.layers=ARCH.RIG_LAYER
	actor.add_child(n)
	return n

func shadow_joint(caster: Node3D, at: Vector3, rad: float, length: float) -> Node3D:
	var joint:=Node3D.new()
	caster.add_child(joint)
	joint.position=at
	proxy(joint,Vector3(0,-length*0.5,0),rad,length)
	return joint

func observer()->Vector3:
	return player.position

func move_enemies() -> void:
	present_enemies8(enemies)

# The regular pose pass runs before combat. Reuse its exact wound, shader
# and shadow path for a newly confirmed contact in this same physics step.
func present_enemies8(actors:Array)->void:
	for enemy in actors:
		var n: Node3D=enemy["node"]
		var spr: Sprite3D=enemy["sprite"]
		var t: float=motion_clock*0.78+float(enemy["phase"])
		var rx: float=enemy["rx"]
		var rz: float=enemy["rz"]
		var base: Vector3=enemy["base"]
		var engaged:=is_instance_valid(fight)
		if not engaged: n.position=base+Vector3(rx*sin(t),0,rz*cos(t))
		elif not enemy.get("alive",false): continue
		# Do not swap an active execution back to a walk frame while paused.
		elif fight.moves.active() and fight.moves.target==enemy.id and fight.moves.timer>fight.moves.turn_time and fight.moves.actor_serial==enemy.generation:continue
		var tangent:=Vector3(rx*cos(t),0,-rz*sin(t))
		var to_cam: Vector3=observer()-n.position
		var heading: float=float(enemy.get("heading",0.0)) if engaged else atan2(tangent.x,tangent.z)
		if engaged and fight.moves.active() and fight.moves.target==enemy.id:
			var m:Node=fight.moves
			heading=lerp_angle(heading,m.lock_yaw,smoothstep(.0,m.turn_time,m.timer))
		var rel:=fposmod(atan2(to_cam.x,to_cam.z)-heading,TAU)
		var side:=1+posmod(roundi(rel/(PI*0.25)),8)
		var key: String=enemy["key"]
		var gait:float=float(enemy.get("gait",0.0)) if engaged else motion_clock*7.0+float(enemy["phase"])
		var fr: String=TEST_FRAMES[posmod(int(gait),4)]
		var native:=Doom.active
		spr.pixel_size=.032 if native else .0247
		spr.modulate=Color(1.12,1.05,1.) if native else Color(1.14,1.08,1.04)
		if float(enemy.get("wind",0.))>0.:
			if not native:fr="E"
			spr.modulate=Color(1.55,1.28,1.12)
		if float(enemy.get("pain",0.0))>0.0:
			if not native:fr="F"
			spr.modulate=Color(1.6,.65,.52)
		if engaged and is_instance_valid(fight.field) and fight.field.freeze>0.:spr.modulate=Color(.49,1.5,2.25)
		var approach61:=false
		if float(enemy.get("stagger07",0.0))>0.0:
			# Share the actual primary prompt. Far chain actors stay blue,
			# even if the room contains another valid orange starter.
			approach61=engaged and fight.moves.eligible(enemy.id)>=0
			if not native:fr="F"
			spr.modulate=Color(2.4,1.42,.37) if approach61 else Color(.45,1.47,2.77)
		if native:
			var sequence:Array=Doom.ROSTER[key]
			var walk:String=sequence[0]
			fr=walk[posmod(int(gait),walk.length())]
			var wind:float=enemy.get("wind",0.)
			var attack:String=sequence[1]
			if wind>0.:
				fr=attack[0 if wind>.19 else attack.length()-2]
				if key in ["CANT","REGN"]:
					fr=attack[clampi(int((1.-wind/maxf(.01,enemy.get("cast_time",1.)))*attack.length()),0,attack.length()-1)]
				if key=="VILE":
					var seq:="JKLMNOP" if enemy.get("spell","") in ["summon","raise"] else "GHI"
					fr=seq[clampi(int((1.-wind/maxf(.01,enemy.get("cast_time",1.)))*seq.length()),0,seq.length()-1)]
			elif enemy.get("commit50",0.)>0.:fr=attack[0]
			elif enemy.get("rush",0.)>0. and enemy.get("warn50",0.)>0.:fr=attack[attack.length()-2]
			elif enemy.get("firing",0.)>0.:fr=attack.right(1)
			if key=="VILE" and enemy.get("firing",0.)>0.:fr="I" if enemy.get("spell","")=="fire" else "P"
			if enemy.get("press53",false) and wind>0.:
				var phase:float=preload("res://combat56/lunge.gd").pose_time(enemy)
				fr=attack[mini(attack.length()-1,int(phase*attack.length()))]
			if key=="SPID" and enemy.get("volley",0)>0:fr="H" if int(clock*19.)%2 else "G"
			if enemy.get("pain",0.)>0. or enemy.get("stagger07",0.)>0.:fr=sequence[2]
			spr.pixel_size=1.89/float(bank[key+"A1"][0].get_height())
			var glint:float=clampf(1.-to_cam.length()/24.,.0,1.)
			var lum:float=.69+.23*glint
			spr.modulate=Color(lum*1.06,lum,lum*.98)
			var pos:=n.position+Vector3.UP*float(enemy.get("size",1.))
			var main:SpotLight3D=arch.opposite_light if arch.active_source==2 else arch.warm_light
			var key_light:=light_in_cone(main,pos)
			var back:=light_in_cone(arch.pool,pos)
			var tone:Color=main.light_color*(.34*key_light)+arch.pool.light_color*(.28*back)
			if flash_world.ttl>0.:
				tone+=flash_world.world.light_color*light_in_cone(flash_world.world,pos)*.64
			if stage_id>=4:tone+=Color(.10,.033,.005)
			spr.modulate+=Color(tone.r,tone.g,tone.b,0.)
			var shadow:Sprite3D=n.get_node("Silhouette")
			var facing:Vector3=(main if key_light>=back else arch.pool).global_position-pos
			shadow.rotation.y=atan2(facing.x,facing.z)
			if wind>0. or enemy.get("firing",0.)>0.:spr.modulate=Color(1.40,1.18,1.04)
			if enemy.get("pain",0.)>0.:spr.modulate=Color(1.7,.76,.7)
			if engaged and is_instance_valid(fight.field) and fight.field.freeze>0.:spr.modulate=Color(.49,1.5,2.25)
			if enemy.get("stagger07",0.)>0.:
				spr.modulate=Color.WHITE.lerp(Color(2.35,1.48,.46) if approach61 else Color(.58,1.7,2.62),.67+.26*sin(clock*21.))
		if engaged and (enemy.get("shock52",0.)>0. or enemy.get("volt61",0.)>0.) and enemy.frozen<=0. and enemy.stagger07<=0. and enemy.pain<=0.:
			var arc52:=pow(maxf(0.,sin(clock*26.)),8.)*.53
			spr.modulate=spr.modulate.lerp(Color(.67,1.43,2.38),arc52)
		if native and engaged and key=="CANT" and fight.encounters.band.open_veil(enemy) and enemy.stagger07<=0. and fight.field.freeze<=0.:spr.modulate=Color(1.74,.65,.41)
		if native and key=="WARD" and enemy.get("exposed",0.)>0. and enemy.stagger07<=0.:
			spr.modulate=Color(2.19,1.42+.23*sin(clock*20.),.45)
		if enemy.get("commit50",0.)>0.:spr.modulate=Color(1.86,1.08,.49)
		var pulse48:float=fight.saw.signal_strength(fight,enemy) if engaged else 0.
		enemy.shown51=pulse48>0.
		enemy.tone51=spr.modulate
		if pulse48>0.:spr.modulate=Color(.47,1.98,.65)
		if native and key=="CYBR" and enemy.get("loss",0):side=1
		if native and parts.paired(key) and (side==1 or enemy.get("loss",0)!=0):
			side=1
			if fr in ["A","B","C","D","E","F"]:fr="BCEF"[posmod(int(gait),4)]
			elif fr=="L" or (fr=="J" and (key=="FATT" or (key=="CYMA" and enemy.loss))):fr="K" if key=="SKEL" else "G"
		if enemy.get("frozen",0.)>0. and enemy.get("stagger07",0.)<=0.:spr.modulate=Color(.57,1.42,2.1)
		var gulp_index:=-1
		if native and key=="HEAD" and enemy.get("gulp",0.)>0.:
			gulp_index=fight.gulp_fx.frame(enemy)
			fr=fight.gulp_fx.POSES[gulp_index]
			side=1
		enemy.frame_id=key+fr+str(side)
		if native and key in preload("res://actors41.gd").IDS:
			enemy.frame_id=preload("res://actors41.gd").pose(enemy,fr,side,gait)
		if engaged and native and enemy.get("armed4",false):
			var guard_pose:String=preload("res://flow53/telegraph.gd").guard_pose(enemy,enemy.frame_id)
			if bank.has(guard_pose):enemy.frame_id=guard_pose
		var slot:Array=bank[enemy.frame_id] if bank.has(enemy.frame_id) else bank[key+fr+"1"]
		var composed:Texture2D=parts.get_frame(enemy.frame_id,enemy.get("loss",0),slot[0],enemy.get("plate",0)>0)
		if gulp_index>=0:composed=fight.gulp_fx.texture(gulp_index,slot[0],fight.gear_fx.icons.frag)
		spr.flip_h=slot[1]
		if native and enemy.has("wounds"):composed=enemy.wounds.paint(enemy,enemy.frame_id,spr.flip_h,composed,parts)
		# Never bind the pristine sprite between two identical wounded frames.
		if spr.texture!=composed:spr.texture=composed
		spr.position.x=0.
		spr.offset.x=float(slot[2])
		spr.position.y=(float(spr.texture.get_height())*0.5+float(slot[3])+(4.5 if native and key not in ["HEAD","PAIN","SKUL","DRON","CANT","REGN","HUNT"] else 0.))*spr.pixel_size
		if engaged and enemy.get("press53",false):spr.position.y+=roundf(enemy.hop56/spr.pixel_size)*spr.pixel_size
		if engaged:preload("res://flow53/telegraph.gd").animate(enemy,spr)
		if engaged and enemy.get("reaction_time52",0.)>0. and enemy.frozen<=0. and not enemy.pinned50 and not fight.moves.active():
			var reaction:Vector3=enemy.reaction52
			var t52:=1.-float(enemy.reaction_time52)/reaction.z
			var travel52:=sin(t52*PI)*(1.-t52)*1.6
			spr.offset.x+=roundf(reaction.x*travel52/spr.pixel_size)
			spr.position.y+=reaction.y*travel52
		if native:
			var shadow:Sprite3D=n.get_node("Silhouette")
			var ink:ShaderMaterial=spr.material_override
			ink.set_shader_parameter("frame",spr.texture)
			if web_mobile_render_trim:ink.set_shader_parameter("advanced_edges",to_cam.length_squared()<100.)
			var signal_value:=0.
			if enemy.get("stagger07",0.)>0.:
				signal_value=(1. if approach61 else -1.)*(.79+.21*sin(clock*21.))
			enemy.base_signal51=signal_value
			ink.set_shader_parameter("signal_value",2.+pulse48 if pulse48>0. else signal_value)
			var fire_left:float=enemy.get("fire",0.)
			ink.set_shader_parameter("burning",fire_left+enemy.id*.37 if fire_left>0. else 0.)
			var frozen:float=enemy.get("frozen",0.)
			ink.set_shader_parameter("frost",smoothstep(0.,.26,frozen) if signal_value==0. else 0.)
			ink.set_shader_parameter("main_edge",arch.get_meta("rim55",Color("ff942f")))
			ink.set_shader_parameter("bounce",arch.get_meta("bounce55",Color("70dcff")))
			ink.set_shader_parameter("strength",.82+minf(.5,absf(n.position.x)*.064))
			ink.set_shader_parameter("reverse",-1. if spr.flip_h else 1.)
			var ink_light:Color=spr.modulate
			if signal_value==0. and Doom.lib.wad52.has(enemy.frame_id) and enemy.get("exposed",0.)<=0.:
				ink_light*=preload("res://wardrobe52.gd").tone(enemy.frame_id)
			if pulse48<=0. and flash_world.bank55.active>0:ink_light+=flash_world.bank55.sample(n.global_position+Vector3.UP*enemy.size)
			ink.set_shader_parameter("response",Vector3(ink_light.r,ink_light.g,ink_light.b))
			var contact:MeshInstance3D=n.get_node("Occlusion")
			contact.position.y=.044/maxf(.25,n.scale.y)
			contact.visible=key not in ["HEAD","PAIN","SKUL","CANT","REGN"] and not enemy.get("flying",false)
			shadow.texture=spr.texture
			shadow.pixel_size=spr.pixel_size
			shadow.flip_h=spr.flip_h
			shadow.position=spr.position
			shadow.offset=spr.offset
			continue
		var rig: Node3D=enemy["caster"]
		rig.rotation.y=heading
		var joints: Array[Node3D]=enemy["joints"]
		# Four poses keyed to the same animation frames as the visible sprites.
		var swing: float=[0.35,0.10,-0.35,-0.10,.0,-.18][maxi(0,"ABCDEF".find(fr))]
		joints[0].rotation.x=swing
		joints[2].rotation.x=-swing
		joints[1].rotation.x=-0.16-swing*0.8
		joints[3].rotation.x=-0.16+swing*0.8

func light_in_cone(lamp:SpotLight3D,p:Vector3)->float:
	if not lamp.visible:return 0.
	var d:=p-lamp.global_position
	var dot:float=(-lamp.global_basis.z).dot(d.normalized())
	var edge:=cos(deg_to_rad(lamp.spot_angle))
	return smoothstep(edge,lerpf(edge,1.,.52),dot)*(1.-smoothstep(lamp.spot_range*.23,lamp.spot_range,d.length()))*minf(1.,lamp.light_energy/29.)

func pulse_muzzle(gear: int, mod: bool,at:=Vector3.INF) -> void:
	flash_world.fire(eye,player,gear,mod,at)

func toggle_shadows() -> void:
	shadow_on=not shadow_on
	arch.set_all_shadows(shadow_on)
	flash_world.set_shadow_state(shadow_on,sprite_proxy_test)
	update_labels()

func toggle_proxy_test() -> void:
	sprite_proxy_test=not sprite_proxy_test
	arch.set_rig_on_sprites(sprite_proxy_test)
	flash_world.set_shadow_state(shadow_on,sprite_proxy_test)
	update_labels()

func switch_light() -> void:
	source_state=posmod(source_state+1,3)
	arch.set_source(source_state)
	update_labels()

func build_interface() -> void:
	hud=CanvasLayer.new()
	add_child(hud)
	hud.layer=5
	status=label("",15,Color("b8e3f1"))
	hud.add_child(status)
	status.position=Vector2(25,60)
	context=label("",16,Color.WHITE)
	hud.add_child(context)
	context.hide()
	title=preload("res://title.gd").new()
	title.root=self
	hud.add_child(title)
	menu=PanelContainer.new()
	menu.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	title.add_child(menu)
	menu.anchor_left=.065
	menu.anchor_right=.065
	menu.anchor_top=.5
	menu.anchor_bottom=.5
	menu.offset_top=-158
	menu.offset_right=552
	menu.offset_bottom=110
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",5)
	menu.add_child(content)
	var tabs:=HBoxContainer.new()
	content.add_child(tabs)
	for i in 3:
		var tab:=make_button(["@menu.classic","@menu.campaign","@menu.endless"][i],Color("1a2934"))
		tabs.add_child(tab)
		modes.append(tab)
		tab.pressed.connect(select_mode.bind(i==1,i==2))
	play_button=make_button("",Color("b83b22"))
	var play_row:=HBoxContainer.new()
	content.add_child(play_row)
	play_row.add_child(play_button)
	restart.install(self,play_row)
	play_button.pressed.connect(func():
		if victory or (endless.enabled and endless.dead):new_campaign()
		else:set_menu(false))
	var row:=HBoxContainer.new()
	content.add_child(row)
	diff_button=make_button("",Color("24303b"))
	diff_button.pressed.connect(func():
		difficulty=(difficulty+1)%3
		save_run()
		update_labels())
	row.add_child(diff_button)
	music_button=make_button("",Color("24303b"))
	music_button.pressed.connect(func():
		fight.score.next_volume()
		save_run()
		update_labels())
	row.add_child(music_button)
	sens_button=make_button("",Color("24303b"))
	sens_button.pressed.connect(func():
		aim_sens=aim_sens+.25 if aim_sens<1.75 else .5
		save_run()
		update_labels())
	row.add_child(sens_button)
	hardware.install(row)
	if hardware.deck:
		var gyro_row:=VBoxContainer.new()
		hardware.layout.add_child(gyro_row)
		deck_gyro_button=make_button(deck_gyro.status_label(),Color("24303b"))
		deck_gyro_button.pressed.connect(func():
			deck_gyro.toggle()
			update_deck_gyro_labels())
		gyro_row.add_child(deck_gyro_button)
		var knobs:=HBoxContainer.new()
		gyro_row.add_child(knobs)
		deck_gyro_gain=make_button("",Color("24303b"))
		deck_gyro_gain.pressed.connect(func():
			deck_gyro.gain_idx=(deck_gyro.gain_idx+1)%deck_gyro.GAIN.size()
			deck_gyro.prefs()
			update_deck_gyro_labels())
		knobs.add_child(deck_gyro_gain)
		deck_gyro_axes=make_button("",Color("24303b"))
		deck_gyro_axes.pressed.connect(func():
			var alt:=posmod(int(deck_gyro.invert_yaw)+2*int(deck_gyro.invert_pitch)+1,4)
			deck_gyro.invert_yaw=bool(alt&1)
			deck_gyro.invert_pitch=bool(alt&2)
			deck_gyro.prefs()
			update_deck_gyro_labels())
		knobs.add_child(deck_gyro_axes)
		var calib:=make_button("@menu.cal",Color("24303b"))
		calib.set_meta("tip_key","menu.calibrate")
		calib.tooltip_text=Lex.t("menu.calibrate")
		calib.pressed.connect(deck_gyro.recalibrate)
		knobs.add_child(calib)
		update_deck_gyro_labels()
	var actions:=HBoxContainer.new()
	content.add_child(actions)
	load_btn=make_button("DOOM2.WAD",Color("1d2a35"))
	actions.add_child(load_btn)
	load_btn.pressed.connect(open_picker)
	load_btn.visible=not compact_ui
	fresh_button=make_button("",Color("1d2a35"))
	actions.add_child(fresh_button)
	fresh_button.pressed.connect(new_campaign)
	var quit_btn:=make_button("@menu.end",Color("1d2a35"))
	quit_btn.pressed.connect(close_game)
	quit_btn.visible=not compact_ui
	actions.add_child(quit_btn)
	actions.add_child(language_button())
	mission_btn=make_button("",Color("46251d"))
	var labs:=HBoxContainer.new()
	content.add_child(labs)
	labs.add_child(mission_btn)
	bench.button=make_button("@lab60.open",Color("753517"))
	labs.add_child(bench.button)
	bench.button.pressed.connect(bench.show_panel)
	if compact_ui:bench.button.add_theme_font_size_override("font_size",16)
	film_button=make_button("@menu.movie",Color("273649"))
	labs.add_child(film_button)
	film_button.pressed.connect(open_studio)
	if compact_ui or qa_mobile:
		god_button=make_button("",Color("273649"))
		labs.add_child(god_button)
		god_button.add_theme_font_size_override("font_size",16)
		god_button.pressed.connect(func():set_god_mode(not god_mode))
	directory.install(self)
	second.install(self,tabs)
	rail46.install(self)
	mission_btn.pressed.connect(func():
		if second.active:second.open()
		else:directory.open())
	menu_status=label("",17,Color("dfc5a5"))
	menu_status.add_theme_font_override("font",FACE)
	menu_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	content.add_child(menu_status)
	pick=FileDialog.new()
	pick.title=Lex.t("menu.reader")
	pick.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	pick.access=FileDialog.ACCESS_FILESYSTEM
	pick.use_native_dialog=OS.get_name()=="macOS"
	pick.add_filter("*.wad, *.WAD","DOOM II – Hell on Earth")
	pick.file_selected.connect(func(file:String):bench.panel.selected_file(file))
	menu.add_child(pick)
	title.hide()

func update_deck_gyro_labels() -> void:
	if not is_instance_valid(deck_gyro_button):return
	deck_gyro_button.text=deck_gyro.status_label()
	deck_gyro_gain.text=Lex.decimal("%.2f×"%deck_gyro.GAIN[deck_gyro.gain_idx])
	deck_gyro_axes.text="%s / %s"%["X-" if deck_gyro.invert_yaw else "X+","Y-" if deck_gyro.invert_pitch else "Y+"]

func skin(fill: Color,border: Color,pad: int) -> StyleBoxFlat:
	var st:=StyleBoxFlat.new()
	st.bg_color=fill
	st.border_color=border
	st.set_border_width_all(1)
	st.set_corner_radius_all(0 if Doom.active else 3)
	st.content_margin_left=pad
	st.content_margin_right=pad
	st.content_margin_top=pad
	st.content_margin_bottom=pad
	return st

func label(t: String, sz: int, clr: Color) -> Label:
	var a:=Label.new()
	Lex.put(a,t)
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	a.add_theme_font_size_override("font_size",sz)
	a.add_theme_color_override("font_color",clr)
	return a

func make_button(t: String, clr: Color) -> Button:
	var btn:=Button.new()
	if Doom.active and clr==Color("24303b"):clr=Color("1a2934")
	if Doom.active and clr==Color("1d2a35"):clr=Color("111e27")
	Lex.put(btn,t)
	btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	btn.add_theme_font_override("font",FACE)
	btn.add_theme_font_size_override("font_size",18)
	btn.custom_minimum_size.y=44
	var focus:=skin(Color.TRANSPARENT,Color("ffe499"),1)
	focus.set_border_width_all(3)
	btn.add_theme_stylebox_override("focus",focus)
	btn.add_theme_color_override("font_color",Color("fff2db"))
	btn.add_theme_stylebox_override("normal",skin(clr,Color("3d5060") if Doom.active else Color("7fa4a4"),9))
	btn.add_theme_stylebox_override("hover",skin(clr.lightened(0.17),Color("#a6c8c6"),10))
	btn.add_theme_stylebox_override("pressed",skin(clr.darkened(0.21),Color("#a6c8c6"),10))
	return btn

func open_studio()->void:
	if is_instance_valid(director) or stage_switching or not inspect_open:return
	director=load("res://film/studio.gd").new()
	add_child(director)
	director.open(self)

func set_menu(show_menu: bool) -> void:
	if show_menu and bench.active:
		bench.show_panel()
		return
	if (second.opened() or directory.opened() or endless.choosing or restart.shade.visible) and not show_menu:return
	if is_instance_valid(fight) and show_menu:
		fight.tempo53.clear()
		footing.ratio53=1.
		fight.kit50.menu.close(fight)
	if not show_menu:endless.switch_guard=-1
	if web_gyro!=null:web_gyro.setMenu(show_menu)
	deck_gyro.suspend()
	clear_pad_gesture()
	if is_instance_valid(touch_ui):touch_ui.relayout()
	if lab.text:lab.text.visible=lab.active and not show_menu
	wheel=false
	inspect_open=show_menu
	title.visible=show_menu
	if is_instance_valid(fight):
		fight.ui.visible=not show_menu
		if show_menu:fight.arsenal.interrupt(true)
		if show_menu:fight.music()
		fight.fired=false
		fight.alt=false
		fight.requests.clear()
		fight.glory_requested=false
		fight.pad_melee_requested=false
	if not show_menu:
		playing=true
		if is_instance_valid(fight):fight.music()
		start_confirm=false
		fresh_button.text=Lex.t("menu.new")
		if is_instance_valid(fight):
			fight.last_primary=true
			fight.last_mod=true
	else:get_viewport().gui_release_focus()
	if can_fps:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if show_menu or touch_enabled or lab.active else Input.MOUSE_MODE_CAPTURED
	if show_menu:
		context.hide()
		update_labels()
	if is_instance_valid(bench.panel):bench.panel.synchronize()

func practice_layout(code:int)->void:
	if fixed.valid(code):practice_map(4,code)

func practice_map(i:int,code:int=-1)->void:
	if endless.enabled or i<0 or i>NAMES.size() or stage_switching:return
	lab.leave()
	if not practice:
		held_state={"entry":restart.entry.duplicate(true),"stage":stage_id,"checkpoint":checkpoint.duplicate(true),
			"badges":badges,"victory":victory,"playing":playing,"active":fixed.active,"index":fixed.step,
			"legacy":fight.arsenal.legacy.duplicate(),"ice":fight.ice_selected,"difficulty":difficulty,
			"ids":story.ids.duplicate(),"aim":aim_sens,"god":god_mode,"record":was_record}
	practice=true
	playing=false
	start_confirm=false
	victory=false
	checkpoint={}
	badges=0
	story.ids.clear()
	fight.arsenal.legacy.assign([false,false])
	fight.ice_selected=false
	fixed.active=false
	if code>=0:fixed.select(0,false,code)
	change_stage(4 if i==NAMES.size() else i)
	if i==NAMES.size():lab.enter()
	set_menu(false)

func return_campaign()->void:
	rail46.stop()
	second.cancel()
	second.active=false
	second.pending=false
	second.single=false
	if not practice:return
	lab.leave()
	# Restore the suspended profile at its checkpoint. The disk is never
	# touched, including on completion, restart or voluntary return.
	practice=false
	playing=held_state.playing
	checkpoint=held_state.checkpoint
	badges=held_state.badges
	victory=held_state.victory
	was_record=held_state.record
	difficulty=held_state.difficulty
	aim_sens=held_state.aim
	set_god_mode(held_state.god)
	story.ids.assign(held_state.ids)
	fight.arsenal.legacy.assign(held_state.legacy)
	fight.ice_selected=held_state.ice
	fixed.active=false
	if held_state.active:fixed.select(held_state.index,story.enabled)
	change_stage(held_state.stage)
	restart.entry=held_state.entry
	held_state.clear()
	set_menu(true)

func open_picker() -> void:
	var cfg:=ConfigFile.new()
	cfg.load(PREFS)
	var prev: String=cfg.get_value("doom","wad","")
	if FileAccess.file_exists(prev):
		pick.current_dir=prev.get_base_dir()
	elif OS.get_name()=="macOS":
		var base := OS.get_environment("HOME").path_join("Library/Application Support/uzdoom")
		if DirAccess.dir_exists_absolute(base): pick.current_dir=base
	pick.popup_centered_ratio(0.77)

func choose_wad(path: String) -> void:
	if not Doom.mount(path):
		menu_status.text=Doom.localized_error()
		return
	swap_wad(path)

func swap_wad(path:String)->void:
	set_physics_process(false)
	if is_instance_valid(title):title.set_process(false)
	var cfg:=ConfigFile.new()
	cfg.set_value("doom","wad",path)
	if cfg.save(PREFS)!=OK:
		Doom.error=Lex.t("menu.wad_save")
	save_run()
	get_tree().reload_current_scene.call_deferred()

func update_labels() -> void:
	status.text=Lex.t("menu.shadows")%[Engine.get_frames_per_second(),Lex.t("menu.on") if shadow_on else Lex.t("menu.off")]
	status.visible=render_stats and not inspect_open
	for i in modes.size():
		var selected:bool=(i==(2 if endless.enabled else int(story.enabled)))
		modes[i].visible=not practice
		modes[i].add_theme_stylebox_override("normal",skin(Color("633421") if selected else Color("101e27"),Color("ffba65") if selected else Color("3d5060"),8))
		modes[i].add_theme_color_override("font_color",Color("ffdb93") if selected else Color("adc5cf"))
	play_button.text=Lex.t("menu.again") if victory else (Lex.t("menu.continue") if in_progress() else (Lex.t("menu.begin") if story.on() else Lex.t("menu.play")))
	diff_button.text=[Lex.t("menu.easy"),Lex.t("menu.normal"),Lex.t("menu.hard")][difficulty]
	music_button.text=Lex.t("menu.music") if not is_instance_valid(fight) else (Lex.t("menu.volume")%fight.score.level if fight.music_on else Lex.t("menu.silence"))
	sens_button.text=("%s  %d %%"%[(Lex.t("menu.pad") if pad else (Lex.t("menu.touch") if touch_enabled else Lex.t("menu.mouse"))),roundi(aim_sens*100)])
	load_btn.text="DOOM2.WAD"
	menu_status.text=Lex.t("menu.hint")
	if web_build:
		menu_status.text=(Lex.t("menu.connected") if pad else Lex.t("menu.press")) if touch_enabled else Lex.t("menu.browser")
	if story.on():menu_status.text=story.status()
	diff_button.disabled=endless.enabled
	restart.button.visible=restart.allowed()
	mission_btn.visible=not endless.enabled
	bench.button.visible=not practice and not rail46.active and not second.active and Doom.ii
	if is_instance_valid(god_button):
		god_button.visible=not endless.enabled
		god_button.text=Lex.t("menu.god")+(Lex.t("menu.on") if god_mode else Lex.t("menu.off"))
	if endless.enabled:
		play_button.text=Lex.t("menu.run_new") if endless.dead else (Lex.t("menu.run_continue") if playing else Lex.t("menu.run_start"))
		menu_status.text=(Lex.t("menu.run_done")%[endless.depth-1,fight.kills] if endless.dead else (Lex.t("menu.arena")%endless.depth+endless.label()+"   ·   "+str(endless.bought)+Lex.t("menu.loot")))+"\n"+(Lex.t("menu.run_info") if not playing or endless.dead else story.status().split("\n")[1])
	if not Doom.error.is_empty():menu_status.text=Doom.localized_error()
	if save_error: menu_status.text=Lex.t("menu.save_error")
	fresh_button.text=(Lex.t("menu.return_campaign") if story.enabled else Lex.t("menu.return_classic")) if practice else (Lex.t("menu.replace") if start_confirm else Lex.t("menu.new"))
	fresh_button.disabled=vic_disabled() and not practice
	if endless.enabled:
		fresh_button.disabled=not playing or endless.dead
		fresh_button.text=Lex.t("menu.discard") if start_confirm else Lex.t("menu.run_new")
	mission_btn.text=Lex.t("menu.change_map") if practice else Lex.t("menu.practice")
	second.tab.visible=not practice and not endless.enabled
	if second.active:
		fresh_button.text=Lex.t("menu.return")
		mission_btn.text=Lex.t("menu.doom")
		menu_status.text=second.label()+"    •    "+(Lex.t("menu.levels") if second.single else Lex.t("menu.campaign"))+"\n"+story.status().split("\n")[1]
	rail46.refresh()
	if rail46.active:
		mission_btn.visible=false
		menu_status.text=rail46.caption()
	if not Lex.persisted:menu_status.text=Lex.t("menu.lang_error")
	title.queue_redraw()

func vic_disabled() -> bool:
	return victory or not in_progress()

func advance() -> void:
	if rail46.active:
		rail46.finish()
		return
	if endless.enabled:
		if fight.ended==1:endless.offer()
		return
	if fixed.active and (victory or fight.ended!=1 or not door_open):return
	if practice:
		var cleared:String=fixed.label() if fixed.active else Lex.t("sector."+str(stage_id))
		return_campaign()
		menu_status.text=cleared+Lex.t("menu.cleared")
		bench.panel.notify(menu_status.text)
		return
	if fight.field.bonus:badges+=1
	if (fixed.active and fixed.last) or stage_id==5:
		if best==0. or fight.elapsed<best:
			was_record=true
			best=fight.elapsed
		stage_switching=false
		victory=true
		if fixed.active or story.on():
			checkpoint={"brink59":fight.brink59.save(),"combat50":fight.kit50.state(),"kit48":fight.saw.active,"selected":fight.current_slot(),"guns9":fight.shared9(),"cores":fight.bfg_cells,"ssg":fight.double_barrel,"badges":badges,"hp":fight.hp,"armor":fight.armor,"ammo":fight.ammo.duplicate(),"gear":fight.gear,"rage":fight.rage,"kills":fight.kills,"saws":fight.saws,"finishes":fight.finishes,"elapsed":fight.elapsed}
			save_run()
		set_menu(true)
		return
	var rounds:Array=fight.ammo.duplicate()
	for i in range(0 if story.on() else mini(4,stage_id+3)):
		rounds[i]=maxi(rounds[i],[8,28,48,7][i])
	checkpoint={"brink59":fight.brink59.save(),"combat50":fight.kit50.state(),"kit48":fight.saw.active,"selected":fight.current_slot(),"guns9":fight.shared9(),"cores":fight.bfg_cells,"ssg":fight.double_barrel,"badges":badges,"hp":fight.hp if story.on() else maxi(65,fight.hp),"armor":fight.armor,"ammo":rounds,"gear":fight.gear,"rage":fight.rage,"kills":fight.kills,"saws":fight.saws,"finishes":fight.finishes,"elapsed":fight.elapsed}
	if fixed.active:
		fixed.select(fixed.step+1,story.enabled)
		change_stage(4)
	else:change_stage(Arena.ORDER[Arena.ORDER.find(stage_id)+1])
	save_run()

func old_path()->String:
	return story.FILE if story.enabled else (WEB_SAVE_PATH if web_build else SAVE_PATH)

func save_path()->String:
	# Leave 4.0 saves intact, even after an explicit new game.
	return old_path().get_basename()+"-401.cfg"

func save_run() -> void:
	if rules6!=null:return
	if endless.enabled or practice or not fixed.active:return
	if not is_instance_valid(fight) or fight.test_mode:return
	var cfg:=ConfigFile.new()
	cfg.set_value("run","map",stage_id)
	cfg.set_value("run","step",fixed.step)
	cfg.set_value("run","layout",fixed.layout)
	cfg.set_value("run","complete",victory)
	cfg.set_value("run","data",checkpoint)
	restart.save(cfg)
	cfg.set_value("options","best",best)
	cfg.set_value("options","music",fight.music_on)
	cfg.set_value("options","difficulty",difficulty)
	cfg.set_value("options","mouse",aim_sens)
	if story.enabled:cfg.set_value("story","permanent",story.data())
	save_error=cfg.save(save_path())!=OK

func read_save() -> void:
	if rules6!=null:return
	if endless.enabled or practice:return
	var cfg:=ConfigFile.new()
	restart.pending={}
	stage_id=4
	fixed.select(0,story.enabled)
	var old:=not FileAccess.file_exists(save_path())
	if cfg.load(old_path() if old else save_path())!=OK:return
	saved_music=false
	difficulty=clampi(int(cfg.get_value("options","difficulty",1)),0,2)
	aim_sens=clampf(float(cfg.get_value("options","mouse",1.)),.5,1.75)
	var data:Variant=cfg.get_value("run","data",{})
	var valid:bool=data is Dictionary and data.has_all(["hp","armor","ammo","gear","rage","kills","saws","finishes","elapsed"]) and data.ammo is Array and data.ammo.size()==4
	if valid:
		checkpoint=data
		badges=int(checkpoint.get("badges",0))
	if story.enabled:story.restore(cfg.get_value("story","permanent",{}))
	if old:
		# Retain the number of completed encounters, not the legacy map ID
		# (Aschentor was slot 5). A 10-map best is not a 40-map record.
		if valid or not story.ids.is_empty():
			var slot:=clampi(int(cfg.get_value("run","map",0)),0,NAMES.size()-1)
			victory=story.enabled and bool(cfg.get_value("story","complete",false))
			fixed.select(fixed.ROUTE.size()-1 if victory else Arena.ORDER.find(slot),story.enabled)
			if story.enabled:
				for id in ["p1","g1"]:
					if id not in story.ids:story.ids.append(id)
		return
	best=float(cfg.get_value("options","best",0.))
	var pos:=int(cfg.get_value("run","step",0))
	if valid and pos>=0 and pos<fixed.ROUTE.size() and cfg.get_value("run","layout",-1)==fixed.ROUTE[pos]:
		fixed.select(pos,story.enabled)
		victory=fixed.last and bool(cfg.get_value("run","complete",false))
	restart.read(self,cfg)

func signal_exit() -> void:
	if arch.has_method("reached"):
		arch.unlock_station()
		return
	exit_beacon=Node3D.new()
	arch.add_child(exit_beacon)
	if stage_id==4:exit_beacon.position.z=-26.5
	elif stage_id>=6:exit_beacon.position=Vector3(0,Arena.HEIGHT[stage_id],Arena.TOP[stage_id]+15.75)
	arch.bulb(exit_beacon.position+Vector3(0,1.75,-15.86),Color("4bffb5"),10.,5.4)
	for side:float in [-1.,1.]:
		arch.box(Vector3(side*1.6,1.8,-14.),Vector3(.1,3.55,.13),"cool",false,0.,exit_beacon)
		for n in range(4):arch.box(Vector3(side*.46,.035,-11.-n),Vector3(1.,.045,.14),"cool",false,side*-.51,exit_beacon)

# Physics occlusion check uses real room collision meshes with an independent array of
# sampled target points. It does not claim that a headless rasterizer rendered shadows.
func shadow_raycast_footprint() -> PackedByteArray:
	var world := get_world_3d().direct_space_state
	var mask := PackedByteArray()
	for x in range(-8,9):
		for z in range(-10,4):
			var q := PhysicsRayQueryParameters3D.create(arch.warm_light.position,Vector3(float(x),0.17,float(z)),1,[player.get_rid()])
			var hit := world.intersect_ray(q)
			mask.append(0 if hit.is_empty() else 1)
	return mask

func test_step() -> void:
	qa_frame+=1
	if not qa_shot.is_empty() and qa_frame==30 and not qa_shotlight.is_empty():
		# Controlled raster A/B: same camera, same geometry, no other setting changes.
		var block: MeshInstance3D=arch.box(Vector3(.15,.55,3.3),Vector3(.32,1.1,.42),"dark")
		block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		eye.rotation.x=-.14
		if qa_shotlight!="off":
			flash_world.held=true
			flash_world.set_shadow_state(qa_shotlight!="no-shadow")
			pulse_muzzle(0,false)
	if qa_glory and qa_frame==51:
		qa_target(0,Vector3(0,.01,2.9))
		qa_aim(Vector3(0,1.08,2.9))
		fight.damage(0,61)
		fight.moves.begin_finisher()
	if qa_saw and qa_frame==52:
		qa_target(0,Vector3(0,.01,2.9))
		qa_aim(Vector3(0,1.08,2.9))
		fight.kit50.select(fight,7)
		fight.try_melee()
	if not qa_shot.is_empty() and qa_frame==(70 if qa_glory or qa_saw or not qa_shotlight.is_empty() else 9):
		take_test_shot.call_deferred()
	if not qa: return
	if qa_frame==10:
		var main: SpotLight3D=arch.warm_light
		if main.shadow_blur>0.2 or not arch.pool.visible: fail_qa("contrast defaults")
		for l in arch.sprite_lights:
			var copy: SpotLight3D=arch.sprite_lights[l]
			if copy.transform!=l.transform or copy.light_energy!=l.light_energy or copy.light_volumetric_fog_energy!=0.0:
				fail_qa("mismatched static light pairs")
			if copy.light_cull_mask!=ARCH.SPRITE_LAYER or l.light_cull_mask!=ARCH.ROOM_LAYER:
				fail_qa("overlapping illumination")
			if copy.shadow_caster_mask!=ARCH.ROOM_LAYER or l.shadow_caster_mask!=(ARCH.ROOM_LAYER | ARCH.RIG_LAYER):
				fail_qa("caster isolation defaults")
		for enemy in enemies:
			if enemy["sprite"].layers!=ARCH.SPRITE_LAYER or enemy["joints"].size()!=4:
				fail_qa("sprite light layer")
			if Doom.active:
				var outline:Sprite3D=enemy.node.get_node("Silhouette")
				if outline.texture!=enemy.sprite.texture or outline.layers!=ARCH.RIG_LAYER or outline.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or enemy.caster.visible:
					fail_qa("IWAD silhouette")
			for joint in enemy["joints"]:
				var limb: MeshInstance3D=joint.get_child(0)
				if limb.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or limb.layers!=ARCH.RIG_LAYER:
					fail_qa("visible or incorrectly layered proxy")
		toggle_proxy_test()
		if arch.sprite_lights[main].shadow_caster_mask!=(ARCH.ROOM_LAYER | ARCH.RIG_LAYER):
			fail_qa("proxy comparison")
		toggle_proxy_test()
		if arch.sprite_lights[main].shadow_caster_mask!=ARCH.ROOM_LAYER:
			fail_qa("restore no sprite proxy shadow")
		qa_mask=shadow_raycast_footprint()
	if qa_frame==14:
		toggle_shadows()
		for l in arch.sprite_lights:
			if l.shadow_enabled or arch.sprite_lights[l].shadow_enabled: fail_qa("shadow switch")
	if qa_frame==28:
		toggle_shadows()
		switch_light()
		if not arch.warm_light.visible or arch.pool.visible or arch.opposite_light.visible: fail_qa("warm-only key")
		switch_light()
		if not arch.opposite_light.visible or not arch.opposite_light.shadow_enabled or arch.warm_light.visible or arch.pool.visible:
			fail_qa("cold-only key")
		switch_light()
		if not arch.warm_light.visible or not arch.pool.visible or arch.opposite_light.visible: fail_qa("composed light restore")
		for l in arch.sprite_lights:
			if l.visible!=arch.sprite_lights[l].visible: fail_qa("light pair visibility")
		door_open=true
		Input.action_press("walk_forward")
	if qa_frame==85:
		Input.action_release("walk_forward")
		if player.position.z>Arena.start(0).z-3.2: fail_qa("player traverse")
		if arch.door.position.y<1.6: fail_qa("door travel")
		for l: SpotLight3D in [arch.warm_light,arch.opposite_light,arch.pool]:
			if l.transform not in qa_lights: fail_qa("lamp moved")
		if arch.warm_light.transform!=qa_lights[0] or arch.opposite_light.transform!=qa_lights[1] or arch.pool.transform!=qa_lights[2]:
			fail_qa("lamp transform changed")
		if enemies[0]["node"].position.distance_to(qa_actor)<0.2: fail_qa("patrol transform")
		if qa_require_sprites and original_count<30: fail_qa("sprites input")
		if enemies[0]["sprite"].texture==null: fail_qa("sprite texture")
		var moved := shadow_raycast_footprint()
		var changed := 0
		for i in range(moved.size()):
			if moved[i]!=qa_mask[i]: changed+=1
		if changed!=0: fail_qa("static architectural occlusion changed")
		else: print("QA raycast: ",moved.size()," architectural floor samples unchanged under the fixed lamp")
		player.position=Vector3(6.66,0.13,2.13)*Arena.factor(0)
		player.velocity=Vector3.ZERO
	if qa_frame==96:
		Input.action_press("walk_forward")
	if qa_frame==258:
		Input.action_release("walk_forward")
		if player.position.y<1.79 or player.position.z>-2.90: fail_qa("catwalk climb "+str(player.position))
		if not qa_failed:
			print("QA PASS three static lamps / paired light masks / sprite proxy A/B / shadow flags / moving patrols / opening door / stairs. Active sprite lumps: ",original_count)
		get_tree().quit(1 if qa_failed else 0)

func fail_qa(s: String) -> void:
	push_error("QA FAIL "+s)
	qa_failed=true
	if not qa: get_tree().quit(1)

func take_test_shot() -> void:
	await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	if im and not im.is_empty() and im.save_png(qa_shot)==OK:
		print("QA image: ",qa_shot)
		get_tree().quit()
	else:
		fail_qa("capture")

func qa_aim(p: Vector3) -> void:
	var local := eye.to_local(p)
	if local.length()>.01:
		eye.look_at(p,Vector3.UP)

func qa_target(i: int,p: Vector3) -> void:
	fight.spawn(i,1)
	enemies[i]["node"].position=p

func test_combat(dt: float) -> void:
	qa_frame+=1
	if qa_frame==10:
		player.position=Vector3(0,.06,9.3)
		fight.quiet=100.0
		qa_target(0,Vector3(0,.01,2.35))
		qa_aim(Vector3(0,1.02,2.35))
		qa_strike_hp=int(enemies[0]["hp"])
		if not fight.fire(false) or fight.ammo[0]!=8 or int(enemies[0]["hp"])>=qa_strike_hp: fail_qa("shotgun hits and consumes one")
		if not flash_world.world.visible or flash_world.figures.visible==flash_world.mobile_render_trim: fail_qa("masked lights match rendering preset")
		var d: Vector3=flash_world.global_position-eye.global_position
		if d.length()<0.17 or d.length()>0.76: fail_qa("room pulse is placed at muzzle")
		if flash_world.world.shadow_caster_mask!=5 or flash_world.figures.shadow_caster_mask!=1 or not flash_world.world.shadow_enabled:
			fail_qa("muzzle shadow receiver/caster isolation")
		if fight.fire(false) or fight.ammo[0]!=8: fail_qa("fire cooldown")
	if qa_frame==43:
		if flash_world.world.visible or flash_world.figures.visible: fail_qa("shot flash expires")
		# An 86-point sticky kills a fresh trooper but not a full 92 HP Imp.
		fight.spawn(0,1,"POSS",Vector3(0,.01,2.35))
		qa_aim(Vector3(0,1.02,2.35))
		if not fight.fire(true) or fight.ammo[0]!=7 or fight.sticky.size()!=1: fail_qa("sticky launch, consumes one")
	if qa_frame==111:
		if fight.sticky.size()!=0 or enemies[0]["alive"]: fail_qa("sticky adheres and explodes")
		fight.select_gear(1)
		fight.spawn(1,1,"SPOS",Vector3(0,.008,3.55))
		qa_aim(Vector3(0,1.02,3.55))
		qa_strike_hp=enemies[1]["hp"]
		if not fight.fire(false) or fight.ammo[1]!=27 or int(enemies[1]["hp"])>=qa_strike_hp: fail_qa("heavy cannon primary")
	if qa_frame==124:
		if not fight.fire(true) or fight.ammo[1]!=21 or enemies[1]["alive"]: fail_qa("distinct precision hit")
	if qa_frame==126:
		qa_target(0,Vector3(-5.4,.01,5.25)*Arena.factor(0))
		var from:Vector3=eye.global_position
		var to:=Vector3(-5.4,1.02,5.25)*Arena.factor(0)
		var behind_wall: Dictionary=fight.cast_segment(from,to,true)
		if int(behind_wall["who"])!=-1 or not behind_wall["wall"]: fail_qa("world geometry protects targets")
		fight.ammo.assign([0,0,0,0])
		fight.spawn(0,1,"BOS2",Vector3(0,.01,7.37))
		enemies[0].hp=48
		enemies[0].total=48
		qa_aim(Vector3(0,1.02,7.37))
		fight.hp=80
		fight.kit50.select(fight,7)
		fight.kit50.stock[4]=1.
		if not fight.try_melee() or fight.ammo!=[0,0,0,0] or fight.hp!=80 or not enemies[0].alive:fail_qa("melee cost on hit")
		if fight.try_melee():fail_qa("double activation")
		for i in 70:fight.melee.tick(fight,1./60.)
		if fight.ammo[0]<3 or fight.ammo[1]<10 or fight.hp!=80 or not enemies[0].alive or enemies[0].stagger07<=0. or fight.melee.active():fail_qa("cuts and direct salvage "+str([fight.ammo,fight.hp,enemies[0].hp,enemies[0].stagger07,fight.melee.strikes]))
	if qa_frame==129:
		if fight.kit50.stock[4]<=0.:fail_qa("saw starts recharging")
		fight.kit50.stock[4]=.995
	if qa_frame==145:
		if not fight.kit50.usable():fail_qa("saw recharges")
		fight.spawn(2,1,"BOS2",Vector3(0,.01,-1.0))
		qa_pos=enemies[2]["node"].position
		fight.quiet=0.0
	if qa_frame==207:
		if enemies[2]["node"].position.distance_to(player.position)>=qa_pos.distance_to(player.position)-.6: fail_qa("enemy reacts to player")
		var l: SpotLight3D=arch.warm_light
		var initial_mask:=l.shadow_caster_mask
		toggle_shadows()
		if l.shadow_enabled: fail_qa("lighting unchanged by combat: toggle off")
		toggle_shadows()
		if not l.shadow_enabled or l.shadow_caster_mask!=initial_mask: fail_qa("lighting unchanged by combat: restore")
		for i in range(enemies.size()): fight.damage(i,999)
		fight.gap=.01
	if qa_frame==216:
		if fight.wave!=2 or int(enemies[2]["hp"])<=0: fail_qa("second wave")
		fight.injury(999)
		if fight.hp!=1 or not fight.brink59.exposed:fail_qa("one chance")
		fight.injury(1)
		if fight.ended!=-1 or fight.hp!=0: fail_qa("death state")
		fight.round_reset()
		if fight.ended!=0 or fight.hp!=100 or fight.wave!=1 or fight.ammo!=[9,28,48,0]: fail_qa("clean restart")
		if not qa_failed: print("QA COMBAT PASS shotgun / sticky / cannon / precision / resource & cooldown / world cover / enemy approach / second wave / death and reset / unchanged light masks")
		get_tree().quit(1 if qa_failed else 0)

func test_moves() -> void:
	qa_frame+=1
	var m: Node=fight.moves
	if qa_frame==10:
		player.position=Vector3(0,.06,9.3)
		fight.quiet=100.0
		for enemy in enemies:enemy.alive=false
		player.position=Vector3(0,1.22,3.8)*Arena.factor(0)
		player.velocity=Vector3.ZERO
		qa_dash_start=player.position
		if not m.begin_dash(Vector3.FORWARD) or m.dash_stock!=1: fail_qa("air dash starts and uses one charge")
	if qa_frame==19:
		if player.position.z>qa_dash_start.z-2.65: fail_qa("air dash actual movement "+str([player.position,qa_dash_start,m.dash_time,ledge.active,inspect_open]))
	if qa_frame==23:
		if not m.begin_dash(Vector3.FORWARD) or m.dash_stock!=0: fail_qa("second air dash")
	if qa_frame==36:
		if m.begin_dash(Vector3.FORWARD): fail_qa("no third dash before recharge")
		player.position=Vector3(0,.07,8.5)*Arena.factor(0)
		player.velocity=Vector3.ZERO
	if qa_frame==94:
		if m.dash_stock!=2: fail_qa("charges recover on ground")
		player.position=Vector3(3.0,.07,6.1)*Arena.factor(0)
		player.velocity=Vector3.ZERO
		m.begin_dash(Vector3.RIGHT)
	if qa_frame==101:
		if player.position.x>3.94*Arena.WIDTH[0]: fail_qa("dash respects thick portal geometry")
		player.position=Vector3(0,.07,8.15)
		player.velocity=Vector3.ZERO
		fight.spawn(0,1,"TROO",Vector3(0,.01,5.75))
		qa_aim(Vector3(0,1.12,5.75))
		fight.hp=55
		fight.ammo.assign([0,0,0,0])
		if m.begin_finisher(): fail_qa("healthy Imp cannot be Glory Killed")
		fight.damage(0,61)
		if not m.begin_finisher(): fail_qa("weakened Imp admits finish")
	if qa_frame==115:
		if not m.active() or not enemies[0]["alive"] or fight.hp!=55 or not m.gloves.visible: fail_qa("animated pre-impact state")
		if fight.fire(false): fail_qa("no shots while hand animation is active")
	if qa_frame==132:
		if enemies[0]["alive"] or fight.hp!=80 or fight.ammo!=[1,4,6,0]: fail_qa("glory reward once")
	if qa_frame==148:
		if m.active() or absf(eye.rotation.z)>0.001: fail_qa("control restored")
		fight.spawn(1,1,"POSS",player.position+Vector3(0,0,-1.80))
		qa_aim(enemies[1]["node"].position+Vector3.UP)
		fight.ammo.assign([13,45,0,0])
		fight.kit50.select(fight,7)
		fight.kit50.stock[4]=1.
		if not fight.try_melee():fail_qa("saw admits healthy fodder")
	if qa_frame==153:
		if not fight.melee.active() or fight.melee.style!=4 or not enemies[1].alive or fight.ammo!=[13,45,0,0]:fail_qa("saw pre-impact")
	if qa_frame==199:
		if not enemies[1].paid57 or enemies[1].yield55!=1 or fight.ammo[0]!=14 or fight.ammo[1]!=48 or fight.hp!=82:fail_qa("salvage caps and one health award "+str([fight.ammo,fight.hp,enemies[1].hp,enemies[1].stagger07,fight.melee.strikes]))
	if qa_frame==247:
		if enemies[1].alive or m.active() or fight.melee.active() or absf(eye.rotation.z)>.001 or fight.kit50.stock[4]<=0. or fight.kit50.stock[4]>=.99:fail_qa("saw exit and recharge")
		if not qa_failed:print("QA MOVES PASS dash, wall collision, glory reward, melee saw, caps, recharge")
		get_tree().quit(1 if qa_failed else 0)

func test_stage() -> void:
	qa_frame+=1
	if qa_frame==10:
		fight.ended=1
		door_open=true
		arch.door.position.y=3.74
		player.position=Arena.exit(0)+Vector3.FORWARD*.35
	if qa_frame==22:
		if stage_id!=1 or stage_switching or player.position.distance_to(Arena.start(1))>.3:
			fail_qa("first door leads to Pumpwerk")
		if fight.wave!=1 or fight.ended!=0 or enemies[0]["node"].position.distance_to(PUMP.ENCOUNTER_A[0]*Arena.factor(1))>.4:
			fail_qa("Pumpwerk fresh encounter")
		if arch.warm_light.shadow_caster_mask!=5 or not arch.pool.visible: fail_qa("second arena renderer")
		for i in range(enemies.size()): fight.damage(i,999)
		fight.quiet=0.0
		fight.gap=.01
	if qa_frame==42:
		if fight.wave!=2 or enemies[1]["node"].position.distance_to(PUMP.ENCOUNTER_B[1]*Arena.factor(1))>.4:
			fail_qa("Pumpwerk second wave spawns")
		if not qa_failed: print("QA STAGE PASS Hangar open exit, Pumpwerk spawn, room light masks, new encounter and second wave")
		get_tree().quit(1 if qa_failed else 0)

func switch_test(args:PackedStringArray)->void:
	var dir:=opt(args,"--switch-tests")
	var rejected:=true
	for item:String in ["DOOM.WAD","Doom1.WAD"]:
		if Doom.mount(dir.path_join(item)) or Doom.active or not Doom.error.contains("DOOM2.WAD"):rejected=false
	if not rejected or not Doom.mount(dir.path_join("DOOM2.WAD")) or not Doom.ii:
		print("QA FAIL archive type")
		get_tree().quit(5)
		return
	var current:=Doom.lib
	if Doom.mount(dir.path_join("DOOM.WAD")) or Doom.lib!=current or not Doom.ii:
		print("QA FAIL archive preservation")
		get_tree().quit(6)
		return
	print("QA PASS DOOM2 only / reject Ultimate and shareware / preserve after bad selection")
	get_tree().quit()

func language_button() -> Button:
	var btn:=make_button("@menu.language",Color("214053"))
	btn.set_meta("tip_key","menu.switch")
	btn.tooltip_text=Lex.t("menu.switch")
	btn.add_theme_font_size_override("font_size",17)
	btn.pressed.connect(switch_language)
	return btn

func switch_language() -> void:
	Lex.cycle()
	Lex.refresh(title)
	pick.title=Lex.t("menu.reader")
	hardware.retranslate()
	update_deck_gyro_labels()
	second.retranslate()
	story.retranslate()
	if is_instance_valid(arch) and arch.has_method("refresh_language"):arch.refresh_language()
	for node in find_children("*","Label3D",true,false):
		if node.has_meta("ui_key"):node.text=Lex.t(node.get_meta("ui_key"))
	if is_instance_valid(fight):
		fight.toast_time=0.
		Lex.refresh(fight.ui)
	update_labels()
	if is_instance_valid(touch_ui):touch_ui.queue_redraw()
