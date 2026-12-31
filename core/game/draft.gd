extends Control
const Lex=preload("res://i18n/lex.gd")
const Loot=preload("res://i18n/rewards.gd")
const FACE=preload("res://core52.tres")
const T=preload("res://ui62/theme.gd")
const GOLD=T.WARM
const CHALK=T.LIGHT
const ICE=T.COOL
var mode:RefCounted
var selected:=0
var latched:=false
var born:=0.

func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func open()->void:
	born=0.
	selected=0
	latched=false
	show()
	queue_redraw()
func move_selection(delta:int)->void:
	selected=posmod(selected+delta,3)
	queue_redraw()
func safe()->Rect2:
	return mode.h.mobile_safe_rect(size)
func card(i:int)->Rect2:
	var frame:=safe()
	var width:=minf(430.,floorf((frame.size.x-80.)/3.))
	var span:=minf(476.,frame.size.y-244.)
	return Rect2(frame.get_center()+Vector2((i-1)*(width+18.)-width*.5,-span*.5-17.),Vector2(width,span))
func button()->Rect2:
	var mid:=safe().get_center()
	return Rect2(mid.x-283.,card(1).end.y+16.,566.,59.)
func menu_button()->Rect2:
	var r:=button()
	return Rect2(r.position.x-234.,r.position.y,216.,r.size.y)
func _process(dt:float)->void:
	if visible and born<.25:
		born+=dt
		queue_redraw()
func pick(p:Vector2)->int:
	for i in 3:
		if card(i).has_point(p):return i
	return -1
static func measure(t:String,pt:int)->float:
	return FACE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
static func fit(t:String,pt:int,room:float)->int:
	while pt>16 and measure(t,pt)>room:pt-=1
	return pt
static func paragraph(id:String,width:float,height:float)->Dictionary:
	var text:=Loot.effect(id).replace(" → ",Lex.t("ui62.to"))
	var lines:Array[String]=[]
	var pt:=23
	while pt>=17:
		lines.clear()
		var widest:=0.
		for chunk in text.split("\n"):
			var line:=""
			for token in chunk.split(" ",false):
				var full:=token if line=="" else line+" "+token
				if line!="" and measure(full,pt)>width:
					lines.append(line)
					line=token
				else:line=full
				widest=maxf(widest,measure(line,pt))
			lines.append(line)
		if lines.size()*(pt+5)<=height and widest<=width:break
		pt-=1
	return {"lines":lines,"pt":pt}
func word(t:String,x:float,y:float,pt:int,ink:Color,room:float)->void:
	pt=fit(t,pt,room)
	draw_string(FACE,Vector2(roundf(x-measure(t,pt)*.5),roundf(y)),t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,ink)
func _draw()->void:
	if not mode.choosing or mode.offers.size()!=3:return
	var h:Node=mode.h
	var s:RefCounted=h.story
	var c:Node=h.fight
	var mid:=safe().get_center()
	var first:=card(0)
	var limit:=safe().size.x-52.
	draw_rect(Rect2(Vector2.ZERO,size),T.BG)
	word(Lex.t("reward.board")%[mode.depth,mode.region(),mode.label()],mid.x,first.position.y-76.,20,GOLD,limit)
	word(Lex.t("reward.choose"),mid.x,first.position.y-23.,45,CHALK,limit)
	for i in 3:
		var id:String=mode.offers[i]
		var r:=card(i)
		var x:=r.get_center().x
		var y:=r.position.y
		var w:=r.size.x
		var active:=selected==i
		var col:Color=s.badges.ink(id)
		var data:Array=Loot.DATA[id]
		var dark:=T.BG
		draw_rect(r,Color("342720") if active else T.PLATE)
		draw_rect(Rect2(r.position,Vector2(w,5)),T.HOT if active else T.EDGE)
		if active:
			draw_rect(Rect2(r.position,Vector2(5,r.size.y)),T.WARM)
			draw_rect(Rect2(r.position,Vector2(w*smoothstep(0.,.21,born),2)),CHALK)
		draw_rect(Rect2(r.position+Vector2(12,13),Vector2(36,30)),col if active else dark)
		word(str(i+1),r.position.x+30,y+36,23,dark if active else CHALK,32)
		word(Lex.t(data[2]),x,y+35,18,col,w-104.)
		for j in range(51,155,8):draw_rect(Rect2(r.position.x+18,y+j,w-36,1),Color(col,.048))
		var icon:Texture2D=s.badges.get_icon(c,id)
		draw_texture_rect(icon,Rect2(Vector2(roundf(x)-112,y+44),Vector2(224,112)),false)
		word(Loot.subject(id) if data[1]!=data[2] else Lex.t("reward.grade") if data[3]>1 else Lex.t("reward.found"),x,y+176,19,col,w-28.)
		word(Loot.name_for(id),x,y+212,29,CHALK,w-26.)
		var paragraph_data:=paragraph(id,w-38.,r.size.y-328.)
		var pt:int=paragraph_data.pt
		for j in paragraph_data.lines.size():
			word(paragraph_data.lines[j],x,y+225+pt+j*(pt+5),pt,Color("e2eced"),w-38.)
		var edge:=r.end.y
		if data[4]>0:
			word(Loot.from_rank(id),x,edge-78,20,col,w-32.)
		draw_rect(Rect2(r.position.x+14,edge-61,w-28,47),col if active else dark)
		word((h.pad59.south+"   /   " if h.pad and active else "")+Loot.action(id),x,edge-29,23,dark if active else col,w-48.)
	var keys:=Lex.t("reward.tap" if h.touch_active() else ("reward.pad" if h.pad else "reward.keys"))
	if h.pad:keys=keys.replace(" A ", " "+h.pad59.south+" ")
	var menu:=menu_button()
	draw_rect(menu,T.RAISED)
	word(("" if h.touch_active() else (h.pad59.east if h.pad else "Esc")+"   /   ")+Lex.t("kit.title"),menu.get_center().x,menu.position.y+38.,21,CHALK,menu.size.x-20.)
	var b:=button()
	var glow:=GOLD if mode.coins>0 else Color("a6bbc4")
	draw_rect(b,T.RAISED if mode.coins>0 else T.PLATE)
	draw_rect(Rect2(b.position,Vector2(5.,b.size.y)),glow)
	var prompt:String="" if h.touch_active() else (h.pad59.flame()+"   /   " if h.pad else "R   /   ")
	word(prompt+Lex.t("reward.reroll")%mode.coins,mid.x,b.position.y+38.,22,glow,b.size.x-24.)
	word(keys,mid.x,b.end.y+29,20,CHALK,limit)
	word(Lex.t("reward.stats")%[c.hp,s.life(),c.armor,s.shield(),c.kills],mid.x,b.end.y+57,19,ICE,limit)
