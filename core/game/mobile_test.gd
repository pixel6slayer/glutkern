extends Node

func require(condition:bool,what:String)->void:
	if not condition:
		push_error("MOBILE QA FAIL: "+what)
		get_tree().quit(1)
		assert(condition,what)

func finger(ui:Node,index:int,at:Vector2,down:bool,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=at
	e.pressed=down
	e.canceled=cancel
	ui._input(e)

func drag(ui:Node,index:int,at:Vector2,relative:=Vector2(10000.,-10000.))->void:
	var e:=InputEventScreenDrag.new()
	e.index=index
	e.position=at
	e.relative=relative # hostile stale relative is intentionally ignored
	ui._input(e)

func pad(h:Node,key:int,down:=true)->void:
	var e:=InputEventJoypadButton.new()
	e.button_index=key
	e.pressed=down
	e.device=11
	h._unhandled_input(e)

func pad_regressions(h:Node)->void:
	var f:Node=h.fight
	var expected:Dictionary={"jump_small":JOY_BUTTON_A,"dash07":JOY_BUTTON_B,"punch2":JOY_BUTTON_X,
		"flame":JOY_BUTTON_Y,"controller_equipment":JOY_BUTTON_LEFT_SHOULDER,"controller_wheel":JOY_BUTTON_RIGHT_SHOULDER,
		"setup_menu":JOY_BUTTON_START,"controller_melee":JOY_BUTTON_RIGHT_STICK,"controller_equipment_swap":JOY_BUTTON_DPAD_LEFT,
		"controller_mod_swap":JOY_BUTTON_DPAD_UP,"controller_crucible":JOY_BUTTON_DPAD_RIGHT}
	for a:String in expected:
		var list:=InputMap.action_get_events(a).filter(func(e):return e is InputEventJoypadButton)
		require(list.size()==1 and list[0].button_index==expected[a],"default controller mapping "+a)
	require(h.shape_pad_look(Vector2(.08,0.)).is_zero_approx(),"deadzone")
	require(h.shape_pad_look(Vector2(.25,0.)).length()<.09 and h.shape_pad_look(Vector2.RIGHT).is_equal_approx(Vector2.RIGHT),"soft center and fast full turn")
	h.change_stage(2)
	f.equip_slot(1)
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.advance_pad_wheel(.08,Vector2.ZERO)
	require(not h.wheel and f.current_slot()==1,"RB waiting for hold threshold")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	require(f.current_slot()==0,"RB tap switches back")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.advance_pad_wheel(.22,Vector2.RIGHT.rotated(-PI*.5+TAU*4./8.))
	require(h.wheel and h.choice==4,"RB opens eight-slot wheel and aims at super shotgun")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	require(not h.wheel and f.current_slot()==4,"release selects highlighted gun")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.advance_pad_wheel(.23,Vector2.RIGHT.rotated(-PI*.5+TAU*5./8.))
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	require(f.current_slot()==5,"BFG selectable through wheel")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.advance_pad_wheel(.22,Vector2.ZERO)
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	require(f.current_slot()==5,"neutral release preserves weapon")
	f.arms.update_pose(.016,5,0.,h.clock,false)
	require(f.arms.main.texture==Doom.gfx("BFGGA0"),"selected BFG shows proper idle sprite")
	f.ammo[2]=40
	f.bfg_cells=1
	f.wait_fire=0.
	require(f.begin_bfg() and f.bfg_cells==0 and f.ammo[2]==40,"BFG uses own cell only")
	f.bfg_time=-1.
	f.arms.bfg_time=-1.
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.set_menu(true)
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	h.set_menu(false)
	require(not h.wheel and not h.pad_wheel_down,"pause cancels wheel")
	pad(h,JOY_BUTTON_DPAD_LEFT)
	pad(h,JOY_BUTTON_LEFT_SHOULDER)
	require(f.requests.has("ice") and f.ice_selected,"D-pad equipment selection and LB")
	f.requests.clear()
	f.equipment("ice")
	require(f.sticky.back().ice and f.ice_cooldown>0.,"ice bomb launches independently")
	pad(h,JOY_BUTTON_Y)
	require(f.requests.has("flame"),"Y queues Flame Belch")
	f.requests.clear()
	pad(h,JOY_BUTTON_X)
	require(f.requests.has("punch2"),"X requests equipped melee")
	f.requests.clear()
	pad(h,JOY_BUTTON_RIGHT_STICK)
	require(f.pad_melee_requested,"R3 requests contextual melee")
	f.pad_melee_requested=false
	f.wave=f.maxwaves
	f.quiet=0.
	f.gap=.01
	for i in range(h.enemies.size()):
		if h.enemies[i].alive:f.damage(i,999)
	await get_tree().physics_frame
	await get_tree().physics_frame
	require(f.ended==1 and h.door_open,"real encounter transitions to cleared")
	var stock:int=f.moves.dash_stock
	Input.action_press("dash07")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("dash07")
	require(f.moves.dash_stock==stock-1,"dash works after real room clear")
	print("PAD QA OK: entire Eternal mapping, wheel tap/hold/selection, equipment, R3 and post-clear dash")

func run(h:Node)->void:
	h.set_menu(false)
	if OS.get_cmdline_user_args().has("--crossinput"):
		await crossing(h)
		return
	var ui:Node=h.touch_ui
	await get_tree().process_frame
	var size:Vector2=ui.view_size
	var p:=size*Vector2(.59,.47)
	var step:=Vector2(minf(size.x,size.y)*.035,0)
	var yaw:float=h.player.rotation.y
	finger(ui,1,p,true)
	drag(ui,1,p+step)
	await get_tree().physics_frame
	await get_tree().physics_frame
	require(absf(h.player.rotation.y-yaw)>.08 and absf(h.player.rotation.y-yaw)<.16,"small swipe uses position, not relative")
	yaw=h.player.rotation.y
	var fire:Vector2=ui.centers["FEUER"]
	finger(ui,2,fire,true)
	drag(ui,2,fire+Vector2(-25,28))
	await get_tree().physics_frame
	await get_tree().physics_frame
	require(ui.fire and is_equal_approx(h.player.rotation.y,yaw),"second finger fires without hijacking aim")
	finger(ui,2,fire,false)
	drag(ui,1,p+Vector2(500.,-350.))
	await get_tree().physics_frame
	await get_tree().physics_frame
	require(is_equal_approx(h.player.rotation.y,yaw),"jump is discarded")
	finger(ui,1,p,false)
	finger(ui,1,p+Vector2(60.,-30.),true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	require(is_equal_approx(h.player.rotation.y,yaw),"reused touch index starts fresh")
	drag(ui,1,p+Vector2(60.,-30.)+step)
	finger(ui,1,p,false,true)
	require(ui.consume_look().is_zero_approx(),"cancel clears pending movement")
	finger(ui,2,fire,true)
	drag(ui,2,fire-step)
	require(not ui.consume_look().is_zero_approx(),"one thumb can aim while holding fire")
	ui.set_controller(true)
	await get_tree().process_frame
	require(not ui.visible and not h.touch_active() and not ui.fire,"controller hides overlay and clears hold")
	finger(ui,2,fire,true)
	require(not ui.fire,"touch disabled while connected")
	ui.set_controller(false)
	await get_tree().process_frame
	require(ui.visible and h.touch_active(),"touch returns on disconnect")
	finger(ui,1,p,true)
	drag(ui,1,p+step)
	ui.relayout()
	require(ui.consume_look().is_zero_approx() and ui.fingers.is_empty(),"resize resets touch anchors")
	finger(ui,3,ui.joy_center,true)
	drag(ui,3,ui.joy_center+Vector2(0,-75))
	require(ui.move.y<-.4,"left stick reports motion")
	finger(ui,3,ui.joy_center,false)
	require(ui.move.is_zero_approx(),"left stick releases")
	await mod_controls(h,ui)
	await pad_regressions(h)
	h.change_stage(0)
	var f:Node=h.fight
	f.hp=25
	f.armor=10
	h.god_button.pressed.emit()
	f.injury(999,h.player.position+Vector3.FORWARD)
	require(h.god_mode and f.hp==25 and f.armor==10 and f.ended==0,"god option blocks damage and armor loss")
	h.change_stage(1)
	require(h.god_mode,"option persists across sector")
	h.god_button.pressed.emit()
	f.invuln=0.
	f.injury(999,h.player.position+Vector3.FORWARD)
	require(not h.god_mode and f.hp==1 and f.brink59.exposed,"one rescue after toggle off")
	f.injury(1,h.player.position+Vector3.FORWARD)
	require(not h.god_mode and f.hp==0 and f.ended==-1,"damage and death restored on toggle off")
	h.change_stage(0)
	h.set_menu(true)
	h.practice_map(h.NAMES.size())
	h.lab.actor=6
	h.lab.prepare()
	ui.press("TEILE")
	require(h.lab.loss==1,"touch damage preview")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	require(h.lab.actor==7 and not h.pad_wheel_down,"laboratory has priority over RB")
	ui.press("VAR.")
	ui.press("START")
	require(h.fight.moves.active(),"touch lab start")
	h.set_menu(true)
	h.return_campaign()
	require(not h.lab.active and not h.pad_wheel_down,"return to campaign")
	h.modes[1].pressed.emit()
	h.set_menu(false)
	require(h.story.on() and not f.mod_ready() and f.hp==70,"menu picks campaign")
	ui.press("WAFFE")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	require(f.current_slot()==0,"locked shortcuts")
	var trigger:Vector2=ui.centers.MOD
	finger(ui,9,trigger,true)
	await frames(9)
	finger(ui,9,trigger,false)
	require(f.ammo==[9,0,0,0] and f.sticky.is_empty(),"locked touch")
	f.test_mode=true
	h.player.position=h.story.items[0].p
	await frames(5)
	require(f.mod_ready(),"walk onto mod")
	h.change_stage(1)
	h.player.position=h.story.items[0].p
	await frames(5)
	require(f.current_slot()==1 and not f.mod_ready(),"new weapon, no automatic mod")
	ui.press("WAFFE")
	require(f.current_slot()==0,"touch skips missing slots")
	pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	pad(h,JOY_BUTTON_RIGHT_SHOULDER,false)
	require(f.current_slot()==1,"campaign RB")
	h.change_stage(2)
	h.player.position=h.story.items[0].p
	await frames(4)
	f.equip_slot(1)
	finger(ui,8,trigger,true)
	await frames(24)
	require(f.mod_ready() and h.eye.fov<52.,"unlocked touch zoom")
	finger(ui,8,trigger,false)
	h.set_menu(true)
	h.modes[0].pressed.emit()
	require(not h.story.on() and f.slot_unlocked(1) and f.slot_unlocked(4),"back to Glutkern")
	print("CAMPAIGN MOBILE selection, locks, touch, RB and earned zoom")
	print("QA PASS touch and pad lab")
	print("MOBILE QA OK: position-tracked touch camera, aim handoff, synthetic controller transition, movement, god mode")
	get_tree().quit(0)

func frames(n:int)->void:
	for i in n:await get_tree().physics_frame

func mod_controls(h:Node,ui:Node)->void:
	h.change_stage(8)
	var f:Node=h.fight
	var a:RefCounted=f.arsenal
	f.quiet=100.
	await frames(5)
	var fire:Vector2=ui.centers.FEUER
	var trigger:Vector2=ui.centers.MOD
	f.equip_slot(1)
	await frames(3)
	var before:int=f.ammo[1]
	finger(ui,6,trigger,true)
	await frames(19)
	require(ui.mod and h.eye.fov<50. and f.ammo[1]==before,"touch hold zoom")
	drag(ui,6,trigger+Vector2(12.,2.))
	require(not ui.consume_look().is_zero_approx(),"aim while MOD is held")
	finger(ui,9,fire,true)
	await frames(9)
	require(ui.fire and ui.mod and f.ammo[1]==before-6,"MOD plus FEUER")
	finger(ui,9,fire,false)
	finger(ui,6,trigger,false)
	await frames(26)
	require(h.eye.fov>74. and not ui.mod,"release scoped fire")
	require(ui.available("MOD ⇄"),"touch selector Heavy Cannon")
	ui.press("MOD ⇄")
	require(f.modules9.key(1)=="micro","touch missiles")
	ui.press("WAFFE")
	require(f.current_slot()==7 and f.modules9.key(7)=="turret" and ui.available("MOD ⇄"),"touch rotary")
	ui.press("MOD ⇄")
	require(f.modules9.key(7)=="screen" and f.modules9.key(1)=="micro","separate selections")
	await frames(3)
	finger(ui,6,trigger,true)
	await frames(7)
	require(f.modules9.barrier>0. and not f.saw.active,"touch energy screen")
	finger(ui,6,trigger,false)
	await frames(4)
	require(f.modules9.barrier==0.,"screen released")
	f.equip_slot(2)
	pad(h,JOY_BUTTON_DPAD_UP)
	require(a.legacy[0],"up cycles plasma")
	pad(h,JOY_BUTTON_DPAD_UP,false)
	ui.press("MOD ⇄")
	require(not a.legacy[0],"touch returns to heat")
	ui.press("WAFFE")
	require(f.current_slot()==6,"select Ballista from plasma on touch")
	f.ammo[2]=80
	await frames(3)
	finger(ui,6,trigger,true)
	await frames(27)
	require(a.cut>.35,"blade charges")
	finger(ui,6,trigger,false,true)
	await frames(3)
	require(a.cut==0. and not a.cutting and f.ammo[2]==80,"touch cancel")
	finger(ui,6,trigger,true)
	await frames(81)
	finger(ui,9,fire,true)
	await frames(3)
	require(a.blade_cd>0. and f.ammo[2]==30,"fully charged touch blade")
	finger(ui,6,trigger,false)
	finger(ui,9,fire,false)
	for slot in [3,5,0]:
		ui.press("WAFFE")
		require(f.current_slot()==slot,"cycle to launcher, BFG and shells")
	await frames(12)
	for method in ["LT + RT","RMB + LMB"]:
		var pad_mode:bool=method.begins_with("LT")
		f.round_reset()
		f.quiet=100.
		f.equip_slot(6)
		f.ammo[2]=80
		require(f.read_triggers(false,false,.14,.27)==0,"axis noise")
		for i in 82:
			var primary:bool=i>=79
			var bits:int=f.read_triggers(not pad_mode and primary,not pad_mode,1. if pad_mode and primary else 0.,.9 if pad_mode else 0.)
			var left:=bool(bits&1)
			var right:=bool(bits&2)
			a.input_step(1./60.,left,right,false,false)
			f.last_primary=left
			f.last_mod=right
		require(f.ammo[2]==30 and a.sheets.size()==1,"hold combo "+method)
		a.input_step(1./60.,false,false,false,false)
		require(not a.release_required and not a.trigger_required,"released "+method)
	f.round_reset()
	f.quiet=100.
	f.equip_slot(6)
	f.ammo[2]=80
	finger(ui,6,trigger,true)
	await frames(29)
	h.set_menu(true)
	h.set_menu(false)
	await frames(3)
	require(a.cut==0. and not ui.mod,"pause clears charge and pending input")
	print("MOD QA OK: touch hold, drag, paired fire, cancel, pause, weapon cycle, synthetic LT/RT and mouse, switch")

func signal_action(ui:Node,device:int,key:int,down:bool)->void:
	# Inject through the mapped input event path, including real touch hit tests.
	if device==2:
		if key==0:
			finger(ui,54,ui.joy_center,down)
			if down:drag(ui,54,ui.joy_center+Vector2.UP*96.*ui.unit)
		else:finger(ui,56,ui.centers["SPRUNG" if key==1 else "DASH"],down)
	elif device==1:
		if key==0:
			var stick:=InputEventJoypadMotion.new()
			stick.device=11
			stick.axis=JOY_AXIS_LEFT_Y
			stick.axis_value=-1. if down else 0.
			Input.parse_input_event(stick)
		else:
			var evt:=InputEventJoypadButton.new()
			evt.device=11
			evt.button_index=JOY_BUTTON_A if key==1 else JOY_BUTTON_B
			evt.pressed=down
			Input.parse_input_event(evt)
	else:
		var press:=InputEventKey.new()
		press.keycode=[KEY_W,KEY_SPACE,KEY_SHIFT][key]
		press.physical_keycode=press.keycode
		press.pressed=down
		Input.parse_input_event(press)
	Input.flush_buffered_events()
func crossing(h:Node)->void:
	var ui:Node=h.touch_ui
	for dev in 3:
		h.change_stage(0)
		h.set_menu(false)
		ui.set_controller(dev==1)
		await frames(5)
		var t=h.transit
		require(t.active,"start input")
		signal_action(ui,dev,0,true)
		var sent:=-1
		var clock:=-1
		var launched:=false
		var dashed:=false
		var n:=0
		while t.active and n<320:
			await frames(1)
			if not t.active:break
			n+=1
			var to_edge:float=h.player.position.z-t.pads[t.pad].z+t.HALF
			if t.pad!=sent and to_edge<.78:
				sent=t.pad
				clock=0
				signal_action(ui,dev,1,true)
			if clock==2:signal_action(ui,dev,1,false)
			if clock==11 and sent==1:signal_action(ui,dev,2,true)
			if clock==13 and sent==1:signal_action(ui,dev,2,false)
			if clock>0 and clock<9 and h.player.velocity.y>1.5:launched=true
			if h.fight.moves.dash_time>0.:dashed=true
			if clock>=0:clock+=1
		signal_action(ui,dev,0,false)
		print("CROSS ",dev," n ",n," grip ",t.grabbed," jumps ",launched," dash ",dashed," drops ",t.drops," done ",t.done," position ",h.player.position)
		require(t.done and t.drops==0 and t.grabbed==1 and launched and dashed,"real jump, swing, dash controls "+str(dev))
		await frames(3)
	ui.set_controller(false)
	print("QA PASS physical body via keyboard, virtual joypad and touch")
	get_tree().quit(0)
