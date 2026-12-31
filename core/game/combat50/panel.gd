extends RefCounted
const Lex=preload("res://i18n/lex.gd")
const Loot=preload("res://i18n/rewards.gd")
var opened:=false
var cursor:=0
var socket57:=0
var mouse:=Input.MOUSE_MODE_VISIBLE

func close(c:Node)->void:
	if not opened:return
	opened=false
	if Input.mouse_mode!=mouse:Input.mouse_mode=mouse
	if is_instance_valid(c.h.touch_ui):
		c.h.touch_ui.clear()
		c.h.touch_ui.visible=c.h.touch_active()
	c.screen.queue_redraw()
	c.arsenal.interrupt(true)

func show(c:Node)->void:
	var h:Node=c.h
	if opened or h.inspect_open or h.lab.active or h.stage_switching or h.wheel or h.ledge.active or h.transit.active or c.moves.active() or c.melee.active() or c.ended!=0 or c.bfg_time>=0.:return
	opened=true
	socket57=0
	cursor=maxi(0,c.kit50.rune) if c.saw.owned else c.kit50.primary10()+3
	mouse=Input.mouse_mode
	if not h.touch_active():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	h.clear_pad_gesture()
	c.arsenal.interrupt(true)
	c.saw.lower()
	c.requests.clear()
	c.pad_melee_requested=false
	c.glory_requested=false
	c.fired=false
	c.alt=false
	if is_instance_valid(h.touch_ui):
		h.touch_ui.clear()
		h.touch_ui.hide()
	c.screen.queue_redraw()

func select(c:Node)->void:
	if c.kit50.select(c,cursor,socket57):
		c.beep("sh48_equip")
		remember10(c)
		if c.h.second.active:c.h.second.write()
		elif not c.h.checkpoint.is_empty():c.h.save_run()
	else:c.beep("NOWAY")

func remember10(c:Node)->void:
	if c.h.bench.active:return
	if c.h.checkpoint.is_empty() and not c.kit50.first_entry10.is_empty():
		c.h.checkpoint=c.kit50.first_entry10.duplicate(true)
	# Save the choice with this entry without refreshing the stored timers.
	var old:Variant=c.h.checkpoint.get("combat50",[])
	var value:Array=c.kit50.state()
	if not c.kit50.at_entry.is_empty():value[4]=c.kit50.at_entry.duplicate(true)
	if old is Array and old.size() in [4,5]:
		if old.size()==5 and old[4] is Dictionary and old[4].get("v",0) in [55,57]:value[4]=old[4].duplicate(true)
		value[2]=old[2]
		value[3]=old[3]
	value[4].v=57
	value[4].rune_seen10=c.kit50.rune_seen10
	value[4].assigned10=c.kit50.assigned10
	value[4].slots=c.kit50.slots.duplicate()
	value[4].last=c.kit50.last57
	value[1]=c.kit50.path
	if not c.h.checkpoint.is_empty():c.h.checkpoint.combat50=value

func event(c:Node,e:InputEvent)->bool:
	var keyboard:bool=e is InputEventKey and e.pressed and not e.echo
	var joy:bool=e is InputEventJoypadButton and e.pressed
	if not opened:
		if (keyboard and e.keycode==KEY_K) or (joy and e.button_index==JOY_BUTTON_DPAD_DOWN):
			show(c)
			return opened
		return false
	if is_instance_valid(c.h.bench.panel):return c.h.bench.panel.route(e)
	return false

func condition(c:Node)->String:
	var k=c.kit50
	var r=k.runes
	if k.rune<0:return ""
	if r.left>0.:
		var time:="%.1f"%maxf(.1,r.left)
		return (time.replace(".",",") if Lex.language=="de" else time)+" s"
	if not c.saw.active:return Lex.t("kit.idle")
	if c.saw.broken>0.:return Lex.t("saw.hot")
	if c.saw.away:return Lex.t("saw.out")
	if r.pending==k.rune:return Lex.t("kit.wait")
	if r.empty>0.:return Lex.t("kit.none")
	return Lex.t("kit.ready")

func status(s:Control)->void:
	var c:Node=s.c
	var h:Node=c.h
	if h.lab.active or h.transit.active or c.ended!=0:return
	var k=c.kit50
	if k.path==0:return
	var safe:Rect2=h.mobile_safe_rect(s.size)
	var compact:bool=h.touch_active() or h.rail46.active
	var u:=minf(safe.size.y/720.,safe.size.x/1250.)
	var y:=safe.position.y+82.
	var x:=safe.position.x+(305.*u if h.touch_active() and u<.84 else 43.)
	var pad_hint:bool=h.pad and not h.touch_active()
	var title:=("K  " if not h.pad and not h.touch_active() else "")+Lex.t("kit.title")
	var style:String=(Lex.t("kit.short"+str(k.slots[0])) if k.slots[0]>0 else "Glory Kill")+"  /  "+(Lex.t("kit.short"+str(k.slots[1])) if k.slots[1]>0 else "—")
	var room:=minf(385.,safe.size.x*.305)
	var label:String=(title+"   /   " if not compact else ("" if h.pad or h.touch_active() else "K  "))+style
	var runes=k.runes
	if k.path==3 and k.tier>=3 and k.limit>0. and not k.bonus():
		var wait52:="%.1f"%maxf(.1,k.limit)
		if Lex.language=="de":wait52=wait52.replace(".",",")
		label=Lex.t("kit.short3")+"   /   "+Loot.name_for("b33")+"  "+wait52+" s"
	var indent:=19. if pad_hint else 0.
	if pad_hint:
		var at:=Vector2(x+7.,y-6.)
		s.draw_line(at-Vector2(0,7),at+Vector2(0,5),s.GOLD,2.)
		s.draw_polyline(PackedVector2Array([at+Vector2(-5,0),at+Vector2(0,5),at+Vector2(5,0)]),s.GOLD,2.)
	s.txt(label,x+indent,y,s.fit(label,15,room-indent),s.GOLD)
	if c.saw.owned:
		y+=21.
		var rune:String=Loot.name_for(k.ROWS[k.rune]) if k.rune>=0 else Lex.t("kit.no_rune")
		if k.rune>=0:rune+=[""," I"," II"," III"][k.rune_rank(c,k.rune)]
		var info:=rune+"   "+condition(c)
		var ink:Color=s.SALT
		if k.rune>=0 and c.saw.ready():
			ink=k.TINT[k.rune] if runes.left<=0. else s.BLUE
		s.txt(info,x,y,s.fit(info,16,room),ink)
		if k.rune>=0 and runes.left>0. and runes.duration>0.:
			s.bar(x,y+4.,minf(room,176.),1.-runes.left/runes.duration,s.BLUE,12)
		if runes.flash>0. and runes.recent>=0:
			var burst:Color=k.TINT[runes.recent]
			burst.a=minf(1.,runes.flash*6.)
			var echo:String=Loot.name_for(k.ROWS[runes.recent])
			s.txt(echo,s.size.x*.5,s.size.y*.5+(107. if c.counter56.flash>0. else 91.),19,burst,1)
	if k.path<=0:return
	var center:=s.size*.5
	var scale:=clampf(u,.68,1.3)
	var color:Color=c.counter56.MINT if c.counter56.flash>.27 else k.TINT[k.path+3]
	var note:=""
	var timer:=0.
	if k.bonus():
		note=Loot.name_for("b33")+"  +1"
		timer=k.riposte/k.RIPOSTE_WINDOW
	elif k.path==1 and k.encore>0.:
		note=Loot.name_for("b14")+"  IV"
		timer=k.encore/k.ENCORE_WINDOW
	elif k.empty>0.:note=Lex.t("kit.empty")
	elif c.melee.chain>0:
		note="×"+str(c.melee.chain)
		timer=c.melee.chain_left/(.9 if k.path==1 else 1.08)
	elif k.gain>0.:note=Lex.t("kit.plus")
	for slot in 2:
		var w:int=k.slots[slot]
		if w<=0:continue
		var hot:bool=k.glow57[w]>0.
		var hue:Color=c.counter56.MINT if hot else k.TINT[w+3]
		var side:=(-1. if slot==0 else 1.) if 0 not in k.slots else 0.
		var anchor:=center+Vector2(45.*side,35.)*scale
		var width:float=k.CAP[w]*16.
		var tag:String=str(slot+1) if h.touch_active() else ([h.pad59.first10,h.pad59.second10][slot] if h.pad else h.pad59.keys10[slot])
		var base:=anchor-Vector2((width-20.)*.5,0.)*scale
		h.pad59.draw(s,tag,base.x-14.*scale,base.y+8.*scale,roundi(13.*scale),hue)
		for i in int(k.CAP[w]):
			var p:=base+Vector2(i*16.,0.)*scale
			s.draw_rect(Rect2(p-Vector2.ONE*scale,Vector2(16,8)*scale),Color("070e16d8"))
			var f:=clampf(k.stock[w]-i,0.,1.)
			if f>0.:s.draw_rect(Rect2(p,Vector2(14*f,6)*scale),hue if f>=1. else Color(hue,.65))
		if hot:s.draw_rect(Rect2(base-Vector2(2,2)*scale,Vector2(width+2.,10.)*scale),Color(hue,minf(1.,k.glow57[w]*5.)),1.)
	if timer>0.:s.draw_rect(Rect2(center+Vector2(-30,44)*scale,Vector2(60.*timer,2)*scale),color)
	if k.loot_flash>0.:s.txt(Lex.t("kit.ammo"),center.x+139.*scale,center.y+41.*scale,roundi(14.*scale),Color(s.GOLD,minf(1.,k.loot_flash*7.)),1)
	if note!="" and c.counter56.flash<=0.:s.txt(note,center.x,center.y+63.*scale,roundi(16.*scale),color,1)
