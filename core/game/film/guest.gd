extends "res://hangar.gd"
## Isolated live Hangar. No menu/profile construction, no setup of a second
## device driver, and no use of change_stage() at the shot-to-play transition.
const Sequence=preload("res://film/timeline.gd")
const Performer=preload("res://film/performer.gd")
var script_data:Dictionary
var session:Node
var rail:Camera3D
var playback:=Sequence.new()
var cast:Array=[]
var wardrobe:Dictionary={}
var live:=false
var sway:=0.
var flaring:=0.
var screen_white:=0.
var voices:Array[AudioStreamPlayer]=[]
var stop_age:=0.
var clock_fx:=0.
var launch_reason:=""
var controlled:Dictionary={}

func vec(a:Array)->Vector3:
	return Sequence.vector(a)

func _ready()->void:
	var master:Node=session.host
	inspect_open=true
	practice=true
	story.h=self
	endless.h=self
	playing=false
	pad=master.pad
	safe_normalized=master.safe_normalized
	web_build=master.web_build
	touch_enabled=master.touch_enabled
	web_mobile_render_trim=master.web_mobile_render_trim
	web_layout=master.web_layout
	web_lifecycle=master.web_lifecycle
	web_gyro=master.web_gyro
	deck_gyro=master.deck_gyro
	aim_sens=master.aim_sens
	stage_id=script_data.get("stage",0)
	can_fps=DisplayServer.get_name()!="headless"
	arch=preload("res://film/set.gd").new()
	arch.trim=web_mobile_render_trim or master.hardware.trim()
	arch.low=web_mobile_render_trim or master.hardware.index==2
	arch.script_data=script_data
	add_child(arch)
	create_player()
	player.position=vec(script_data.player)
	player.rotation.y=deg_to_rad(script_data.get("yaw",0.))
	eye.rotation.x=deg_to_rad(script_data.get("pitch",0.))
	rail=Camera3D.new()
	rail.near=.042
	rail.far=240.
	add_child(rail)
	fight=preload("res://film/encounter.gd").new()
	add_child(fight)
	fight.audible=master.fight.audible
	var action:bool=not script_data.get("combatants",[]).is_empty()
	if action:
		flash_world=MUZZLE.new()
		add_child(flash_world)
		if arch.trim:flash_world.set_mobile_render_trim(true)
		hud=CanvasLayer.new()
		add_child(hud)
		context=Label.new()
		hud.add_child(context)
		context.hide()
		build_bank()
		create_enemies()
		fight.music_on=master.fight.music_on
		fight.setup(self,false)
		fight.score.level=master.fight.score.level
		fight.staged=false
		fight.wave=fight.maxwaves
		fight.ui.hide()
		fight.shot_fx.clear()
		fight.field.bonus=true
		fight.field.relic.hide()
		fight.toast_time=0.
		if stage_id==5:
			fight.ammo.assign(story.LOADS[2])
			fight.bfg_cells=1
		transit.enabled=false
		transit.done=true
		transit.rails.clear()
		transit.rack.hide()
	else:
		# No world weapons, AI, ammunition, audio pairs or HUD in dialogue scenes.
		fight.h=self
		fight.shot_fx=preload("res://fx07.gd").new()
		add_child(fight.shot_fx)
		fight.ui=CanvasLayer.new()
		add_child(fight.ui)
		fight.ui.hide()
	for a in script_data.get("cast",[]):
		if arch.names.has(a.id):
			launch_reason=Lex.t("film.guest.00")+a.id
			return
		var actor:=Performer.new()
		arch.add_child(actor)
		actor.setup(a,wardrobe,arch)
		arch.names[a.id]=actor
		cast.append(actor)
	if touch_enabled and action:
		var overlay:=CanvasLayer.new()
		overlay.layer=20
		add_child(overlay)
		touch_ui=preload("res://touch_glut.gd").new()
		touch_ui.h=self
		touch_ui.enabled=true
		overlay.add_child(touch_ui)
		touch_ui.set_controller(not Input.get_connected_joypads().is_empty())
	for i in 6:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for ev in script_data.cues:
		if ev.op=="signal" and not arch.names.get(ev.id) is GPUParticles3D:
			launch_reason=Lex.t("film.guest.01")+ev.id
			return
	playback.cue.connect(event)
	playback.line_changed.connect(session.board.queue_redraw)
	playback.completed.connect(complete)
	launch_reason=playback.bind(script_data,arch.names,rail,eye)
	if launch_reason.is_empty():
		playback.begin(session.automatic)
		pose(0.)
	set_physics_process(false)

func _exit_tree()->void:
	# The owner controls gyro lifetime and save data.
	if is_instance_valid(fight):fight.score.cancel()

func _notification(_what:int)->void:
	pass

func _unhandled_input(event:InputEvent)->void:
	# Lab worlds do not have the main menu's diagnostics fixtures.
	for action in ["shadow_flip","proxy_flip","light_freeze","light_flip","shafts","counter"]:
		if event.is_action_pressed(action):return
	super._unhandled_input(event)

func update_labels()->void:
	pass

func save_run()->void:
	pass

func advance()->void:
	pass

func retry()->void:
	session.command("replay")

func set_menu(open:bool)->void:
	if open and not session.paused:session.freeze(true)

func observer()->Vector3:
	if not live and is_instance_valid(rail) and rail.current:return rail.global_position
	return player.position

func event(e:Dictionary)->void:
	var at:Vector3=vec(e.p) if e.has("p") else Vector3.ZERO
	match e.op:
		"sound":
			if not fight.audible:return
			var stream:AudioStreamWAV=Doom.lib.sound(e.id)
			if not stream:return
			var channel:AudioStreamPlayer=voices.pop_front()
			voices.append(channel)
			channel.stream=stream
			channel.volume_db=e.get("db",-12.)
			channel.pitch_scale=e.get("rate",1.)
			channel.play()
		"burst":
			fight.shot_fx.explosion(at)
			flaring=.34
		"arc":fight.shot_fx.anim("TFOG","ABCDEFGHIJ",at,.046,.53)
		"shake":sway=e.value
		"flash":screen_white=e.value
		"impact":fight.shot_fx.impact(at,Vector3.DOWN,true,true)
		"trace":fight.trace(at,vec(e.to),Color("ffbb65"),.022)
		"pose":
			var obj:Node=arch.names[e.actor]
			if obj is Performer:obj.act(e.mode,e.at)
			else:controlled[e.actor]=[e.mode,e.at]
		"signal":arch.signal_cue(e.id)

func pose(dt:float)->void:
	clock_fx+=dt
	var t:float=playback.clock
	var cam:Camera3D=eye if playback.use_eye else rail
	arch.animate(t)
	if not playback.use_eye:
		var drift:=.009 if not playback.line.is_empty() else 0.
		rail.h_offset=sin(clock_fx*81.)*sway*.013+drift*sin(clock_fx*1.35)
		rail.v_offset=cos(clock_fx*72.)*sway*.012+drift*sin(clock_fx*.93)
	for unit in cast:unit.sample(cam,t,flaring)
	var i:=0
	for role in script_data.get("combatants",[]):
		var e:Dictionary=enemies[i]
		var track:Array=controlled.get(role.id,["idle",0.])
		var age:float=t-track[1]
		e.heading=e.node.rotation.y
		e.wind=0.
		e.firing=0.
		e.gait=0.
		match track[0]:
			"run":e.gait=age*9.
			"walk":e.gait=age*4.8
			"attack":e.wind=.34
			"shoot":e.firing=.2
		i+=1
	move_enemies()
	if dt>0.:
		fight.shot_fx.update_fx(dt)
		fight.tick_fx(dt)
		sway=maxf(0.,sway-dt*4.6)
		flaring=maxf(0.,flaring-dt)
		screen_white=maxf(0.,screen_white-dt*1.9)

func tick(dt:float)->void:
	if live or playback.done:return
	var prev:=playback.clock
	playback.step(dt)
	if not playback.done:pose(playback.clock-prev if playback.line.is_empty() else dt)

func complete()->void:
	pose(0.)
	if not script_data.get("combatants",[]).is_empty() and not session.marathon:
		hand_off()
	else:session.ended()

func flush()->void:
	clear_pad_gesture()
	wheel=false
	pad_look_filtered=Vector2.ZERO
	deck_gyro.suspend()
	apply_web_gyro(false)
	if is_instance_valid(touch_ui):touch_ui.clear()
	fight.alt=false
	fight.fired=false
	fight.glory_requested=false
	fight.pad_melee_requested=false
	fight.requests.clear()
	fight.last_primary=true
	fight.last_mod=true

func hand_off()->void:
	if live:return
	if playback.skipped:
		for binding in arch.names.values():
			if binding is GPUParticles3D:
				binding.emitting=false
				binding.hide()
		for voice in voices:voice.stop()
		fight.shot_fx.clear()
		for o in fight.fx:
			if is_instance_valid(o.mesh):o.mesh.queue_free()
		fight.fx.clear()
	for unit in cast:
		if unit.who.get("clear_on_play",false):unit.hide()
	for e in enemies:
		if not e.alive:continue
		e.node.visible=true
		e.spawn=e.node.position
		e.node.rotation=Vector3.ZERO
		e.heading=atan2(player.position.x-e.spawn.x,player.position.z-e.spawn.z)
		e.wind=0.
		e.firing=0.
		e.gait=0.
	eye.make_current()
	eye.h_offset=0.
	eye.v_offset=0.
	rail.clear_current(false)
	eye.make_current()
	flush()
	live=true
	clock=playback.clock
	playing=true
	inspect_open=false
	fight.ui.show()
	fight.quiet=.22
	fight.say(script_data.callout,1.5)
	fight.arms.update_pose(.016,fight.gear,0.,clock,false)
	fight.update_ui()
	move_enemies()
	if touch_ui:
		touch_ui.relayout()
		touch_ui.visible=touch_active()
	session.in_control()
	fight.music()

func fight_step(dt:float)->void:
	if not live:return
	super._physics_process(dt)
	if fight.ended!=0:
		stop_age+=dt
		if stop_age>1.3:session.ended()
