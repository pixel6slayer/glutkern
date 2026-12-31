extends Control
const Lex=preload("res://i18n/lex.gd")
const FACE=preload("res://core52.tres")
const INK=Color("050910ed")
const T=preload("res://ui62/theme.gd")
const COPPER=T.WARM
const LEAF=T.COOL
var camera:=Camera3D.new()
var h:Node
var driver:RefCounted
var closing:=false
var duration:=0.
var elapsed:=0.
var fading:=false
var suspended:=false
var closing_layer:CanvasLayer

func show_reel(d:RefCounted,outro:bool)->void:
	driver=d
	h=d.h
	closing=outro
	duration=10.4 if outro or d.sector==0 else 5.3
	closing_layer=CanvasLayer.new()
	closing_layer.layer=44
	h.add_child(closing_layer)
	closing_layer.add_child(self)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camera.far=176.
	h.arch.add_child(camera)
	h.fight.ui.hide()
	camera.current=true
	h.clear_pad_gesture()
	h.fight.last_primary=true
	h.fight.last_mod=true
	h.deck_gyro.suspend()
	if is_instance_valid(h.touch_ui):h.touch_ui.clear()
	step(0.)

func consume(event:InputEvent)->void:
	if elapsed<.38 or fading:return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("setup_menu") or event.is_action_pressed("ui_cancel") or (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventKey and event.keycode==KEY_SPACE and event.pressed and not event.echo):
		fading=true
		elapsed=duration-.23

func step(dt:float)->void:
	if suspended:return
	elapsed+=dt
	if elapsed>=duration:
		exit_reel()
		return
	if closing:h.arch.view.speed=34.*(1.-smoothstep(.0,duration-.8,elapsed))
	h.arch.animate(dt)
	h.arch.update_art(h.clock+elapsed)
	h.fight.score.step(dt)
	var t:=elapsed/duration
	var view:=Vector3.ZERO
	var goal:=Vector3.ZERO
	camera.fov=57.+3.*sin(t*PI)
	if closing:
		if t<.46:
			view=Vector3(8.-t*23.,6.12,-2.-t*17.)
			goal=Vector3(0,2.4,-26.)
		else:
			var u:=(t-.46)/.54
			view=Vector3(-7.+u*12.,8.78,15.+36.*u)
			goal=Vector3(-2.,4.+u*12.,-29.)
	elif driver.sector==0:
		if t<.45:
			view=Vector3(8.82,5.3+t*2.,-19.+t*40.)
			goal=Vector3(-5.,3.,15.)
		else:
			var u:=(t-.45)/.55
			view=Vector3(-6.+6.*u,5.9-3.98*u,12.+u*9.5)
			goal=Vector3(3.-3.*u,1.9,1.-u*14.)
	else:
		var s:=1. if driver.sector==2 else -1.
		view=Vector3(-s*(5.-t*3.),5.8-t*1.1,17.-t*10.)
		goal=Vector3(8.*s,3.,-11.+t*9.)
	camera.position=view
	camera.look_at(goal,Vector3.UP)
	queue_redraw()

func exit_reel()->void:
	var d:=driver
	driver=null
	d.reel=null
	h.eye.current=true
	camera.queue_free()
	closing_layer.queue_free()
	h.fight.fired=false
	h.fight.alt=false
	h.fight.requests.clear()
	if closing:
		d.complete()
	else:
		h.fight.ui.show()
		h.fight.last_primary=true
		h.fight.last_mod=true
		h.fight.say(Lex.t("rail.relay"),4.2)

func line(s:String,x:float,y:float,pt:int,color:Color,width:float)->void:
	while pt>14 and FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width:pt-=1
	draw_string(FACE,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func ending_key()->String:
	if driver.seeds==12:return "rail.perfect"
	return "rail.empty" if driver.seeds==0 else "rail.dawn"

func _draw()->void:
	if not driver:return
	var rect:Rect2=h.mobile_safe_rect(size)
	var x:=rect.position.x+52.
	var y:=rect.end.y-122.
	var w:=rect.size.x-104.
	var t:=elapsed/duration
	draw_rect(Rect2(0,0,size.x,rect.position.y+79.),INK)
	draw_rect(Rect2(0,y-47.,size.x,size.y-y+47.),INK)
	draw_rect(Rect2(x,y-48.,w*t,3.),LEAF)
	var tag:=Lex.t("rail.frequency")
	if closing:tag=Lex.t("rail.log")%[driver.total,driver.cleared]
	line(tag,x,rect.position.y+48.,21,COPPER,w*.63)
	var skip:=Lex.t("rail.skip_touch") if h.touch_active() else (("A" if h.pad else "↵")+"   /   "+Lex.t("rail.skip"))
	line(skip,rect.end.x-270.,rect.position.y+48.,18,Color("d4c9ad"),211.)
	var chapter:int=driver.sector
	var title:String=driver.label().to_upper()
	var radio:=Lex.t("rail.msg%d"%chapter)
	if closing:
		title=Lex.t("rail.arrive")
		if t<.46:radio=Lex.t("rail.count")%driver.seeds
		else:radio=Lex.t(ending_key())
	elif chapter==0 and t>=.45:radio=Lex.t("rail.job")
	line("%02d    /    "%(4 if closing else driver.path.size()+1)+title,x,y+1.,35,Color("fff1d2"),w-282.)
	line(radio,x,y+46.,24,Color("ffebce"),w)
	line(Lex.t("rail.stow")%driver.seeds if closing else Lex.t("rail.title"),x,y+93.,17,LEAF,w)
	# Track diagram. The untravelled switch darkens after the junction.
	var start:=Vector2(x+w-242.,y-10.)
	var stops:=[start,start+Vector2(76,-19),start+Vector2(76,19),start+Vector2(158,0),start+Vector2(232,0)]
	for link in [[0,1],[0,2],[1,3],[2,3],[3,4]]:
		var used:bool=driver.path.has(link[0]) and (driver.path.has(link[1]) or link[1]==chapter)
		draw_line(stops[link[0]],stops[link[1]],LEAF if used else Color("516070"),3.)
	for i in 5:
		draw_rect(Rect2(stops[i]-Vector2(6,6),Vector2(12,12)),COPPER if i==chapter else (LEAF if driver.path.has(i) else Color("768492")))
	for j in 12:
		var p:=Vector2(x+w-237.+20.*j,y+79.)
		draw_rect(Rect2(p,Vector2(15.,14.)),LEAF if j<driver.seeds else Color("324653"))
	# A final pixel vignette on the white margin of the freight manifest.
	if closing and t>.46 and driver.seeds>0:
		var sprout:=int(24.*smoothstep(.46,.93,t))
		var palette:=[Color("82dd88"),Color("f6ae45"),Color("ffd37a"),Color("916732")]
		var rows:=["       2222      ","      211112     ","      213312     ","    00211112     ","     0 2222      ","   00000 0       ","     00000 0000  ","        00000    ","        00       ","     33333333    "]
		for row in mini(10,sprout):
			if row>=5 and driver.seeds<12:break
			for i in rows[9-row].length():
				var ch:String=rows[9-row][i]
				if ch!=" ":draw_rect(Rect2(x+w-329.+i*4,y+90.-row*4,4.,4.),palette[int(ch)])
	var blackout:=maxf(1.-elapsed/.32,1.-(duration-elapsed)/.26)
	if duration>9.:
		blackout=maxf(blackout,1.-absf(t-(.46 if closing else .45))/.018)
	if blackout>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,blackout))
