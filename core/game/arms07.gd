extends Control
## Animated first-person pixel art, independent of world-space shadow light.
var double_barrel:=false
var bfg_time:=-1.
var flip:=false
var main: TextureRect
var spark: TextureRect
var trigger_mod := false
var shot_age := 2.0
var swap_age := 2.0
var last_gear := -1
var stance:=preload("res://combat50/stance.gd").new()
var right_hand:=false
var view18:RefCounted

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	main=make_rect()
	main.material=ShaderMaterial.new()
	main.material.shader=preload("res://bluedsteel.gdshader")
	spark=make_rect()

func make_rect() -> TextureRect:
	var rect:=TextureRect.new()
	add_child(rect)
	rect.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode=TextureRect.STRETCH_SCALE
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return rect

func shot(mod: bool, gear:int) -> void:
	last_gear=gear
	swap_age=1.
	flip=not flip
	shot_age=0.0
	trigger_mod=mod

func update_pose(dt: float, gear: int, speed: float, clock: float, zoom: bool, lowered: bool=false) -> void:
	if not is_instance_valid(main): return
	shot_age+=dt
	swap_age+=dt
	if gear!=last_gear:
		if last_gear!=-1: swap_age=0.0
		last_gear=gear
		shot_age=2.0
	visible=not lowered
	main.material.set_shader_parameter("hot",Color(preload("res://exposure.gd").WARM[Doom.zone]))
	main.material.set_shader_parameter("cold",Color(preload("res://exposure.gd").COLD[Doom.zone]))
	main.material.set_shader_parameter("pulse",1.-smoothstep(.0,.16,shot_age))
	main.rotation=0.
	spark.rotation=0.
	if view18!=null and view18.custom(self,gear,speed,clock,zoom):return
	classic(gear,speed,clock,zoom)
	if gear in [1,7]:align9(gear)
	stance.apply(self,dt,gear,right_hand)

func classic(gear:int,speed:float,clock:float,zoom:bool)->void:
	if bfg_time>=0.:
		var age:=bfg_time
		var slide:=maxf(0.,1.-age/.21)+smoothstep(.76,.98,age)
		var dy:=5.+slide*91.+18.*maxf(0.,1.-absf(age-.56)*10.)
		var key:="BFGGA0" if age<.19 else ("BFGGB0" if age<.53 else "BFGGC0")
		paint_weapon(main,key,200.,Vector2(0,dy))
		main.self_modulate=Color(1.,1.62,1.) if age>.34 and age<.68 else Color.WHITE
		spark.visible=age>.33 and age<.68
		if spark.visible:paint_weapon(spark,"BFGFA0" if age<.5 else "BFGFB0",200.,Vector2(0,dy))
		return
	if gear==1:
		carbine9(speed,clock,zoom)
		return
	if gear==6:
		wielder(speed,clock)
		return
	if gear==5:
		var bob:=clampf(speed/6.,0.,1.)
		var rise:=49.*pow(maxf(0.,1.-swap_age/.16),2.)
		paint_weapon(main,"BFGGA0",200.,Vector2(sin(clock*8.)*3.*bob,2.+rise))
		main.self_modulate=Color.WHITE
		spark.hide()
		return
	var t:=shot_age
	var gun:String="CHGGA0" if gear==7 else ["SHTGA0","","PLSGA0","MISGA0"][gear]
	var fire:=""
	var bob:=clampf(speed/6.,0.,1.)
	var offset:=Vector2(sin(clock*8.)*3.*bob,2.+absf(cos(clock*8.))*2.7*bob)
	offset.y+=49.*pow(maxf(0.,1.-swap_age/.16),2.)
	offset.y+=pow(maxf(0.,1.-t/.18),2.)*(8. if gear==0 else 4.)
	var baseline:=168.
	match gear:
		0:
			if double_barrel:
				var seq:="AABBCDDEEFGGHBA"
				var ix:=mini(seq.length()-1,int(t*seq.length()/.84))
				gun="SHT2"+seq[ix]+"0"
				if t<.095:fire="SHT2I0" if t<.044 else "SHT2J0"
			else:
				var seq:="AAABCDDCBA"
				gun="SHTG"+seq[mini(9,int(t/.047))]+"0"
				if t<.089:fire="SHTFA0" if t<.044 else "SHTFB0"
		7:
			baseline=200.
			if t<.098:
				if flip:gun="CHGGB0"
				if t<.049:fire="CHGFA0" if flip else "CHGFB0"
			offset.x=0.
		2:
			if t<.073:fire="PLSFA0" if flip else "PLSFB0"
			if t>.102 and t<.31:gun="PLSGB0"
		3:
			baseline=200.
			if t<.25:
				gun="MISGB0"
				fire="MISF"+"ABCD"[mini(3,int(t/.0625))]+"0"
	paint_weapon(main,gun,baseline,offset)
	if gear==7 and fittings9!=null:
		if fittings9.key(7)=="turret" and fittings9.spin>0.:
			main.texture=cannon9.sleeves(main.texture,ceili(3.*fittings9.spin),false,t<.044)
		elif fittings9.barrier>0.:
			main.texture=cannon9.sleeves(main.texture,0,true,fittings9.charge9>=fittings9.LAUNCH)
	main.self_modulate=Color(1.3,1.14,1.02) if t<.063 else Color(.96,.93,.91)
	spark.visible=not fire.is_empty()
	if spark.visible:paint_weapon(spark,fire,baseline,offset)

func paint_weapon(rect:TextureRect,key:String,baseline:float,offset:Vector2)->void:
	var tex:=Doom.gfx(key)
	var origin:Vector2=-Doom.lib.offsets[key]-Vector2(160,baseline)+offset
	var unit:=clampf(size.y/193.,3.6,5.5)
	var scale_px:=Vector2(unit,unit*1.10)
	var dims:=tex.get_size()*scale_px
	var p:Vector2=(origin*scale_px+Vector2(0,0.)).round()
	rect.texture=tex
	rect.offset_left=p.x
	rect.offset_top=p.y
	rect.offset_right=p.x+roundf(dims.x)
	rect.offset_bottom=p.y+roundf(dims.y)

var ballista:=preload("res://ballista39.gd").new()
var blade_progress:=0.
func position_pixel(rect:TextureRect,tex:Texture2D,base:Vector2)->void:
	var unit:=clampf(size.y/193.,3.6,5.5)
	var scale_px:=Vector2(unit,unit*1.10)
	var p:=((base-Vector2(tex.get_width()*.5,tex.get_height()))*scale_px).round()
	rect.texture=tex
	rect.position=Vector2(size.x*.5,size.y)+p
	rect.size=(tex.get_size()*scale_px).round()
func wielder(speed:float,clock:float)->void:
	var moving:=clampf(speed/6.,0.,1.)
	var offset:=Vector2(sin(clock*8.)*2.5*moving,2.+absf(cos(clock*8.))*2.4*moving)
	var rise:float=76.*pow(maxf(0.,1.-swap_age/.17),2.)
	var recoil:=smoothstep(.0,.042,shot_age)*(1.-smoothstep(.042,.29,shot_age))
	offset.y+=rise+recoil*(14. if trigger_mod else 10.)
	var frame:=clampi(ceili(blade_progress*4.),0,4)
	if shot_age<.29:
		frame=(8 if trigger_mod else 5) if shot_age<.061 else ((9 if trigger_mod else 6) if shot_age<.156 else 7)
	position_pixel(main,ballista.frame(frame),offset)
	main.self_modulate=Color.WHITE.lerp(Color(1.13,1.03,.96),blade_progress*(.89+.11*sin(clock*20.)))
	spark.visible=shot_age<.113
	if spark.visible:
		spark.self_modulate=Color.WHITE
		position_pixel(spark,ballista.sparks[mini(2,int(shot_age*25.))],offset+Vector2(0,-22))
var cannon9:=preload("res://arsenal9/cannon.gd").new()
var fittings9:RefCounted
const Idle16=preload("res://arsenal9/idle.gd")

func heavy_plate(phase:int,action:int)->Texture2D:
	var fitted:=Idle16.equipped(fittings9,1,&"m1")
	var count:int=fittings9.rack if action==2 else 6
	return cannon9.frame(phase,action,count,fitted)

func carbine9(speed:float,clock:float,zoom:bool)->void:
	var micro:bool=fittings9!=null and fittings9.key(1)=="micro" and fittings9.spin>0.
	var mode:=2 if micro else (1 if zoom else 0)
	var age:=shot_age
	var phase:=1 if age<.042 else (2 if age<.075 else (3 if age<.113 else 0))
	var bob:=clampf(speed/6.,0.,1.)*absf(sin(clock*8.))
	var lift:float=69.*pow(maxf(0.,1.-swap_age/.16),2.)
	var kick:float=(9. if trigger_mod else 5.)*(1.-smoothstep(.0,.13,age))
	var off:=Vector2(0.,4.+bob*2.7+lift+kick+(6. if zoom else 0.))
	position_pixel(main,heavy_plate(phase,mode),off)
	main.self_modulate=Color.WHITE
	spark.visible=age<(.096 if trigger_mod else .071)
	if spark.visible:
		spark.self_modulate=Color.WHITE
		var delta:Vector2=main.size/main.texture.get_size()
		spark.texture=cannon9.flash(mini(2,int(age*36.)),mode)
		spark.size=spark.texture.get_size()*delta
		spark.position=main.position+(cannon9.TIP-Vector2(27.5,34.5))*delta

func align9(gear:int)->void:
	# Rotation of the primary plates is handled only by the A6 stance.
	var px:=preload("res://combat56/muzzle57.gd").pixel(self,gear)
	var move:=size.x*.5-px.x
	main.position.x+=move
	if spark.visible:spark.position.x+=move
