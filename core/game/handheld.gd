extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## The 3D viewport alone is scaled. HUD and input use the full screen.
const FILE:="user://glutkern312-display.cfg"
const SCALE:=[1.,.90,.75]
const PRESETS:=["MAX","BALANCED","LOW"]
const CAPS:=[0,45,60,90]
var h:Node
var deck:=false
var index:=1
var cap:=0
var conf:=ConfigFile.new()
var panel:PanelContainer
var layout:VBoxContainer
var status:Label
var styles:Array[Button]=[]
var hdr:Button
var mode:Button
var limit:Button
var timer:=0.
var hdr_driver:Node
func setup(world:Node)->void:
	h=world
	if OS.get_name() not in ["Linux","macOS"] or h.compact_ui:return
	var args:=OS.get_cmdline_user_args()
	var model:=""
	var path:="/sys/devices/virtual/dmi/id/product_name"
	if OS.get_name()=="Linux" and FileAccess.file_exists(path):
		model=FileAccess.get_file_as_string(path).strip_edges()
	deck=OS.get_name()=="Linux" and (model in ["Jupiter","Galileo","Steam Deck"] or OS.get_environment("SteamDeck")=="1" or args.has("--deck"))
	hdr_driver=h.get_node("/root/DisplayHDR")
	conf.load(FILE)
	hdr_driver.set_preset(int(conf.get_value("video","hdr_style",2)))
	var prefer:=bool(conf.get_value("video","hdr",deck or OS.get_name()=="macOS"))
	hdr_driver.set_hdr_requested((prefer or args.has("--glut-hdr")) and not args.has("--glut-sdr"))
	# No display setting changes the persistent user profile or run state.
	index=clampi(int(conf.get_value("video","preset",1 if deck else 0)),0,2)
	cap=clampi(int(conf.get_value("video","cap",0)),0,3)
	width=clampi(int(conf.get_value("video","width",0)),0,7680)
	meter=bool(conf.get_value("video","meter",false))
	for i in KEYS.size():choices.append(clampi(int(conf.get_value("video",KEYS[i],0)),0,NAMES[i].size()-1))
	h.get_window().size_changed.connect(resize)
	configure()
const KEYS=["atlas","ssr","fills","volume","aa"]
const LABEL=["SCHATTEN","REFLEXIONEN","LOKALE LICHTER","VOLUMETRIE","KANTENGLÄTTUNG"]
const NAMES=[["PROFIL","1024","2048","4096"],["PROFIL","MATERIAL","SSR 32","SSR 64"],["PROFIL","SPARSAM","VOLL"],["PROFIL","AUS","AN"],["PROFIL","AUS","2× MSAA","4× MSAA","FXAA"]]
const WIDTHS=[0,800,960,1024,1152,1280,1440,1600,1920,2048,2304,2560,2880,3200,3840]
var width:=0
var meter:=false
var choices:Array[int]=[]
var expanded:ColorRect
var detail:Button
var rows:Array[Button]=[]
var custom:SpinBox
var target:Label
var metrics:Label
var settings_heading:Label
func trim()->bool:return is_instance_valid(hdr_driver) and index>0
func factor_for(pixels:int)->float:
	return clampf(float(width)/maxi(1,pixels),.25,2.) if width>0 else float(SCALE[index])
func resize()->void:
	if not is_instance_valid(hdr_driver):return
	var v:Viewport=h.get_viewport()
	var size:Vector2i=h.get_window().size
	if size.x<1:return
	var factor:=factor_for(size.x)
	v.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if factor<1. and RenderingServer.get_current_rendering_method()!="gl_compatibility" else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale=factor
	if is_instance_valid(target):
		target.text="3D   %d × %d      ·      HUD   %d × %d"%[int(size.x*factor),int(size.y*factor),size.x,size.y]
		if width>0 and absf(width-size.x*factor)>1:target.text+=Lex.t("settings.cap")
func configure()->void:
	if not is_instance_valid(hdr_driver):return
	var v:Viewport=h.get_viewport()
	Engine.max_fps=CAPS[cap]
	resize()
	v.positional_shadow_atlas_size=[[4096,2048,1024][index],1024,2048,4096][choices[0]]
	v.msaa_3d=[[Viewport.MSAA_2X,Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED][index],Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_DISABLED][choices[4]]
	v.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if choices[4]==4 else Viewport.SCREEN_SPACE_AA_DISABLED
	if is_instance_valid(metrics):metrics.visible=meter
	if is_instance_valid(h.flash_world):h.flash_world.set_mobile_render_trim(trim())
	apply_room()
func apply_room()->void:
	if not is_instance_valid(hdr_driver) or not is_instance_valid(h.arch):return
	h.arch.set_mobile_render_trim(trim())
	var env:Environment=h.arch.room_env
	if not env:return
	preload("res://visual55/atmosphere.gd").quality(h)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		var wet44:bool=(h.second.active and index<2 or index==0 and h.arch.chapter in [0,1,3,4]) and choices[1]==0
		env.ssr_enabled=choices[1]>=2 or wet44
		env.ssr_max_steps=64 if choices[1]==3 else (20 if wet44 and index==1 else 32)
		env.volumetric_fog_enabled=h.shafts_on and (choices[3]==2 or (choices[3]==0 and index!=2))
		if not env.has_meta("ao40"):env.set_meta("ao40",env.ssao_enabled)
		env.ssao_enabled=index!=2 and env.get_meta("ao40")
	var sparse:=choices[2]==1 or (choices[2]==0 and index==2)
	for l:OmniLight3D in h.arch.local_fills:
		if not l.has_meta("room40"):l.set_meta("room40",[l.distance_fade_enabled,l.distance_fade_begin,l.distance_fade_length])
		var settings:Array=l.get_meta("room40")
		l.distance_fade_enabled=sparse or settings[0]
		if sparse:
			l.distance_fade_begin=16.
			l.distance_fade_length=8.
		else:
			l.distance_fade_begin=settings[1]
			l.distance_fade_length=settings[2]
func commit()->void:
	for i in KEYS.size():conf.set_value("video",KEYS[i],choices[i])
	conf.set_value("video","preset",index)
	conf.set_value("video","width",width)
	conf.set_value("video","cap",cap)
	conf.set_value("video","meter",meter)
	conf.save(FILE)
	configure()
	refresh(1.)
func reset_defaults()->void:
	index=1 if deck else 0
	width=0
	choices.fill(0)
	cap=0
	meter=false
	hdr_driver.set_preset(2)
	hdr_driver.set_hdr_requested(deck or OS.get_name()=="macOS")
	conf.set_value("video","hdr_style",2)
	conf.set_value("video","hdr",hdr_driver._wanted)
	commit()
func fold()->void:
	expanded.hide()
	h.menu.show()
	if is_instance_valid(panel):panel.show()
	detail.grab_focus()
func toggle_item(i:int)->void:
	if i<KEYS.size():choices[i]=(choices[i]+1)%NAMES[i].size()
	elif i==5:width=WIDTHS[(WIDTHS.find(width)+1)%WIDTHS.size()]
	elif i==6:meter=not meter
	elif i==7:reset_defaults();return
	else:fold();return
	commit()
func settings()->void:
	metrics=preload("res://monitor40.gd").new()
	metrics.add_theme_font_override("font",h.FACE)
	h.hud.add_child(metrics)
	metrics.visible=meter
	detail=h.make_button("@menu.settings",Color("24303b"))
	layout.add_child(detail)
	expanded=ColorRect.new()
	expanded.color=Color("050910fc")
	h.title.add_child(expanded)
	expanded.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	expanded.hide()
	var center:=CenterContainer.new()
	expanded.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list:=VBoxContainer.new()
	center.add_child(list)
	list.custom_minimum_size.x=580
	list.add_theme_constant_override("separation",5)
	settings_heading=h.label("",23,Color("ffc076"))
	list.add_child(settings_heading)
	list.add_child(h.language_button())
	for i in 9:
		var b:Button=h.make_button("",Color("24303b") if i!=8 else Color("973718"))
		list.add_child(b)
		rows.append(b)
		b.pressed.connect(toggle_item.bind(i))
		if i in [1,3] and RenderingServer.get_current_rendering_method()!="forward_plus":
			b.disabled=true
			b.focus_mode=Control.FOCUS_NONE
		if i==5:
			var line:=HBoxContainer.new()
			list.add_child(line)
			custom=SpinBox.new()
			line.add_child(custom)
			custom.min_value=320
			custom.max_value=7680
			custom.step=1
			custom.prefix=Lex.t("menu.width")
			custom.suffix="px"
			custom.custom_minimum_size.x=220
			var take:Button=h.make_button("@settings.apply",Color("24303b"))
			line.add_child(take)
			take.pressed.connect(func():
				custom.apply()
				width=int(custom.value)
				commit())
			target=h.label("",18,Color("87e4fc"))
			list.add_child(target)
	detail.pressed.connect(func():
		h.menu.hide()
		panel.hide()
		expanded.show()
		custom.value=width if width>0 else roundi(h.get_window().size.x*SCALE[index])
		resize()
		refresh(1.)
		rows[0].grab_focus())
func consume(event:InputEvent)->bool:
	if not is_instance_valid(expanded) or not expanded.is_visible_in_tree():return false
	if event.is_action_pressed("setup_menu") or event.is_action_pressed("ui_cancel"):
		fold()
		h.get_viewport().set_input_as_handled()
	return true
func install(options:HBoxContainer)->void:
	if not is_instance_valid(hdr_driver):
		compact_settings(options)
		return
	
	panel=PanelContainer.new()
	h.title.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	panel.offset_left=-495
	panel.offset_right=-82
	panel.offset_top=12
	panel.offset_bottom=14
	panel.add_theme_stylebox_override("panel",h.skin(Color("0b161fef"),Color("875238"),16))
	layout=VBoxContainer.new()
	panel.add_child(layout)
	layout.add_theme_constant_override("separation",7)
	var heading:Label=h.label("@menu.deck" if deck else "@menu.display",23,Color("ffc076"))
	heading.add_theme_font_override("font",h.FACE)
	layout.add_child(heading)
	if is_instance_valid(hdr_driver):
		mode=h.make_button("",Color("24303b"))
		layout.add_child(mode)
		mode.pressed.connect(func():
			index=(index+1)%3
			conf.set_value("video","preset",index)
			conf.save(FILE)
			configure()
			refresh(1.))
		limit=h.make_button("",Color("24303b"))
		layout.add_child(limit)
		limit.pressed.connect(func():
			cap=(cap+1)%4
			conf.set_value("video","cap",cap)
			conf.save(FILE)
			configure()
			refresh(1.))
	hdr=h.make_button("",Color("24303b"))
	layout.add_child(hdr)
	hdr.pressed.connect(func():
		hdr_driver.set_hdr_requested(not hdr_driver._wanted)
		conf.set_value("video","hdr",hdr_driver._wanted)
		conf.save(FILE)
		refresh(1.))
	var row:=HBoxContainer.new()
	layout.add_child(row)
	for i in 3:
		var style:Button=h.make_button("@hdr.style."+str(i),Color("24303b"))
		style.add_theme_font_size_override("font_size",17)
		style.toggle_mode=true
		style.add_theme_stylebox_override("pressed",h.skin(Color("874522"),Color("ffb454"),9))
		row.add_child(style)
		styles.append(style)
		style.pressed.connect(func():
			hdr_driver.set_preset(i)
			conf.set_value("video","hdr_style",i)
			conf.save(FILE)
			refresh(1.))
	status=h.label("",16,Color("a7d6e5"))
	status.add_theme_font_override("font",h.FACE)
	layout.add_child(status)
	settings()
	retranslate()
	configure()
	refresh(1.)
func refresh(dt:float)->void:
	if not is_instance_valid(status):return
	timer-=dt
	if timer>0.:return
	timer=.25
	for i in styles.size():styles[i].set_pressed_no_signal(i==hdr_driver.preset)
	status.text=hdr_driver._last_status
	if hdr_driver._active:
		var win:=h.get_window().get_window_id()
		var white:=DisplayServer.window_get_hdr_output_current_reference_luminance(win)
		var peak:=DisplayServer.window_get_hdr_output_current_max_luminance(win)
		if white>0. and peak>0.:
			status.text+=Lex.t("settings.white")%[white,peak]
	hdr.text=Lex.t("settings.auto") if hdr_driver._wanted else Lex.t("settings.off")
	if is_instance_valid(mode):
		mode.text="3D    /    %s    %d %%"%[Lex.t("graphics.quality."+str(index)),roundi(SCALE[index]*100.)] if width==0 else "3D    /    %s    %d px"%[Lex.t("graphics.quality."+str(index)),width]
		limit.text=Lex.t("settings.fps")+(Lex.t("settings.system") if cap==0 else "%d FPS"%CAPS[cap])

	for i in KEYS.size():
		rows[i].text=Lex.t("graphics.label."+str(i))+"    /    "+(Lex.t("settings.na") if rows[i].disabled else choice_name(NAMES[i][choices[i]]))
	rows[5].text=Lex.t("settings.render")+(Lex.t("graphics.profil") if width==0 else str(width)+" PX")
	rows[6].text=Lex.t("settings.latency")+(Lex.t("menu.on") if meter else Lex.t("menu.off"))
	rows[7].text=Lex.t("settings.reset")
	rows[8].text=Lex.t("menu.back")

func choice_name(value:String)->String:
	var key:="graphics."+value.to_lower()
	return Lex.t(key) if Lex.PAIRS.has(key) else value

func retranslate()->void:
	if is_instance_valid(hdr_driver):
		settings_heading.text=Lex.t("menu.settings")+"    /    "+RenderingServer.get_current_rendering_method().to_upper()
		custom.prefix=Lex.t("menu.width")
		hdr_driver._sync()
		resize()
		refresh(1.)

func compact_settings(options:HBoxContainer)->void:
	detail=h.make_button("@menu.settings",Color("24303b"))
	options.add_child(detail)
	expanded=ColorRect.new()
	expanded.color=Color("050910fc")
	h.title.add_child(expanded)
	expanded.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	expanded.hide()
	var center:=CenterContainer.new()
	expanded.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list:=VBoxContainer.new()
	list.custom_minimum_size.x=530
	center.add_child(list)
	list.add_theme_constant_override("separation",14)
	list.add_child(h.label("@menu.settings",28,Color("ffc076")))
	var lang:Button=h.language_button()
	list.add_child(lang)
	var back:Button=h.make_button("@menu.back",Color("973718"))
	list.add_child(back)
	for btn:Button in [lang,back]:
		btn.custom_minimum_size.y=74
		btn.add_theme_font_size_override("font_size",24)
	back.pressed.connect(fold)
	detail.pressed.connect(func():
		h.menu.hide()
		expanded.show()
		lang.grab_focus())
