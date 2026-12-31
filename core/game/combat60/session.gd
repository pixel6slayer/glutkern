extends RefCounted
const Config=preload("res://combat60/config.gd")
const Arena=preload("res://combat60/arena.gd")
const Training=preload("res://combat60/training.gd")
const Lex=preload("res://i18n/lex.gd")
var cfg:=Config.new()
var h:Node
var active:=false
var button:Button
var panel:Control
var overlay:Control
var base:Dictionary={}
var saved:Dictionary={}
var occupied:Array[Vector3]=[]
var spawns:Array[Vector3]=[]
var cursor:=0
var targets:Array[RefCounted]=[]
var block_frames:=0
var refresh_floor:=false

func actor_name(key:String)->String:
	return Lex.t(("lab60." if key in Config.SPECIAL else "enemy.")+key)

func portrait(key:String)->Texture2D:
	if key in Config.SPECIAL:return Doom.gfx(key+"A0")
	return h.bank[key+"A1"][0] if h.bank.has(key+"A1") else null

func install(world:Node)->void:
	h=world
	cfg.read_file()
	var canvas:=CanvasLayer.new()
	canvas.layer=36
	h.add_child(canvas)
	overlay=preload("res://combat60/scope.gd").new()
	panel=preload("res://combat60/panel.gd").new()
	for ui in [overlay,panel]:
		canvas.add_child(ui)
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ui.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		ui.hide()
	overlay.lab=self
	panel.bind_host(h)

func opened()->bool:return is_instance_valid(panel) and panel.lab_open
func consume(event:InputEvent)->bool:
	if opened():
		if event is InputEventJoypadButton and h.pad59.device!=event.device:
			h.pad59.select(event.device)
			panel.rebuild()
		panel.route(event)
		return true
	if not active or h.fight.kit50.menu.opened:return false
	if event.is_action_pressed("setup_menu"):
		show_panel()
		return true
	if event.is_action_pressed("return_now") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_BACK):
		again()
		return true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_DELETE:
		clear_live()
		return true
	return false

func flush_input()->void:
	var c:Node=h.fight
	h.wheel=false
	h.clear_pad_gesture()
	h.pad_look_filtered=Vector2.ZERO
	if is_instance_valid(h.touch_ui):h.touch_ui.clear()
	c.requests.clear()
	c.pad_melee_requested=false
	c.glory_requested=false
	c.fired=false
	c.alt=false
	c.last_primary=true
	c.last_mod=true

func show_panel()->void:
	if not is_instance_valid(h) or h.stage_switching or opened() or (not active and (h.practice or h.second.active or h.rail46.active or h.endless.choosing)):return
	flush_input()
	h.title.hide()
	overlay.hide()
	if h.can_fps:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	h.get_viewport().gui_release_focus()
	panel.open()

func resume()->void:
	panel.end_lab()
	panel.release_keys()
	if not active:
		h.set_menu(true)
		panel.synchronize()
		return
	h.set_menu(false)
	flush_input()
	# Avoid passing a menu confirmation into the first physics tick.
	panel.synchronize()
	block_frames=1
	sync_overlay()

func snapshot()->void:
	var c:Node=h.fight
	saved={"story":h.story,"entry":h.restart.entry.duplicate(true),"pending":h.restart.pending.duplicate(true),
		"stage":h.stage_id,"checkpoint":h.checkpoint.duplicate(true),"difficulty":h.difficulty,
		"badges":h.badges,"victory":h.victory,"playing":h.playing,"record":h.was_record,
		"fixed":h.fixed.active,"endless":h.endless.enabled,"god":h.god_mode,"dead":h.endless.dead,
		"legacy":c.arsenal.legacy.duplicate(),"ice":c.ice_selected,"size":h.enemies.size(),
		"recent":c.moves.recent.duplicate(),"chooser":c.moves.chooser49,
		"debris":c.splatter53.random.state,"particles":c.shot_fx.rnd.state,
		"pieces":c.moves.pieces.rng.state,"normal":c.regular.pieces.rng.state,
		"normal_serial":c.regular.serial,"fx_clock":c.shot_fx.clock,
		"clock":h.clock,"motion":h.motion_clock,"serial":c.generation,"rng":h.endless.rng.state,
		"guard":h.endless.switch_guard,"fps":h.last_fps_update}
	h.story.reset()
	h.story=Training.new()
	h.practice=true
	h.playing=false
	h.start_confirm=false
	h.victory=false
	h.badges=0
	h.checkpoint={}
	h.fixed.active=false
	h.endless.enabled=false
	h.restart.pending={}
	active=true

func leave()->void:
	if not active:
		resume()
		return
	var c:Node=h.fight
	panel.end_lab()
	panel.release_keys()
	overlay.hide()
	c.moves.reset()
	c.saw.flight.clear()
	c.melee.clear()
	c.arsenal.detach()
	h.story.reset()
	blank()
	while h.enemies.size()>saved.size:
		var actor:Dictionary=h.enemies.pop_back()
		actor.node.free()
	h.story=saved.story
	h.practice=false
	active=false
	h.fixed.active=saved.fixed
	h.endless.enabled=saved.endless
	h.endless.dead=saved.dead
	h.endless.switch_guard=saved.guard
	h.checkpoint=saved.checkpoint
	h.difficulty=saved.difficulty
	h.badges=saved.badges
	h.victory=saved.victory
	h.was_record=saved.record
	h.playing=saved.playing
	h.set_god_mode(saved.god)
	h.clock=saved.clock
	h.last_fps_update=saved.fps
	h.motion_clock=saved.motion
	c.arsenal.legacy.assign(saved.legacy)
	c.ice_selected=saved.ice
	c.generation=saved.serial
	c.moves.recent=saved.recent
	c.moves.chooser49=saved.chooser
	c.splatter53.random.state=saved.debris
	c.shot_fx.rnd.state=saved.particles
	c.moves.pieces.rng.state=saved.pieces
	c.regular.pieces.rng.state=saved.normal
	c.regular.serial=saved.normal_serial
	c.shot_fx.clock=saved.fx_clock
	h.change_stage(saved.stage)
	if h.endless.enabled:h.endless.apply_entry(saved.stage)
	h.endless.rng.state=saved.rng
	h.restart.entry=saved.entry
	h.restart.pending=saved.pending
	saved.clear()
	base={}
	h.set_menu(true)
	panel.synchronize()

func start()->void:
	cfg.draft=cfg.clean(cfg.draft)
	cfg.write_file()
	var rebuild:=not active or int(base.map)!=int(cfg.draft.map)
	if not active:snapshot()
	base=cfg.draft.duplicate()
	restart(rebuild)

func again()->void:
	if not active:return
	cfg.draft=base.duplicate()
	restart(false)

func restart(rebuild:bool)->void:
	var c:Node=h.fight
	c.moves.reset()
	c.saw.flight.clear()
	blank()
	h.story.configure(h,base)
	h.difficulty=base.level
	h.set_god_mode(bool(base.god))
	h.checkpoint={}
	h.clock=0.
	h.motion_clock=0.
	h.last_fps_update=0.
	h.eye.h_offset=0.
	h.eye.v_offset=0.
	c.generation=0
	c.moves.recent={}
	c.moves.chooser49=preload("res://glory49/book.gd").new()
	c.shot_fx.rnd.seed=base.seed
	c.shot_fx.clock=0.
	c.splatter53.random.seed=base.seed
	c.moves.pieces.rng.seed=base.seed
	c.regular.pieces.rng.seed=base.seed
	c.regular.serial=0
	c.arena55.helped=0
	c.arena55.restored=0
	c.arsenal.legacy.assign([bool(base.alt2),bool(base.alt3)])
	c.ice_selected=bool(base.ice)
	# Keep the original transport on a hot retry. Do not advance playlists.
	h.restart.restoring=true
	if rebuild:h.change_stage(4)
	else:
		h.reset_player()
		c.round_reset()
		h.move_enemies()
	h.restart.restoring=false
	refresh_floor=true
	resume()

func prepare_frame()->void:
	if not refresh_floor:return
	refresh_floor=false
	# CharacterBody3D retains the last grounded flag across transform resets.
	# Refresh the capsule at rest without snapping from the previous arena.
	var body:CharacterBody3D=h.player
	var snap:=body.floor_snap_length
	body.floor_snap_length=0.
	body.move_and_slide()
	body.floor_snap_length=snap

func build()->Node3D:
	var a:=Arena.new()
	a.layout=base.map
	Doom.zone=[2,4,3][base.map]
	return a

func blank()->void:
	clear_targets()
	for e in h.enemies:
		e.node.hide()
		e.alive=false
		e.remains=false
		e.pinned50=false

func expand(n:int)->void:
	while h.enemies.size()<n:
		var old:int=h.enemies.size()
		h.create_enemies()
		for i in range(old,h.enemies.size()):
			var e:Dictionary=h.enemies[i]
			e.id=i
			e.phase=float(i)*2.12
			e.alive=false
			e.remains=false
			e.node.hide()

func deploy(c:Node)->void:
	c.toast_time=0.
	c.toast=""
	c.arms.shot_age=2.
	c.arms.swap_age=2.
	c.arms.last_gear=-1
	c.arms.flip=false
	c.armor=base.armor
	c.hp=base.hp
	c.brink59.restore(c,{"brink59":(3 if c.hp==1 else 1) if base.spent else 0})
	for i in 4:c.ammo[i]=base["a"+str(i)] if h.story.supply(i) else 0
	c.bfg_cells=base.a4 if h.story.weapon(5) else 0
	c.modules9.configure(["micro" if base.alt1 else "","screen" if base.alt7 else "turret"])
	c.equip_slot(base.gun)
	c.wait_fire=0.
	c.saw.active=base.saw==2
	c.arms.right_hand=c.saw.active
	c.arms.stance.blend=float(c.saw.active)
	var k:RefCounted=c.kit50
	k.rune=base.rune if c.saw.owned else -1
	k.slots=[base.slot0,base.slot1]
	k.path=base.slot0
	k.last57=0
	k.refresh(c)
	for w in range(1,5):k.stock[w]=float(base["c"+str(w)])
	k.project(c)
	c.quiet=.36
	replenish()
	# A private stream for formation avoids dependence on texture/audio cache hits.
	var rolls:=RandomNumberGenerator.new()
	rolls.seed=base.seed
	spawns.assign(h.arch.sites)
	for i in range(spawns.size()-1,3,-1):
		var j:=rolls.randi_range(3,i)
		var point:=spawns[i]
		spawns[i]=spawns[j]
		spawns[j]=point
	var actors:Array[String]=[]
	for group in Config.GROUPS:
		for key:String in group:
			for i in int(base[key]):actors.append(key)
	if actors.has("BOS2"):actors.push_front(actors.pop_at(actors.find("BOS2")))
	if base.map==2:
		for key in ["CPOS","SKEL","FATT","SPOS","TROO","BSPI","CYBR"]:
			if not actors.has(key):continue
			var high:=spawns.find(Vector3(0,4.02,-14))
			if high>=0:spawns.push_front(spawns.pop_at(high))
			actors.push_front(actors.pop_at(actors.find(key)))
			break
	cursor=0
	occupied.clear()
	# The director rotates over pool indices. Restore the original pool
	# length as well as actor IDs after removing a large live group.
	var step:=3 if h.qa else 6
	var pool:=maxi(saved.size,ceili(float(actors.size()+4)/step)*step)
	while h.enemies.size()>pool:
		var old:Dictionary=h.enemies.pop_back()
		old.node.free()
	expand(pool)
	seed(base.seed)
	for key in actors:
		occupied.append(spawns[cursor])
		add_actor(key,false)
	seed(base.seed)
	c.toast_time=0.

func live_count(key:="")->int:
	var n:=target_count(key)
	for e in h.enemies:
		if e.alive and (key=="" or e.key==key):n+=1
	return n

func free_site(p:Vector3)->bool:
	if h.player.position.distance_to(p)<3.15:return false
	for t in targets:
		if t.alive() and t.home.distance_to(p)<2.9:return false
	for e in h.enemies:
		if e.alive and h.crowd.flat(e.node.position-p).length()<h.crowd.radius(e)+1.55:return false
	return true

func add_actor(key:String,live:=true)->bool:
	if not active or (key not in h.story.KIND and key not in Config.SPECIAL):return false
	if live and (live_count()>=Config.LIMIT or h.fight.ended!=0):return false
	var at:=Vector3.INF
	for n in spawns.size():
		var p:=spawns[cursor]
		cursor=(cursor+1)%spawns.size()
		if not live or free_site(p):
			at=p
			break
	if not at.is_finite():return false
	if key in Config.SPECIAL:
		var obj:=preload("res://combat60/target.gd").new()
		obj.attach(h,key,at)
		targets.append(obj)
		return true
	var index:=0
	while index<h.enemies.size() and h.enemies[index].alive:index+=1
	expand(index+1)
	h.fight.spawn(index,1,key,at)
	if live:h.move_enemies()
	return true

func remove_actor(key:String)->bool:
	for t in targets:
		if t.key==key and t.alive():
			t.discard()
			targets.erase(t)
			return true
	for i in range(h.enemies.size()-1,-1,-1):
		var e:Dictionary=h.enemies[i]
		if not e.alive or e.key!=key:continue
		unlink(e)
		return true
	return false

func unlink(e:Dictionary)->void:
	var c:Node=h.fight
	if c.moves.active() and c.moves.target==e.id:c.moves.cancel()
	if c.arsenal.hook.get("generation",-1)==e.generation:c.arsenal.detach()
	if e.pinned50:c.saw.flight.recall(c)
	if c.melee.tether.get("generation",-1)==e.generation or c.melee.link_generation==e.generation:
		c.melee.clear()
		c.melee.reset_chain()
	for i in range(c.orbs.size()-1,-1,-1):
		if c.orbs[i].get("owner",-1)==e.generation:
			var ball:Dictionary=c.orbs.pop_at(i)
			if is_instance_valid(ball.mesh):ball.mesh.queue_free()
	for bomb in c.sticky:
		if bomb.get("attached",-1)==e.id:bomb.attached=-1
	e.node.hide()
	e.alive=false
	e.remains=false

func clear_live()->void:
	if not active:return
	clear_targets()
	for e in h.enemies:
		if e.alive:unlink(e)
		e.remains=false
	var c:Node=h.fight
	c.moves.cancel()
	c.arsenal.detach()
	c.melee.clear()
	c.melee.reset_chain()
	c.saw.flight.clear()
	c.saw.away=false
	c.saw.counter={}
	for o in c.orbs:
		if is_instance_valid(o.mesh):o.mesh.queue_free()
	c.orbs.clear()
	c.arena55.reset()
	c.kit50.runes.reset()

func replenish()->void:
	var c:Node=h.fight
	if base.infinite:
		for j in 4:
			if h.story.supply(j):c.ammo[j]=h.story.cap(j)
		c.bfg_cells=base.cap4 if h.story.weapon(5) else 0
	if base.charge:
		c.flame=0.
		c.nade=0.
		c.ice_cooldown=0.
		c.moves.dash_stock=2
		c.kit50.stock.assign(c.kit50.CAP)
		c.kit50.project(c)

func after_step()->void:
	if h.fight.ended==0:replenish()
	if overlay.visible:overlay.queue_redraw()

func clear_targets()->void:
	for t in targets:t.discard()
	targets.clear()

func target_count(key:="")->int:
	var n:=0
	for t in targets:
		if (key=="" or key==t.key) and t.alive():n+=1
	return n

func target_step(dt:float)->void:
	for j in range(targets.size()-1,-1,-1):
		var t:RefCounted=targets[j]
		t.update_target(self,dt)
		if not t.alive() and t.decay>1.3:
			t.discard()
			targets.remove_at(j)

func sync_overlay()->void:
	overlay.visible=active and not opened() and true in cfg.debug.values()
	if overlay.visible:overlay.queue_redraw()

