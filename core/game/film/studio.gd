extends CanvasLayer
const Lex=preload("res://i18n/lex.gd")
## The host stays in its menu. Its complete room, player, encounter, controls
## and checkpoint survive. The guest has a separate world and no save path.
const Board=preload("res://film/overlay.gd")
const LIST="res://film/sequences.json"
var host:Node
var guest:Node
var view:SubViewport
var screen:=TextureRect.new()
var board:=Board.new()
var automatic:=true
var marathon:=false
var paused:=false
var mode:="index"
var selection:=0
var episode:=-1
var page:=0
var problem:=""
var films:Array=[]
var previous:Dictionary={}
var layers:Array[CanvasLayer]=[]
var busy:=false
var analog:=false
var pad:=false
var finger:=false
var elapsed:=0.
var status:=""
var prior_size:=Vector2i.ZERO
var input_gate:=false
var touch_block:Dictionary={}

func open(owner_node:Node)->void:
	host=owner_node
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=111
	pad=host.pad
	finger=host.touch_active()
	previous={"process":host.process_mode,"visible":host.visible,"zone":Doom.zone,"focus":get_viewport().gui_get_focus_owner(),"mouse":Input.mouse_mode}
	get_viewport().gui_release_focus()
	for node in host.find_children("*","CanvasLayer",true,false):
		if node!=self and node.visible:
			layers.append(node)
			node.hide()
	host.process_mode=Node.PROCESS_MODE_DISABLED
	host.hide()
	host.deck_gyro.suspend()
	screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.lab=self
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.resized.connect(resize_session)
	Input.joy_connection_changed.connect(device)
	if not Doom.active or not Doom.ii:
		problem=Lex.t("film.studio.00")
		return
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(LIST))
	if not parsed is Array or parsed.is_empty():
		problem=Lex.t("film.studio.01")
		return
	films=parsed
	var codes:Dictionary={}
	for f in films:
		var message:String=preload("res://film/catalog.gd").inspect(f)
		if message=="" and codes.has(f.id):message=Lex.t("film.studio.02")+f.id
		if message!="":
			problem=message
			films.clear()
			return
		codes[f.id]=true
		localize(f)
	screen.hide()
	board.queue_redraw()

func resize_session()->void:
	if is_instance_valid(view):
		var logical:=Vector2i(board.size).max(Vector2i(1,1))
		var framebuffer:=get_window().size
		prior_size=framebuffer
		view.size=framebuffer.max(Vector2i(2,2))
		view.size_2d_override=logical
		view.size_2d_override_stretch=true
		view.scaling_3d_scale=get_viewport().scaling_3d_scale
	board.queue_redraw()

func device(_id:int,connected:bool)->void:
	pad=not Input.get_connected_joypads().is_empty()
	finger=host.touch_enabled and not pad
	if is_instance_valid(guest) and is_instance_valid(guest.touch_ui):
		guest.touch_ui.set_controller(pad)
		guest.touch_ui.visible=guest.live and guest.touch_active()
	if not connected and mode=="combat" and not paused:freeze(true)
	board.queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(guest) and not paused:freeze(true)

func discard()->void:
	if is_instance_valid(guest):
		guest.flush()
		screen.texture=null
		screen.hide()
		view.free()
		view=null
		guest=null
	Doom.zone=previous.zone
	paused=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if host.web_gyro!=null:host.web_gyro.setMenu(true)
	touch_block.clear()
	elapsed=0.
	input_gate=false

func close()->void:
	discard()
	for l in layers:
		if is_instance_valid(l):l.show()
	host.process_mode=previous.process
	host.visible=previous.visible
	host.director=null
	host.deck_gyro.suspend()
	if is_instance_valid(previous.focus) and previous.focus.is_visible_in_tree():previous.focus.grab_focus()
	Input.mouse_mode=previous.mouse
	mode="closed"
	hide()
	queue_free()

func start_at(idx:int,all_films:bool=false)->void:
	discard()
	marathon=all_films
	episode=idx
	var data:Dictionary=films[idx]
	Doom.zone=data.zone
	mode="show"
	view=SubViewport.new()
	view.own_world_3d=true
	view.handle_input_locally=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var vp:=get_viewport()
	view.scaling_3d_mode=vp.scaling_3d_mode
	view.scaling_3d_scale=vp.scaling_3d_scale
	view.positional_shadow_atlas_size=vp.positional_shadow_atlas_size
	view.msaa_3d=vp.msaa_3d
	view.screen_space_aa=vp.screen_space_aa
	view.use_hdr_2d=vp.use_hdr_2d
	add_child(view)
	resize_session()
	screen.texture=view.get_texture()
	screen.show()
	guest=load("res://film/guest.gd").new()
	guest.script_data=data
	guest.session=self
	view.add_child(guest)
	if guest.launch_reason!="":
		problem=guest.launch_reason
		discard()
		mode="index"
	board.queue_redraw()

func in_control()->void:
	mode="combat"
	input_gate=true
	guest.pad=pad
	guest.fight.gate_held_controls()
	if guest.web_gyro!=null:guest.web_gyro.setMenu(false)
	if guest.can_fps and not guest.touch_enabled:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	board.queue_redraw()

func freeze(value:bool)->void:
	if not is_instance_valid(guest):return
	paused=value
	selection=0
	guest.flush()
	view.process_mode=Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	for link in guest.voices:link.stream_paused=value
	if guest.web_gyro!=null:guest.web_gyro.setMenu(value or not guest.live)
	if guest.live:
		input_gate=true
		guest.fight.gate_held_controls()
		if is_instance_valid(guest.fight.score.output):guest.fight.score.output.stream_paused=value
		if guest.can_fps and not guest.touch_enabled:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	board.queue_redraw()

func deferred(action:String)->void:
	if busy:return
	busy=true
	dispatch.call_deferred(action)

func dispatch(action:String)->void:
	busy=false
	match action:
		"close":close()
		"back":
			discard()
			selection=films.size() if marathon else maxi(0,episode)
			mode="index"
		"all":start_at(0,true)
		"replay":start_at(episode,marathon)
		"next":start_at(episode+1,marathon)
		"done":
			discard()
			mode="done"
			selection=0
		_:
			if action.begins_with("film"):start_at(int(action.substr(4)))
	if mode=="index" and selection<films.size():page=int(selection/5.)
	if mode!="closed":board.queue_redraw()

func ended()->void:
	if busy:return
	status=Lex.t("film.studio.03") if guest.live and guest.fight.ended>0 else (Lex.t("film.studio.04") if guest.live else (Lex.t("film.studio.05") if marathon else films[episode].title))
	deferred("next" if marathon and episode+1<films.size() else "done")

func choices()->Array:
	if paused:return ["pause","replay","back"]
	if mode=="index":
		var options:Array=[]
		if not films.is_empty():
			for i in films.size():options.append("film"+str(i))
			options.append_array(["all","auto"])
		options.append("close")
		return options
	if mode=="done":return ["all" if marathon else "replay","back"]
	return []

func command(request:String)->void:
	if busy or mode=="closed":return
	var actions:=choices()
	match request:
		"up","down":
			if not actions.is_empty():selection=posmod(selection+(1 if request=="down" else -1),actions.size())
			if mode=="index" and selection<films.size():page=int(selection/5.)
		"page":
			if mode=="index" and films.size()>5:
				page=posmod(page+1,ceili(films.size()/5.))
				selection=page*5
		"accept":
			if not actions.is_empty():command(actions[selection])
			elif mode=="show":guest.playback.advance()
		"cancel":
			if paused:freeze(false)
			elif mode=="index":deferred("close")
			elif mode=="show":command("skip")
			elif mode=="combat":freeze(true)
			else:deferred("back")
		"pause":
			if is_instance_valid(guest):freeze(not paused)
		"auto":
			automatic=not automatic
			if mode=="show":guest.playback.auto_read=automatic
		"skip":
			if mode=="show" and not paused:guest.playback.finish()
		"replay":
			if episode>=0:deferred("replay")
		"back":
			if mode!="index":deferred("back")
		_:deferred(request)
	board.queue_redraw()

func _input(e:InputEvent)->void:
	if not is_instance_valid(host) or mode=="closed":return
	get_viewport().set_input_as_handled()
	if busy or e.is_echo():return
	if e is InputEventScreenTouch:
		if not e.pressed and touch_block.erase(e.index):return
		if e.pressed and (mode!="combat" or paused):touch_block[e.index]=true
	if e is InputEventScreenDrag and touch_block.has(e.index):return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value)>.48:
		pad=true
		finger=false
	elif e is InputEventScreenTouch or e is InputEventKey or e is InputEventMouseButton:
		if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION:return
		pad=false
		finger=e is InputEventScreenTouch
	if mode=="combat" and not paused:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_P] or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
			freeze(true)
		elif not input_gate:
			view.push_input(e,true)
		return
	if e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_Y:
		if absf(e.axis_value)<.35:analog=false
		elif not analog and absf(e.axis_value)>.6:
			analog=true
			command("down" if e.axis_value>0 else "up")
		return
	if e is InputEventMouseMotion:
		var idx:=choices().find(board.hit(e.position))
		if idx>=0 and idx!=selection:
			selection=idx
			board.queue_redraw()
		return
	if not e.is_pressed():return
	var action:String=""
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		action=board.hit(e.position)
		if action=="" and mode=="show" and not paused:action="accept"
	elif e is InputEventKey:
		action={KEY_PAGEDOWN:"page",KEY_UP:"up",KEY_DOWN:"down",KEY_W:"up",KEY_S:"down",KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_SPACE:"accept",KEY_ESCAPE:"cancel",KEY_P:"pause",KEY_TAB:"back",KEY_T:"auto",KEY_R:"replay"}.get(e.keycode,"")
	elif e is InputEventJoypadButton:
		action={JOY_BUTTON_RIGHT_SHOULDER:"page",JOY_BUTTON_A:"accept",JOY_BUTTON_B:"cancel",JOY_BUTTON_Y:"auto",JOY_BUTTON_X:"replay",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"back"}.get(e.button_index,"")
	if action!="":command(action)

# Track camera motion at the actual display cadence. Give character physics
# back to the fixed clock once, even if a frame overlaps the final cue.
func _process(dt:float)->void:
	if busy or paused or not is_instance_valid(guest):return
	if prior_size!=get_window().size:resize_session()
	if view.use_hdr_2d!=get_viewport().use_hdr_2d:view.use_hdr_2d=get_viewport().use_hdr_2d
	if mode=="show":
		var delta:=minf(dt,.1)
		elapsed+=delta
		guest.tick(delta)
		board.queue_redraw()

func _physics_process(dt:float)->void:
	if busy or paused or mode!="combat" or not is_instance_valid(guest):return
	input_gate=false
	guest.fight_step(dt)

# Only the freshly parsed copy is touched. Durations, camera rails, actors and cues stay intact.
static func localize(f:Dictionary)->void:
	var prefix:="lab.%s."%f.id
	if not Lex.PAIRS.has(prefix+"title"):return
	for field in ["title","subtitle","callout"]:
		if f.has(field):f[field]=Lex.t(prefix+field)
	var i:=0
	for cue in f.cues:
		if cue.op!="say":continue
		cue.who=Lex.t(prefix+"speaker"+str(i))
		cue.text=Lex.t(prefix+"line"+str(i))
		i+=1
