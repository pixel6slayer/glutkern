extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Volatile run state. Only next_map commits a new encounter.
const Biomes=preload("res://biomes.gd")
var tour:=Biomes.new()
const HP=preload("res://progression.gd").HP
const ROUTES=["WESTWERK","QUERSTEG","DOPPELRAMPE"]
const SUPPLY=["+hp","+armor","+ammo"]
# A second reserve hand is only needed on a reroll near exhaustion.
const RESERVE={"+aid":[0,1],"+medpack":[0,2],"+armory":[1,2]}
var signal46:=preload("res://kinetic/signal.gd").new()
var previous_god:=false
var h:Node
var route:=preload("res://gauntlet.gd").new()
var enabled:=false
var depth:=0
var layout:=0
var waves:Array=[]
var offers:Array=[]
var busy:=false
var choosing:=false
var board:Control
var rng:=RandomNumberGenerator.new()
var held:Dictionary={}
var bonus:=""
var coins:=0
var coin_map:=false
var bought:=0
var dead:=false
var switch_guard:=-1
var last_chosen:=""
func setup(world:Node)->void:
	h=world
	rng.randomize()
	board=preload("res://draft.gd").new()
	board.mode=self
	var layer:=CanvasLayer.new()
	layer.layer=30
	h.add_child(layer)
	layer.add_child(board)
	board.hide()

func mix(list:Array)->Array:
	var a:=list.duplicate()
	for i in range(a.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var temp:Variant=a[i]
		a[i]=a[j]
		a[j]=temp
	return a
func region()->String:
	if enabled and layout>=100:return Lex.t("region."+str(layout/100))
	return Lex.t("sector."+str(h.stage_id))
func label()->String:
	if tour.card.is_empty():return Lex.t("trail."+str(layout%3))
	return "%d/8 · %s"%[tour.leg+1,Lex.t("arena.%d.%d"%[layout/100,layout%100])]
func draw_map()->int:
	return tour.draw(self)

func schedule()->Array:
	if not tour.card.is_empty() and not tour.card[3].is_empty():return tour.boss_waves(self)
	var result:Array=[]
	var total:=2 if depth<=2 else (3 if depth<=7 else (4 if depth<=14 else 5+mini(2,(depth-15)/7)))
	total+=maxi(0,tour.cycle-1)
	var weak:=["POSS","TROO"]
	if depth>=2:weak.append("SPOS")
	if depth>=4:weak.append("CPOS")
	var elite:=["SARG","HEAD"]
	if depth>=3:
		match tour.zone:
			0:weak.append("MEZB")
			1:weak.append_array(["MEZB","GRGL"])
			2:weak.append("MEZB")
			3,4:weak.append("GRGL")
	if depth>=5 and tour.zone in [0,2,3]:elite.append("PROW")
	if depth>=7 and tour.zone in [1,2,3]:elite.append("WHIP")
	if depth>=5:elite.append_array(["SKEL","BSPI"])
	if depth>=7:elite.append_array(["BOS2","FATT"])
	if depth>=10:elite.append("BOSS")
	for w in total:
		var count:=mini(6,2+mini(3,(depth-1)/2)+int(w>0)+int(depth>8))
		var pack:Array=[]
		var strong:=0 if depth<3 else mini(count-2,1+(depth-3)/3+int(depth>=6 and w==total-1))
		for k in strong:pack.append(elite[rng.randi_range(0,elite.size()-1)])
		while pack.size()<count:pack.append(weak[rng.randi_range(0,weak.size()-1)])
		if depth==1:pack[0]="POSS"
		var rolled:=mix(pack)
		if tour.cycle>1:
			rolled[0]=["SKEL","FATT","BSPI","BOSS"][rng.randi_range(0,3)]
			if tour.cycle>2:rolled[1]="BOSS" if w%2 else "BOS2"
		# Keep two harvestable enemies and cap elite actions to one at a time.
		# A summoner needs a free slot or must wait for a real kill.
		if depth>=6 and w==0 and tour.leg in [1,5]:
			rolled[0]="PAIN"
			if rolled.size()==6:rolled.remove_at(1)
		elif depth>=5 and w==total-1 and tour.leg in [2,6]:
			rolled[0]=["WARD","HUNT","IRON"][(tour.zone+tour.cycle+int(tour.leg==6))%3]
		if tour.zone==4:
			# A grounded sentinel on the approach. Always retain a chainsaw source.
			if w==0:rolled[0]="DRON"
			elif w%3==1:rolled[0]="CANT"
			elif w!=total-1:rolled[0]="DRON"
		result.append(rolled)
	return result

func start()->void:
	h.story.restore({})
	h.checkpoint={}
	h.badges=0
	h.victory=false
	h.start_confirm=false
	h.difficulty=1
	h.playing=false
	h.fight.arsenal.legacy.assign([false,false])
	h.set_god_mode(false)
	tour=Biomes.new()
	switch_guard=-1
	depth=0
	bought=0
	coins=0
	held={}
	bonus=""
	last_chosen=""
	dead=false
	teardown()
	next_map()

func teardown()->void:
	choosing=false
	busy=false
	offers.clear()
	board.hide()

func died()->void:
	if dead:return
	dead=true
	coins=0
	held.clear()
	h.checkpoint={}
	bonus=""
	h.story.restore({})
	teardown()

func next_map()->void:
	depth+=1
	var id:=draw_map()
	waves=schedule()
	coin_map=rng.randi_range(0,3)==0
	h.change_stage(id)
	apply_entry(id)

func apply_entry(id:int)->void:
	if not held.is_empty():
		var c:Node=h.fight
		c.nade=held.nade
		c.flame=held.flame
		c.ice_cooldown=held.ice
		c.arsenal.magazine=held.bombs
		c.arsenal.reload=held.reload
		c.arsenal.heat=held.heat
		c.arsenal.reel=held.reel
		c.arsenal.vent=held.vent
		c.arsenal.guidance=held.guidance
		c.arsenal.blade_cd=held.blade
		if c.saw.owned and held.has("guard48"):c.saw.carry(held.guard48)
		c.arsenal.bolt=held.bolt
		if held.slot>=5:c.equip_slot(held.slot)
	if not bonus.is_empty():
		var start:Vector3=h.Arena.start(id)
		if bonus in RESERVE:
			for i in 2:
				h.fight.drop(start+Vector3(1.65 if i else -1.65,0,-2.4),RESERVE[bonus][i],18)
		else:h.fight.drop(start+Vector3(1.7,0,-2.1),SUPPLY.find(bonus),35)
		bonus=""

func pool()->Array:
	var s:RefCounted=h.story
	var guns: Array=[]
	var mods: Array=[]
	var caps: Array=[]
	for i in range(1,s.GUNS.size()):
		# Keep the initial pool unchanged. No primary-weapon prerequisite.
		if i==7 and enabled and depth<4:continue
		if not s.weapon(i):guns.append("w%d"%i)
	for i in s.MOD_OWNER.size():
		if s.weapon(s.MOD_OWNER[i]) and not s.mod(i):mods.append("m%d"%i)
	for i in 3:
		if s.level(i)<2:caps.append("hra"[i]+str(s.level(i)+1))
	for branch in ["i","p","g","u"]:
		if branch=="p" and enabled and "p1" in s.ids:continue
		var n:int=s.rank(branch)
		if n<3:caps.append(branch+str(n+1))
	if s.flame_level()<3:caps.append("f%d"%(s.flame_level()+1))
	for branch:String in s.TRAIN:
		var i:=int(branch.substr(1))
		if not (s.weapon(i) if branch[0]=="t" else s.mod(i) and s.weapon(s.MOD_OWNER[i])):continue
		var stage:int=s.rank(branch)
		if stage<2:caps.append(branch+str(stage+1))
	if "s0" not in s.ids:caps.append("s0")
	if enabled:caps.append_array(h.fight.kit50.pool(s.ids))
	return [guns,mods,caps]

func deal(exclude:Array=[])->Array:
	# One bag, sampled without replacement. A category with a single
	# eligible item (e.g. sticky bombs at start) has no guaranteed slot.
	var options:Array=[]
	for row:Array in pool():options.append_array(row)
	if h.story.weapon(5) and h.fight.bfg_cells<2:options.append("+bfg")
	var fresh:=options.filter(func(id):return id not in exclude)
	if fresh.size()<3:
		fresh.append_array(SUPPLY.filter(func(id):return id not in exclude))
	if fresh.size()<3:
		fresh.append_array(RESERVE.keys().filter(func(id):return id not in exclude))
	return mix(fresh).slice(0,3)

func reroll()->bool:
	if not choosing or busy or dead or coins<=0 or not enabled:return false
	var replacement:=deal(offers)
	if replacement.all(func(k):return k in offers):
		h.fight.beep("NOWAY")
		return false
	coins-=1
	offers=replacement
	board.open()
	h.fight.beep("ITEMUP")
	return true

func offer()->void:
	if choosing or busy or not enabled or dead:return
	offers=deal()
	choosing=true
	h.set_menu(true)
	h.title.hide()
	board.open()
	h.stage_switching=false

func choose(i:int)->bool:
	if not enabled or busy or not choosing or dead or i<0 or i>=offers.size():return false
	busy=true
	var id:String=offers[i]
	var c:Node=h.fight
	var s:RefCounted=h.story
	if id=="+bfg":
		if not s.weapon(5) or c.bfg_cells>=2:
			busy=false
			return false
		c.bfg_cells+=1
	elif id in RESERVE:
		bonus=id
	elif id in SUPPLY:
		match id:
			"+hp":
				if c.hp==s.life():bonus=id
				else:c.hp=mini(s.life(),c.hp+35)
			"+armor":
				if c.armor==s.shield():bonus=id
				else:c.armor=mini(s.shield(),c.armor+35)
			"+ammo":
				var before:Array=c.ammo.duplicate()
				for k in 4:
					if s.supply(k):c.ammo[k]=mini(s.cap(k),c.ammo[k]+[6,20,30,3][k])
				if before==c.ammo:bonus=id
	else:
		var valid:Array=pool()
		if not id in (valid[0]+valid[1]+valid[2]) or not s.acquire(id):
			busy=false
			return false
	last_chosen=id
	bought+=1
	h.checkpoint={"brink59":c.brink59.save(),"combat50":c.kit50.state(),"kit48":c.saw.active,"selected":c.current_slot(),"guns9":c.shared9(),"cores":c.bfg_cells,"ssg":c.double_barrel,"badges":0,"hp":c.hp,"armor":c.armor,"ammo":c.ammo.duplicate(),"gear":c.gear,"rage":c.rage,"kills":c.kills,"saws":c.saws,"finishes":c.finishes,"elapsed":c.elapsed}
	var a:RefCounted=c.arsenal
	held={"guard48":c.saw.entry(),"slot":c.current_slot(),"flame":c.flame,"ice":c.ice_cooldown,"nade":c.nade,"heat":a.heat,"bombs":a.magazine,"reload":a.reload,"reel":a.reel,"bolt":a.bolt,"vent":a.vent,"guidance":a.guidance,"blade":a.blade_cd}
	var msg:Dictionary=s.notices.back() if not id.begins_with("+") else {}
	teardown()
	next_map()
	if not msg.is_empty():s.notices.append(msg)
	h.set_menu(false)
	return true

func input(e:InputEvent)->void:
	var press62:bool=(e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION) or (e is InputEventScreenTouch and e.pressed and not e.canceled)
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("setup_menu") or (press62 and board.menu_button().has_point(e.position)) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT):
		h.bench.panel.reward_review=true
		h.bench.panel.synchronize()
		return
	if e is InputEventJoypadButton or e is InputEventKey:board.queue_redraw()
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_R:reroll()
		elif e.keycode in [KEY_1,KEY_2,KEY_3]:choose(e.keycode-KEY_1)
		elif e.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:board.move_selection(-1 if e.keycode in [KEY_LEFT,KEY_A] else 1)
		elif e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:choose(board.selected)
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_Y:reroll()
		elif e.button_index==JOY_BUTTON_A:choose(board.selected)
		if e.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:board.move_selection(-1 if e.button_index==JOY_BUTTON_DPAD_LEFT else 1)
	elif e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_X:
		if absf(e.axis_value)<.35:board.latched=false
		elif absf(e.axis_value)>.72 and not board.latched:
			board.latched=true
			board.move_selection(signi(int(signf(e.axis_value))))
	elif (e is InputEventScreenTouch and e.pressed and not e.canceled) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT) or e is InputEventMouseMotion:
		if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION:return
		if e is InputEventScreenTouch and e.canceled:return
		if not e is InputEventMouseMotion and board.button().has_point(e.position):
			reroll()
			return
		var at:int=board.pick(e.position)
		if at>=0:
			board.selected=at
			board.queue_redraw()
			if not e is InputEventMouseMotion:choose(at)
