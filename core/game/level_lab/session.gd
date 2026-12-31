extends "res://combat60/session.gd"
## Entered from Extras or the dedicated source scene. Retain the stock lab's
## formation, loadout, seeding, movement, collision and damage pipeline.
const Depot=preload("res://level_lab/depot.gd")
const Trial=preload("res://level_lab/trial.gd")
var trial:RefCounted
var paused:=false
var mixed_mode:=false
var strip:Control
var previous_run:Dictionary={}
var lamp_state:=-1
var home_bench:RefCounted
var trail:Array=[]
var selection:Array=[]

func from_menu(host:Node,mixed:bool,number:int)->void:
	# Borrow the existing controls without installing a second input owner.
	h=host
	home_bench=h.bench
	panel=home_bench.panel
	button=home_bench.button
	overlay=home_bench.overlay
	trail=panel.stack.duplicate(true)
	selection=panel.snapshot()
	overlay.lab=self
	h.bench=self
	begin(mixed,number)

func build()->Node3D:
	Doom.zone=4
	return Depot.new()

func begin(mixed:bool,number:int)->void:
	if not active:snapshot()
	base=cfg.clean({"map":0,"seed":number,"level":1,"life":175,"hp":175,"armor":100,
		"cap1":180,"a1":180,"cap2":250,"a2":250,"gun":1,"saw":2,
		"BOS2":1,"POSS":1,"SPOS":1,"TROO":2,"CPOS":1,"SARG":1,"SKEL":1})
	# Do not call start() or persist the temporary recipe over a user's presets.
	mixed_mode=mixed
	if not is_instance_valid(strip):
		strip=preload("res://level_lab/strip.gd").new()
		strip.lab=self
		overlay.get_parent().add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	restart(true)

func restart(rebuild:bool)->void:
	paused=false
	lamp_state=-1
	cfg.draft=base.duplicate()
	super(rebuild)
	trial=Trial.new(mixed_mode,h.arch.entry,h.fight.hp+h.fight.armor)
	h.arch.resets=0
	refresh(true)

func swap()->void:
	mixed_mode=not mixed_mode
	again()

func refresh(redraw:=false)->void:
	var left:=live_count()
	var signature:int=trial.mask+4*int(trial.enabled(left))+8*int(trial.exit_ready(left))
	if lamp_state!=signature:
		h.arch.indicators(trial.mask,trial.enabled(left),trial.exit_ready(left))
		lamp_state=signature
		redraw=true
	if redraw or trial.steps%6==0:strip.queue_redraw()

func after_step()->void:
	super()
	if not active or paused or trial.complete:return
	trial.sample(h,live_count())
	if trial.complete:
		previous_run=trial.summary()
		previous_run.seed=base.seed
		previous_run.resets=h.arch.resets
		print("A1_RESULT ",JSON.stringify(previous_run))
		show_panel()
	refresh(trial.complete or h.fight.ended!=0)

func opened()->bool:return paused or super()

func show_panel()->void:
	if not active:return
	# "Open lab" on the 6.2 death screen opens a fresh, paused attempt.
	if h.fight.ended<0:again()
	flush_input()
	paused=true
	if h.can_fps:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	strip.queue_redraw()

func unpause()->void:
	if trial.complete:return
	paused=false
	resume()
	strip.queue_redraw()

func consume(event:InputEvent)->bool:
	if not active or h.fight.kit50.menu.opened:return false
	var key:=KEY_NONE
	var button:=-1
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	if event is InputEventJoypadButton and event.pressed:button=event.button_index
	if key==KEY_F2 or (paused and button==JOY_BUTTON_X):
		swap()
		return true
	if key==KEY_R or button==JOY_BUTTON_BACK:
		again()
		return true
	if paused and (key==KEY_Q or button==JOY_BUTTON_Y):
		leave()
		return true
	if key==KEY_ESCAPE or button==JOY_BUTTON_START or (paused and (key==KEY_ENTER or button==JOY_BUTTON_A)):
		if paused:unpause()
		else:show_panel()
		return true
	return paused or key==KEY_DELETE

func leave()->void:
	if not active:return
	paused=false
	strip.hide()
	flush_input()
	if not home_bench:
		super()
		h.close_game()
		return
	panel.depot_mixed=mixed_mode
	panel.depot_seed=base.seed
	strip.lab=null
	strip.queue_free()
	super()
	h.bench=home_bench
	overlay.lab=home_bench
	home_bench=null
	panel.stack=trail
	panel.restore_page(selection)
	panel.release_keys()
