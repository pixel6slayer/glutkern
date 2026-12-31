extends RefCounted
const Lex=preload("res://i18n/lex.gd")
# New side operation uses the suspended single-map session, not a save-map ID.
const PACKS=[
	["TROO SPOS MEZB HEAD POSS","SKEL SARG GRGL TROO SPOS","BSPI SKEL HEAD SPOS TROO"],
	["WHIP MEZB SKEL SPOS SARG","WARD PROW TROO HEAD POSS","HUNT SKEL PROW SPOS TROO"],
	["FATT GRGL BSPI POSS TROO","BOSS SARG SKEL HEAD MEZB","CYMA WHIP HEAD TROO SPOS"],
	["DRON BSPI CANT MEZB POSS","HUNT HEAD SKEL PROW SPOS","VIGI DRON SARG MEZB TROO"],
	["IRON GRGL FATT TROO POSS","VILE SKEL HEAD SPOS TROO","CYBR DRON SKEL TROO POSS"]]
var h:Node
var button:Button
var active:=false
var sector:=0
var branch:=0
var cleared:=0
var path:Array[int]=[]
var total:=0
const RECORD="user://rail46.cfg"
var reel:Control
var best:=-1
var seeds:=0

func install(host:Node)->void:
	h=host
	var cfg:=ConfigFile.new()
	if cfg.load(RECORD)==OK:best=clampi(int(cfg.get_value("rail","seed",-1)),-1,12)
	button=h.make_button("@rail.title",Color("60341d"))
	h.title.add_child(button)
	button.add_theme_font_size_override("font_size",22)
	button.add_theme_stylebox_override("normal",h.skin(Color("482318"),Color("f39647"),10))
	button.pressed.connect(begin)
	button.focus_neighbor_bottom=button.get_path_to(h.modes[1])
	for tab:Button in h.modes:tab.focus_neighbor_top=tab.get_path_to(button)
	h.title.resized.connect(position)
	h.menu.visibility_changed.connect(refresh)
	position()
	refresh()

func position()->void:
	var rect:Rect2=h.mobile_safe_rect(h.title.size)
	button.position=Vector2(rect.position.x+rect.size.x*.065+343.,rect.get_center().y-274.)
	button.size=Vector2(208.,59.)

func refresh()->void:
	if not is_instance_valid(button):return
	button.visible=not (h.practice or h.endless.enabled or h.second.active or not h.menu.visible)
	position()

func begin()->void:
	if not h.inspect_open or h.practice or h.endless.enabled or h.stage_switching or h.second.active:return
	active=true
	sector=0
	branch=0
	path.clear()
	total=0
	cleared=0
	seeds=0
	h.practice_map(4,0)
	film(false)

func stop()->void:
	active=false

func label()->String:return Lex.t("rail.section%d"%sector)
func caption()->String:return Lex.t("rail.title")+"   /   %02d   ·   "%(path.size()+1)+label()
func gate(side:float)->String:
	if sector==0:return "rail.a" if side<0 else "rail.b"
	return "rail.end" if sector==4 else "rail.next"

func build()->Node3D:
	h.fixed.select(0,false,[0,100,103,200,22][sector])
	h.fixed.waves=[]
	for pack:String in PACKS[sector]:h.fixed.waves.append(Array(pack.split(" ")))
	return preload("res://rail/train.gd").new(self)

func entered()->void:
	var c:Node=h.fight
	c.armor=25
	c.bfg_cells=int(sector==4)+int(branch==2 and sector>2)
	if branch==1 and sector>2:c.armor=75
	c.say(caption(),2.5)

func finish()->void:
	if h.fight.ended!=1 or not h.door_open:
		h.stage_switching=false
		return
	seeds+=h.arch.relay.saved
	path.append(sector)
	total+=h.fight.kills
	cleared+=int(h.fight.field.bonus)
	if sector==4:
		h.stage_switching=false
		film(true)
		return
	if sector==0:
		branch=1 if h.player.position.x<0. else 2
		sector=branch
	elif sector<3:sector=3
	else:sector=4
	h.change_stage(4)
	film(false)

func film(outro:bool)->void:
	reel=preload("res://rail/frames.gd").new()
	reel.show_reel(self,outro)
func complete()->void:
	var new_record:=seeds>best
	if new_record:
		var cfg:=ConfigFile.new()
		cfg.set_value("rail","seed",seeds)
		if cfg.save(RECORD)==OK:best=seeds
		else:new_record=false
	h.return_campaign()
	h.menu_status.text=Lex.t("rail.result")%[total,cleared]+"\n"+Lex.t("rail.stow")%seeds+("    /    "+Lex.t("rail.record") if new_record else "")
	h.bench.panel.notify(h.menu_status.text)

# Keep the two exits in the same visual order as the physical doors. The
# top-left cargo readout occupies the first 251 pixels of the safe area.
func fork_rect(l:float,t0:float,w:float)->Rect2:
	var width:=minf(704.,w-l-544.)
	return Rect2((l+w-width)*.5,t0+72.,width,64.)

func choice(s:Control,l:float,t0:float,w:float)->void:
	var rect:=fork_rect(l,t0,w)
	var x:=rect.get_center().x
	var width:=rect.size.x
	var title:=Lex.t("rail.branch")
	s.draw_rect(rect,Color("07141ef0"))
	s.txt(title,x,rect.position.y+23.,s.fit(title,19,width-22.),Color("fff1d2"),1)
	for side in [-1,1]:
		var entry:=Lex.t("rail.left" if side<0 else "rail.right")
		var tint:=Color("82ffbe") if side<0 else Color("ffc073")
		var axis:float=x+side*width*.25
		s.txt(entry,axis,rect.position.y+51.,s.fit(entry,20,width*.5-20.),tint,1)
		s.draw_rect(Rect2(axis-width*.25+4.,rect.end.y-4.,width*.5-8.,3.),tint)

func telemetry(s:Control,l:float,t0:float,w:float)->void:
	var event=h.arch.relay
	var top:=t0+116.
	var p:=Vector2(l+36.,top)
	var x:float=s.size.x*.5
	var ink:=Color("09131cdd")
	var green:=Color("82ffbe")
	var flame:=Color("ff9c4c")
	s.draw_rect(Rect2(p.x-6.,p.y-21.,221.,44.),ink)
	s.txt(Lex.t("rail.stow")%(seeds+event.saved),p.x,p.y-2.,16,green)
	for j in 12:s.draw_rect(Rect2(p.x+17.*j,p.y+5.,14.,8.),green if j<seeds+event.saved else Color("39505a"))
	if event.active:
		var at:Vector3=event.pos+Vector3.UP*2.35
		var distance:float=h.player.position.distance_to(event.pos)
		var dot:Vector2=h.eye.unproject_position(at)
		if h.eye.is_position_behind(at):dot.x=w-91. if h.player.to_local(at).x>0 else l+91.
		var xx:=clampf(dot.x,l+107.,w-107.)
		var yy:=clampf(dot.y-27.,top+68.,s.size.y-208.)
		if absf(xx-x)<115. and absf(yy-s.size.y*.5)<96.:yy=s.size.y*.5-119.
		var note:=Lex.t("rail.pad")%ceili(distance) if distance>2.15 else Lex.t("rail.hold")
		s.draw_rect(Rect2(xx-96,yy-19,192,29),ink)
		s.txt(note,xx,yy,s.fit(note,17,182.),green,1)
		s.draw_rect(Rect2(xx-96,yy+7,192.*event.charge/event.HOLD,3.),green)
	if event.gun and not event.gun.wreck and h.fight.ended==0:
		var danger:bool=event.gun.shot>0.
		var target:Vector3=event.gun.drum.global_position
		var behind:bool=h.eye.is_position_behind(target)
		var barrel:Vector2=h.eye.unproject_position(target)
		if not behind and barrel.x>l+40. and barrel.x<w-40. and barrel.y>top and barrel.y<s.size.y-140.:
			s.draw_arc(barrel,22.,.2,TAU-.2,12,flame,2.)
		if danger:
			var msg:=Lex.t("rail.alarm")
			s.draw_rect(Rect2(x-223.,top+9.,446.,34.),ink)
			s.txt(msg,x,top+32.,s.fit(msg,18,430.),flame,1)
			s.draw_rect(Rect2(x-223.,top+42.,446.*event.gun.shot/event.gun.ARM,3.),flame)
