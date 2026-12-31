extends RefCounted
const Lex=preload("res://i18n/lex.gd")
const SLICE=preload("res://shield/shield_front.png")
const BACK=preload("res://shield/shield_pickup_angle.png")
const ICE=Color("78eaff")
const GREEN=Color("89ffc2")
const WARM=Color("ffb564")
const LOW=Color("ef7956")
const STEEL=Color("9fb1bf")

static func action(c:Node,i:int)->Dictionary:
	var h:Node=c.h
	var g=c.saw
	var disc=g.flight
	var locked:bool=c.bfg_time>=0. or c.melee.active() or h.ledge.active or c.ended!=0
	var key:String=(h.pad59.left if h.pad else "G") if i==2 else (h.pad59.aim if h.pad else Lex.t("saw.rmb"))
	if h.touch_active():key=""
	var ready:bool=g.ready() and not locked
	var remaining:float=maxf(g.broken,disc.delay if i==2 else 0.)
	var title:=Lex.t("saw.throw" if i==2 else "saw.guard")
	if i==2:
		ready=ready and remaining==0.
		if g.away:title=Lex.t("saw.back" if disc.phase==disc.BACK else "saw.out")
	elif g.broken>0.:title=Lex.t("saw.hot")
	elif g.parry>0.:title=Lex.t("saw.parry")
	elif g.held:title=Lex.t("saw.hold")
	if i==2 and disc.phase==disc.BITE:
		ready=c.ended==0
		title=Lex.t("saw.recall")
	var charge:float=float(ready) if i==2 else g.capacity/g.CAP
	if g.broken>0. and i==3:charge=1.-g.broken/g.REPAIR
	return {"state":2 if ready else (1 if remaining>0. else 0),"time":ceili(remaining),"amount":clampf(charge,0.,1.),"key":key,"title":title,"left":remaining}

static func draw(s:Control,i:int,at:Vector2,spec:Dictionary)->void:
	var g=s.c.saw
	var side:=at-Vector2(50,42)
	var x:=side.x
	var y:=side.y
	var tint:=ICE if i==2 else (GREEN if g.parry>0. or g.flash>0. else WARM)
	if spec.state!=2:tint=LOW if g.broken>0. else STEEL
	s.frame_panel(x+1,y,96.,84.,tint,i==3)
	s.draw_texture_rect(SLICE if i==2 else BACK,Rect2(x+11,y+4,33,33),false,Color.WHITE if spec.state==2 else STEEL)
	if spec.key!="":s.txt(spec.key,x+71,y+27,s.fit(spec.key,18,40.),tint,1)
	elif i==2:s.draw_polyline(PackedVector2Array([side+Vector2(61,14),side+Vector2(76,21),side+Vector2(61,28)]),tint,3.)
	else:s.draw_line(side+Vector2(67,12),side+Vector2(67,30),tint,6.)
	s.txt(spec.title,x+50,y+54,s.fit(spec.title,17,90.),s.SALT,1)
	if spec.left>0.:
		s.bar(x+9,y+68,35.,spec.amount,tint,4)
		var time:="%.1f"%maxf(.1,spec.left)
		if Lex.language=="de":time=time.replace(".",",")
		s.txt(time+" s",x+68,y+76,14,tint,1)
	elif i==3 and g.away:s.txt(Lex.t("saw.wait"),x+50,y+74,14,STEEL,1)
	elif spec.state==0:s.txt("—",x+50,y+75,15,STEEL,1)
	else:s.bar(x+9,y+67,80.,spec.amount,tint,8)

static func mode(s:Control,w:float,y:float)->void:
	var g=s.c.saw
	if not g.owned:return
	var h:Node=s.c.h
	var key:="" if h.touch_active() else ("L3   " if h.pad else "M   ")
	var label:=key+Lex.t("saw.on" if g.active else "saw.off")
	var ink:=ICE if g.active else WARM
	if not g.active and g.away:label+="   ·   "+Lex.t("saw.out")
	elif g.broken>0.:
		label+="   ·   "+Lex.t("saw.hot")
		ink=LOW
	s.strip(w-328.,y-28.,298.,24.,Color("080f17b8"))
	s.strip(w-328.,y-28.,4.,24.,ink)
	s.txt(label,w-177.,y-10.,s.fit(label,16,277.),ink,1)
