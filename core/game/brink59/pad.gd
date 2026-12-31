extends RefCounted
# InputMap always uses Godot's normalized button positions. Change only
# the printed legends, never remap a button twice on Steam Input or Web.
const Lex=preload("res://i18n/lex.gd")
const SQUARE="□"
const TRIANGLE="△"
var device:=-1
var west:="X"
var north:="Y"
var south:="A"
var east:="B"
var left:="LB"
var right:="RB"
var aim:="LT"
var fire:="RT"

# Resolve normalized button positions just once per device / relevant
# edge. Keep glyphs (HUD) and translated names (instructions) distinct.
var first10:="R3"
var second10:="X"
var fire10:="Y"
var keys10:=["X","Q","E","F"]

func button10(action:String,fallback:String)->String:
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton and ev.device in [-1,device]:
				match ev.button_index:
					JOY_BUTTON_A:return south
					JOY_BUTTON_B:return east
					JOY_BUTTON_X:return west
					JOY_BUTTON_Y:return north
					JOY_BUTTON_RIGHT_STICK:return "R3"
					JOY_BUTTON_LEFT_STICK:return "L3"
					JOY_BUTTON_LEFT_SHOULDER:return left
					JOY_BUTTON_RIGHT_SHOULDER:return right
					_:return "J"+str(ev.button_index)
	return fallback

func bindings10()->void:
	first10=button10("controller_melee","R3")
	second10=button10("punch2",west)
	fire10=button10("flame",north)
	var actions:=["punch","punch2","flame","glory07"]
	for i in actions.size():
		if not InputMap.has_action(actions[i]):continue
		for e in InputMap.action_get_events(actions[i]):
			if e is InputEventKey:
				keys10[i]=OS.get_keycode_string(e.physical_keycode if e.physical_keycode else e.keycode)
				break

func word10(symbol:String)->String:
	if symbol==SQUARE:return Lex.t("brink.square")
	if symbol==TRIANGLE:return Lex.t("brink.triangle")
	return symbol

func select(id:int)->void:
	device=id
	if id<0 or id not in Input.get_connected_joypads():
		profile("")
		return
	profile(Input.get_joy_name(id),int(Input.get_joy_info(id).get("vendor_id",0)))

func profile(label:String,vendor:=0)->void:
	var name:=label.to_lower()
	if vendor==0x057e or "nintendo" in name or "switch pro" in name or "joy-con" in name or "switch controller" in name:
		west="Y"
		north="X"
		south="B"
		east="A"
		left="L"
		right="R"
		aim="ZL"
		fire="ZR"
	elif vendor==0x054c or "dualsense" in name or "dualshock" in name or "playstation" in name or "ps4 controller" in name or "ps5 controller" in name or "sony interactive" in name:
		west=SQUARE
		north=TRIANGLE
		south="×"
		east="O"
		left="L1"
		right="R1"
		aim="L2"
		fire="R2"
	else:
		west="X"
		north="Y"
		south="A"
		east="B"
		left="LB"
		right="RB"
		aim="LT"
		fire="RT"
	bindings10()

func melee()->String:
	return word10(second10)

func flame()->String:
	return word10(fire10)

func help(key:String)->String:
	var line:=Lex.t(key)
	match key:
		"title.09":return line%[fire,aim]
		"title.10":return line%[south,east,flame()]
		"title.11":return line%[left,right]
		"title.12":return line.replace("R3",word10(first10))%melee()
		"title.15","title.16":return line.replace("X / Q",keys10[0]+" / "+keys10[1]).replace("F   GLORY",keys10[3]+"   GLORY").replace("E   FLAM",keys10[2]+"   FLAM")
		"title.18":return line%right
		"kit.pad":return line.replace("R3",word10(first10))%[melee(),south,east]
	return line

# The WAD-style font lacks the two outlines. Draw the actual controls.
static func draw(ui:Object,key:String,x:float,y:float,pt:int,ink:Color)->void:
	var r:=float(roundi(pt*.35))
	var mid:=Vector2(x,y-r).round()
	if key==SQUARE:
		ui.draw_rect(Rect2(mid-Vector2.ONE*r,Vector2.ONE*r*2.),ink,false,2.)
	elif key==TRIANGLE:
		var top:=mid-Vector2(0.,r)
		ui.draw_polyline(PackedVector2Array([top,mid+Vector2(r,r),mid+Vector2(-r,r),top]),ink,2.)
	else:ui.txt(key,x,y,pt,ink,1)
