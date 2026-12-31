extends Control
const Lex=preload("res://i18n/lex.gd")
var c:Node
const Panel48=preload("res://shield/panel.gd")
const Inst=preload("res://instruments.gd")
const FONT=preload("res://core52.tres")
const T62=preload("res://ui62/theme.gd")
const SALT=T62.LIGHT
const RED=Color("ff603e")
const BLUE=Color("71ecff")
const GOLD=T62.WARM
const ARMOR=Color("92e577")
const INK=Color("081118dc")
# Dedicated controls keep the melee rig's visibility, pulse and scale independent.
var pull_pose:=preload("res://strike.gd").new()
var pull_arms:Array[TextureRect]=[]
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in 2:
		var arm:=TextureRect.new()
		arm.mouse_filter=MOUSE_FILTER_IGNORE
		arm.show_behind_parent=true
		arm.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		arm.stretch_mode=TextureRect.STRETCH_SCALE
		arm.texture_filter=TEXTURE_FILTER_NEAREST
		arm.material=ShaderMaterial.new()
		arm.material.shader=preload("res://bluedsteel.gdshader")
		arm.hide()
		add_child(arm)
		pull_arms.append(arm)

func txt(t:String,x:float,y:float,pt:int,col:Color=SALT,align:int=0) -> void:
	var a:=Vector2(x-FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align*.5,y)
	draw_string_outline(FONT,a,t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color("060912ab"))
	draw_string(FONT,a,t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)
func strip(x:float,y:float,w:float,ht:float,col:Color) -> void:
	if w<.10 or ht<.10 or not is_finite(w+ht):return
	draw_colored_polygon(PackedVector2Array([Vector2(x+ht*.21,y),Vector2(x+w+ht*.21,y),Vector2(x+w,y+ht),Vector2(x,y+ht)]),col)
func bar(x:float,y:float,w:float,value:float,col:Color,n:int=10) -> void:
	for j in range(n):
		strip(x+j*w/n,y,w/n-3,7,Color("243440"))
		var pct:=clampf(value*n-j,0.,1.)
		if pct>.01:strip(x+j*w/n,y,(w/n-3)*pct,7,col)
func _draw() -> void:
	for arm in pull_arms:arm.hide()
	if not is_instance_valid(c.moves):return
	var m:=size*.5
	var w:=size.x
	var y:=size.y
	var h:Node=c.h
	if c.kit50.menu.opened:
		return
	if c.ended<0:
		if is_instance_valid(h.bench.panel):return
		draw_rect(Rect2(Vector2.ZERO,size),Color("170509bc"))
		txt(Lex.t("hud.00") if h.endless.enabled else Lex.t("hud.01"),m.x,m.y,90,RED,1)
		if h.endless.enabled:txt(Lex.t("hud.02")%[h.endless.depth-1,c.kills],m.x,m.y-104,26,GOLD,1)
		txt((Lex.t("hud.03") if h.touch_active() else (h.pad59.south if h.pad else "R"))+(Lex.t("hud.04") if h.endless.enabled else Lex.t("hud.05")),m.x,m.y+48,25,SALT,1)
		return
	if h.god_mode:
		txt(Lex.t("hud.06"),m.x,118.,20,Color("9ce3ce"),1)
	c.loot58.feedback(self)
	if c.moves.active():
		c.moves.chain58.hud(self)
		c.brink59.draw(self)
		if c.moves.chain58.present10() and c.moves.plan.get("weapon54",0)>0 and c.moves.timer>=c.moves.lead_in:c.moves.paint54(self,pull_arms[0])
		return
	if h.ledge.active:
		pull_arms[1].self_modulate=Color.WHITE
		draw_pull(h.ledge.t)
	elif h.get("field3")!=null and h.field3.climbing:draw_climb3(h.field3)
	elif c.melee.active():c.melee.paint(self,c,pull_arms)
	if h.get("field3")!=null:draw_route3(h.field3)
	if c.hurt_time>0.:
		var ratio:float=c.hurt_time/.37
		draw_rect(Rect2(Vector2.ZERO,size),Color(.82,.05,.01,.17*ratio))
		var normal:=Vector2.from_angle(c.hurt_dir-PI*.5)
		for j in 6:
			var center:=m+normal*(95.+j*9.+(1.-ratio)*32.)
			draw_rect(Rect2(center.round()-Vector2(4,4),Vector2(8,8)),Color(1.,.16,.045,ratio*ratio))
		draw_arc(m,73,c.hurt_dir-1.96,c.hurt_dir-1.18,30,Color(1.,.22,.1,ratio),6.,true)
	warning(Inst.alert(c.hp,h.story.life()))
	c.brink59.draw(self)
	var live:=0
	var boss:Dictionary={}
	for e in h.enemies:
		if not e.alive:continue
		live+=1
		if e.key=="WARD" or ((e.kind==4 or e.get("elite",false)) and boss.get("key","")!="WARD"):boss=e
	if h.bench.active:live+=h.bench.target_count()
	combat_hud(live,boss)
	if live>0 and live<=2:c.arena55.hint(self)
	c.kit50.menu.status(self)
	if not h.transit.active:weapon_feedback()
	reticle()
	if not h.transit.active and c.ended==0:
		c.saw.draw(self)
		c.counter56.draw(self)
	if h.transit.portal>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(.66,.95,1.,h.transit.portal*1.72))

func reticle()->void:
	var h:Node=c.h
	var m:=size*.5
	var spread:float=6.+c.kick*8.
	var hit:bool=c.hit_time>0.
	for i in range(4):
		var d:=Vector2.RIGHT.rotated(i*PI*.5+(.785 if hit else 0.))
		draw_line(m+d*spread,m+d*(spread+7),Color("10151d"),4.)
		draw_line(m+d*spread,m+d*(spread+7),RED if hit else SALT,2.)
	draw_circle(m,1.7,SALT)
	if h.eye.fov<60.:draw_arc(m,148,0.,TAU,96,Color("87eaff90"),2.)

	if h.wheel:weapon_wheel62()

func weapon_wheel62()->void:
	var h:Node=c.h
	var safe:Rect2=h.mobile_safe_rect(size)
	var m:=safe.get_center()
	var u:=minf(safe.size.y/700.,safe.size.x/960.)
	draw_rect(Rect2(Vector2.ZERO,size),Color("050910cf"))
	draw_set_transform(m,0.,Vector2.ONE*u)
	draw_circle(Vector2.ZERO,263.,T62.BG)
	draw_circle(Vector2.ZERO,98.,T62.PLATE)
	var count9:int=c.wheel_count9()
	var chosen:int=clampi(h.choice,0,count9-1)
	for i in count9:
		var theta:=i*TAU/count9-PI*.5
		var axis:=Vector2.from_angle(theta)
		var a:=axis*176.
		var active:=chosen==i
		var unlocked:bool=c.slot_unlocked(i)
		var col:=GOLD if active else (SALT if unlocked else T62.MUTED)
		var edge:=PI/count9-.022
		draw_arc(Vector2.ZERO,179.,theta-edge,theta+edge,28,Color("42291f") if active else T62.PLATE,141.,true)
		draw_arc(Vector2.ZERO,255.,theta-edge,theta+edge,28,T62.HOT if active else T62.EDGE,8. if active else 3.)
		if unlocked:
			var gun:Texture2D=c.slot_art(i)
			if gun:
				var factor:=minf(43./gun.get_height(),98./gun.get_width())
				var dim:=gun.get_size()*factor
				draw_texture_rect(gun,Rect2(a-Vector2(dim.x*.5,dim.y*.5+16.),dim),false)
			var ammo_index:int=c.POOL9[i]
			txt(str(c.bfg_cells if i==5 else c.ammo[ammo_index]),a.x,a.y+36,23,col,1)
		else:
			T62.glyph(self,"lock",a.x-15,a.y-23,3,T62.MUTED)
			txt(Lex.t("hud.07"),a.x,a.y+30,17,col,1)
	var name62:=Lex.t("weapon."+str(chosen))
	txt(name62,0,-13,fit(name62,23,173.),GOLD,1)
	if c.slot_unlocked(chosen):
		var info:String=c.arsenal.name_for(chosen) if chosen!=5 else Lex.t("gear.bfg")
		if chosen==7 and c.modules9.key(7)=="":info=Lex.t("hud.07")
		elif chosen!=5 and c.modules9.key(chosen)=="" and h.story.on() and not h.story.mod(5 if chosen==6 else (chosen+4 if chosen in [2,3] and c.arsenal.legacy[chosen-2] else chosen)):info=Lex.t("hud.07")
		txt(info,0,18,fit(info,18,169.),T62.COOL,1)
	draw_circle(h.wheel_dir*65.,5.,GOLD)
	var hint:=Lex.t("wheel62.pad")%h.pad59.right if h.pad_wheel else Lex.t("wheel62.key")
	txt(hint,0.,289. if c.rules6!=null else 307.,fit(hint,23,802.),SALT,1)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	if c.rules6!=null:c.arms.view18.panel(self,true)

func frame_panel(x:float,y:float,w:float,ht:float,col:Color,mirror:bool=false)->void:
	var q:=PackedVector2Array([Vector2(0,0),Vector2(w-19,0),Vector2(w,19),Vector2(w,ht),Vector2(0,ht)])
	for i in range(q.size()):
		if mirror:q[i].x=w-q[i].x
		q[i]+=Vector2(x,y)
	draw_colored_polygon(q,Color("050910ad"))
	draw_polyline(q,Color("8497a24f"),1.3)
	draw_line(q[0],q[0].lerp(q[1],.28),col,3.)
	draw_line(q[0],q[0]+Vector2(0,ht*.43),col,3.)

func face_patch(id:String,x:float,y:float,scale_px:float=2.)->void:
	var pic:=Doom.gfx(id)
	var dims:=pic.get_size()*scale_px
	draw_texture_rect(pic,Rect2((Vector2(x,y)-dims*.5).round(),dims),false)

func tally(t:String,x:float,y:float,unit:float=2.)->void:
	var offset:=x
	for i in t:
		var num:=Doom.gfx("STTNUM"+i)
		var r:=Rect2(Vector2(offset,y),num.get_size()*unit)
		r.position+=Vector2(2,3)
		draw_texture_rect(num,r,false,Color.BLACK)
		r.position-=Vector2(2,3)
		draw_texture_rect(num,r,false,Color(1.56,1.26,1.22))
		offset+=unit*14.

func combat_hud(live:int,boss:Dictionary)->void:
	var h:Node=c.h
	var safe:Rect2=h.mobile_safe_rect(size)
	var center:=size.x*.5
	var y:=safe.end.y-100.
	var w:=safe.end.x
	var l:=safe.position.x
	var t0:=safe.position.y
	var frost:=Color("8ee8ff")
	var brass:=Color("ffc073")
	var cream:=Color("fff1d2")
	var blood:=Color("ff613e")
	var hp:=str(clampi(int((100.-100.*float(c.hp)/h.story.life())/20.),0,4))
	var look:=int(h.clock*2.7)%7
	var face:="STFST"+hp+str(look if look<3 else 0)
	if c.hurt_time>.12:face="STFOUCH"+hp
	elif c.invuln>.28:face="STFEVL"+hp
	elif c.wait_fire>.05 and c.arms.shot_age<.32:face="STFKILL"+hp
	if not h.lab.active:
		instruments(face)
	for j in range(2):
		var x:=center-25+j*27
		draw_rect(Rect2(x-1,size.y*.5+30.,25.,5.),Color("090607bb"))
		draw_rect(Rect2(x,size.y*.5+31.,23.,3.),frost if c.moves.dash_stock>j else Color("332e2b"))
	draw_rect(Rect2(l+29,t0+25,3,33),brass)
	var site7:bool=h.bench.active and h.bench.has_method("site_title")
	var site_room:float=center-l-51.-316.*minf(size.x/1240.,size.y/740.) if site7 else 0.
	var caption: String="MAP   %02d"%(h.Arena.ORDER.find(h.stage_id)+1)
	if h.endless.enabled:caption=Lex.t("hud.08")%h.endless.depth+h.endless.label()
	elif h.fixed.active:caption=("TEST" if h.practice else "%02d/40"%(h.fixed.step+1))+"   /   "+h.fixed.label()
	if h.second.active:caption=(Lex.t("hud.09") if h.second.single else "DOOM II HD-2D")+"    /    %02d"%h.second.number
	if h.rail46.active:caption=Lex.t("rail.title")+"   /   %02d"%[h.rail46.path.size()+1]
	if site7:caption=h.bench.site_title()
	elif h.bench.active:caption=Lex.t("lab60.open")+"   /   %06d"%h.bench.base.seed
	txt(caption,l+43,t0+35,fit(caption,17,site_room if site7 else center-l-228.),brass)
	var district_name:String=h.fixed.region() if h.fixed.active else h.endless.region()
	if site7:district_name=h.bench.sector_name()
	elif h.bench.active:district_name=Lex.t("lab60.map"+str(h.bench.base.map))
	if h.rail46.active:district_name=h.rail46.label()
	if h.second.active:district_name=h.second.map_title(h.second.number)
	if h.endless.enabled and h.endless.coins>0:
		var coin_x:float=l+58.+FONT.get_string_size(district_name,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
		draw_texture_rect(c.coin_icon(),Rect2(coin_x,t0+39.,21.,21.),false)
		txt(str(h.endless.coins),coin_x+25.,t0+57,17,brass)
	txt(district_name,l+42,t0+58,fit(district_name,24,site_room) if site7 else 24,cream)
	if h.transit.active:
		var t=h.transit
		txt(Lex.t("stage."+str(h.stage_id)),w-34,t0+36,19,brass,2)
		txt(Lex.t("hud.10")%[t.pad+1,t.pads.size()],w-34,t0+58,17,cream,2)
		var note:String=t.help()
		var width:float=FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		draw_rect(Rect2(center-width*.5-16.,t0+75.,width+32.,29.),Color("07141ede"))
		txt(note,center,t0+96.,18,GOLD if t.grips.has(t.pad) else frost,1)
		return
	if h.second.active:
		var ops=h.arch.ops
		var status43:="%02d"%ops.secrets.size()
		if h.arch.guide.survey:status43+="/%02d"%h.arch.secret_count
		txt(status43+Lex.t("hud.11"),w-34,t0+36,19,brass,2)
		for j in 3:
			if ops.keys&(1<<j):face_patch("STKEYS%d"%[0,1,2][j],w-219+20*j,t0+45,1.56)
	elif h.bench.active:txt(Lex.t("lab60.hud"),w-34,t0+36,17,brass,2)
	else:txt(Lex.t("hud.12")%[c.wave,c.maxwaves],w-34,t0+36,19,brass,2)
	txt(Lex.t("hud.13")%live,w-34,t0+58,17,cream,2)
	if c.field.bonus and not h.endless.enabled:face_patch("STKEYS5",w-182,t0+42,1.5)
	if not boss.is_empty():
		if boss.key=="WARD" and c.rules6==null:c.duel56.draw(self,boss,center,t0+52)
		else:txt(Lex.t("enemy."+boss.key).to_upper() if Lex.PAIRS.has("enemy."+boss.key) else "CYBERDEMON",center,t0+34,21,cream,1)
		draw_rect(Rect2(center-174,t0+42,348,6),Color("2b0d0a"))
		draw_rect(Rect2(center-174,t0+42,348.*boss.hp/boss.total,6),blood)
		if boss.get("plate",0)>0:draw_rect(Rect2(center-174,t0+50,348.*boss.plate/float({"HUNT":160,"IRON":240,"REGN":105}.get(boss.key,c.encounters.PLATE)),5),Color("98db67"))
	if h.rail46.active:h.rail46.telemetry(self,l,t0,w)
	if h.endless.enabled:h.endless.signal46.draw(self,t0,l,w)
	if h.second.active:
		var g=h.arch.guide
		if g.pin.is_finite() and not c.moves.active():
			var target:Vector3=g.pin
			var screen:Vector2=h.eye.unproject_position(target)
			if h.eye.is_position_behind(target):screen.x=w-100. if h.player.to_local(target).x>0 else 100.
			var mx:=clampf(screen.x,l+116.,w-116.)
			var my:=clampf(screen.y-34.,t0+100.,y-118.)
			if absf(mx-center)<115. and absf(my-size.y*.5)<86.:my=size.y*.5-98.
			draw_rect(Rect2(mx-106,my-18,212,25),Color("0c181dda"))
			txt(g.caption(),mx,my,fit(g.caption(),17,202.),GOLD,1)
	elif c.ended==1:
		if h.rail46.active and h.rail46.sector==0:
			h.rail46.choice(self,l,t0,w)
		var goal:Vector3=h.Arena.exit(h.stage_id)+Vector3.UP*1.72 if h.door_open else c.field.relic.position
		var climb:bool=h.stage_id>=6 and h.player.position.y<goal.y-2.25
		if climb:
			var side:float=h.Arena.rail(h.stage_id,h.player.position.x>=0.)
			var middle:float=h.Arena.mid(h.stage_id)
			if h.player.position.y<.10 and h.player.position.z<12.:goal=Vector3(side,1.,h.Arena.entry(h.stage_id))
			elif h.player.position.y<middle-.3:goal=Vector3(side,middle+.45,-1.7)
			else:goal=Vector3(side,goal.y-1.,goal.z+2.25)
		var crossing:=false
		if h.stage_id==4 and h.door_open:
			if h.arch.has_method("reached"):goal=h.arch.destination.position+Vector3.UP*1.72
			if h.rail46.active:goal.x=3. if h.player.position.x>0. else -3.
			var marker:Vector3=h.arch.waymark(h.player.position)
			if not marker.is_zero_approx():
				crossing=true
				goal=marker
		var pin:Vector2=h.eye.unproject_position(goal)
		if h.eye.is_position_behind(goal):pin.x=size.x-90. if h.player.to_local(goal).x>0 else 90.
		var lower:float=t0+81.
		if h.rail46.active:lower=t0+164.
		elif h.endless.enabled and h.endless.signal46.mode!=h.endless.signal46.OFF:lower=t0+161.
		txt((Lex.t("hud.14") if crossing else Lex.t("hud.15") if climb else (Lex.t("hud.16") if h.door_open else Lex.t("hud.17")))%ceili(h.eye.global_position.distance_to(goal)),clampf(pin.x,l+139,w-139),clampf(pin.y-32,lower,y-112),23,GOLD,1)
	elif c.ended==0 and h.arch.has_method("waiting") and h.arch.summon:
		var next:Vector3=h.arch.next_pin
		var mark:Vector2=h.eye.unproject_position(next)
		if h.eye.is_position_behind(next):mark.x=size.x-90. if h.player.to_local(next).x>0 else 90.
		txt(Lex.t("hud.18")%ceili(h.eye.global_position.distance_to(next)),clampf(mark.x,l+88,w-88),clampf(mark.y-32,t0+81,y-112),22,GOLD,1)
	elif h.story.on() and not h.story.notices.is_empty():
		pass
	elif c.toast_time>0.:txt(c.toast,center,t0+(69.*minf(size.x/1240.,size.y/740.)+33. if site7 else 83.),fit(c.toast,22,w-l-96.),GOLD,1)
	elif not site7 and c.wave==1 and c.field.time<6.4 and not c.test_mode and not h.endless.enabled and not h.fixed.active and not h.get("hub58"):
		txt([Lex.t("hint.00"),Lex.t("hint.01"),Lex.t("hint.02"),Lex.t("hint.03"),Lex.t("hint.04"),Lex.t("hint.05"),Lex.t("hint.06"),Lex.t("hint.07"),Lex.t("hint.08"),Lex.t("hint.09")][h.stage_id],center,t0+76,19,SALT,1)

	if h.story.on() and not c.moves.active() and not h.wheel:
		for item in h.story.items:
			if not item.seen:continue
			var dot:Vector2=h.eye.unproject_position(item.gun.global_position)
			var dx:float=dot.x-center
			var extent:float=FONT.get_string_size(item.label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+24.
			var anchor:=Vector2(dot.x,dot.y-66.)
			if absf(dx)<100.:
				anchor.x=center+(extent*.5+49.)*(1 if dx>0 else -1)
				anchor.y=minf(anchor.y,size.y*.5-56.)
			if anchor.x<l+4. or anchor.x>w-4. or anchor.y<t0+125. or anchor.y>y-45.:continue
			anchor.x=clampf(anchor.x,l+extent*.5+5.,w-extent*.5-5.)
			draw_line(anchor+Vector2(0,12),dot+Vector2(0,-18),Color(item.tint,.63),1.5)
			draw_rect(Rect2(anchor-Vector2(extent*.5,15),Vector2(extent,29)),Color(.015,.039,.061,.9))
			draw_rect(Rect2(anchor-Vector2(extent*.5,15),Vector2(3,29)),item.tint)
			txt(item.label,anchor.x,anchor.y+6,18,item.tint,1)
		for n in h.story.notices.size():
			var d:Dictionary=h.story.notices[n]
			var uy:float=t0+83.+n*56.
			var width:=clampf(maxf(FONT.get_string_size(d.detail,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,FONT.get_string_size(d.title,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x)+38.,392.,w-l-64.)
			draw_rect(Rect2(center-width*.5,uy-22,width,50),Color(.014,.028,.044,.85))
			draw_rect(Rect2(center-width*.5,uy-22,3,50),d.color)
			draw_rect(Rect2(center+width*.5-3,uy-22,3,50),d.color)
			txt(d.title,center,uy,21,d.color,1)
			txt(d.detail,center,uy+20,fit(d.detail,17,width-24.),cream,1)

func weapon_feedback()->void:
	var h:Node=c.h
	var a:RefCounted=c.arsenal
	var m:=size*.5
	var slot:int=c.current_slot()
	if c.ended!=0 or c.moves.active() or h.wheel or not c.mod_ready():return
	if c.modules9.key(slot)!="":
		var ext:RefCounted=c.modules9
		var amount:float=ext.heat if ext.key(slot)=="turret" else ext.spin
		if ext.key(slot)=="screen":amount=ext.barrier/1.65 if ext.barrier>0. else ext.recover/ext.cooldown()
		if ext.key(slot)=="micro":amount=ext.rack/6. if ext.reload9==0. else ext.reload9/(.92 if h.story.mastery(8)>0 else 1.42)
		if ext.key(slot)=="turret" and ext.lock>0.:amount=ext.lock/1.48
		if amount>0.:strip(m.x-45,m.y+47,90.*amount,4.,RED if ext.busy9(slot) else (BLUE if ext.key(slot)=="screen" else GOLD))
		if slot==1 and ext.charged9>0.:strip(m.x-45,m.y+54,90.*ext.charged9/5.,3.,RED)
		if ext.charge9>0:strip(m.x-45,m.y+54,90.*ext.charge9/ext.LAUNCH,3.,BLUE)
		if ext.barrier>0.:draw_arc(m,size.y*.32,PI*.13,PI*.87,28,Color(.25,.87,1.,.51),5.)
		return
	var value:=1.
	var slots:=1
	var tint:=GOLD
	var tag:=""
	var focus:Dictionary={}
	match slot:
		0:
			slots=3
			value=(float(a.magazine)+(1.-a.reload/a.FILL if a.magazine<3 else 0.))/3.
		1:
			if a.bolt<=0. and h.eye.fov>65.:return
			value=1.-a.bolt/a.BOLT_TIME
			if a.bolt>0.:tint=BLUE
			elif c.ammo[1]<6:tag=Lex.t("hud.19")
			if h.eye.fov<60.:
				var p:Vector3=h.eye.global_position
				var hit:Dictionary=c.cast_segment(p,p-h.eye.global_basis.z*48.)
				if hit.module:
					var demon:Dictionary=h.enemies[hit.who]
					tag=Lex.t("part."+demon.key) if Lex.PAIRS.has("part."+demon.key) else ""
					tag+="   /   "+str(demon.hardpoints[hit.module-1])
					draw_arc(m,23.,0.,TAU,24,RED,2.)
		2:
			if a.legacy[0]:return
			value=a.heat/21.
			slots=3
			tint=[BLUE,Color("ffdb68"),Color("ff913b"),RED][floori(a.heat/7.)]
			if a.heat_fx>0.:
				var r:float=1.-a.heat_fx/.31
				for i in 3:
					draw_arc(m,size.y*(.075+r*(.52+i*.045)),0,TAU,72,Color(1.,.51,.13,(1.-r)*.92),3.+i*1.6)
				draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.27,.05,(1.-r)*.11))
			if a.heat>=7:tag=Lex.t("hud.20")+str(floori(a.heat/7.))+" / 3"
		3:
			if a.legacy[1]:return
			value=1.-a.guidance/1.85
			slots=3
			if a.active(a.seeker):
				focus=a.seeker
				value=a.tracking/a.AIM_TIME
				tint=RED if value<1. else Color("8affbb")
				tag=Lex.t("hud.21") if value>=1. else Lex.t("hud.22")
			elif c.ammo[3]<3:tag=Lex.t("hud.23")
			elif a.guidance<=0.:return
		4:
			value=1.-a.reel/a.GRAPPLE_CD
			tint=GOLD
			if a.active(a.hook):focus=a.hook
			elif a.reel<=0.:
				focus=a.target(26.,.968,2.1)
				if focus.is_empty():return
				tint=BLUE
		6:
			value=a.cut/a.BLADE_TIME if a.cutting else 1.-a.blade_cd/1.6
			tint=Color("ff7645")
			if a.cutting:
				tag=Lex.t("hud.24") if value>=1. else Lex.t("hud.25")
				for s:float in [-1.,1.]:
					draw_line(m+Vector2(s*30.,0),m+Vector2(s*(30.+195.*value),0),Color(1.,.46,.17,.86),2.)
			elif a.blade_cd<=0.:return
	if not focus.is_empty() and not h.eye.is_position_behind(a.centre(focus.unit)):
		var p:Vector2=h.eye.unproject_position(a.centre(focus.unit))
		if slot==4 and not a.hook.is_empty():
			var base:Vector2=c.muzzle57.pixel(c.arms,4)
			var dir:=(p-base).normalized()
			var normal:=dir.orthogonal()
			var length:=base.distance_to(p)
			var links:=clampi(ceili(length/11.),3,64)
			draw_line(base,p,Color("2b1409"),5.)
			for j in links:
				var t:=fposmod((j+1.-a.chain_time*19.)/links,1.)
				var pt:=base.lerp(p,t)+normal*sin(t*PI)*sin(a.chain_time*24.)*minf(8.,length*.04)
				var d:=dir*(6.7-t*3.)
				var b:=normal*(3.25-t*1.7)
				draw_line(pt-d,pt+d,Color("1c1211"),8.-t*3.)
				draw_line(pt-d+b,pt+d+b,Color("ffd084"),2.6-t)
				draw_line(pt-d-b,pt+d-b,Color("ac6141"),2.5-t)
				draw_line(pt+d-b,pt+d+b,Color("fff3c3"),2.)
		var dist:=40.-value*14. if slot==3 else 17.
		for j in 4:
			var r:=PI*.5*j+.22
			draw_arc(p,dist,r,r+1.1,7,INK,5.)
			draw_arc(p,dist,r,r+1.1,7,tint,2.4)
	if slot==0 and a.magazine==3 and not c.last_mod:return
	var top:=m.y-37.
	draw_rect(Rect2(m.x-33.,top-2.,66.,9.),INK)
	for j in slots:
		var w:=62./slots
		var amount:=clampf(value*slots-j,0.,1.)
		draw_rect(Rect2(m.x-31.+w*j,top,w-2.,5.),Color("483839"))
		draw_rect(Rect2(m.x-31.+w*j,top,(w-2.)*amount,5.),tint)
	if not tag.is_empty():txt(tag,m.x,top-9.,15,tint,1)

func warning(level:int)->void:
	if level==0:return
	var critical:=level==2
	var strength:float=.62 if not critical else .78+.11*sin(c.h.clock*4.25)
	var edge:=minf(size.x,size.y)*(.088 if critical else .064)
	for i in 24:
		var t:=float(i)/24.
		var at:=edge*t
		var thick:=edge/24.+.4
		var ink:=Color(.96-.42*t,.026,.008,strength*pow(1.-t,2.1))
		for y:float in [at,size.y-at-thick]:draw_rect(Rect2(0,y,size.x,thick),ink)
		for x:float in [at,size.x-at-thick]:draw_rect(Rect2(x,0,thick,size.y),ink)
	for side:float in [-1.,1.]:
		var x:=0. if side<0. else size.x
		for i in range(-4,5):
			var line:float=((5-absi(i))*2.+1.)*(1.55 if critical else 1.)
			draw_rect(Rect2(x if side<0. else x-line,size.y*.5+i*10.-3.,line,6),Color(1.,.23,.1,.76))

func glyph(pos:Vector2,index:int,ink:Color,scale_px:float=2.)->void:
	var rows:Array=Inst.ICON[index]
	var corner:=(pos-Vector2(13,rows.size())*scale_px*.5).round()
	for j in rows.size():
		var row:String=rows[j]
		for k in row.length():
			if row[k]=="1":draw_rect(Rect2(corner+Vector2(k,j)*scale_px,Vector2.ONE*scale_px),ink)

func gear_plate(i:int,at:Vector2)->void:
	if i>=4 and c.rules6!=null:
		c.rules6.plate(self,i,at)
		return
	var spec:Dictionary=Inst.read(c,i)
	var weapon:int=c.kit50.slots[i-4] if i>=4 else 0
	if spec.has("title"):
		Panel48.draw(self,i,at,spec)
		return
	var context:bool=i==4 and weapon==0
	var ready:bool=spec.state==2 or context
	var off:bool=spec.state==0 and not context
	var ink:Color=Inst.PALETTE[i] if ready else Color("94a4ae" if off else "ffd590")
	if weapon>0 and c.kit50.glow57[weapon]>0.:
		ink=c.counter56.MINT
		draw_rect(Rect2(at-Vector2(52.,44.),Vector2(103.,88.)),Color(ink,minf(1.,c.kit50.glow57[weapon]*5.)),2.)
	var pressed:bool=c.h.touch_active() and c.h.touch_ui.fingers.values().has(Inst.GEAR[i])
	var x:=at.x-50.
	var y:=at.y-42.
	var poly:=PackedVector2Array([Vector2(0,8),Vector2(8,0),Vector2(99,0),Vector2(99,74),Vector2(89,84),Vector2(0,84),Vector2(0,8)])
	for j in poly.size():poly[j]+=Vector2(x,y)
	draw_colored_polygon(poly,Color("3c2820c6" if pressed else "070e15b7"))
	draw_polyline(poly,Color(ink,.61 if ready or pressed else .29),1.6)
	draw_rect(Rect2(x+10,y+1,79,2),Color(ink,.63))
	draw_rect(Rect2(x+3,y+5,94,32),Color(ink,.12 if ready else .05))
	if weapon>0:
		var id:String=c.kit50.ROWS[weapon+3]
		draw_texture_rect_region(c.h.story.badges.get_icon(c,id),Rect2(x+6,y+9,45,25),Rect2(0,0,69,44))
	else:glyph(Vector2(x+25,y+22),mini(i,4),ink,2.)
	if off:
		draw_line(Vector2(x+60,y+30),Vector2(x+83,y+10),ink,3.)
	elif spec.key!="":
		draw_rect(Rect2(x+56,y+10,34,24),Color("22303c"))
		c.h.pad59.draw(self,spec.key,x+73,y+28,18,SALT)
	else:
		for j in 3:strip(x+62+j*8,y+15,4,14,ink)
	var caption:String="Glory Kill" if context else (Lex.t("kit.short"+str(weapon)) if weapon>0 else Lex.t("touch."+Inst.GEAR[i]))
	if i==1:caption+=" %d"%c.h.story.flame_level()
	if i in [2,3] and (c.h.endless.enabled or c.h.fixed.active) and not off:caption+=" %d"%c.h.story.rank("g" if i==2 else "i")
	txt(caption,x+50,y+55,fit(caption,16 if i in [1,4,5] else 18,94.),SALT if ready else Color("c9cdd0"),1)
	if weapon>0:
		var k=c.kit50
		var cap:=int(k.CAP[weapon])
		for j in cap:
			strip(x+9+j*16,y+66,13,9,Color("4a4749"))
			var f:=clampf(k.stock[weapon]-j,0.,1.)
			if f>0.:strip(x+9+j*16,y+66,13*f,9,ink)
		txt("+1" if weapon==3 and k.riposte>0. else "%d/%d"%[floori(k.stock[weapon]+.00001),cap],x+74,y+77,16,ink,1)
	elif context:
		return
	elif off:
		txt(Lex.t("hud.07"),x+50,y+76,15,ink,1)
	elif ready:
		draw_polyline(PackedVector2Array([Vector2(x+9,y+68),Vector2(x+15,y+74),Vector2(x+23,y+64)]),ink,3.8)
		bar(x+30,y+66,58,1.,ink,5)
	else:
		draw_arc(Vector2(x+21,y+69),8.,-PI*.5,PI*1.5,20,Color("594538"),3.)
		if spec.amount>.001:draw_arc(Vector2(x+21,y+69),8.,-PI*.5,TAU*spec.amount-PI*.5,20,ink,3.)
		txt("%d s"%spec.time,x+65,y+76,18,ink,1)

func instruments(face:String)->void:
	var safe:Rect2=c.h.mobile_safe_rect(size)
	var u:float=maxf(.01,Inst.unit(safe.size))
	var w:float=safe.size.x/u
	var y:=safe.size.y/u-103.
	draw_set_transform(safe.position,0.,Vector2(u,u))
	var hp:float=float(c.hp)/c.h.story.life()
	var red:=Color("ff5137") if hp<=.35 else Color("ff7752")
	var cyan:=Color("76eef6")
	var gold:=Color("ffbf64")
	frame_panel(21.,y,314.,87.,red)
	draw_texture_rect(Doom.wall("METAL1"),Rect2(29,y+7,63,73),false,Color("79716f"))
	face_patch(face,60.,y+44.,2.15)
	glyph(Vector2(111,y+31),5,red)
	tally(str(c.hp),130,y+13,1.96)
	glyph(Vector2(245,y+30),6,cyan)
	txt(str(c.armor),314.,y+40,30,cyan,2)
	bar(105.,y+57,212.,hp,red,14)
	bar(105.,y+70,212.,float(c.armor)/maxi(1,c.h.story.shield()),cyan,14)
	for i in range(1,6):gear_plate(i,Inst.center(safe.size,i)/u)
	if c.rules6==null:Panel48.mode(self,w,y)
	frame_panel(w-335.,y,314.,87.,gold,true)
	var core:bool=c.bfg_time>=0. or c.bfg_selected
	var current:=2 if core or c.ballista_selected else int(c.gear)
	var ticks:int=c.bfg_cells if core else c.ammo[current]
	var cap:int=(c.h.bench.base.cap4 if c.h.bench.active else 2) if core else c.h.story.cap(current)
	var title:String="BFG 9000" if core else Lex.t("weapon."+str(c.current_slot()))
	var subline:String=c.arsenal.name_for(c.current_slot()) if c.mod_ready() else Lex.t("hud.27")
	if core:subline=Lex.t("gear.bfg")
	if c.saw.active:
		subline=Lex.t("saw.rearm" if c.saw.lockout>0. and c.saw.parry<=0. else "saw.block" if not c.saw.held else "saw.ready")
		if c.saw.away:subline=Lex.t("saw.out")
		elif c.saw.broken>0.:subline=Lex.t("saw.break")
	var ammo_color:=gold if ticks>maxi(1,cap/5) else red
	txt(title,w-308.,y+31,fit(title,20,188.),SALT)
	txt(subline,w-308.,y+55,fit(subline,17,204.),gold if c.mod_ready() else Color("afbdc2"))
	tally(str(ticks),w-54.-str(ticks).length()*26.,y+12,1.84)
	txt("/ %d"%cap,w-37.,y+56,17,SALT,2)
	bar(w-309.,y+69,273.,float(ticks)/maxi(1,cap),ammo_color,14)
	draw_set_transform(Vector2.ZERO)

var skin33:=preload("res://appearance33/wardrobe.gd").new()
var ledge_hand:=preload("res://ledge_hand.gd").new()
func draw_pull(t:float)->void:
	var unit:=size.y/290.
	var grip:Texture2D=c.moves.hands.grip
	var special:=skin33.movement(c.rules6!=null,&"pull")
	if not special and grip==null:return
	if not special and ledge_hand.frames.is_empty():ledge_hand.make(grip)
	pull_pose.px=size.y/800.
	for side:float in [-1.,1.]:
		var f:=clampf(t*1.08-(.068 if side>0. else 0.),0.,1.)
		var reach:=smoothstep(.0,.27,f)
		var lower:=smoothstep(.32,.92,f)
		var grip_load:=smoothstep(.20,.42,f)*(1.-smoothstep(.62,.85,f))
		var wrist:=side*(.42+.26*grip_load-.22*lower)
		var x:=size.x*.5+side*(120.-reach*36.+lower*21.)*unit
		var y:=size.y+(30.-reach*125.+lower*138.-10.*grip_load)*unit
		var pose:=0 if f<.245 else (1 if f<.39 else (2 if f<.69 else 3))
		if special:
			skin33.put(pull_pose,pull_arms[0 if side<0. else 1],side,pose,Vector2(x,y),2.52+.22*grip_load+.16*lower,wrist)
			continue
		pull_pose.put(pull_arms[0 if side<0. else 1],ledge_hand.frames[pose],ledge_hand.PIVOT,Vector2(x,y),2.52+.22*grip_load+.16*lower,-side,wrist)

func fit(value:String,pt:int,room:float)->int:
	while pt>13 and FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>room:pt-=1
	return pt

func draw_climb3(r:RefCounted)->void:
	var grip:Texture2D=c.moves.hands.grip
	var special:=skin33.movement(c.rules6!=null,&"climb")
	if not special and grip==null:return
	if not special and ledge_hand.frames.is_empty():ledge_hand.make(grip)
	pull_pose.px=size.y/800.
	for side:float in [-1.,1.]:
		var a:float=r.stride+(PI if side>0. else 0.)
		var lift:float=sin(a)*r.reach
		var loosen:float=maxf(0.,cos(a))*r.reach
		var pose:=0 if loosen>.8 else (1 if loosen>.34 else 2)
		var offset:=Vector2(side*(212.+loosen*24.),116.-lift*92.+side*20.)
		var at:=size*.5+offset*pull_pose.px
		var arm:Node=pull_arms[0 if side<0. else 1]
		arm.self_modulate=Color.WHITE
		if special:
			skin33.put(pull_pose,arm,side,pose,at,2.38-.12*lift,side*(.42+.2*loosen))
			continue
		pull_pose.put(arm,ledge_hand.frames[pose],ledge_hand.PIVOT,at,2.38-.12*lift,-side,side*(.42+.2*loosen))

func draw_route3(r:RefCounted)->void:
	var info:PackedStringArray=[]
	if not r.relics.tool.is_empty():info.append("%s %d  ·  %s"%[Lex.t("a3."+r.relics.tool),r.relics.charges,Lex.t("a3.tool")])
	if r.relics.unlocked and c.current_slot()==5:info.append("UNMAYKR  ·  LT / RMB  ·  %d"%(r.relics.volleys+c.bfg_cells*10))
	if r.relics.flash>0.:
		var t:float=1.-r.relics.flash/.31
		var m:=size*.5
		var pix:=size.y/800.
		if r.relics.tool=="hammer":
			for j in 3:draw_arc(m+Vector2(0,125)*pix,(65.+235.*t+j*11.)*pix,0.,TAU,32,Color(1.,.51,.1,(1.-t)*.9),pix*6.)
		else:
			var end:=m+Vector2(235.-470.*t,-140.+315.*t)*pix
			draw_line(end,end+Vector2(239,299)*pix,Color(.9,.06,.02,.7),17.*pix)
			draw_line(end,end+Vector2(239,299)*pix,Color(1.,.86,.42,.94),6.*pix)
	if r.oxygen<12.:info.append("%s %.1f"%[Lex.t("a3.air"),r.oxygen])
	if r.radiation>0.:info.append("%s %.1f"%[Lex.t("a3.rad"),r.radiation])
	if r.lives>0:info.append("%s %d"%[Lex.t("a3.life"),r.lives])
	if r.duration>0.:info.append("%s %.1f"%[Lex.t("a3."+r.boost),r.duration])
	if not info.is_empty():txt("    •    ".join(info),size.x*.5,size.y*.21,21,Color("98faff"),1)
	if not r.wet.is_empty():draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.42,.55,.13))
	if not r.tether.is_empty() and not c.h.eye.is_position_behind(r.tether.at):
		var to:Vector2=c.h.eye.unproject_position(r.tether.at)
		draw_line(size*Vector2(.67,.87),to,Color("241725"),7.)
		draw_dashed_line(size*Vector2(.67,.87),to,GOLD,4.,7.)
