extends RefCounted
## Repeats actual close combat inside a practice session. No campaign writes.
const B=preload("res://finish_book.gd")
const ORDER=["TROO","POSS","SPOS","CPOS","SARG","HEAD","SKEL","FATT","BSPI","BOS2","BOSS","CYBR","VILE","CYMA","SPID","PAIN","WARD","HUNT","IRON","DRON","CANT","VIGI","REGN","MEZB","GRGL","PROW","WHIP"]
const Index49=preload("res://glory49/book.gd")
var h:Node
var c:Node
var loss:=0
var actor:=0
var variant:=0
var ice49:=false
var quick49:=false
var delay:=0.
var slow:=false
var running:=false
var active:=false
var reel:=false
var text:Control

func setup(room:Node)->void:
	h=room
	c=h.fight
	text=preload("res://bill.gd").new()
	text.lab=self
	c.ui.add_child(text)
	text.hide()

func key()->String:return ORDER[actor]

func enter()->void:
	loss=0
	ice49=false
	quick49=false
	active=true
	text.show()
	prepare()

func leave()->void:
	active=false
	c.screen.show()
	running=false
	slow=false
	delay=0.
	if text:text.hide()

func prepare()->void:
	h.reset_player()
	c.round_reset()
	c.quiet=1000.
	c.toast_time=0.
	h.player.position=Vector3(.0,.032,5.75)
	for q:Dictionary in h.enemies:
		q.alive=false
		q.node.hide()
	var e:Dictionary=h.enemies[0]
	e.key=key()
	e.fire=0.
	e.frozen=4. if ice49 and variant!=Index49.FIRE else 0.
	e.gulp=0.
	c.encounters.init(e)
	e.wounds=preload("res://wounds39.gd").new()
	loss=posmod(loss,h.parts.states(e.key))
	e.hardpoints=h.parts.hp(e.key)
	e.loss=loss
	e.kind=4 if key() in ["CYBR","SPID"] else (2 if key()=="HEAD" else (3 if key() in ["VILE","CYMA","SARG","BOSS","BOS2","BSPI","FATT"] else (1 if key() in ["SPOS","CPOS","POSS","SKEL"] else 0)))
	if e.key in ["PAIN","WARD","HUNT","IRON","DRON","CANT","VIGI","REGN","MEZB","GRGL","PROW","WHIP"]:e.kind=h.story.KIND[e.key]
	if loss and e.key in ["IRON","HUNT"]:e.plate=0
	e.size=c.SIZES.get(key(),.96 if e.kind==1 else 1.)
	e.node.scale=Vector3.ONE*float(e.size)
	e.node.position=h.player.position+Vector3(0.,1.05 if e.kind==2 else 0.,-3.18)
	e.node.show()
	e.alive=true
	e.heading=0.
	e.pain=0.
	e.hp=1
	e.total=100
	e.stagger07=0.
	var aim:Vector3=e.node.position+Vector3.UP*float(e.size)*1.02-h.eye.global_position
	h.eye.rotation.x=atan2(aim.y,3.18)
	h.player.velocity=Vector3.ZERO
	h.move_enemies()
	c.moves.callout.hide()
	c.arms.update_pose(.016,0,0.,h.clock,false,true)
	running=false
	delay=0.
	text.queue_redraw()

func play()->bool:
	if not active or running or c.moves.active():return false
	var slot:=Index49.weapon(key(),variant)
	if slot>=0:c.equip_slot(slot)
	c.saw.active=variant in [Index49.RIM,Index49.PRESS]
	c.rig48.hide()
	c.arms.hide()
	# The isolated finisher exhibit stages a countered life, never a live arena.
	if key()=="WARD":
		var puppet:Dictionary=h.enemies[0]
		puppet.open_life56=puppet.generation
		puppet.exposed=c.duel56.WINDOW
	h.enemies[0].stagger07=3.
	running=c.moves.begin_close_action(0,variant)
	if running:
		c.moves.draw_status()
		c.moves.callout.hide()
		text.queue_redraw()
	return running

func locate(point:Vector2)->bool:
	if not active or running or c.moves.active():return false
	if key() in Index49.DUAL and text.layout(text.size).pace.has_point(point):
		quick49=not quick49
		prepare()
		return true
	var index:int=text.index_at(point)
	if index<0:return false
	if index==variant:return play()
	variant=index
	prepare()
	return true

func event(ev:InputEvent)->void:
	if ev is InputEventMouseMotion:
		text.hover=text.index_at(ev.position)
		return
	if ev is InputEventKey and ev.echo:return
	if not ev.is_pressed():return
	var k:int=ev.keycode if ev is InputEventKey else -1
	var pad:int=ev.button_index if ev is InputEventJoypadButton else -1
	if k==KEY_T or pad==JOY_BUTTON_Y:
		slow=not slow
		text.queue_redraw()
		return
	if c.moves.active():return
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and locate(ev.position):return
	if (k==KEY_Q or pad==JOY_BUTTON_B) and key() in Index49.DUAL:quick49=not quick49
	elif k==KEY_I or pad==JOY_BUTTON_LEFT_STICK:ice49=not ice49
	elif k==KEY_TAB:variant=(variant-8 if variant>=8 else 8+mini(6,variant))
	elif ev is InputEventKey and ev.shift_pressed and k>=KEY_1 and k<=KEY_7:variant=8+k-KEY_1
	elif ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		variant=posmod(variant+(1 if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),Index49.COUNT)
	elif (k==KEY_C or pad==JOY_BUTTON_X) and h.parts.applicable(key()):loss=(loss+1)%h.parts.states(key())
	elif k in [KEY_LEFT,KEY_A] or pad in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER]:actor=posmod(actor-1,ORDER.size())
	elif k in [KEY_RIGHT,KEY_D] or pad in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER]:actor=posmod(actor+1,ORDER.size())
	elif k in [KEY_UP,KEY_W] or pad==JOY_BUTTON_DPAD_UP:variant=posmod(variant-1,Index49.COUNT)
	elif k in [KEY_DOWN,KEY_S] or pad==JOY_BUTTON_DPAD_DOWN:variant=posmod(variant+1,Index49.COUNT)
	elif k>=KEY_1 and k<=KEY_9:variant=k-KEY_1
	elif k in [KEY_F,KEY_SPACE,KEY_ENTER] or pad in [JOY_BUTTON_A,JOY_BUTTON_RIGHT_STICK] or (ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT):
		if running:prepare()
		play()
		return
	else:return
	prepare()

func step(dt:float)->void:
	var interval:=dt*(.40 if slow else 1.)
	var m:Node=c.moves
	c.splatter53.tick(interval)
	c.tick_dead(interval)
	m.pieces.tick(interval)
	c.shot_fx.update_fx(interval)
	if m.active():
		m.step_finisher(interval)
		m.draw_status()
		if not m.active():delay=.84
	elif running:
		delay-=interval
		if delay<=.0:prepare()
	m.callout.hide()
	c.screen.hide()
	text.queue_redraw()
