extends Node3D
const SignText45=preload("res://i18n/lex.gd")
## Original geometry for the hangar light laboratory. No original map data.
var mats: Dictionary = {}
var chapter:=0
var props:Array[Dictionary]=[]
var drums:Array[Sprite3D]=[]
var flows:Array[Dictionary]=[]
var time_key:=-1
const SKINS={
"wall":"STARTAN3","walk":"FLOOR4_8","dark":"METAL1","deck":"FLOOR0_1","stage":"FLOOR4_8","hazard":"CEMENT5","rust":"SUPPORT3","trim":"SHAWN2","ink":"DOORTRAK","concrete":"GRAY1","floorline":"STEP1",
"pump_tile":"ICKWALL3","pump_concrete":"BROWNGRN","pump_ash":"FLOOR5_4","pump_rebar":"METAL","pump_bone":"STEP2","pump_smoke":"SLADWALL","pump_chip":"PIPE2",
"vein":"STONE2","slate":"STONE3","obsidian":"METAL1","brass":"SUPPORT3"}

var door: AnimatableBody3D
const ROOM_LAYER:=1
const SPRITE_LAYER:=2
const RIG_LAYER:=4

var warm_light: SpotLight3D
var opposite_light: SpotLight3D
var lamp_head: Node3D
var cool_head: Node3D
var is_compat: bool
var room_env: Environment
var ambient_fill: DirectionalLight3D
var pool: SpotLight3D
var sprite_lights: Dictionary = {}
var rig_on_sprites := false
var active_source := 0
var local_fills: Array[OmniLight3D] = []
var mobile_render_trim:=false

func _ready() -> void:
	chapter=Doom.zone
	is_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	mat("wall", Color.WHITE, "wall")
	mat("deck", Color(0.91,0.94,1.0), "deck")
	mat("walk", Color(0.82,0.92,0.92), "walk")
	mat("dark", Color(0.79,0.88,0.92), "dark")
	mat("rust", Color(0.94,0.87,0.75), "rust")
	mat("concrete", Color(0.59,0.62,0.61), "concrete")
	mat("hazard", Color(0.85,0.92,0.88), "warning")
	mat("trim", Color("#465b5c"))
	mat("ink", Color("#253536"))
	mat("floorline", Color("#84714d"))
	mat("stage", Color("#c0c6d3"), "concrete")
	mat("hot", Color("#f0a144"), "", Color("#ff9d38"), 1.65)
	mat("cool", Color("#62ced1"), "", Color("#54cbd8"), 1.3)
	mat("red", Color("#fa5938"), "", Color("#ff3e19"), 1.7)
	mat("white", Color("#8abdb8"), "", Color("#bfe9da"), 1.15)
	mat("arc_core", Color("#f9fefe"), "", Color("#c7eeff"), 4.1)
	mat("warning_core", Color("#ff9062"), "", Color("#fd4324"), 2.5)
	environment()
	build_shell()
	build_portal()
	build_walks()
	build_machines()
	build_lighting()
	build_contrast_accents()
	apply_contrast()
	if Doom.active:detail_pass()
	var design:=preload("res://exposure.gd").new()
	add_child(design)
	design.bind(self)
	preload("res://visual55/atmosphere.gd").bind(self,design.grade,design)
	DisplayHDR.track_environment(room_env,design.grade)
	configure_shadow_channels()
	set_source(0)

func mat(k: String, color: Color, tex: String = "", emission: Color = Color.BLACK, power: float = 0.0) -> void:
	if Doom.active and SKINS.has(k):
		var tile:String=SKINS[k]
		if k=="deck":tile=["FLOOR0_1","FLOOR5_4","FLAT5_4","FLOOR4_8","FLAT5_4","DEM1_5"][chapter]
		if k=="wall":tile=["STARTAN3","STARG1","CEMENT2","COMPBLUE","STONE","GSTONE1"][chapter]
		if k=="slate" and chapter==3:tile="TEKWALL4"
		if k=="vein" and chapter==3:tile="STARG1"
		if k=="slate" and chapter==2:tile="BROWN1"
		if k=="rust" and chapter==2:tile="PIPE2"
		var surface:=material(tile,.035)
		if k in ["ink","trim","dark"]:surface.albedo_color=Color("afa9a7")
		mats[k]=surface
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.84
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if not tex.is_empty():
		m.albedo_texture = load("res://textures/" + tex + ".png")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.46,0.46,0.46) if tex != "warning" else Vector3(1.05,1.05,1.05)
	if power > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = power
	mats[k] = m

func box(p: Vector3, v: Vector3, k: String, hit: bool = false, yaw: float = 0.0, parent: Node3D = self) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = v
	i.mesh = b
	i.material_override = mats[k]
	i.position = p
	i.rotation.y = yaw
	parent.add_child(i)
	if hit:
		var s := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = v
		s.shape = shape
		if parent is CollisionObject3D:
			parent.add_child(s)
			s.position = p
			s.rotation.y = yaw
		else:
			var body := StaticBody3D.new()
			i.add_child(body)
			body.add_child(s)
	return i

func beam(a: Vector3, b: Vector3, width: float, depth: float, k: String) -> void:
	var delta: Vector3 = b-a
	var o := box((a+b)*0.5, Vector3(width, width, delta.length()), k)
	if absf(delta.normalized().dot(Vector3.UP)) < 0.999:
		o.look_at(b,Vector3.UP)
	else:
		o.rotation.x = PI * 0.5

func text_sign(t: String, p: Vector3, px: float, color: Color, yaw: float=0.0) -> void:
	if Doom.active:return
	var x := Label3D.new()
	if t.begins_with("@"):
		x.set_meta("ui_key",t.substr(1))
		x.text=SignText45.t(t.substr(1))
	else:x.text=t
	x.pixel_size = px
	x.font_size = 56
	x.outline_size = 0
	x.modulate = color
	x.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	x.rotation.y = yaw
	x.position = p
	x.no_depth_test = false
	add_child(x)

func bulb(p: Vector3, color: Color, power: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = color
	light.light_energy = power
	light.set_meta("previous_energy",power)
	local_fills.append(light)
	light.omni_range = radius
	light.omni_attenuation = 1.65
	light.light_volumetric_fog_energy = 0.09
	add_child(light)

func environment() -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	room_env=e
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#192734")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.61,0.76,0.84)
	e.ambient_light_energy = 0.54
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	if not is_compat:
		e.glow_enabled = true
		e.glow_intensity = 0.46
		e.glow_strength = 0.77
		e.glow_bloom = 0.045
		e.glow_hdr_threshold = 1.0
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.012
		e.volumetric_fog_length = 36.0
		e.volumetric_fog_temporal_reprojection_enabled = false
	e.fog_enabled = true
	e.fog_density = 0.009
	e.fog_light_color = Color("#495e65")
	e.fog_light_energy = 0.40
	world.environment = e
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-53,-24,0)
	sun.light_energy = 0.24
	sun.light_volumetric_fog_energy = 0.09
	sun.light_color = Color("#9fc9fa")
	add_child(sun)
	ambient_fill=sun

func build_shell() -> void:
	box(Vector3(0,-0.23,-4),Vector3(24,0.44,36),"deck",true)
	# A matte, relatively pale strip gives the moving shadows a readable surface.
	for i in range(5):
		var tile:=box(Vector3(0,-0.003,2.4-float(i)*2.18),Vector3(4.21,0.014,2.15),"stage")
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(Vector3(0,7.15,-3),Vector3(24,0.35,35),"dark",true)
	box(Vector3(0,3.575,13.2),Vector3(24,7.15,0.45),"dark",true)
	box(Vector3(0,3.575,-18.3),Vector3(24,7.15,0.48),"wall",true)
	for side in [-1,1]:
		var s := float(side)
		box(Vector3(11.9*s,3.56,-2.7),Vector3(0.45,7.12,32),"wall",true)
		box(Vector3(11.63*s,0.45,-2.8),Vector3(0.15,0.9,31),"concrete")
		box(Vector3(11.55*s,1.25,-2.8),Vector3(0.16,0.16,31),"ink")
		box(Vector3(11.58*s,4.35,-3.0),Vector3(0.26,0.28,30),"rust")
		for z in [-15.0,-10.0,-5.0,0.0,5.0,10.0]:
			box(Vector3(11.0*s,3.3,z),Vector3(1.1,6.6,0.75),"dark",true)
			box(Vector3(10.43*s,2.1,z),Vector3(0.15,3.2,0.38),"rust")
			box(Vector3(10.30*s,3.75,z),Vector3(0.11,0.42,0.13),"cool" if side==1 else "hot")
			beam(Vector3(s*10.4,4.7,z),Vector3(s*7.7,6.78,z),0.38,0.38,"dark")
			for q in [-1.0,1.0]:
				box(Vector3(11.44*s,2.55,z+q),Vector3(0.047,0.065,1.25),"trim")
		box(Vector3(s*2.15,0.005,-1.35),Vector3(0.09,0.018,22.9),"floorline")
		for n in range(9):
			box(Vector3(s*2.3,0.009,9.5-float(n)*2.12),Vector3(0.19,0.018,0.045),"floorline")
	for z in [-15.0,-9.6,-4.0,0.75,6.0]:
		box(Vector3(0,6.66,z),Vector3(23,0.59,0.43),"dark")
		box(Vector3(0,6.31,z),Vector3(22.8,0.1,0.10),"trim")
	for x in [-5.7,5.7]:
		box(Vector3(x,6.15,-6),Vector3(0.21,0.27,19),"rust")
		for z in [-13.0,-7.0,-0.5]:
			box(Vector3(x,5.99,z),Vector3(1.3,0.033,0.27),"white")
			box(Vector3(x,6.05,z),Vector3(1.55,0.13,0.42),"dark")

func build_portal() -> void:
	# Entrance silhouette so the far interior is revealed while walking.
	for p in [-1.0,1.0]:
		box(Vector3(p*5.65,2.7,6.0),Vector3(3.75,5.4,1.22),"wall",true)
		box(Vector3(p*3.86,2.7,6.75),Vector3(0.36,5.4,0.26),"rust")
		box(Vector3(p*4.29,1.9,6.93),Vector3(0.16,1.9,0.065),"cool")
		box(Vector3(p*3.99,0.45,6.83),Vector3(0.64,0.89,0.1),"hazard")
		beam(Vector3(p*3.84,3.65,6.75),Vector3(p*3.03,4.63,6.75),0.3,0.55,"trim")
	box(Vector3(0,5.74,6.0),Vector3(15.1,2.6,1.22),"dark",true)
	box(Vector3(0,5.01,6.72),Vector3(6.7,0.48,0.09),"ink")
	box(Vector3(0,4.55,6.58),Vector3(4.0,0.10,0.1),"cool")
	text_sign("H A N G A R    /    0 1",Vector3(0,5.03,6.79),0.009,Color("#deeadf"))
	text_sign("@sign.architecture.00",Vector3(-5.43,2.66,6.64),0.0045,Color("#adc7bc"))
	box(Vector3(0,0.025,6.08),Vector3(7.5,0.052,0.54),"hazard")
	bulb(Vector3(-3.45,3.95,7.1),Color("#6cdefa"),5.25,8.0)
	bulb(Vector3(3.45,3.7,7.1),Color("#5cbedf"),4.7,7.0)

func rail(a: Vector3, b: Vector3) -> void:
	for y in [0.09,0.49,0.83]:
		beam(a+Vector3.UP*y,b+Vector3.UP*y,0.064,0.064,"rust" if y>0.8 else "trim")
	var length: float = a.distance_to(b)
	for j in range(ceili(length/1.26)+1):
		var p := a.lerp(b,clampf(float(j)*1.26/length,0.0,1.0))
		box(p+Vector3.UP*0.42,Vector3(0.084,0.84,0.084),"ink")

func stair(sign: float) -> void:
	var x := sign*6.66
	# A matching collision ramp keeps WASD motion smooth over visible treads.
	var ramp:=StaticBody3D.new()
	ramp.position=Vector3(x,0.905,-0.751)
	ramp.rotation.x=atan2(0.19,0.445)
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.42,0.12,4.84)
	col.shape=shape
	ramp.add_child(col)
	add_child(ramp)
	for j in range(10):
		var y: float = 0.19*float(j+1)
		var z: float = 1.27-float(j)*0.445
		box(Vector3(x,y*0.5,z),Vector3(2.42,y,0.45),"walk")
		box(Vector3(x,y+0.009,z+0.193),Vector3(2.40,0.025,0.046),"trim")
		box(Vector3(x+sign*1.04,y+0.022,z+0.177),Vector3(0.15,0.02,0.05),"hot")
	for j in [-1.0,1.0]:
		rail(Vector3(x+j*1.24,0.17,1.51),Vector3(x+j*1.24,1.99,-2.9))

func build_walks() -> void:
	for s in [-1.0,1.0]:
		box(Vector3(6.66*s,1.73,-7.50),Vector3(2.44,0.34,9.12),"walk",true)
		box(Vector3(5.43*s,1.70,-7.49),Vector3(0.11,0.39,9.12),"rust")
		rail(Vector3(s*5.40,1.90,-3.1),Vector3(s*5.40,1.90,-10.0))
		rail(Vector3(s*7.94,1.90,-3.1),Vector3(s*7.94,1.90,-12.1))
		stair(s)
		# Split the 43 cm bridge lip into two solid, visible treads.
		box(Vector3(5.69*s,2.0075,-11.15),Vector3(.48,.215,1.72),"walk",true)
		box(Vector3(5.89*s,2.119,-11.15),Vector3(.06,.012,1.68),"trim")
		for z in [-10.65,-7.0,-3.7]:
			box(Vector3(s*6.96,0.84,z),Vector3(0.33,1.67,0.36),"rust")
			beam(Vector3(s*7.5,1.52,z-0.8),Vector3(s*5.55,1.52,z-0.8),0.17,0.19,"dark")
	box(Vector3(0,2.16,-11.15),Vector3(10.9,0.34,1.72),"walk",true)
	rail(Vector3(-5.35,2.33,-10.25),Vector3(5.35,2.33,-10.25))
	box(Vector3(0,2.23,-10.25),Vector3(10.68,0.16,0.12),"hazard")
	for x in range(-9,10):
		box(Vector3(float(x)*0.56,2.03,-11.19),Vector3(0.09,0.22,1.7),"ink")
	for x in [-3.75,3.75]:
		box(Vector3(x,0.06,-6.15),Vector3(2.2,0.16,3.3),"dark",true)
		for j in range(12):
			box(Vector3(x+(j-5.5)*0.167,0.155,-6.15),Vector3(0.079,0.09,3.14),"trim")
		for j in [-1.45,1.45]:
			box(Vector3(x,0.15,-6.15+j),Vector3(2.07,0.09,0.08),"rust")
		box(Vector3(x,0.171,-6.15),Vector3(1.89,0.019,0.086),"hazard")

func build_machines() -> void:
	# Tall offset mass plus a freestanding grille gives the spotlight distinct shadows.
	for s in [-1.0,1.0]:
		var z := -0.75 if s<0.0 else -5.0
		var x: float = s*3.55
		box(Vector3(x,0.24,z),Vector3(1.65,0.5,1.55),"concrete",true)
		box(Vector3(x,1.98,z),Vector3(0.97,3.99,0.91),"rust",true)
		box(Vector3(x,3.94,z),Vector3(1.39,0.32,1.28),"dark")
		box(Vector3(x,0.88,z+0.481),Vector3(0.49,1.02,0.10),"hazard")
		box(Vector3(x,2.31,z+0.524),Vector3(0.65,1.42,0.15),"ink")
		box(Vector3(x,2.50,z+0.608),Vector3(0.49,0.65,0.025),"cool" if s>0 else "hot")
		for j in range(6):
			box(Vector3(x,2.25+float(j)*0.105,z+0.637),Vector3(0.51,0.028,0.065),"ink")
		box(Vector3(x,3.23,z+0.49),Vector3(0.19,0.11,0.13),"red")
	for x in [-5.6,-5.18,-4.76,-4.34,-3.92,-3.50]:
		box(Vector3(x,1.63,-3.15),Vector3(0.09,3.25,0.15),"trim")
	for y in [0.27,1.1,2.25,3.25]:
		box(Vector3(-4.55,y,-3.15),Vector3(2.24,0.075,0.26),"rust",true)
	box(Vector3(-7.3,0.47,3.2),Vector3(2.14,0.93,2.05),"rust",true)
	box(Vector3(-8.2,0.27,4.67),Vector3(1.25,0.55,1.24),"dark",true)
	box(Vector3(4.6,0.44,3.15),Vector3(1.35,0.87,1.95),"dark",true)
	box(Vector3(4.6,0.91,3.15),Vector3(1.2,0.113,1.81),"rust")
	box(Vector3(4.6,0.73,4.14),Vector3(0.33,0.11,0.018),"cool")
	# Blast door. Y origin at ground; its panel fits behind a ceiling bulkhead.
	for s in [-1.0,1.0]:
		box(Vector3(s*3.1,1.98,-15.0),Vector3(2.1,3.95,1.2),"wall",true)
		box(Vector3(s*2.0,2.06,-14.29),Vector3(0.20,3.93,0.32),"hazard")
		box(Vector3(s*1.82,1.9,-14.15),Vector3(0.1,2.85,0.063),"hot")
	box(Vector3(0,4.54,-15.04),Vector3(7.16,1.10,1.63),"dark",true)
	box(Vector3(0,4.43,-14.19),Vector3(2.73,0.42,0.05),"ink")
	text_sign("@sign.architecture.01",Vector3(0,4.43,-14.13),0.007,Color("#f5cf9e"))
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,-15.0)
	add_child(door)
	box(Vector3(0,1.88,0),Vector3(3.52,3.76,0.47),"rust",true,0.0,door)
	box(Vector3(0,1.54,0.278),Vector3(3.27,0.32,0.052),"hazard",false,0.0,door)
	box(Vector3(0,2.80,0.272),Vector3(0.63,0.29,0.054),"ink",false,0.0,door)
	box(Vector3(0,2.80,0.311),Vector3(0.44,0.055,0.027),"red",false,0.0,door)
	box(Vector3(2.54,1.11,-14.31),Vector3(0.40,0.57,0.14),"ink")
	box(Vector3(2.54,1.14,-14.219),Vector3(0.21,0.29,0.065),"cool")
	box(Vector3(0,3.68,-17.35),Vector3(2.8,0.13,0.22),"hot")
	bulb(Vector3(0,3.15,-16.2),Color("#ff8b38"),8.0,7.5)
	bulb(Vector3(-5.53,3.2,-11.6),Color("#cd8a61"),4.4,9.0)
	bulb(Vector3(7.2,4.1,-7.8),Color("#6ddbe9"),6.2,10.0)
	bulb(Vector3(-7.4,4.9,0.75),Color("#69afdf"),3.65,9.5)

func spot(color: Color, power: float, cast: bool) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.light_color=color
	light.light_energy=power
	light.light_volumetric_fog_energy=0.62
	light.light_size=0.0
	light.spot_range=23.0
	light.spot_attenuation=1.63
	light.spot_angle=36.0
	light.spot_angle_attenuation=1.15
	light.shadow_enabled=cast
	light.shadow_bias=0.085
	light.shadow_normal_bias=0.68
	light.shadow_blur=0.65
	add_child(light)
	return light

func build_lighting() -> void:
	# Lamps are part of the room: the emissive face is at the spotlight origin.
	warm_light=spot(Color("#ffc17c"),32.0,true)
	warm_light.position=Vector3(-3.65,3.70,2.13)
	warm_light.look_at(Vector3(0.10,0.65,-3.65),Vector3.UP)
	lamp_head=fixture_for(warm_light,"hot")
	opposite_light=spot(Color("#60defa"),28.0,true)
	opposite_light.position=Vector3(5.5,5.2,-6.7)
	opposite_light.look_at(Vector3(-0.15,0.85,-0.65),Vector3.UP)
	cool_head=fixture_for(opposite_light,"cool")
	for l: SpotLight3D in [warm_light,opposite_light]:
		var anchor:=box(Vector3(l.position.x,(l.position.y+6.78)*0.5,l.position.z),
			Vector3(0.12,6.78-l.position.y,0.12),"ink")
		anchor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func fixture_for(light: SpotLight3D, lens: String) -> Node3D:
	var head:=Node3D.new()
	add_child(head)
	head.transform=light.transform
	box(Vector3(0,0,0.22),Vector3(0.68,0.53,0.55),"dark",false,0.0,head)
	box(Vector3(0,0,0.015),Vector3(0.61,0.46,0.10),"rust",false,0.0,head)
	box(Vector3(0,0,-0.030),Vector3(0.47,0.32,0.04),lens,false,0.0,head)
	for housing in head.get_children():
		if housing is MeshInstance3D: housing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return head

func set_shafts(visible_now: bool) -> void:
	if is_instance_valid(room_env) and not is_compat: room_env.volumetric_fog_enabled=visible_now

# Fixed cool backlight gives the walkway its own read, without flattening
# the central path. Emergency bars mark the stair approaches without flashes.
func build_contrast_accents() -> void:
	var fixture:=box(Vector3(0,5.63,-13.80),Vector3(1.50,0.12,0.28),"arc_core")
	fixture.name="StegLeuchte"
	fixture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool=spot(Color("#9ddaff"),22.0,true)
	pool.position=Vector3(0,5.53,-13.72)
	pool.look_at(Vector3(0.25,1.98,-10.65),Vector3.UP)
	pool.spot_range=12.0
	pool.spot_angle=27.0
	pool.spot_angle_attenuation=1.28
	pool.shadow_blur=0.15
	pool.shadow_bias=0.07
	pool.shadow_normal_bias=0.31
	pool.light_volumetric_fog_energy=0.48
	for side in [-1.0,1.0]:
		var x: float = side*7.72
		var m:=box(Vector3(x,0.38,1.64),Vector3(0.125,0.56,0.10),"warning_core")
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(x-0.18*side,0.59,1.80)
		lamp.light_color=Color("#ff4824")
		lamp.light_energy=3.0
		lamp.omni_range=2.20
		lamp.omni_attenuation=2.1
		lamp.light_volumetric_fog_energy=0.07
		add_child(lamp)

func apply_contrast() -> void:
	room_env.ambient_light_color=Color("#8daae1")
	room_env.ambient_light_energy=0.095
	room_env.tonemap_exposure=1.13
	room_env.fog_density=0.0033
	room_env.fog_light_energy=0.15
	if not is_compat:
		room_env.glow_bloom=0.0
		room_env.glow_intensity=0.64
		room_env.glow_hdr_threshold=1.20
		room_env.volumetric_fog_density=0.0055
	ambient_fill.light_energy=0.057
	for l in local_fills:
		var factor:=0.66 if l.position.z < -15.0 else 0.265
		l.light_energy=float(l.get_meta("previous_energy")) * factor
	for l: SpotLight3D in [warm_light,opposite_light]:
		l.shadow_blur=0.14
		l.shadow_bias=0.06
		l.shadow_normal_bias=0.29
		l.light_volumetric_fog_energy=0.54
		l.spot_angle=32.0 if l==warm_light else 34.0

func configure_shadow_channels() -> void:
	for l: SpotLight3D in [warm_light,opposite_light,pool]:
		l.light_cull_mask=ROOM_LAYER
		l.shadow_caster_mask=ROOM_LAYER | RIG_LAYER
		var copy:=l.duplicate() as SpotLight3D
		copy.name=l.name + "_Sprites"
		copy.light_cull_mask=SPRITE_LAYER
		copy.shadow_caster_mask=ROOM_LAYER
		# Avoid counting the same source twice in the fog.
		copy.light_volumetric_fog_energy=0.0
		add_child(copy)
		sprite_lights[l]=copy

func set_rig_on_sprites(enabled: bool) -> void:
	rig_on_sprites=enabled
	for l: SpotLight3D in sprite_lights.values():
		l.shadow_caster_mask=(ROOM_LAYER | RIG_LAYER) if enabled else ROOM_LAYER

# The copied lights only target SPRITE_LAYER. Its enemy material is
# unshaded and receives the same colours through its custom shader.
# Hide the redundant passes on touch Web; leave room lighting and the
# animated alpha-cutout enemy shadows on the real spotlights.
func set_mobile_render_trim(enabled:bool)->void:
	mobile_render_trim=enabled
	for l:SpotLight3D in sprite_lights:
		var copy:SpotLight3D=sprite_lights[l]
		copy.visible=l.visible and not enabled
		copy.shadow_enabled=l.shadow_enabled and not enabled

func set_all_shadows(enabled: bool) -> void:
	for l: SpotLight3D in sprite_lights:
		var copy: SpotLight3D=sprite_lights[l]
		l.shadow_enabled=enabled
		copy.shadow_enabled=enabled and not mobile_render_trim

func set_source(selection: int) -> void:
	active_source=posmod(selection,3)
	warm_light.visible=active_source!=2
	opposite_light.visible=active_source==2
	pool.visible=active_source==0
	# Fixtures stay fixed and do not glow when switched off. Their housings stay.
	var warm_lens:=lamp_head.get_child(2) as MeshInstance3D
	warm_lens.material_override=mats["hot"] if warm_light.visible else mats["ink"]
	var cool_lens:=cool_head.get_child(2) as MeshInstance3D
	cool_lens.material_override=mats["cool"] if opposite_light.visible else mats["ink"]
	var deck_lens:=get_node("StegLeuchte") as MeshInstance3D
	deck_lens.material_override=mats["arc_core"] if pool.visible else mats["ink"]
	for l: SpotLight3D in sprite_lights:
		var copy: SpotLight3D=sprite_lights[l]
		copy.visible=l.visible and not mobile_render_trim

func material(tex:String,px:float=.036,energy:float=0.)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.roughness=.95
	m.metallic_specular=.18
	var t:=Doom.wall(tex)
	m.albedo_texture=t
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if px>0.:
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3(1./t.get_width(),1./t.get_height(),1./t.get_width())/px
	else:
		# BoxMesh lays out six faces in a three by two atlas.
		m.uv1_scale=Vector3(3.,2.,1.)
	if energy>0.:
		m.emission_enabled=true
		m.emission=Color.WHITE
		m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture=t
		m.emission_energy_multiplier=energy
	if tex.begins_with("MID"):
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.4
	return m

func slab(p:Vector3,v:Vector3,tile:String,collide:bool=false,angle:float=0.,scale_px:float=.034,energy:float=0.,root:Node3D=self)->MeshInstance3D:
	var key:="wad_%s_%s_%s"%[tile,scale_px,energy]
	if not mats.has(key):mats[key]=material(tile,scale_px,energy)
	return box(p,v,key,collide,angle,root)

func panel(p:Vector3,w:float,y:float,tile:String,energy:float=.0,angle:float=.0,root:Node3D=self)->MeshInstance3D:
	var n:=slab(p,Vector3(w,y,.045),tile,false,angle,0.,energy,root)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func prop(at:Vector3,id:String,seq:String="A",px:float=.036,light:Color=Color.BLACK)->Sprite3D:
	var n:=Doom.billboard(self,at,id+seq[0]+"0",px)
	var height:=n.texture.get_height()*px
	if id=="BAR1":drums.append(n)
	n.position.y+=height*.5
	if seq.length()>1:props.append({"obj":n,"id":id,"seq":seq,"shift":props.size()})
	if light!=Color.BLACK:
		bulb(at+Vector3.UP*height*.85,light,4.6,4.45)
		n.modulate=Color(1.33,1.21,1.08)
	return n

func flowing(m:StandardMaterial3D,prefix:String,count:int)->void:
	var list:Array[Texture2D]=[]
	for i in range(count):list.append(Doom.wall(prefix+str(i+1)))
	flows.append({"mat":m,"frames":list})

func update_art(clock:float)->void:
	var t:=floori(clock*6.)
	if t==time_key:return
	time_key=t
	for a in props:
		a.obj.texture=Doom.gfx(a.id+a.seq[posmod(t+a.shift,a.seq.length())]+"0")
	for a in flows:
		var frame:Texture2D=a.frames[posmod(t,a.frames.size())]
		a.mat.albedo_texture=frame
		if a.mat.emission_enabled:a.mat.emission_texture=frame

func detail_pass()->void:
	if chapter>=4:return
	room_env.ambient_light_energy=.25
	room_env.ambient_light_color=Color("c2d0e7") if chapter!=2 else Color("eab292")
	for child in door.get_children():
		if child is MeshInstance3D:child.hide()
	panel(Vector3(0,1.89,.31),3.91 if chapter>=1 else 3.78,3.8,["BIGDOOR2","BIGDOOR4","BIGDOOR3","BIGDOOR1"][chapter],.16,0.,door)
	panel(Vector3(0,4.29,-14.04),2.52,.62,"EXITSIGN",1.3)
	for s:float in [-1.,1.]:
		if chapter<2:
			var zz:=6.685 if chapter==0 else 8.149
			panel(Vector3(s*5.82,2.38,zz),2.7,3.4,"BIGDOOR1" if chapter==0 else "SLADPOIS",.12)
			panel(Vector3(s*3.93,2.18,zz+.31),.48,3.88,"SUPPORT3",.16)
			for i in range(5):
				var z:=7.4-i*5.18
				panel(Vector3(s*(11.31 if chapter==0 else 10.74),2.36,z),3.22,3.66,["COMPTALL","COMPSTA1","COMPWERD","TEKWALL4","COMPSTA2"][i] if chapter==0 else ["NUKEPOIS","PIPE2","BROWNPIP","SLADPOIS","ICKWALL5"][i],.18,-s*PI*.5)
			prop(Vector3(s*3.18,0,6.1),"COLU" if chapter==0 else "ELEC")
			for j in range(3):prop(Vector3(s*(6.37+j*.69),0,1.54-j*.61),"BAR1","AB",.033)
		if chapter==0:
			var z:=-.75 if s<0. else -5.
			panel(Vector3(s*3.55,1.9,z+.69),.99,2.81,"COMPSTA1" if s<0. else "COMPSTA2",.33)
			panel(Vector3(s*3.55,3.53,z+.56),1.,.43,"LITE3",1.14)
			panel(Vector3(s*7.,3.84,-17.91),4.86,5.63,"TEKWALL1",.18)
			slab(Vector3(s*8.,.98,7.88),Vector3(2.,1.96,2.),"CRATE1",true,0.,0.)
			prop(Vector3(s*6.86,1.91,-8.29),"TLMP" if Doom.ii else "COLU","ABCD" if Doom.ii else "A")
		if chapter==1:
			panel(Vector3(s*5.55,2.9,-17.27),3.8,4.92,"SLADPOIS",.19)
			var puddle:=slab(Vector3(s*6.44,.012,4.12),Vector3(1.3,.012,5.35),"NUKAGE1",false,0.,.03,.44)
			if s<0.:flowing(puddle.material_override,"NUKAGE",3)
		if chapter==2:
			panel(Vector3(s*5.9,1.85,-14.06),3.,3.44,"SP_HOT1",.68)
			prop(Vector3(s*3.18,.0,-12.56),"TRED","ABCD",.035,Color("ff550f"))
			prop(Vector3(s*3.22,0,7.91),"FCAN","ABC",.035,Color("ff6911"))
		if chapter==3:
			panel(Vector3(s*6.,1.84,-14.07),3.,3.42,"MARBFAC3",.34)
			prop(Vector3(s*4.4,0,7.86),"TBLU","ABCD",.037,Color("2386ff"))
			prop(Vector3(s*5.,1.92,-8. if s<0. else 4.),"CEYE","ABC",.055)
			prop(Vector3(s*5.32,2.36,-1.62),"TBLU","ABCD",.037,Color("278bff"))
	for side:float in [-1.,1.]:
		if chapter<3:prop(Vector3(side*3.23,.0,-3.87 if side>0. else -6.68),"BAR1","AB",.035)
