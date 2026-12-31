extends "res://ui62/theme.gd"
## Draw and hit-test in the same 1240 × 748 coordinate space. The surface
## can be a CanvasItem or the CPU inspection target in tests/interface62.gd.
const L=preload("res://i18n/lex.gd")
var dst:Object
var p:Control
var v:RefCounted
var h:Node
var hits:Array=[]
var skies:Dictionary={}
var overflow:Array=[]
var min_pt:=100
func l(key:String)->String:return v.l(key)
func box(x:float,y:float,w:float,height:float,col:Color)->void:
	dst.draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(height)),col)
func text(line:String,x:float,y:float,width:float,pt:int,ink:Color=LIGHT,align:=0)->void:
	if line.is_empty():return
	line=line.replace("\n","   ").replace("−","-")
	var measure:=FONT.get_string_size(line,0,-1,pt).x
	if measure>width:
		if "   " in line:
			line=line.replace("   /   "," / ").replace("   ·   "," · ")
			measure=FONT.get_string_size(line,0,-1,pt).x
		pt=mini(pt,maxi(16,floori(width*pt/maxf(measure,1.))))
		while pt>16 and FONT.get_string_size(line,0,-1,pt).x>width:pt-=1
	if FONT.get_string_size(line,0,-1,pt).x>width+1.:
		overflow.append(line)
		while line.length()>2 and FONT.get_string_size(line+"...",0,-1,pt).x>width:line=line.left(-1)
		line+="..."
	min_pt=mini(min_pt,pt)
	dst.draw_string(FONT,Vector2(roundf(x),roundf(y)),line,align,width,pt,ink)
func split_lines(line:String,width:float,pt:int)->Array:
	var lines:=[]
	for chunk in line.split("\n"):
		var current:=""
		for token in chunk.split(" ",false):
			var joined:=current+" "+token if current!="" else token
			if current!="" and FONT.get_string_size(joined,0,-1,pt).x>width:
				lines.append(current)
				current=token
			else:current=joined
		if current!="":lines.append(current)
	return lines
func para(line:String,x:float,y:float,width:float,pt:int,ink:Color,n:int)->void:
	line=line.replace(" → ",L.t("ui62.to"))
	var rows:=split_lines(line,width,pt)
	while rows.size()>n and pt>16:
		pt-=1
		rows=split_lines(line,width,pt)
	if rows.size()>n:overflow.append(line)
	for j in mini(n,rows.size()):text(rows[j],x,y+j*(pt+3),width,pt,ink)

func pic(tex:Variant,x:float,y:float,w:float,ht:float,col:=Color.WHITE)->void:
	if tex is String:
		if tex=="":return
		var unit:=floorf(minf(6.,minf(w,ht)/11.))
		glyph(dst,tex,roundf(x+w*.5-unit*5.),roundf(y+ht*.5-unit*5.),unit,WARM if col==Color.WHITE else col)
	elif is_instance_valid(tex) and tex is Texture2D:
		var s:Vector2=tex.get_size()
		if s.x<1 or s.y<1:return
		var d:Vector2=(s*minf(w/s.x,ht/s.y)).round()
		dst.draw_texture_rect(tex,Rect2((Vector2(x+w*.5,y+ht*.5)-d*.5).round(),d),false,col)
func hit(cmd:String,n:int,x:float,y:float,w:float,ht:float)->void:
	hits.append({"cmd":cmd,"n":n,"rect":Rect2(x,y,w,ht)})
func key_name(id:String)->String:
	var pad=h.pad59
	var keys:={"accept":"Enter","back":"Esc","lang":"X","hidden":"X","socket":"1 / 2","group":"Tab","solo":"X","again":"R","start_test":"F5","resume":"Esc","leaveLab":"","tabs":"Q / E","delete":"Del","erase":"Del","start":"Enter","info":"","adjust":"<  >"}
	if h.pad:
		keys.merge({"accept":pad.south,"back":pad.east,"lang":pad.west,"hidden":pad.west,"socket":pad.word10(pad.first10)+" / "+pad.melee(),"group":"View","solo":pad.west,"again":pad.north,"start_test":"Start","resume":pad.east,"tabs":pad.left+" / "+pad.right,"delete":pad.west,"erase":pad.west,"start":"Start"},true)
	if id=="group" and not h.pad and not h.touch_active():return "C"
	if id=="leaveLab" and not h.touch_active():return "R3" if h.pad else "L"
	if h.touch_active():return ""
	return keys.get(id,"")
func button(id:String,name62:String,x:float,y:float,w:float,ht:float,active:=false,danger:=false)->void:
	var key:=key_name(id)
	var accent:=HOT if danger else WARM
	var fg:=BG if active else LIGHT
	box(x,y,w,ht,accent if active else RAISED)
	if active:box(x,y,w,3,LIGHT)
	if key!="":
		var kw:float=minf(w*.43,maxf(30.,FONT.get_string_size(key,0,-1,18).x+14.))
		box(x+9,y+ht*.5-15,kw,30,BG if active else EDGE)
		var xx:=x+9+kw*.5
		var yy:=y+ht*.5
		if key=="□":
			dst.draw_rect(Rect2(xx-7,yy-7,14,14),COOL,false,2.)
		elif key=="△":
			for j in 8:
				for side in [-1,1]:box(xx+j*side,yy-7+j*2,2,2,COOL)
			box(xx-7,yy+7,16,2,COOL)
		else:text(key,x+10,yy+6,kw-2,18,LIGHT if active else COOL,1)
		text(name62,x+kw+14,y+ht*.5+7,w-kw-20,21,fg,1)
	else:text(name62,x+6,y+ht*.5+7,w-12,22,fg,1)
	hit(id,0,x,y,w,ht)
func render(target:Object,menu:Control)->void:
	dst=target
	p=menu
	v=p.data
	h=p.h
	hits.clear()
	overflow.clear()
	min_pt=100
	box(0,0,1240,748,BG)
	if v.rows.is_empty():return
	var r:Dictionary=p.current()
	var hero:bool=v.style in ["home","modes"]
	if hero:illustrate(r)
	header(hero)
	list_rows()
	if not hero:
		box(627,154,590,472,PLATE)
		box(627,154,590,2,EDGE)
		match v.style:
			"actors":actors(r)
			"arena":arena(r)
			_:details(r)
	footer(r)
	if p.editing!="":keyboard()
	if not p.prompt.is_empty():modal()
	if p.message!="" and p.prompt.is_empty():
		box(23,628,1194,46,BG)
		box(23,628,6,46,HOT)
		para(p.message,41,647,1160,19,LIGHT,2)
	dst=null

func header(hero:bool)->void:
	var lab:bool=p.scope=="lab"
	var mark:="G L U T K E R N    /    7.1 TEST"
	if p.page=="boot":mark=L.t("ui62.archives")+"    /    7.1 TEST"
	elif p.page=="home" and v.title=="Glutkern":mark=L.t("ui62.main")+"    /    7.1 TEST"
	glyph(dst,"core",26,14,3,HOT)
	text(mark,69,36,490,19,WARM)
	var title:String=v.title.to_upper().replace("ß","SS")
	text(title,24,96 if hero else 82,577,62 if hero else 47,LIGHT)
	if not hero:
		if not v.tabs.is_empty():text(v.heading,600,49,613,23,COOL,2)
		if lab:
			text(v.summary if v.summary!="" else l("open"),602,80,610,19,DIM,2)
		else:
			if not v.tabs.is_empty():
				text("%02d   /   %02d"%[p.tab+1,v.tabs.size()],1055,77,158,17,DIM,2)
	else:
		text(v.heading,26,131,557,21,COOL)
	var n:int=v.tabs.size()
	if n:
		var w:=1194./n
		for i in n:
			var x:=23.+w*i
			var active:bool=i==p.tab
			box(x,94,w-4,48,RAISED if active else PLATE)
			if active:box(x,138,w-4,4,HOT)
			text(str(v.tabs[i]).to_upper(),x+6,125,w-16,22,LIGHT if active else DIM,1)
			hit("tab",i,x,94,w-4,48)
	elif not hero:
		text(v.heading if v.heading!="" else "GLUTKERN   /   7.1 TEST",27,132,1104,20,DIM)

func list_rows()->void:
	var count:int=v.rows.size()
	var width:=565. if v.style in ["home","modes"] else 579.
	var step:=minf(81.,476./minf(p.ROWS,count))
	var first:=154.
	if count>p.ROWS:
		box(611,first,4,472,EDGE)
		box(611,first+(472.-472.*p.ROWS/count)*p.top/(count-p.ROWS),4,472.*p.ROWS/count,WARM)
	for j in mini(p.ROWS,count-p.top):
		var i:int=p.top+j
		var r:Dictionary=v.rows[i]
		var y:=first+step*j
		var ht:=step-5.
		var mid:=y+ht*.5
		var focus:bool=p.row==i
		var locked:bool=r.locked
		var fg:=MUTED if locked else LIGHT
		var tint:=COOL if r.focus else DIM
		var ink:=WARM if focus else tint
		var bg:=Color("2d3539") if focus else PLATE
		if focus:
			bg=Color("4c3025").lerp(Color("392822"),smoothstep(0.,.26,p.since))
			if not locked:fg=LIGHT
		box(23,y,width,ht,bg)
		if focus:
			box(23,y,6,ht,HOT)
			box(29,y,2,ht,WARM)
			box(31,y,width-8,2,Color("b47141"))
			for q in 4:box(35+q*4,mid-7+q*2,4,16-q*4,WARM)
		elif r.focus:box(23,y,4,ht,COOL)
		var sprite:bool=r.art is Texture2D
		# Use the existing row width with the wider engine face. Hit areas stay fixed.
		var narrow52:bool=p.page=="draft" and r.edit
		var x:=(104. if sprite else 88.) if narrow52 else (134. if sprite else 106.)
		var art_width52:float=(46. if sprite else 30.) if narrow52 else (73. if sprite else 40.)
		pic(r.art,53,y+5,art_width52,ht-10,(Color("77818b") if locked else Color.WHITE) if sprite else (MUTED if locked else ink))
		var maxright:=23.+width-15.
		var valw:=0.
		if r.edit and not locked:
			valw=clampf(FONT.get_string_size(r.value,0,-1,20).x+18.,54.,188.)
			var end:=maxright+9.
			var key_width:=60. if h.touch_active() else 50.
			var start:=end-key_width*2.-valw
			for d in 2:
				var pos:=start if d==0 else end-key_width
				box(pos,y+5,key_width,ht-10,EDGE if not focus else Color("71402a"))
				text("-" if d==0 else "+",pos,mid+10,key_width,31,LIGHT,1)
				hit("minus" if d==0 else "plus",i,pos,y,key_width,ht)
			text(r.value,start+key_width+2.,mid+7,valw-4,21,ink,1)
			maxright=start-10.
		elif r.value!="":
			valw=clampf(FONT.get_string_size(r.value,0,-1,20).x+6.,34.,187.)
			text(r.value,maxright-valw,mid+7,valw,20,MUTED if locked else ink,2)
			maxright-=valw+12.
		var small:bool=r.small!=""
		var name62:String=r.label.to_upper() if v.style=="home" else r.label
		text(name62,x,mid+(-2. if small else 9.),maxright-x,26 if small else 27,fg)
		if small:text(r.small,x,mid+20,width+7-x if not r.edit else maxright-x,18,MUTED if locked else tint)
		hit("row",i,23,y,width,ht)
	if count>p.ROWS:
		text("%02d   /   %02d"%[p.row+1,count],23,650,160,17,DIM)
		if h.touch_active():
			button("page_up",L.t("ui62.up"),346,630,121,41)
			button("page_down",L.t("ui62.down"),474,630,125,41)
		else:
			var hint:=L.t("ui62.page")
			var item:Dictionary=p.current()
			if item.id=="config":hint=L.t("ui62.value") if item.arg[1] else ("± 1000" if item.arg[0]=="seed" else "± 10")
			text(hint+"    "+(h.pad59.aim+" / "+h.pad59.fire if h.pad else "PgUp / PgDn"),260,650,339,17,DIM,2)

func illustrate(r:Dictionary)->void:
	var kind:int=0 if p.boot else v.current()
	if r.id=="mode":kind=r.arg
	elif r.id=="lab":kind=5
	if not skies.has(kind):skies[kind]=skyline(kind)
	dst.draw_texture_rect(skies[kind],Rect2(588,50,640,376),false,Color.WHITE)
	if not p.boot:
		var name62:String=["CYBR","BOS2","HUNT","SPID","SKEL","WARD"][kind]
		var tex:=h.bench.portrait(name62) as Texture2D
		if tex:
			var high:=minf(235.,320.*tex.get_height()/tex.get_width())
			pic(tex,760,352-high+roundf(sin(p.age*1.6)),356,high)
	else:pic("core",837,189,150,110,COOL)
	for i in 43:
		var x:=622.+fposmod(67.7*i+p.age*(4+i%5),559.)
		var y:=370.-fposmod(i*43.3+p.age*(9+i%13),278.)
		box(x,y,1+i%3,2+i%4,Color(WARM,.42+.3*sin(i+p.age)))
	var title:String=r.label
	var desc:String=r.note
	if p.page=="home" and not h.victory and r.id in ["play","new","retry"]:
		title=v.mode_name(kind)
		desc=v.where()
	if p.page=="dead":title=v.heading
	text(title.to_upper(),647,459,541,40,LIGHT)
	box(649,476,61,4,HOT)
	para(desc,649,512,538,25,DIM,3)
	if p.page=="modes" and r.id=="mode":
		var keys:=[L.t("ui62.40_stages_full_loadout"),L.t("ui62.5_biomes_permanent_pickups"),L.t("ui62.roguelike_no_saves"),L.t("ui62.32_maps_independent_save"),L.t("ui62.two_routes_personal_best")]
		text(keys[kind],649,596,542,21,COOL)
	if not p.boot and p.page=="home" and h.victory:
		text(v.summary,649,599,546,20,WARM)
		text(L.t("title.04")%[int(h.fight.elapsed/60.),int(h.fight.elapsed)%60,h.badges]+("   /   "+L.t("title.05") if h.was_record else ""),649,625,550,19,COOL)
	elif p.page=="home" and not p.boot:
		var line:="%d / %d "%[h.fight.hp,h.story.life()]+l("hp")+"    ·    %d / %d "%[h.fight.armor,h.story.shield()]+l("armor")
		if h.endless.enabled:line+="   /   "+str(h.endless.bought)+L.t("menu.loot")
		elif h.best>0.:line+="    /    "+L.t("title.17")%[int(h.best/60.),int(h.best)%60]
		text(line,649,609,541,21,COOL)
	elif kind==4 and p.page!="modes" and h.rail46.best>=0:text(L.t("rail.best")%h.rail46.best,649,609,540,21,COOL)
	elif v.summary!="":text(v.summary,649,615,541,20,COOL)

func details(r:Dictionary)->void:
	var a:Array=r.details
	var detailed:=not a.is_empty()
	var big:=not detailed and r.art is Texture2D
	var fg:=MUTED if r.locked else WARM
	var label:String=r.status if r.status!="" else r.value
	var left:=773. if r.art is Texture2D else 735.
	pic(r.art,649,176,left-662.,73.,Color("83949f") if r.locked else Color.WHITE)
	text(r.label,left,204,1195-left,32,LIGHT)
	text(label,left,237,1196-left,21,COOL if r.focus else fg)
	box(653,263,537,2,EDGE)
	para(r.note,654,295,536,21 if detailed else 25,LIGHT,2 if detailed else 5)
	if not detailed:
		if big:pic(r.art,772,406,296,145)
		if r.hint!="":text(r.hint,655,591,526,22,fg)
		return
	var dy:=minf(90.,283./a.size())
	for i in a.size():
		var entry:Array=a[i]
		var y:=335.+dy*i
		var on:bool=entry[2]
		var color:=COOL if on else MUTED
		var x:=731. if entry[3] is Texture2D else 692.
		if entry[3] is Texture2D:pic(entry[3],641,y+7,80,41,Color.WHITE if on else Color("798998"))
		else:pic(entry[3],646,y+3,36,39,color)
		if entry[0]!="":
			text(entry[0],x,y+20,1158-x,21,color)
			pic("ok" if on else "lock",1160,y,26,26,color)
		if a.size()==6:
			text(entry[1],x,y+40,1182-x,17,LIGHT if on else DIM)
			continue
		var max_lines:=2 if dy<84. else 3
		para(entry[1],x,y+(42 if entry[0]!="" else 23),1182-x,18 if a.size()>=4 else 19,LIGHT if on else DIM,max_lines)

func actors(r:Dictionary)->void:
	var live:bool=h.bench.active and p.tab==0
	var total:int=h.bench.live_count() if live else h.bench.cfg.count(h.bench.cfg.draft)
	var large:bool=v.lineup.size()>6
	var tex:Variant=r.art
	var ht:=122. if large else 178.
	if tex is Texture2D:pic(tex,651,170,170,ht)
	else:pic(tex,658,176,160,ht,COOL)
	text(r.label,837,202,350,31)
	text(l("group"+str(p.group)),837,234,345,22,WARM)
	var hint:=L.t("ui62.left_removes_right_adds")
	if r.id not in ["enemy","live"]:hint=r.note
	para(hint,837,267,350,20,DIM,2)
	var y:=331. if large else 377.
	box(648,y-26,548,42,RAISED)
	text(L.t("ui62.on_the_field") if live else L.t("ui62.starting_lineup"),660,y+2,395,22,COOL)
	text("%d / %d"%[total,h.bench.cfg.LIMIT],1060,y+2,122,22,WARM,2)
	if total==0:para(L.t("ui62.choose_an_enemy_on_the"),658,y+65,495,22,DIM,3)
	for i:int in v.lineup.size():
		var member:Array=v.lineup[i]
		var cols:=6 if large else 2
		var cell:=54. if large else 70.
		var w:=546./cols
		var x:=649.+(i%cols)*w
		var top:=y+21+(i/cols)*cell
		box(x,top,w-4,cell-4,EDGE if member[3]==r.arg else BG)
		pic(member[2],x+4,top+4,46,cell-12)
		if not large:text(member[0],x+55,top+cell*.5+5,w-102,20)
		text("×"+str(member[1]),x+w-48,top+cell*.5+5,37,19,WARM,2)
		hit("member",i,x,top,w-4,cell-4)
func arena(r:Dictionary)->void:
	var id:int=r.arg
	text(r.label,655,199,525,33)
	para(r.note,656,232,534,22,DIM,2)
	box(761,283,320,320,BG)
	for j in 17:
		box(766+j*19,290,1,304,PLATE)
		box(766,290+j*19,304,1,PLATE)
	match id:
		0:
			for ring:int in [34,67,103,135]:
				for i in 84:
					var v2:=Vector2(920,442)+Vector2.from_angle(i*TAU/84.)*ring
					box(v2.x,v2.y,3,3,WARM if i%7==0 else EDGE)
		1:
			for side in [-1,1]:
				for z in [-1,1]:
					box(906+side*64,417+z*43,29,50,EDGE)
					box(906+side*64,417+z*43,29,4,HOT)
				box(906+side*21,432-side*94,29,20,WARM)
		2:
			box(832,291,178,78,EDGE)
			for side in [-1,1]:
				box(902+side*62,369,39,80,WARM)
				box(901+side*124,375,40,81,EDGE)
				box(901+side*124,456,40,55,WARM)
				box(908+side*48,496,27,27,COOL)
				for k in 6:box(902+side*62,376+k*13,39,2,BG)
	glyph(dst,"core",909,527,2,COOL)

func footer(r:Dictionary)->void:
	if not h.touch_active():box(23,660,1194,2,EDGE)
	var links:=[]
	var close_label:=L.t("menu.back")
	if p.page=="home" and (not h.playing or h.victory or h.fight.ended<0):close_label=L.t("menu.end") if not h.compact_ui else ""
	if p.page=="lab":close_label=l("continue") if h.bench.active and h.fight.ended==0 else l("exit")
	if p.page=="boot":close_label=L.t("menu.end")
	if p.page=="dead":close_label=l("open") if h.bench.active else L.t("ui62.menu")
	if close_label!="":links.append(["back",close_label])
	if p.scope=="lab":
		for a in v.actions:
			if a[0]=="solo" and r.id!="enemy":continue
			links.append(a)
		if r.id=="preset" and r.arg is String:links.append(["delete",l("delete")])
		if h.bench.active:links.append(["leaveLab",l("end")])
		links.append(["start_test",l("start")])
	else:
		links.append_array(v.actions)
		if r.edit and not r.locked and not h.touch_active():links.append(["adjust",L.t("ui62.value")])
		if not r.locked and r.id not in ["info","credits"]:
			var hint:String=r.hint if r.hint!="" and not r.edit else L.t("ui62.select")
			if r.edit:hint=L.t("ui62.input") if (r.id in ["width","trial_seed"] or (r.id=="config" and r.arg[0]=="seed")) else L.t("ui62.change")
			if r.id in ["play","new","retry"]:hint=r.label
			links.append(["accept",hint])
	if links.is_empty():return
	var w:=minf(254.,1200./links.size())
	for i in links.size():
		var a:Array=links[i]
		var hot:bool=a[0] in ["start_test","accept"]
		var x:=1217.-w+7. if hot else 23.+w*i
		button(a[0],a[1],x,676,w-7,57,hot)

func veil()->void:
	box(0,0,1240,748,Color("020408ef"))
	hits.clear()
func modal()->void:
	veil()
	box(276,214,688,320,PLATE)
	box(276,214,688,5,HOT)
	text(L.t("ui62.confirm").to_upper(),309,277,612,38,WARM)
	para(p.prompt.text,310,329,615,27,LIGHT,3)
	button("no",L.t("ui62.cancel"),309,435,299,65,not p.confirm)
	button("yes",L.t("ui62.confirm"),621,435,309,65,p.confirm,true)
	if not h.touch_active():text(L.t("ui62.pad_hint")%[h.pad59.south,h.pad59.east] if h.pad else L.t("ui62.key_hint"),275,574,690,20,DIM,1)
func keyboard()->void:
	veil()
	var name62:bool=p.editing=="name"
	var chars:String=p.characters()
	var cols:=9 if name62 else 3
	var left:=225. if name62 else 411.
	var width:=790. if name62 else 418.
	var title:String=l("save") if name62 else (l("seed") if p.editing=="seed" else "320 – 7680 px")
	text(title,left,91,width,34,WARM)
	box(left,119,width,72,RAISED)
	text(p.typing+"_",left+21,167,width-42,30,LIGHT)
	for i in chars.length()+2:
		var ch:String=chars[i] if i<chars.length() else ("<" if i==chars.length() else "OK")
		if ch==" ":ch="___"
		var w:=width/cols
		var x:=left+(i%cols)*w
		var y:=208.+(i/cols)*76.
		box(x,y,w-6,70,WARM if p.index==i else RAISED)
		text(ch,x+4,y+44,w-14,29,BG if p.index==i else LIGHT,1)
		hit("letter",i,x,y,w-6,70)
	button("back",L.t("menu.back"),229,664,240,54)
	button("erase",L.t("ui62.erase"),480,664,263,54)
	button("start",l("saveNow") if name62 else L.t("settings.apply"),754,664,257,54,true)

