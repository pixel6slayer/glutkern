extends Control
## One focus owner and one command path for desktop, handheld and web.
## The host owns simulation and saves. The UI only holds navigation state.
const L=preload("res://i18n/lex.gd")
const Options=preload("res://ui62/options.gd")
const Pages=preload("res://ui62/pages.gd")
const Canvas=preload("res://ui62/canvas.gd")
var ROWS:int:
	get:return 6 if is_instance_valid(h) and h.touch_active() else 7
const LETTERS="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_. ÄÖÜ"
const BUTTONS={JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_LEFT_SHOULDER:"prev",JOY_BUTTON_RIGHT_SHOULDER:"next",JOY_BUTTON_A:"accept",JOY_BUTTON_B:"back",JOY_BUTTON_X:"west",JOY_BUTTON_Y:"north",JOY_BUTTON_START:"start",JOY_BUTTON_BACK:"view",JOY_BUTTON_RIGHT_STICK:"stick"}
const KEYS={KEY_UP:"up",KEY_DOWN:"down",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_Q:"prev",KEY_E:"next",KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_SPACE:"accept",KEY_ESCAPE:"back",KEY_BACKSPACE:"erase",KEY_DELETE:"delete",KEY_R:"north",KEY_X:"west",KEY_F5:"start",KEY_PAGEUP:"small",KEY_PAGEDOWN:"large",KEY_K:"inventory",KEY_1:"first",KEY_2:"last",KEY_F11:"fullscreen",KEY_C:"group",KEY_L:"leaveLab"}
var h:Node
var boot:=false
var lab_open:=false
var reward_review:=false
var data:=Pages.new()
var art:=Canvas.new()
var page:=""
var scope:=""
var stack:Array=[]
var tab:=0
var row:=0
var top:=0
var group:=0
var socket:=0
var volume:=100
var prompt:Dictionary={}
var confirm:=false
var editing:=""
var typing:=""
var index:=0
var last_name:=""
var message:=""
var expiry:=0.
var age:=0.
var since:=0.
var anim:=0.
var axes:=[0,0,0,0]
var hold:=""
var delay:=0.
var last_touch:=-900
var pointer:=-1
var touch_at:=Vector2.ZERO
var dragged:=false
var path:=""
var entries:Array=[]
var hidden_files:=false
var folders:Array=[]
var dialog:FileDialog
var lab_return:Array=[]
# Volatile UI state, separate from the Combat Lab recipe and saved layouts.
var depot_mixed:=false
var depot_seed:=261227

func depot_available()->bool:
	return not boot and Doom.ii and scope=="home" and not h.playing and not h.practice and not h.bench.active and not h.stage_switching and not h.second.active and not h.rail46.active and not h.endless.choosing and h.fight.ended>=0

func start_depot()->void:
	if page!="depot" or not depot_available():return
	var session:RefCounted=load("res://level_lab/session.gd").new()
	session.from_menu(h,depot_mixed,depot_seed)

var gated:=false
var center_stick:=false
var zoom:=1.
var origin:=Vector2.ZERO
var valid_hits:=false

func l(key:String)->String:return data.l(key)
func current()->Dictionary:return data.rows[row] if row>=0 and row<data.rows.size() else {}
func bind_host(world:Node,first:=false)->void:
	h=world
	boot=first
	dialog=h.pick
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(invalidate)
	if not boot:volume=Options.restore()
	synchronize()

func context()->String:
	if boot:return "boot"
	if not is_instance_valid(h) or not is_instance_valid(h.fight) or h.closing or is_instance_valid(h.director) or h.rail46.reel or h.second.showing():return ""
	if lab_open:return "lab"
	if h.endless.choosing:return "review" if reward_review else ""
	reward_review=false
	if h.fight.kit50.menu.opened:return "kit"
	if h.inspect_open:return "home"
	if h.fight.ended<0:return "dead"
	return ""

func synchronize()->void:
	var next:=context()
	if scope==next:return
	var old:=scope
	scope=next
	release_keys()
	stack.clear()
	prompt={}
	editing=""
	socket=0
	pointer=-1
	message=""
	visible=scope!=""
	if not visible:
		if old!="" and not boot and not is_instance_valid(h.director) and not h.endless.choosing and not h.rail46.reel and not h.second.showing():gate()
		if old=="dead" and not h.touch_enabled and h.can_fps:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		page=""
		return
	if h.can_fps or boot:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if not boot:
		h.get_viewport().gui_release_focus()
		if is_instance_valid(h.touch_ui):h.touch_ui.clear()
	if scope=="lab":
		var chosen:Dictionary=h.bench.cfg.draft
		var first:=""
		for group_keys in h.bench.cfg.GROUPS:
			for key in group_keys:
				if (h.bench.live_count(key) if h.bench.active else chosen[key])>0:
					first=key
					break
			if first!="":break
		if first!="":group=which_group(first)
		set_page("lab",0,maxi(1,1+h.bench.cfg.GROUPS[group].find(first)))
	elif scope=="home" and not lab_return.is_empty():
		var memory:=lab_return
		lab_return=[]
		restore_page(memory)
	else:
		set_page(scope)
		if boot and Doom.error!="":notify(Doom.localized_error())
		if scope=="home" and (h.save_error or not L.persisted or Doom.error!=""):notify(h.menu_status.text)

func which_group(key:String)->int:
	for i in h.bench.cfg.GROUPS.size():
		if key in h.bench.cfg.GROUPS[i]:return i
	return 0
func gate()->void:
	if not is_instance_valid(h.fight):return
	h.bench.flush_input()
	h.fight.arsenal.interrupt(true)
	h.fight.menu_release62=true
	center_stick=Input.get_vector("walk_left","walk_right","walk_forward","walk_back").length()>.15
	gated=true
func open()->void:
	if scope=="home":lab_return=snapshot()
	lab_open=true
	synchronize()
func end_lab()->void:
	lab_open=false
	release_keys()
func release_keys()->void:
	hold=""
	axes.fill(0)
	delay=0.

func snapshot()->Array:return [page,tab,row,top]
func restore_page(a:Array)->void:
	set_page(a[0],a[1],a[2])
	top=a[3]
	clamp_focus()
func set_page(name62:String,n:=0,at:=0)->void:
	page=name62
	tab=n
	row=at
	top=0
	hold=""
	message=""
	since=0.
	if page=="doom" or page=="slots":h.second.refresh_saved()
	if page=="files":
		path=""
		folders.clear()
		read_directory()
	rebuild()
	if page=="doom" and current().locked:move(1)
func push(name62:String,n:=0,at:=0)->void:
	stack.append(snapshot())
	set_page(name62,n,at)
func switch_tab(to:int)->void:
	if data.tabs.is_empty():return
	tab=posmod(to,data.tabs.size())
	row=1 if page=="lab" and tab<=int(h.bench.active) else 0
	top=0
	since=0.
	hold=""
	rebuild()
	if page=="doom" and current().locked:move(1)
func invalidate()->void:
	valid_hits=false
	queue_redraw()
func clamp_focus()->void:
	row=clampi(row,0,maxi(0,data.rows.size()-1))
	top=clampi(top,maxi(0,row-ROWS+1),mini(row,maxi(data.rows.size()-ROWS,0)))
func rebuild()->void:
	if page=="":return
	data.build(self)
	clamp_focus()
	invalidate()
func move(step:int)->void:
	row=posmod(row+step,data.rows.size())
	clamp_focus()
	since=0.
	invalidate()
func notify(text:String)->void:
	message=text
	expiry=4.
	invalidate()
func ask(item:Dictionary,text:String)->void:
	prompt={"item":item,"text":text}
	confirm=false
	hold=""
	invalidate()
func cancel()->void:
	prompt={}
	confirm=false
	hold=""
	invalidate()

func _process(dt:float)->void:
	if not is_instance_valid(h):return
	synchronize()
	if not visible or dialog.visible:return
	age+=dt
	since+=dt
	anim+=dt
	if expiry>0.:
		expiry-=dt
		if expiry<=0.:message=""
	if hold!="":
		delay-=dt
		if delay<=0.:
			delay=.105
			command(hold)
	if anim>.05:
		anim=0.
		if page=="settings" and tab in [1,2,4] and since>.4:
			data.build(self)
			clamp_focus()
		queue_redraw()

func frame(view:Vector2)->void:
	var safe:Rect2=h.mobile_safe_rect(view)
	zoom=minf(safe.size.x/1240.,safe.size.y/748.)
	origin=(safe.get_center()-Vector2(620,374)*zoom).round()
func _draw()->void:
	if not visible or page=="" or size.x<=0:return
	frame(size)
	draw_rect(Rect2(Vector2.ZERO,size),Canvas.BG)
	draw_set_transform(origin,0,Vector2.ONE*zoom)
	art.render(self,self)
	valid_hits=true

func route(e:InputEvent)->bool:
	synchronize()
	if not visible or dialog.visible:return false
	if not boot and (h.restart.shade.visible or h.second.opened() or h.directory.opened() or h.hardware.expanded.visible):return false
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>.48):
		if h.pad59.device!=e.device:h.pad59.select(e.device)
		if not h.pad:
			h.pad=true
			data.build(self)
			queue_redraw()
	elif (e is InputEventKey or e is InputEventMouseButton) and h.pad and e.device!=InputEvent.DEVICE_ID_EMULATION:
		h.pad=false
		data.build(self)
		queue_redraw()
	if e is InputEventJoypadButton:
		var cmd:String=BUTTONS.get(e.button_index,"")
		if page=="kit" and tab==1 and h.rules6==null and editing=="" and prompt.is_empty():
			if e.is_action("controller_melee"):cmd="stick"
			elif e.is_action("punch2"):cmd="west"
			elif cmd in ["stick","west"]:cmd=""
		key(cmd,e.pressed)
	elif e is InputEventJoypadMotion:
		var i:=[JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT].find(e.axis)
		if i<0:return true
		var n:=int(signf(e.axis_value)) if absf(e.axis_value)>.62 else (0 if absf(e.axis_value)<.35 else int(axes[i]))
		if n==axes[i]:return true
		var acts:Array=[["left","right"],["up","down"],["small","small"],["large","large"]][i]
		if axes[i]:key(acts[int(axes[i]>0)],false)
		axes[i]=n
		if n:key(acts[int(n>0)],true)
	elif e is InputEventKey:
		if e.echo:return true
		if editing!="" and prompt.is_empty() and e.pressed and e.unicode>=32 and e.unicode<256 and e.keycode!=KEY_DELETE:
			type_char(String.chr(e.unicode))
			return true
		var cmd:String=("prev" if e.shift_pressed else "next") if e.keycode==KEY_TAB else KEYS.get(e.keycode,"")
		if editing!="" and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:cmd="start"
		key(cmd,e.pressed)
	elif e is InputEventScreenTouch:
		last_touch=Time.get_ticks_msec()
		if e.pressed and pointer<0:
			touch_at=e.position
			pointer=e.index
			dragged=false
		elif not e.pressed and pointer==e.index:
			pointer=-1
			if not dragged and not e.canceled and touch_at.distance_to(e.position)<32.*zoom:tap(e.position)
	elif e is InputEventScreenDrag and e.index==pointer and editing=="" and prompt.is_empty():
		if absf(e.position.y-touch_at.y)>44.*zoom:
			dragged=true
			move(1 if e.position.y<touch_at.y else -1)
			touch_at=e.position
	elif e is InputEventMouseButton and e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec()-last_touch>380:
		if e.button_index==MOUSE_BUTTON_LEFT:tap(e.position)
		elif e.button_index==MOUSE_BUTTON_RIGHT:command("back")
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and prompt.is_empty() and editing=="":move(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif e is InputEventMouseMotion and e.relative.length()>1 and Time.get_ticks_msec()-last_touch>380 and not h.touch_active():tap(e.position,true)
	return true

func tap(point:Vector2,hover:=false)->void:
	if not valid_hits:return
	var local:=(point-origin)/zoom
	for hit in art.hits:
		if not hit.rect.has_point(local):continue
		if hover:
			if hit.cmd=="row" and row!=hit.n:
				row=hit.n
				since=0.
				queue_redraw()
			return
		match hit.cmd:
			"row","minus","plus":
				row=hit.n
				command({"row":"accept","minus":"left","plus":"right"}[hit.cmd])
			"tab":switch_tab(hit.n)
			"letter":
				index=hit.n
				command("accept")
			"yes","no":
				confirm=hit.cmd=="yes"
				command("accept")
			"member":
				var actor:String=data.lineup[hit.n][3]
				group=which_group(actor)
				row=h.bench.cfg.GROUPS[group].find(actor)+1
				rebuild()
			_:command(hit.cmd)
		return

func key(cmd:String,down:bool)->void:
	if cmd=="":return
	if not down:
		if cmd==hold:hold=""
		return
	if cmd in ["left","right","up","down","small","large"] and prompt.is_empty():
		hold=cmd
		delay=.36
	command(cmd)
func command(cmd:String)->void:
	if page=="":return
	message=""
	invalidate()
	if not prompt.is_empty():
		if cmd=="back":cancel()
		elif cmd in ["up","down","left","right"]:confirm=not confirm
		elif cmd=="accept":
			var item:Dictionary=prompt.item
			var ok:=confirm
			cancel()
			if ok:perform(item)
		synchronize()
		return
	if editing!="":
		type_command(cmd)
		return
	var current_row:=current()
	if cmd=="back" or cmd=="erase" or (cmd=="inventory" and page=="kit"):
		back()
	elif cmd=="fullscreen" and not boot and not h.compact_ui:Options.new().change(self,{"id":"screen"},1)
	elif cmd=="start" or cmd=="start_test":
		if page=="depot":start_depot()
		elif scope=="lab":
			h.bench.start()
		elif scope=="kit":back()
		elif scope=="home" and page=="home" and h.playing and not h.victory and h.fight.ended>=0:h.set_menu(false)
		elif scope=="dead":after_death()
	elif cmd in ["prev","next"]:switch_tab(tab+(1 if cmd=="next" else -1))
	elif cmd in ["up","down"]:move(1 if cmd=="down" else -1)
	elif cmd=="tabs":switch_tab(tab+1)
	elif cmd=="page_up" or cmd=="page_down":
		row=clampi(row+ROWS*(1 if cmd=="page_down" else -1),0,data.rows.size()-1)
		move(0)
	elif cmd in ["left","right","small","large","adjust"]:
		var delta:int={"left":-1,"right":1,"small":-10,"large":10,"adjust":1}[cmd]
		if current_row.edit and not current_row.locked and (absi(delta)==1 or current_row.id in ["config","trial_seed"]):adjust(current_row,delta)
		elif absi(delta)>1 and data.rows.size()>ROWS:command("page_down" if delta>0 else "page_up")
		elif page=="kit" and tab==1:
			socket=1-socket
			rebuild()
	elif cmd=="accept":activate(current_row)
	elif cmd in ["west","lang"] and page=="home":language()
	elif cmd in ["west","hidden"] and page=="files":
		hidden_files=not hidden_files
		read_directory()
		row=0
		rebuild()
	elif page=="kit" and tab==1 and cmd in ["first","last","west","stick","socket"]:
		socket=1-socket if cmd=="socket" else int(cmd in ["last","west"])
		if cmd!="socket" and current_row.id=="melee" and not current_row.locked:perform(current_row)
		rebuild()
	elif cmd=="north" and page=="dead":perform({"id":"retry"})
	elif scope=="lab":lab_command(cmd,current_row)
	synchronize()

func lab_command(cmd:String,item:Dictionary)->void:
	var b=h.bench
	if cmd=="again" or (cmd=="north" and b.active):b.again()
	elif cmd=="resume":b.resume()
	elif cmd in ["stick","leaveLab"]:
		if b.active:ask({"id":"leaveLab"},L.t("ui62.end_the_test_and_return"))
		else:b.resume()
	elif cmd in ["delete","west"] and item.id=="preset" and item.arg is String:
		ask({"id":"delete","arg":item.arg},l("delete")+"   /   "+item.arg+"?")
	elif cmd in ["solo","west"] and item.id=="enemy":
		wipe()
		b.cfg.draft[item.arg]=1
		b.start()
	elif cmd in ["group","view"] and data.style=="actors":
		group=posmod(group+1,b.cfg.GROUPS.size())
		row=1
		rebuild()

func back()->void:
	if page=="files" and path!="":
		up_folder()
	elif not stack.is_empty():
		restore_page(stack.pop_back())
	elif scope=="lab":
		if h.bench.active and h.fight.ended<0:h.bench.leave()
		else:h.bench.resume()
	elif scope=="review":reward_review=false
	elif scope=="kit":h.fight.kit50.menu.close(h.fight)
	elif scope=="dead":after_death()
	elif scope=="home" and h.playing and not h.victory and h.fight.ended>=0:h.set_menu(false)
	elif not h.compact_ui:activate({"id":"quit","locked":false,"edit":false})
func after_death()->void:
	if h.bench.active:h.bench.show_panel()
	else:h.set_menu(true)
func language()->void:
	if boot:
		L.cycle()
		dialog.title=L.t("menu.reader")
		if Doom.error!="":notify(Doom.localized_error())
	else:h.switch_language()
	rebuild()
	if not L.persisted:notify(L.t("menu.lang_error"))
func wipe()->void:
	for keys in h.bench.cfg.GROUPS:
		for k in keys:h.bench.cfg.draft[k]=0
func adjust(item:Dictionary,by:int)->void:
	var b=h.bench
	var m=b.cfg
	match item.id:
		"variant":depot_mixed=not depot_mixed
		"trial_seed":depot_seed=clampi(depot_seed+(by*100 if absi(by)>1 else by),1,999999)
		"group":group=posmod(group+signi(by),m.GROUPS.size())
		"enemy":
			if by>0 and m.count(m.draft)>=m.LIMIT:notify(l("full"))
			else:m.adjust(item.arg,by,false)
		"live":
			if by<0:b.remove_actor(item.arg)
			elif not b.add_actor(item.arg):notify(l("full"))
		"config":
			var id:String=item.arg[0]
			if id=="seed" and absi(by)>1:by*=100
			m.adjust(id,signi(by) if item.arg[1] else by,item.arg[1])
		"diag":m.debug[item.arg]=not m.debug[item.arg]
		"lang":language()
		_:Options.new().change(self,item,by)
	rebuild()
func activate(item:Dictionary)->void:
	if item.locked:
		notify(L.t("kit.lock") if page=="kit" else L.t("settings.na"))
		return
	if item.id=="width":
		begin_input("width",str(h.hardware.width) if h.hardware.width else "")
		return
	if item.id=="trial_seed":
		begin_input("seed",str(depot_seed))
		return
	if item.id=="config" and item.arg[0]=="seed":
		begin_input("seed",str(h.bench.cfg.draft.seed))
		return
	if item.edit:
		adjust(item,1)
		return
	var text:=""
	match item.id:
		"quit":text=L.t("ui62.quit_glutkern_progress_since_your")
		"leave":text=L.t("ui62.end_this_mission_and_return")
		"restart":text=L.t("ui62.restart_the_stage_pickups_since")
		"new":
			var replaces:bool=(h.playing and not h.endless.dead) if h.endless.enabled else (h.in_progress() or h.victory or not h.checkpoint.is_empty())
			if replaces:
				text=L.t("ui62.discard_the_current_run_and") if h.endless.enabled else L.t("ui62.replace_this_save_and_start")+"   /   "+data.mode_name(data.current())
		"dnew":
			if not h.second.saved.is_empty():text=L.t("doom.confirm")
			elif h.playing and not h.victory:text=L.t("ui62.switch_mission_you_will_return")
		"abandon":text=L.t("ui62.end_your_endless_run_all")
		"reset":text=L.t("settings.reset")+"?"
		"clear","clearLive":text=item.label+"?"
		"file":text=L.t("ui62.load_archive_glutkern_will_restart") if not boot else ""
		"map","dmap","glory","dresume","mode":
			if h.playing and h.fight.ended>=0 and not h.victory and (item.id!="mode" or (item.arg!=3 and data.current()!=item.arg)):
				text=L.t("ui62.switch_mission_you_will_return")
	if not boot and h.endless.enabled and h.playing and not h.endless.dead and (item.id in ["map","glory","dnew","dmap","dresume","quit","file"] or (item.id=="mode" and item.arg not in [2,3])):
		text=L.t("ui62.end_your_endless_run_the")
	if text!="":ask(item,text)
	else:perform(item)

func classic_for_extra()->void:
	if h.endless.enabled:
		h.endless.switch_guard=0
		h.select_mode(false,false)
func perform(item:Dictionary)->void:
	var b=h.bench
	var c=h.fight
	match item.id:
		"reward":reward_review=false
		"abandon":
			reward_review=false
			h.endless.teardown()
			classic_for_extra()
		"quit":h.close_game()
		"play":h.set_menu(false)
		"new":
			if h.endless.enabled and not h.playing and not h.endless.dead:h.set_menu(false)
			else:
				h.start_confirm=true
				h.new_campaign()
		"mode":
			var id:int=item.arg
			if id==4:
				classic_for_extra()
				h.rail46.begin()
			elif id==3:
				# Browsing never discards a run. Commit only when a map starts.
				push("doom")
			else:
				var same:bool=data.current()==id
				h.endless.switch_guard=id
				h.select_mode(id==1,id==2)
				stack.clear()
				set_page("home")
				if not same:notify(data.mode_name(id)+"    /    "+data.where())
		"modes","extras","settings","slots","maps","files","kit","doom":push(item.id)
		"draft":
			var n:=0
			if tab==3+int(b.active):n=5 if item.arg==4 else 3
			push("draft",item.arg,n)
		"leave":
			h.return_campaign()
			stack.clear()
			set_page("home")
		"restart":
			if h.restart.allowed():
				h.restart.shade.show()
				h.restart.apply()
		"depot":
			if depot_available():push("depot")
		"trial_run":start_depot()
		"night5":
			if page=="depot" and depot_available():
				var city:RefCounted=load("res://city_court/session.gd").new()
				city.from_menu(h,depot_mixed,depot_seed)
		"course3":
			if page=="depot" and depot_available():
				var course:RefCounted=load("res://traversal3/session.gd").new()
				course.from_menu(h,depot_mixed,depot_seed)
		"trial_exit":
			if b.active and b.has_method("from_menu"):b.leave()
		"lab":b.show_panel()
		"retry":
			h.retry()
			if h.inspect_open:h.set_menu(false)
		"after":after_death()
		"film":h.open_studio()
		"map","glory":
			classic_for_extra()
			if item.id=="glory":h.practice_map(h.NAMES.size())
			else:h.practice_layout(item.arg)
		"dlist":switch_tab(1)
		"dresume","dnew","dmap":
			var save:Dictionary=h.second.saved if item.id=="dresume" else {}
			var n:int=item.arg if item.id=="dmap" else save.get("map",1)
			classic_for_extra()
			if not h.second.start(n,item.id=="dmap",save):notify(h.second.line.text)
		"lang":language()
		"cal","reset":Options.new().change(self,item,1)
		"weapon":
			if scope!="review" and page=="kit" and c.ended==0 and not c.moves.active() and not c.melee.active() and c.bfg_time<0. and c.slot_unlocked(item.arg):c.equip_slot(item.arg)
			else:notify(L.t("ui62.frozen"))
		"slot":
			socket=item.arg
			row=1+maxi(1,c.kit50.slots[socket])
		"melee","rune":
			var n:int=item.arg if item.id=="rune" else item.arg+3
			if scope!="review" and page=="kit" and c.ended==0 and c.kit50.unlocked(c,c.kit50.ROWS[n]) and not c.moves.active() and not c.melee.active():
				c.kit50.menu.cursor=n
				c.kit50.menu.socket57=socket
				c.kit50.menu.select(c)
			else:notify(L.t("ui62.finish_the_current_action_first"))
		"arena":b.cfg.draft.map=item.arg
		"crit":
			b.cfg.draft.hp=1
			b.cfg.draft.armor=0
			b.cfg.draft.god=0
			b.cfg.draft.spent=item.arg
			notify(item.label)
		"clear":wipe()
		"clearLive":b.clear_live()
		"capture":
			for group_keys in b.cfg.GROUPS:
				for key in group_keys:b.cfg.draft[key]=b.live_count(key)
			notify(l("snapped"))
		"diagreset":
			for key in b.cfg.debug:b.cfg.debug[key]=false
		"leaveLab":b.leave()
		"preset":
			last_name=item.arg if item.arg is String else ""
			b.cfg.draft=b.cfg.custom[item.arg].duplicate() if item.arg is String else b.cfg.preset(item.arg)
			group=0
			for keys in b.cfg.GROUPS:
				for key in keys:
					if b.cfg.draft[key]>0:group=which_group(key)
			switch_tab(int(b.active))
			notify(l("loaded")+"    /    "+item.label)
		"save":begin_input("name",last_name)
		"overwrite":commit_name()
		"delete":
			if b.cfg.save_named(item.arg,true):
				if last_name==item.arg:last_name=""
				notify(l("removed"))
			else:notify(l("failed"))
		"parent":up_folder()
		"dir":
			folders.append([path,row,top])
			path=item.arg
			row=0
			read_directory()
		"file":mount_file(item.arg)
		"native":
			if boot:dialog.popup_centered_ratio(.78)
			else:h.open_picker()
		"credits","info":return
	synchronize()
	if visible:rebuild()

func profile(i:int)->String:
	var cfg:=ConfigFile.new()
	var old:String=h.story.FILE if i==1 else (h.WEB_SAVE_PATH if h.web_build else h.SAVE_PATH)
	var file:=old.get_basename()+"-401.cfg"
	if not FileAccess.file_exists(file):
		return L.t("ui62.legacy_save") if FileAccess.file_exists(old) else L.t("ui62.empty")
	if cfg.load(file)!=OK:return L.t("menu.save_error")
	var n:=int(cfg.get_value("run","step",0))
	if n<0 or n>=h.fixed.ROUTE.size():return L.t("menu.save_error")
	return "%02d / 40"%[n+1]
func doom_slot()->String:
	var saved:Dictionary=h.second.saved
	if saved.is_empty():return L.t("ui62.empty")
	return L.t("ui62.completed") if saved.get("done",false) else "MAP%02d"%saved.map

func read_directory()->void:
	entries=[]
	if path=="":
		var list:Array=[OS.get_environment("HOME"),OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS),OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS),OS.get_executable_path().get_base_dir(),"/run/media","/Volumes","/"]
		for i in DirAccess.get_drive_count():list.append(DirAccess.get_drive_name(i))
		var seen:={}
		for f:String in list:
			if f!="" and not seen.has(f) and DirAccess.dir_exists_absolute(f):
				entries.append({"path":f,"name":f,"file":false})
				seen[f]=true
	else:
		var dir:=DirAccess.open(path)
		if not dir:
			notify(L.t("ui62.cannot_read_folder"))
			return
		dir.include_hidden=hidden_files
		for f in dir.get_files():
			if f.get_extension().to_lower()=="wad":entries.append({"path":path.path_join(f),"name":f,"file":true})
		for f in dir.get_directories():entries.append({"path":path.path_join(f),"name":f,"file":false})
func up_folder()->void:
	if not folders.is_empty():
		var memory:Array=folders.pop_back()
		path=memory[0]
		row=memory[1]
		top=memory[2]
	else:
		path=""
		row=0
	read_directory()
	rebuild()
func mount_file(file:String)->void:
	if not Doom.mount(file):
		notify(Doom.localized_error())
		return
	if boot:emit_signal("confirmed",file)
	else:h.swap_wad(file)
func selected_file(file:String)->void:
	if boot:mount_file(file)
	else:activate({"id":"file","arg":file,"locked":false,"edit":false})
func begin_input(field:String,initial:String)->void:
	editing=field
	typing=initial
	index=0
	hold=""
	message=""
	invalidate()
func characters()->String:return LETTERS if editing=="name" else "1234567890"
func type_char(ch:String)->void:
	if typing.length()<(24 if editing=="name" else 6) and (editing=="name" or ch in "0123456789"):typing+=ch
	invalidate()
func type_command(cmd:String)->void:
	var chars:=characters()
	var n:=chars.length()+2
	var cols:=9 if editing=="name" else 3
	match cmd:
		"back":editing=""
		"up","down":index=posmod(index+cols*(1 if cmd=="down" else -1),n)
		"left","right":index=posmod(index+(1 if cmd=="right" else -1),n)
		"west","erase","delete":typing=typing.left(maxi(0,typing.length()-1))
		"accept":
			if index<chars.length():type_char(chars[index])
			elif index==chars.length():type_command("erase")
			else:submit()
		"north","start":submit()
func submit()->void:
	var name62:=typing.strip_edges()
	if name62=="":return
	if editing=="name":
		typing=name62
		if h.bench.cfg.custom.has(name62):ask({"id":"overwrite"},L.t("ui62.overwrite_preset")+"   /   "+name62)
		else:commit_name()
	else:
		var n:=int(name62)
		if editing=="seed" and page=="depot":depot_seed=clampi(n,1,999999)
		elif editing=="seed":h.bench.cfg.draft.seed=clampi(n,1,999999)
		else:
			h.hardware.width=clampi(n,320,7680)
			h.hardware.commit()
		editing=""
		rebuild()
func commit_name()->void:
	if h.bench.cfg.save_named(typing):
		last_name=typing
		editing=""
		notify(l("saved"))
		rebuild()
	else:notify(l("failed") if h.bench.cfg.custom.size()<h.bench.cfg.MAX_NAMES else l("full"))

