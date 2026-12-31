extends Control
## All 15 routes stay in view. Touch and mouse use these very same rectangles.
const Lex=preload("res://i18n/lex.gd")
const Catalog=preload("res://glory49/book.gd")
const FACE=preload("res://core52.tres")
const INK=Color("090d15ec")
const T=preload("res://ui62/theme.gd")
const WHITE=T.LIGHT
const GOLD=T.WARM
const BLUE=T.COOL
const MUTED=T.DIM
var lab:RefCounted
var rows:Array[Dictionary]=[]
var cached:=""
var hover:=-1

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func layout(view:Vector2)->Dictionary:
	var safe:Rect2=lab.h.mobile_safe_rect(view)
	var s:=safe.size
	var u:=minf(s.y/720.,s.x/1250.)
	var touch:bool=lab.h.touch_active()
	var top:=safe.position.y+106.*u
	var end_y:=safe.end.y-u*(137. if touch else 94.)
	var pitch:=minf((end_y-top)/8.,70.*u)
	var margin:=27.*u
	var width:=minf(338.*u,s.x*.292)
	var cells:Array[Rect2]=[]
	for i in Catalog.COUNT:
		var col:float=safe.position.x+margin if i<8 else safe.end.x-margin-width
		cells.append(Rect2(col,top+pitch*(i%8),width,pitch-4.*u))
	var pace:=Rect2(Vector2(safe.get_center().x-111.*u,safe.position.y+25.*u),Vector2(222.,48.)*u)
	return {"pace":pace,"safe":safe,"u":u,"pitch":pitch,"margin":margin,"width":width,"cells":cells}

func index_at(p:Vector2)->int:
	if lab.running or lab.reel:return -1
	var cells:Array=layout(size).cells
	for i in cells.size():
		if cells[i].has_point(p):return i
	return -1

func fit(t:String,pt:int,limit:float)->int:
	while pt>11 and FACE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>limit:pt-=1
	return pt

func line(t:String,at:Vector2,pt:int,col:Color,align:=0,limit:=1800.)->void:
	pt=fit(t,pt,limit)
	at.x-=FACE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align*.5
	draw_string_outline(FACE,at.round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color("070811d4"))
	draw_string(FACE,at.round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)

func refresh()->void:
	var id:String=lab.key()
	var key:=id+str(lab.loss)+Lex.language
	if key==cached:return
	cached=key
	rows.clear()
	for i in Catalog.COUNT:
		var p:Dictionary=lab.h.parts.prepare(id,i if i<4 else 1,lab.loss)
		rows.append({"name":Catalog.label(id,i,p),"gear":Catalog.gear(id,i,p)})

func _draw()->void:
	if not lab.active:return
	refresh()
	var v:int=lab.variant
	var cell:Dictionary=rows[v]
	var foe:=Lex.t("enemy."+lab.key()).to_upper()
	var d:=layout(size)
	var safe:Rect2=d.safe
	var u:float=d.u
	var left:float=safe.position.x+d.margin
	var right:float=safe.end.x-d.margin
	var top:=safe.position.y+21.*u
	var strip:=Vector2(left,top)
	var current:=str(v+1).pad_zeros(2)+" / "+str(Catalog.COUNT)
	var pad:bool=lab.h.pad
	var touch:bool=lab.h.touch_active()
	var slow:=Lex.t("glory.01") if lab.slow else ""
	if lab.reel:
		var at:=Vector2(left,safe.end.y-99.*u)
		draw_rect(Rect2(at,Vector2(3,64)*u),GOLD)
		line("%03d   /   %03d      "%[lab.actor*Catalog.COUNT+v+1,lab.ORDER.size()*Catalog.COUNT]+foe+"     /     "+cell.gear,at+Vector2(16,18)*u,roundi(17*u),GOLD)
		line(cell.name,at+Vector2(15,59)*u,roundi(36*u),WHITE)
		line(slow,Vector2(right,top+20.*u),roundi(20*u),BLUE,2)
		return
	if lab.running:
		draw_rect(Rect2(strip,Vector2(d.width,63.*u)),INK)
		draw_rect(Rect2(strip,Vector2(4,63)*u),GOLD)
		line(cell.gear,strip+Vector2(17,21)*u,roundi(15*u),GOLD,0,d.width-34.*u)
		line(cell.name,strip+Vector2(16,49)*u,roundi(23*u),WHITE,0,d.width-34.*u)
		line(slow,Vector2(right,top+20.*u),roundi(20*u),BLUE,2)
		return
	draw_rect(Rect2(strip,Vector2(4,61)*u),GOLD)
	line(Lex.t("glory.00")%[lab.actor+1,lab.ORDER.size()],strip+Vector2(15,15)*u,roundi(16*u),GOLD)
	line(foe,strip+Vector2(15,53)*u,roundi(31*u),WHITE,0,d.width*1.35)
	if lab.key() in Catalog.DUAL:
		var button:Rect2=d.pace
		var text:=Lex.t("gk.wave" if lab.quick49 else "gk.boss")
		var trigger:String="" if touch else (lab.h.pad59.east+"   " if pad else "Q   ")
		draw_rect(button,INK)
		draw_rect(button,GOLD, false,1.5*u)
		line(trigger+text,button.get_center()+Vector2(0,6)*u,roundi(17*u),GOLD,1,button.size.x-14.*u)
	line(current,Vector2(right,top+27.*u),roundi(27*u),GOLD,2)
	line(slow,Vector2(right-146.*u,top+25.*u),roundi(18*u),BLUE,2)
	line(Lex.t("gk.weapons"),Vector2(right,top+63.*u),roundi(15*u),MUTED,2)
	line(Lex.t("gk.methods"),strip+Vector2(12,75)*u,roundi(15*u),MUTED)
	var cc:=Color("42291ff7")
	for i in Catalog.COUNT:
		var box:Rect2=d.cells[i]
		var at:=box.position
		var sel:bool=i==v
		var accent:=GOLD if sel else (BLUE if i>=8 else MUTED)
		var iw:=box.size.x-65.*u
		draw_rect(box,cc if sel else (Color("173447ee") if i==hover else INK))
		draw_rect(Rect2(at,Vector2((5. if sel else 2.)*u,box.size.y)),accent)
		line("%02d"%(i+1),at+Vector2(25.*u,box.size.y*.61),roundi(16*u),accent,1)
		line(rows[i].gear,at+Vector2(48.*u,box.size.y*.365),roundi(16*u),accent,0,iw)
		line(rows[i].name,at+Vector2(47.*u,box.size.y*.807),roundi(21*u),WHITE if sel else Color("dde5ef"),0,iw)
	var status:Vector2=d.cells[14].position+Vector2(0.,d.pitch)
	var ice:bool=lab.ice49 and v!=Catalog.FIRE
	var mark:String=Lex.t("gk.frozen" if ice else "gk.normal")
	var bind:="" if touch else ("L3   " if pad else "I   ")
	line(bind+mark,status+Vector2(10,21)*u,roundi(16*u),BLUE if ice else MUTED,0,d.width-12.*u)
	if lab.h.parts.applicable(lab.key()):
		var loss:String=lab.h.parts.label(lab.key(),lab.loss)
		line(("" if touch else (lab.h.pad59.melee()+"   " if pad else "C   "))+loss,status+Vector2(10,43)*u,roundi(16*u),BLUE,0,d.width-12.*u)
	if touch:return
	draw_rect(Rect2(safe.position.x,safe.end.y-69.*u,safe.size.x,69.*u),INK)
	var options:=[Lex.t("glory.07" if pad else "glory.02"),Lex.t("glory.03"),Lex.t("glory.08" if pad else "glory.04"),Lex.t("glory.09" if pad else "glory.05"),Lex.t("glory.10" if pad else "glory.06")]
	if pad:
		options[0]=options[0].replace("LB / RB",lab.h.pad59.left+" / "+lab.h.pad59.right)
		options[2]=lab.h.pad59.south+options[2].substr(1)
		options[3]=lab.h.pad59.flame()+options[3].substr(1)
	for j in 5:line(options[j],Vector2(safe.position.x+safe.size.x*(j+.5)/5.,safe.end.y-27.*u),roundi(18*u),GOLD if j==2 else WHITE,1,safe.size.x*.19)

