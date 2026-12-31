extends Control
const Lex=preload("res://i18n/lex.gd")
## Keyboard, pad and touch share a single layout in viewport units.
const FONT=preload("res://core52.tres")
const T=preload("res://ui62/theme.gd")
const INK=T.BG
const PLATE=T.PLATE
const PAPER=T.LIGHT
const RUST=T.HOT
const HONEY=T.WARM
const ICE=T.COOL
var lab:Node
var heads:Dictionary={}
var targets:Dictionary={}
var unit:=1.
var origin:=Vector2.ZERO
var clip:=Vector2.ZERO

func hit(point:Vector2)->String:
	for action in targets:
		if targets[action].has_point((point-origin)/unit):return action
	return ""

func box(r:Rect2,c:Color)->void:draw_rect(r,c)
func label(x:float,y:float,s:String,px:int,col:Color,width:float=-1,side:int=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var actual:=px
	while width>0 and actual>16 and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width:actual-=1
	draw_string(FONT,Vector2(x,y),s,side,width,actual,col)

func button(x:float,y:float,w:float,h:float,action:String,title:String,active:bool=false)->void:
	var frame:=Rect2(x,y,w,h)
	targets[action]=frame
	box(frame,HONEY if active else Color("12212df2"))
	box(Rect2(x,y,w,2),PAPER if active else Color("3b5365"))
	label(x+9,y+h*.66,title,27,INK if active else PAPER,w-18,HORIZONTAL_ALIGNMENT_CENTER)

func auto_name()->String:return Lex.t("film.ui.00") if lab.automatic else Lex.t("film.ui.01")
func host62()->Node:return lab.host if "host" in lab else lab.h
func key(k:String,b:String)->String:
	var game:=host62()
	if lab.pad and is_instance_valid(game) and "pad59" in game:
		var pad=game.pad59
		b={"A":pad.south,"B":pad.east,"X":pad.melee(),"Y":pad.flame(),"RB":pad.right}.get(b,b)
	return "" if lab.finger else ((b if lab.pad else k)+"   ")

func _draw()->void:
	if not is_instance_valid(lab) or size.x<=0 or size.y<=0:return
	targets.clear()
	if lab.mode=="combat" and not lab.paused:return
	if lab.mode=="index":draw_rect(Rect2(Vector2.ZERO,size),INK)
	if lab.mode=="done" or lab.paused:draw_rect(Rect2(Vector2.ZERO,size),Color("040811e9"))
	var host:=host62()
	var safe:Rect2=host.mobile_safe_rect(size) if is_instance_valid(host) and host.has_method("mobile_safe_rect") else Rect2(Vector2.ZERO,size)
	unit=minf(safe.size.x/1280.,safe.size.y/800.)
	origin=safe.get_center()-Vector2(640,400)*unit
	clip=size/unit
	draw_set_transform(origin,0,Vector2.ONE*unit)
	if lab.paused or lab.mode=="done":
		label(336,291,Lex.t("film.ui.02") if lab.paused else Lex.t("film.ui.03"),31,RUST)
		label(336,356,lab.films[lab.episode].title if lab.paused else lab.status,54,PAPER,650)
		var options:Array=lab.choices()
		for i in options.size():
			var action:String=options[i]
			button(337,397+i*80,612,68,action,{"pause":Lex.t("film.ui.04"),"replay":Lex.t("film.ui.05"),"all":Lex.t("film.ui.06"),"back":Lex.t("film.ui.07")}[action],lab.selection==i)
	elif lab.mode=="index":catalog()
	elif lab.mode=="show" and is_instance_valid(lab.guest):film()

func catalog()->void:
	T.glyph(self,"film",48,64,3,RUST)
	box(Rect2(67,102,7,36),RUST)
	label(99,83,Lex.t("film.ui.08"),25,RUST)
	label(97,140,Lex.t("film.ui.09"),56,PAPER)
	label(677,130,Lex.t("film.ui.10")+(Lex.t("film.ui.11") if lab.pad else (Lex.t("film.ui.12") if lab.finger else Lex.t("film.ui.13"))),23,ICE,523,HORIZONTAL_ALIGNMENT_RIGHT)
	if lab.problem!="":label(87,191,lab.problem,26,HONEY,1095)
	var items:Array=lab.choices()
	var first:int=lab.page*5
	if lab.films.size()>5:
		button(919,38,289,54,"page",key("PGDN","RB")+Lex.t("film.ui.14")%( [lab.page+1,ceili(lab.films.size()/5.)] ))
	for i in range(first,mini(lab.films.size(),first+5)):
		var entry:Dictionary=lab.films[i]
		var y:float=204.+(i-first)*79
		var active:bool=lab.selection==i
		var frame:=Rect2(68,y,1144,72)
		targets["film"+str(i)]=frame
		box(frame,Color("412b22") if active else PLATE)
		box(Rect2(68,y,7,72),RUST if active else T.EDGE)
		label(97,y+48,entry.id,33,HONEY if active else RUST)
		label(156,y+46,entry.title,34,PAPER,535)
		label(710,y+45,entry.subtitle,25,ICE,473,HORIZONTAL_ALIGNMENT_RIGHT)
	if not lab.films.is_empty():
		button(68,624,510,74,"all",Lex.t("film.ui.15"),items[lab.selection]=="all")
		button(592,624,335,74,"auto",key("T","Y")+Lex.t("film.ui.16")+auto_name(),items[lab.selection]=="auto")
	button(941,624,271,74,"close",key("ESC","B")+Lex.t("film.ui.17"),items[lab.selection]=="close")
	label(70,751,Lex.t("film.ui.18"),26,ICE,1142)

func film()->void:
	var g:Node=lab.guest
	var run=g.playback
	var fx:float=g.screen_white
	var edge:=-(clip.x-1280.)*.5
	var top:=-(clip.y-800.)*.5
	if fx>0.:box(Rect2(edge,top,clip.x,clip.y),Color(1.,.77,.5,fx))
	box(Rect2(edge,top,clip.x,-top+31.),Color("040609e9"))
	box(Rect2(edge,768,clip.x,32.-top),Color("040609e9"))
	box(Rect2(edge,766,clip.x*run.clock/run.data.duration,2.),RUST)
	if lab.elapsed<3.6 or lab.finger or not run.line.is_empty() or lab.get_viewport().get_mouse_position().y<origin.y+95*unit:
		button(50,29,181,63,"pause",key("P","START")+Lex.t("film.ui.02"))
		button(242,29,233,63,"replay",key("R","X")+Lex.t("film.ui.19"))
		button(808,29,169,63,"auto",key("T","Y")+auto_name())
		button(989,29,242,63,"skip",key("ESC","B")+Lex.t("film.ui.20"))
	if run.line.is_empty():
		if lab.elapsed<2.8:
			box(Rect2(68,641,559,83),Color("08121de3"))
			box(Rect2(68,641,6,83),RUST)
			label(95,694,run.data.id+"    /    "+run.data.title,36,PAPER,508)
		return
	var ln:Dictionary=run.line
	var face:String=ln.get("portrait","")
	var x:=106 if face=="" else 260
	var width:=1177-x
	var px:=34
	var lines:Array[String]=lines_for(ln.text,width,px)
	while lines.size()>3 and px>24:
		px-=1
		lines=lines_for(ln.text,width,px)
	var y:=727-maxi(173,72+lines.size()*(px+5))
	var frame:=Rect2(69,y,1142,737-y)
	targets["accept"]=frame
	box(frame,Color("07101af5"))
	box(Rect2(69,y,1142,4),HONEY)
	box(Rect2(69,y,7,737-y),RUST)
	if face!="":
		if not heads.has(face):heads[face]=preload("res://film/performer.gd").portrait(face)
		box(Rect2(94,y+20,139,139),Color("304351"))
		texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect(heads[face],Rect2(97,y+23,132,132),false)
	label(x,y+43,ln.who.to_upper(),27,HONEY,width-242)
	label(913,y+43,key(Lex.t("film.enter"),"A")+(Lex.t("film.ui.04") if run.letters()>=ln.text.length() else Lex.t("film.ui.21")),24,ICE,263,HORIZONTAL_ALIGNMENT_RIGHT)
	var n:int=run.letters()
	for i in lines.size():
		label(x,y+88+i*(px+5),lines[i].left(maxi(0,n)),px,PAPER,width)
		n-=lines[i].length()+1

static func lines_for(message:String,width:int,px:int)->Array[String]:
	var result:Array[String]=[]
	var line:=""
	for word in message.split(" ",false):
		var test:=word if line=="" else line+" "+word
		if line!="" and FONT.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
			result.append(line)
			line=word
		else:line=test
	result.append(line)
	return result
