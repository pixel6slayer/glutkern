extends "res://architecture.gd"
const Lex=preload("res://i18n/lex.gd")
## Stages are normal 3D geometry. Only the lab chooses a builder. An episode
## inside a mission can instead bind its own live scene nodes to Timeline.
var script_data:Dictionary
var names:Dictionary={}
var trim:=false
var low:=false
var accent:Color
var rim:Color
var looks:=preload("res://exposure.gd").new()
var id_clock:=0.

func _ready()->void:
	chapter=Doom.zone
	is_compat=RenderingServer.get_current_rendering_method()!="forward_plus"
	environment()
	accent=Color(script_data.palette[0])
	rim=Color(script_data.palette[1])
	room_env.ambient_light_color=Color(script_data.palette[2])
	room_env.ambient_light_energy=.39 if not low else .55
	room_env.fog_enabled=true
	room_env.fog_density=.009 if script_data["set"]=="street" else .004
	room_env.fog_light_color=rim.lerp(Color("131622"),.76)
	room_env.volumetric_fog_enabled=not (is_compat or trim)
	room_env.volumetric_fog_density=.016
	room_env.volumetric_fog_albedo=room_env.fog_light_color
	if low:room_env.glow_enabled=false
	var sky:=Sky.new()
	var atmosphere:=ShaderMaterial.new()
	atmosphere.shader=preload("res://occultation.gdshader")
	atmosphere.set_shader_parameter("sun_axis",Vector3(.16,.18,-1.))
	atmosphere.set_shader_parameter("radius",.213 if chapter==3 else .095)
	atmosphere.set_shader_parameter("ash",Vector3(.012,.036,.088) if chapter==3 else Vector3(.38,.095,.044))
	atmosphere.set_shader_parameter("ember",Vector3(.07,.62,1.3) if chapter==3 else Vector3(1.,.31,.048))
	sky.sky_material=atmosphere
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	room_env.sky=sky
	room_env.background_mode=Environment.BG_SKY
	room_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var pigment:=CanvasLayer.new()
	pigment.layer=1
	add_child(pigment)
	var sheet:=ColorRect.new()
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pigment.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grade:=ShaderMaterial.new()
	grade.shader=preload("res://stock.gdshader")
	grade.set_shader_parameter("blue",Vector3(.77,.96,1.18))
	sheet.material=grade
	DisplayHDR.track_environment(room_env,grade)
	add_child(looks)
	looks.arch=self
	looks.zone=chapter
	looks.warm=accent
	looks.frost=rim
	mat("hot",accent,"",accent,2.4)
	mat("cool",rim,"",rim,1.95)
	mat("dark",Color("171921"))
	mat("ink",Color("090d16"))
	mats["lava"]=material("LAVA1",.04,1.)
	door=AnimatableBody3D.new()
	add_child(door)
	match script_data["set"]:
		"street":street()
		"outpost":outpost()
		"orbit":orbit()
		"breach":breach()
		"vault":vault()
	warm_light=fixture("key",accent,script_data.key,not low)
	opposite_light=fixture("rim",rim,script_data.rim,not trim)
	pool=fixture("fill",Color("ffe2c4"),script_data.fill,false)
	configure_shadow_channels()
	if not low:looks.drift(false)

func fixture(key:String,col:Color,values:Array,cast:bool)->SpotLight3D:
	var light:=spot(col,values[2],cast)
	light.position=Vector3(values[0][0],values[0][1],values[0][2])
	light.look_at(Vector3(values[1][0],values[1][1],values[1][2]))
	light.spot_angle=49.
	light.shadow_blur=.37
	names[key]=light
	if not low:looks.haze(light.position,Vector3(values[1][0],values[1][1],values[1][2]),3.,col,.105)
	return light

func lamp(key:String,p:Vector3,c:Color,power:float,radius:float)->void:
	bulb(p,c,power,radius)
	names[key]=local_fills.back()

func group(key:String,p:Vector3)->Node3D:
	var root:=Node3D.new()
	root.name=key
	root.position=p
	names[key]=root
	add_child(root)
	return root

func mount_rails(_who:RefCounted)->void:
	pass

func animate(t:float)->void:
	if get_parent().live:id_clock+=t
	else:id_clock=t
	update_art(id_clock)
	for l in sprite_lights:
		var b:SpotLight3D=sprite_lights[l]
		b.light_color=l.light_color
		b.light_energy=l.light_energy
		b.transform=l.transform

func signal_cue(key:String)->void:
	if names.has(key) and names[key] is GPUParticles3D:names[key].restart()

func shower(key:String,p:Vector3,c:Color)->void:
	var jet:=GPUParticles3D.new()
	names[key]=jet
	jet.emitting=false
	jet.one_shot=true
	jet.lifetime=1.22
	jet.explosiveness=.77
	jet.amount=21 if trim else 78
	jet.position=p
	var flow:=ParticleProcessMaterial.new()
	flow.direction=Vector3(0,.27,1)
	flow.spread=81.
	flow.initial_velocity_min=2.2
	flow.initial_velocity_max=7.8
	flow.gravity=Vector3.DOWN*14.
	flow.scale_min=.5
	flow.scale_max=1.6
	jet.process_material=flow
	var shard:=BoxMesh.new()
	shard.size=Vector3(.029,.053,.025)
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=c*2.7
	shard.material=m
	jet.draw_pass_1=shard
	jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jet)

func deck(w:float,d:float,tile:String,solid:bool=false)->void:
	slab(Vector3(0,-.25,0),Vector3(w,.5,d),tile,solid)
	if not (low or is_compat):looks.plane(Vector3(0,.016,0),w*.96,d*.97,.32,.6,.05)

func street()->void:
	deck(27,65,"FLOOR4_8")
	for s in [-1,1]:
		slab(Vector3(9*s,.16,0),Vector3(4,.32,58),"STONE2")
		for i in 12:
			box(Vector3(1.7*s,.02,16-i*3.4),Vector3(.135,.025,1.7),"cool")
		for i in 6:
			var z:=13.-7.*i
			var h:float=[12,19,10,14,24,15][(i+2+s)%6]
			var tile:String=["BRICK7","BRICK1","GRAY1","BRICK5"][(i+2+s)%4]
			slab(Vector3(s*11.9,h*.5,z),Vector3(6,h,6.8),tile)
			slab(Vector3(s*8.83,1.79,z),Vector3(.28,3.54,5.6),"METAL4")
			panel(Vector3(s*8.6,1.7,z),4.,3.23,"BIGDOOR1",0.,-s*PI/2)
			for j in int(h/3)-1:
				if (i+j*2+s)%5==0:continue
				slab(Vector3(s*8.72,3.8+j*3,z),Vector3(.65,.24,6.83),"SUPPORT3")
				for k in [-1,1]:
					var lit:bool=(i+2*j+k+s)%4==0
					box(Vector3(s*8.85,5.2+j*3,z+k*1.56),Vector3(.22,1.95,2.05),"hot" if lit else "ink")
					slab(Vector3(s*8.62,5.2+j*3,z+k*1.56),Vector3(.13,2.03,.095),"METAL")
			if i%2:
				prop(Vector3(7.7*s,.33,z),"TRE2","A",.056)
				for k in 6:
					var v:=slab(Vector3(s*(6.6+k*.32),.25+k*.09,z-2.+k*.74),Vector3(1.7,.6,1.9),tile,false,k*.49)
					v.rotation.z=.51*k
		for i in 4:
			slab(Vector3(s*6.86,2.4,10-i*7),Vector3(.16,4.8,.18),"METAL")
			box(Vector3(s*6.1,4.64,10-i*7),Vector3(1.65,.14,.42),"cool")
		beam(Vector3(s*8.,8.4,-5.),Vector3(s*6.66,.15,-1.7),.48,.5,"dark")
		for j in 3:
			slab(Vector3(s*(5.+j*4.),4.+j,-31.),Vector3(3.2,8.+j*2,5.),"BRICK4",false,.11*j)
			prop(Vector3(s*(2.5+j*1.35),0.,-21-j),"FCAN","ABC",.23)
			looks.gleam(Vector3(s*(2.6+j*1.35),4.,-20.-j),7.,accent,1.28,true)
	text_sign("EVAC   04",Vector3(0,4.24,-10.9),.057,Color("fff0ba"))
	slab(Vector3(0,4.35,-11.2),Vector3(13.1,1.24,.5),"METAL5")
	for s in [-1,1]:slab(Vector3(6.1*s,2,-11.2),Vector3(.6,4,.52),"SUPPORT3")
	var truck:=group("truck",Vector3(-3.7,0,-6))
	for s in [-1,1]:
		for z in [-2.2,1.9]:
			box(Vector3(s*1.27,.55,z),Vector3(.52,1.1,1.1),"dark",false,0,truck)
		slab(Vector3(s*1.41,1.82,.8),Vector3(.24,1.44,4.23),"TEKGREN1",false,0.,.04,0.,truck)
		box(Vector3(1.2*s,1.12,3.02),Vector3(.42,.2,.11),"hot",false,0,truck)
	slab(Vector3(0,.95,0),Vector3(3.1,.55,6.),"METAL",false,0.,.04,0.,truck)
	slab(Vector3(0,2.05,-2.16),Vector3(3.1,1.94,1.66),"TEKGREN1",false,0.,.04,0.,truck)
	box(Vector3(0,2.42,-1.3),Vector3(2.18,.69,.05),"ink",false,0,truck)
	lamp("alarm",Vector3(-3.,3.45,-5),rim,4.,7.)
	lamp("flare",Vector3(1,5,-18),accent,8.,14.)
	shower("debris",Vector3(6.6,6,-3.3),accent)

func outpost()->void:
	deck(14,15,"FLOOR4_8")
	slab(Vector3(0,5,0),Vector3(14,.55,15),"CEIL3_3")
	for s in [-1,1]:
		slab(Vector3(0,2.42,s*7),Vector3(14,5,1),"TEKGREN1")
		slab(Vector3(s*6.75,2.42,0),Vector3(.6,5,14),"TEKWALL1")
		for z in [-5,-1,3,6]:
			slab(Vector3(s*6.16,2.4,z),Vector3(.6,5,.65),"SUPPORT3")
			slab(Vector3(s*3.55,4.6,z),Vector3(5.9,.45,.48),"METAL")
			box(Vector3(s*3.55,4.32,z),Vector3(2.46,.1,.31),"cool")
		for x in 3:
			slab(Vector3(s*(2.5+x*1.44),1.04,-6.),Vector3(1.46,2.08,.97),"METAL2")
			panel(Vector3(s*(2.5+x*1.44),1.42,-5.49),1.38,1.17,"COMPSTA1" if x==1 else "COMPSTA2",.89)
			box(Vector3(s*(2.5+x*1.44),2.3,-5.94),Vector3(1.19,.095,.66),"hot" if x==2 else "cool")
		prop(Vector3(s*1.98,0,-4.8),"TLMP","ABCD",.031)
	panel(Vector3(0,2.19,-6.45),3.7,4.32,"BIGDOOR2")
	text_sign(Lex.t("film.set.00"),Vector3(0,4.49,-6.39),.037,accent)
	slab(Vector3(0,.48,-1.4),Vector3(2.35,.96,1.35),"METAL6")
	slab(Vector3(0,.989,-1.4),Vector3(2.57,.097,1.5),"COMPBLUE",false,0.,.021,.76)
	for i in 8:
		box(Vector3((i-3.5)*.24,1.054,-1.4+.22*cos(i)),Vector3(.18,.032,.24),"hot" if i==4 else "cool")
	var reel:=group("relay",Vector3(-1,1.11,-.86))
	slab(Vector3.ZERO,Vector3(.36,.17,.22),"SHAWN2",false,0.,.017,0.,reel)
	box(Vector3(0,.1,0),Vector3(.26,.046,.16),"hot",false,0.,reel)
	lamp("screen",Vector3(.11,1.39,-1.26),rim,1.62,3.6)
	lamp("alarm",Vector3(1.4,3.6,-4.4),accent,2.,5.)
	for i in 3:slab(Vector3(4.5+.14*i,.44+.86*i,-3.8),Vector3(1.34,.86,1.12),"METAL3",false,i*.19)

func orbit()->void:
	deck(16,35,"CEIL3_3")
	for s in [-1,1]:
		slab(Vector3(7.5*s,4,0),Vector3(1,8,36),"SPACEW3")
		for i in 10:
			var z:=16-i*3.4
			slab(Vector3(6.7*s,4,z),Vector3(.88,8,.64),"SHAWN2")
			slab(Vector3(3.43*s,7.36,z),Vector3(6.84,.5,.5),"METAL4")
			box(Vector3(1.75*s,7.08,z),Vector3(2.4,.09,.16),"cool")
			slab(Vector3(1.8*s,.032,z),Vector3(.06,.046,3.37),"TEKLITE",false,0.,.04,1.)
		for i in 3:
			var z:=8.-6.*i
			for y in [.31,4.32]:
				slab(Vector3(s*3.8,y,z),Vector3(3.27,.64,3.27),"METAL4",false,.2)
				box(Vector3(s*3.8,y+(.33 if y<1 else -.33),z),Vector3(2.87,.046,2.87),"hot")
			for a in [-1,1]:slab(Vector3(s*4.77,2.36,z+a*1.41),Vector3(.34,4,.27),"SILVER2")
			var glass:=CylinderMesh.new()
			glass.height=3.5
			glass.top_radius=1.44
			glass.bottom_radius=1.44
			glass.radial_segments=24
			glass.material=looks.glass(Color(.13,.74,.89,.16),.36)
			glass.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			var tube:=MeshInstance3D.new()
			tube.position=Vector3(s*3.8,2.33,z)
			tube.mesh=glass
			tube.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tube)
			panel(Vector3(s*3.8,4.41,z+1.71),1.44,.45,"COMPWERD",.46)
			looks.haze(Vector3(s*3.8,4.13,z),Vector3(s*3.8,.66,z),2.6,accent,.19)
			if not trim or i==1:bulb(Vector3(s*3.38,1.08,z+.63),accent,1.47,4.)
		slab(Vector3(s*5.2,3.96,-8.),Vector3(5,8,1.),"SPACEW3")
		var leaf:=group("irisL" if s<0 else "irisR",Vector3(s*1.36,2.94,-8))
		panel(Vector3.ZERO,2.72,6.,"BIGDOOR1",.0,0.,leaf)
		box(Vector3(-s*1.29,0,.056),Vector3(.058,5.92,.025),"hot",false,0.,leaf)
		slab(Vector3(s*5.,3.8,-17.33),Vector3(.45,8,.7),"SHAWN2")
		beam(Vector3(s*5,7.5,-17.33),Vector3(s*3.1,5.85,-17.33),.4,.38,"dark")
		slab(Vector3(s*6.37,1.23,-15),Vector3(1.32,2.49,4.),"COMPTALL")
	slab(Vector3(0,7.9,0),Vector3(16,.51,35),"CEIL3_3")
	slab(Vector3(0,7.,-8),Vector3(7.,2.2,1.1),"SHAWN2")
	slab(Vector3(0,.41,-17.42),Vector3(15,.83,.68),"METAL4")
	slab(Vector3(0,6.63,-17.42),Vector3(15,1.58,.68),"METAL4")
	text_sign(Lex.t("film.set.01"),Vector3(0,6.46,-7.41),.03,accent)
	var array:=group("array",Vector3(-12,5,-36))
	slab(Vector3.ZERO,Vector3(3,3,7),"SPACEW3",false,0.,.08,0.,array)
	for s in [-1,1]:
		slab(Vector3(4.7*s,0,0),Vector3(7.6,.4,.5),"SHAWN2",false,0.,.06,0.,array)
		for j in 3:
			slab(Vector3(s*(3+j*2.35),0.,.1),Vector3(2.25,4.6,.15),"COMPBLUE",false,0.,.065,.36,array)
	lamp("alarm",Vector3(.2,4.2,-6.8),Color("ff2e18"),0.,8.)
	shower("short",Vector3(2,5,-6.55),rim)

func hall(w:float,h:float,wall:String,floor_tile:String)->void:
	deck(w*2,30,floor_tile,true)
	slab(Vector3(0,h,0),Vector3(w*2,.51,30),wall,true)
	for s in [-1,1]:
		slab(Vector3(s*w,h*.5,0),Vector3(.56,h,30),wall,true)
		slab(Vector3(0,h*.5,s*14.64),Vector3(w*2,h,.61),wall,true)
		for z in [-11,-4,4,11]:
			slab(Vector3(s*(w-.61),h/2.,z),Vector3(1.16,h,1.44),"SUPPORT3",true)
			box(Vector3(s*(w-1.23),h/2.,z),Vector3(.068,h*.79,.35),"hot")
		for z in [-2.7,5.5]:
			var x:float=s*(w-4.)
			slab(Vector3(x,1.1,z),Vector3(2.2,2.2,2.7),wall,true)
			slab(Vector3(x,2.25,z),Vector3(2.22,.11,2.72),"SUPPORT3",true)
			box(Vector3(x,1.94,z+1.36),Vector3(1.95,.069,.061),"cool")

func breach()->void:
	hall(10.,9.2,"TEKWALL1","FLOOR4_8")
	for s in [-1,1]:
		slab(Vector3(s*6.71,4.5,-6),Vector3(6.6,9,1.3),"METAL2",true)
		slab(Vector3(s*3.61,3.16,-5.24),Vector3(.42,6.32,.42),"SUPPORT3",true)
		slab(Vector3(s*4.75,7.96,2.1),Vector3(.64,.62,23.),"PIPE2")
		for z in [1,8]:
			slab(Vector3(0,7.45,z),Vector3(19,.5,.56),"METAL5")
			box(Vector3(s*3.,7.14,z),Vector3(3.65,.16,.44),"cool")
		panel(Vector3(s*5.9,3.25,-5.31),3.64,3.15,"COMPSTA2",.34)
		prop(Vector3(4.1*s,0,-4.5),"TLMP","ABCD",.039)
		var chunk:=group("lintelL" if s<0 else "lintelR",Vector3(s*2.33,5.47,-4.86))
		slab(Vector3.ZERO,Vector3(4.54,.56,.65),"METAL7",false,0.,.04,0.,chunk)
		box(Vector3(0,-.33,0),Vector3(3.78,.11,.21),"hot",false,0.,chunk)
		shower("jetL" if s<0 else "jetR",Vector3(s*2.65,4.47,-4.7),accent)
	slab(Vector3(0,7.21,-6),Vector3(7,4.18,1.3),"METAL5",true)
	var gate:=group("gate",Vector3(0,2.56,-6.))
	panel(Vector3.ZERO,6.78,5.15,"BIGDOOR3",0.,0.,gate)
	text_sign("D  /  16",Vector3(0,6.72,-5.26),.046,rim)
	lamp("alarm",Vector3(0,4.81,-3.76),accent,0.,10.)
	lamp("blast",Vector3(0,2.2,-5.18),Color("ff9938"),0.,15.)
	panel(Vector3(0,3,-14.27),8.,6.,"PIPEWAL1",.1)

func vault()->void:
	hall(13.,16.,"GSTONE1","STONE2")
	for s in [-1,1]:
		slab(Vector3(s*8.46,8,-9.6),Vector3(9.4,16,1.3),"STONE2",true)
		for z in [-9,0,9]:
			var x:float=11.1*s
			beam(Vector3(x,9.,z),Vector3(.04*s,15.7,z),.94,.83,"dark")
			slab(Vector3(x,5.35,z),Vector3(1.74,10.7,1.96),"MARBFACE",true)
			panel(Vector3(x,6,z+1.02),1.57,2.71,"GSTSATYR",.14)
		for x in [4.71,7.3,10.1]:
			slab(Vector3(x*s,7.,-8.3),Vector3(.8,14.,1.36),"SUPPORT3",true)
			box(Vector3(x*s,6.55,-7.58),Vector3(.31,11.67,.075),"hot")
			prop(Vector3(x*s,.0,-7.28),"FCAN","ABC",.072)
			looks.gleam(Vector3(x*s,1.84,-7.12),3.4,accent,.88,true)
		for z in [-5.,2.,9.]:
			prop(Vector3(8.97*s,.0,z),"TBLU","ABCD",.046)
		lamp("fireL" if s<0 else "fireR",Vector3(s*5.22,2.92,-6.5),accent,4.5,8.)
		shower("chainL" if s<0 else "chainR",Vector3(s*3.6,6.82,-8.1),accent)
	slab(Vector3(0,11.46,-9.6),Vector3(8,9,1.47),"STONE2",true)
	panel(Vector3(0,10.4,-8.78),6.,5.8,"GSTGARG",.44)
	panel(Vector3(0,4.3,-14.26),8.,8.55,"REDWALL",.53)
	var gate:=group("gate",Vector3(0,3.52,-9.24))
	for x in range(-6,7):
		slab(Vector3(.56*x,0,0),Vector3(.24,7.27,.3),"METAL",false,0.,.038,0.,gate)
	for y in [-3.35,-1.13,1.13,3.35]:
		slab(Vector3(0,y,0),Vector3(7.49,.22,.52),"METAL4",false,0.,.04,0.,gate)
	lamp("forge",Vector3(.24,4.23,-13.21),accent,8.,9.)

# Original bitmap lettering from the mounted game. The sign itself is a
# physical, lit quad. Its single texture lives only for this set's lifetime.
func text_sign(t:String,p:Vector3,px:float,color:Color,yaw:float=0.)->void:
	var letters:Array=[]
	var w:=6
	var h:=12
	for i in t.length():
		var key:="STCFN%03d"%t.unicode_at(i)
		var src:Image=Doom.lib.patch(key) if Doom.lib.directory.has(key) else null
		letters.append(src)
		w+=(src.get_width()+1) if src else 4
		if src:h=maxi(h,src.get_height()+4)
	var img:=Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
	img.fill(Color("0b121a"))
	for y in [0,h-1]:img.fill_rect(Rect2i(0,y,w,1),Color("795440"))
	var x:=3
	for src in letters:
		if not src:
			x+=4
			continue
		for v in src.get_height():
			for u in src.get_width():
				var dot:Color=src.get_pixel(u,v)
				if dot.a>.5:
					var light:=color*(.33+.67*dot.v)
					light.a=1.
					img.set_pixel(x+u,2+v,light)
		x+=src.get_width()+1
	var signboard:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(w,h)*px*1.52
	var m:=StandardMaterial3D.new()
	m.albedo_texture=ImageTexture.create_from_image(img)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.emission_enabled=true
	m.emission_texture=m.albedo_texture
	m.emission=Color.WHITE
	m.emission_energy_multiplier=1.17
	quad.material=m
	signboard.mesh=quad
	signboard.position=p
	signboard.rotation.y=yaw
	signboard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(signboard)
