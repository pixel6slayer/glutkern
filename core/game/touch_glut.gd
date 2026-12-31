extends Node2D
const Lex=preload("res://i18n/lex.gd")
## iPhone layout. Device touch indexes stay owned until release/cancel.
const Inst=preload("res://instruments.gd")
const FONT=preload("res://core52.tres")
const INK=Color("111820c9")
const EDGE=Color("e7ccb184")
const HOT=Color("ec774c")
var h:Node
var move:=Vector2.ZERO
var fire:=false
var mod:=false
var fingers:Dictionary={}
var buttons:Dictionary={}
var centers:Dictionary={}
var joy_center:=Vector2.ZERO
var look_delta:=Vector2.ZERO
var unit:=1.0
var enabled:=false
var controller_connected:=false
var previous:Dictionary={}
var look_owner:=-1
var view_size:=Vector2.ONE

func touch_active()->bool:
	return enabled and not controller_connected

func set_controller(on:bool)->void:
	if controller_connected==on:return
	controller_connected=on
	clear()
	if not on:relayout()
	visible=touch_active() and not h.inspect_open
	queue_redraw()



func _ready()->void:
	get_viewport().size_changed.connect(relayout)
	relayout()

func relayout()->void:
	var safe:Rect2=h.mobile_safe_rect(get_viewport_rect().size)
	clear()
	position=safe.position
	layout_for(safe.size)
func layout_for(s:Vector2)->void:
	view_size=s
	unit=Inst.unit(s)
	var u:=unit
	buttons.clear()
	centers.clear()
	joy_center=Vector2(134.*u,s.y-212.*u)
	if h.lab.active:
		for i in 8:
			put(["ZURÜCK","WEITER","VAR.","ZEIT","TEILE","FROST49","START","MENÜ"][i],Vector2(s.x*.5+(i-3.5)*134.*u,s.y-69.*u),52.*u)
		queue_redraw()
		return
	put("FEUER",Vector2(s.x-82.*u,s.y-195.*u),60.*u)
	put("MOD",Vector2(s.x-202.*u,s.y-182.*u),43.*u)
	put("DASH",Vector2(s.x-78.*u,s.y-315.*u),44.*u)
	put("SPRUNG",Vector2(s.x-182.*u,s.y-292.*u),44.*u)
	put("GLORY",Vector2(s.x-298.*u,s.y-174.*u),43.*u)
	put("MOD ⇄",Vector2(s.x-290.*u,s.y-272.*u),39.*u)
	put("WAFFE",Vector2(s.x-396.*u,s.y-167.*u),44.*u)
	for i in range(1,6):put(Inst.GEAR[i],Inst.center(s,i),46.*u)
	put("POSE18" if h.rules6!=null else "KIT50",Vector2(254.*u,151.*u),38.*u)
	put("SWAP48",Vector2(163.*u,151.*u),39.*u)
	put("MENÜ",Vector2(72.*u,151.*u),36.*u)
	put("NEUSTART",s*.5+Vector2(0.,118.*u),60.*u)
	put("EXTRA",Vector2(72.*u,238.*u),36.*u)
	queue_redraw()

func put(key:String,center:Vector2,radius:float)->void:
	centers[key]=center
	buttons[key]=radius

func clear()->void:
	fingers.clear()
	previous.clear()
	look_owner=-1
	move=Vector2.ZERO
	look_delta=Vector2.ZERO
	fire=false
	mod=false

func available(key:String)->bool:
	if h.lab.active:return key!="TEILE" or h.parts.applicable(h.lab.key())
	if h.fight.ended<0:return key=="NEUSTART" or key=="MENÜ"
	if key=="NEUSTART":return false
	if key=="EXTRA":return Doom.active and h.fight.slot_unlocked(5)
	if key=="KIT50":return h.fight.rules6==null
	if key=="POSE18":return h.fight.rules6!=null
	if key=="SWAP48":return h.fight.saw.owned
	if h.fight.saw.active and key=="MOD ⇄":return false
	if key=="MOD ⇄" and h.fight.modules9.can_cycle(h.fight.current_slot()):return not h.fight.saw.active
	if key=="MOD ⇄":return h.fight.current_slot() in [2,3] and (not h.story.on() or (h.story.mod(h.fight.current_slot()) and h.story.mod(h.fight.current_slot()+4)))
	return true

func press(key:String)->void:
	if h.lab.active and key!="MENÜ":
		var e:=InputEventKey.new()
		e.pressed=true
		e.keycode={"ZURÜCK":KEY_LEFT,"WEITER":KEY_RIGHT,"VAR.":KEY_DOWN,"START":KEY_F,"ZEIT":KEY_T,"TEILE":KEY_C,"FROST49":KEY_I}[key]
		h.lab.event(e)
		return
	match key:
		"KIT50":h.fight.kit50.menu.show(h.fight)
		"POSE18":h.fight.arms.view18.toggle(h.fight)
		"SWAP48":h.fight.input_event(action("shield48"))
		"FEUER":
			fire=true
			h.fight.fired=true
		"MOD":
			mod=true
			h.fight.alt=true
		"SPRUNG":pulse("jump_small")
		"DASH":pulse("dash07")
		"GLORY":h.fight.glory_requested=true
		"FLAMME":h.fight.input_event(action("flame"))
		"FRAG":h.fight.input_event(action("grenade"))
		"EIS":h.fight.input_event(action("ice"))
		"FAUST":h.fight.input_event(action("punch"))
		"ZWEIT":h.fight.input_event(action("punch2"))
		"WAFFE":
			var f:Node=h.fight
			if f.ended>=0 and not f.moves.active():
				f.cycle_owned(1)
		"EXTRA":h.fight.input_event(action("bfg"))
		"MOD ⇄":h.fight.arsenal.toggle()
		"MENÜ":h.set_menu(true)
		"NEUSTART":
			h.retry()
			clear()

func action(which:String)->InputEventAction:
	var a:=InputEventAction.new()
	a.action=which
	a.pressed=true
	return a

func pulse(which:String)->void:
	Input.action_press(which)
	get_tree().physics_frame.connect(func():Input.action_release(which),CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func force_press(point:Vector2,index:int)->void:
	if not touch_active() or fingers.has(index):return
	for key:String in centers:
		var hit:bool=point.distance_to(centers[key])<=float(buttons[key])+4.*unit
		if key in Inst.GEAR:hit=Rect2(Vector2(centers[key])-Vector2(51.,44.)*unit,Vector2(102.,88.)*unit).has_point(point)
		if available(key) and hit:
			if key=="EIS" and h.fight.saw.active:key="MOD"
			if not fingers.values().has(key):
				fingers[index]=key
				if key in ["FEUER","MOD"] and look_owner==-1:
					look_owner=index
					previous[index]=point
				press(key)
			return
	var s:=view_size
	if h.lab.active:
		h.lab.locate(point+position)
		return
	if h.fight.ended<0:return
	if point.x<s.x*.31 and point.y>s.y*.38 and not fingers.values().has("move"):
		fingers[index]="move"
		move=((point-joy_center)/maxf(1.,72.*unit)).limit_length(1.) if point.distance_to(joy_center)<117.*unit else Vector2.ZERO
	elif point.x>s.x*.34 and not fingers.values().has("look"):
		fingers[index]="look"
		look_owner=index
		previous[index]=point

func drag_finger(point:Vector2,index:int)->void:
	var key:String=fingers.get(index,"")
	if key=="move":
		move=((point-joy_center)/maxf(1.,72.*unit)).limit_length(1.)
	elif index==look_owner:
		# Position-to-position in the same viewport units, owned by a single finger.
		# Never trust ScreenDrag.relative after Safari recaptures a pointer.
		var ref:Vector2=previous.get(index,point)
		previous[index]=point
		var delta:Vector2=(point-ref)/maxf(1.,minf(view_size.x,view_size.y))
		if delta.length()>.24:return # discontinuity: reanchor, do not rotate.
		look_delta=(look_delta+delta).limit_length(.20)

func _input(e:InputEvent)->void:
	if is_instance_valid(h.fight) and (h.fight.kit50.menu.opened or h.bench.opened() or h.fight.ended<0):return
	if not touch_active() or h.inspect_open or h.rail46.reel or not is_instance_valid(h.fight):return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:force_press(e.position-position,e.index)
		else:
			var key:String=fingers.get(e.index,"")
			fingers.erase(e.index)
			previous.erase(e.index)
			if e.index==look_owner:
				look_owner=-1
				if e.canceled:look_delta=Vector2.ZERO
				for remaining:int in fingers:
					if fingers[remaining] in ["FEUER","MOD"]:
						look_owner=remaining
						previous.erase(remaining) # next drag just sets the new anchor.
						break
			match key:
				"move":move=Vector2.ZERO
				"FEUER":fire=false
				"MOD":mod=false
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		drag_finger(e.position-position,e.index)
		get_viewport().set_input_as_handled()

func consume_look()->Vector2:
	var out:=look_delta
	look_delta=Vector2.ZERO
	return out

func _process(_dt:float)->void:
	var showing:bool=touch_active() and not h.inspect_open and not h.rail46.reel and is_instance_valid(h.fight) and not h.fight.kit50.menu.opened and not h.bench.opened() and h.fight.ended>=0
	if not showing and visible:clear()
	visible=showing
	if showing:queue_redraw()

func _draw()->void:
	if not visible or not is_instance_valid(h.fight):return
	if not h.lab.active and h.fight.ended>=0:
		draw_circle(joy_center,92.*unit,INK)
		draw_arc(joy_center,90.*unit,0.,TAU,48,EDGE,2.*unit,true)
		var thumb:=joy_center+move*58.*unit
		draw_circle(thumb,32.*unit,Color("d4ebed8c"))
		draw_circle(thumb,14.*unit,Color("718e93"))
	for key:String in centers:
		if not available(key) or key in Inst.GEAR:continue
		var point:Vector2=centers[key]
		var radius:float=buttons[key]
		var held:=fingers.values().has(key)
		var shield:bool=h.fight.saw.active
		var disabled:bool=key=="MOD" and not (h.fight.saw.ready() if shield else h.fight.mod_ready())
		var color:=Color("758493") if disabled else HOT if key in ["FEUER","GLORY","NEUSTART"] else EDGE
		draw_circle(point,radius,Color("904025e8") if held else INK)
		draw_arc(point,radius-1.,0.,TAU,38,color,2.*unit,true)
		var name:="—" if disabled else ("Pose" if key=="POSE18" else Lex.t("touch."+key))
		if shield and key=="MOD":name=Lex.t("saw.guard") if not disabled else "—"
		if shield and key=="SWAP48":name=Lex.t("saw.gun")
		var sz:=maxi(14,roundi((22. if key in ["FEUER","MOD","NEUSTART"] else 18.)*unit))
		while sz>13 and FONT.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>radius*1.83:sz-=1
		var width:=FONT.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		draw_string(FONT,point+Vector2(-width*.5,sz*.34),name,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("fff0da"))
