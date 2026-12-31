extends "res://architecture.gd"
## PUMPWERK 02: fresh authored arena geometry; no assets from any original map.
## Compatible with Hangar's 0.5 renderer masks and movable blast-door API.
const ENTRY := Vector3(0,0.07,10.6)
const EXIT := Vector3(0,0.07,-16.3)
const DOOR_USE := Vector3(0,0,-13.7)
const UPPER := 2.36
const ENCOUNTER_A: Array[Vector3] = [Vector3(0.25,0.008,-0.65),Vector3(-4.65,0.008,-6.8),Vector3(2.95,0.008,-8.40)]
const ENCOUNTER_B: Array[Vector3] = [Vector3(-4.4,0.008,0.65),Vector3(5.58,0.008,-2.4),Vector3(0.92,0.008,-12.1)]

func build_shell() -> void:
	mat("pump_tile",Color("#929a87"),"wall")
	mat("pump_concrete",Color("#697a79"),"concrete")
	mat("pump_ash",Color("#74919e"),"deck")
	mat("pump_bone",Color("#b7ad88"),"walk")
	mat("pump_rebar",Color("#364740"),"dark")
	mat("pump_chip",Color("#99533c"),"rust")
	mat("pump_race",Color("#8fd6a4"),"",Color("#3fff9a"),1.74)
	mat("pump_red",Color("#f9634d"),"",Color("#ff3825"),2.4)
	mat("pump_smoke",Color("#77756d"),"wall")
	# Preserve the inherited fixture-lens slots for the lighting comparisons.
	mat("hot",Color("#a3e29a"),"",Color("#64ff87"),2.75)
	mat("cool",Color("#91c5f3"),"",Color("#529efa"),2.8)
	mat("arc_core",Color("#ffaf72"),"",Color("#f45e37"),3.3)
	box(Vector3(0,-0.265,-3.18),Vector3(23.6,0.53,34.4),"pump_ash",true)
	box(Vector3(0,9.25,-3.25),Vector3(24,0.45,34.9),"pump_rebar",true)
	box(Vector3(0,4.50,13.55),Vector3(23.5,9.0,0.65),"pump_tile",true)
	box(Vector3(0,4.50,-17.85),Vector3(23.5,9.0,0.65),"pump_smoke",true)
	for side in [-1,1]:
		var sign: float=float(side)
		box(Vector3(11.45*sign,4.50,-2.10),Vector3(0.62,9.0,31.7),"pump_concrete",true)
		box(Vector3(11.08*sign,0.61,-2.0),Vector3(.32,1.22,30.50),"pump_rebar")
		box(Vector3(10.98*sign,3.8,-1.7),Vector3(.15,.16,29.3),"pump_bone")
		box(Vector3(10.95*sign,7.85,-1.7),Vector3(.31,.41,29.6),"pump_chip")
		for zi in range(5):
			var z:=8.15-float(zi)*5.35
			box(Vector3(10.79*sign,4.35,z),Vector3(.77,8.69,.55),"pump_rebar",true)
			beam(Vector3(10.63*sign,6.1,z),Vector3(8.76*sign,8.94,z),.36,.36,"pump_rebar")
			box(Vector3(10.77*sign,5.25,z-1.37),Vector3(.34,.81,2.1),"pump_tile")
			for v in range(6):
				box(Vector3(10.58*sign,5.0+float(v)*.10,z-1.37),Vector3(.1,.04,1.9),"ink")
	for raw_z in [4.1,-.60,-5.6,-10.7,-14.5]:
		var z:float=float(raw_z)
		box(Vector3(0,8.69,z),Vector3(22.9,.45,.43),"pump_rebar")
		for a in [-8.7,-6.4,5.8,8.3]:
			box(Vector3(float(a),8.43,z),Vector3(1.11,.12,.19),"pump_chip")
	# Ground lead-in paint points past the pump to the exit.
	for i in range(8):
		var z:=7.7-float(i)*2.36
		box(Vector3(2.94,.008,z),Vector3(.08,.017,1.36),"pump_bone")
		box(Vector3(3.14,.008,z-.38),Vector3(.26,.018,.06),"pump_bone")

func build_portal() -> void:
	# Two skewed fins hide the edges of the hall while keeping a 7.1 m wide entry.
	for raw in [-1.0,1.0]:
		var s:float=float(raw)
		box(Vector3(s*7.40,2.15,7.46),Vector3(7.5,4.30,1.06),"pump_concrete",true)
		box(Vector3(s*4.13,2.18,7.44),Vector3(.34,4.25,1.30),"pump_chip")
		box(Vector3(s*3.94,1.61,8.09),Vector3(.12,2.41,.054),"pump_race")
		box(Vector3(s*4.47,.53,8.04),Vector3(.36,.88,.045),"hazard")
		beam(Vector3(s*3.87,3.17,8.08),Vector3(s*3.16,4.08,8.08),.19,.28,"pump_bone")
	box(Vector3(0,4.96,7.44),Vector3(22.8,1.49,1.1),"pump_rebar",true)
	box(Vector3(0,4.24,8.05),Vector3(5.83,.12,.19),"pump_bone")
	box(Vector3(0,4.58,8.052),Vector3(6.43,.56,.11),"ink")
	text_sign("@sign.pumpwerk.00",Vector3(0,4.56,8.117),.0075,Color("#d1e6cd"))
	text_sign("@sign.pumpwerk.01",Vector3(-5.96,2.79,8.004),.0051,Color("#a5c4a9"))
	box(Vector3(0,.015,7.24),Vector3(7.25,.04,.48),"hazard")
	bulb(Vector3(-3.9,3.05,8.42),Color("#96d9ac"),5.9,8.0)
	bulb(Vector3(3.8,3.25,8.25),Color("#aac7e3"),4.3,7.3)

func ramp(x: float, zlow: float, zhigh: float) -> void:
	var a:=Vector3(x,0,zlow)
	var b:=Vector3(x,UPPER,zhigh)
	var delta:=b-a
	var theta:=atan2(-delta.y,delta.z)
	var mid:=(a+b)*.5
	var slope:=box(mid-Vector3.UP*.15,Vector3(2.86,.27,delta.length()+.045),"pump_bone")
	slope.rotation.x=theta
	var body:=StaticBody3D.new()
	body.position=slope.position
	body.rotation=slope.rotation
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.89,.27,delta.length()+.055)
	col.shape=shape
	body.add_child(col)
	add_child(body)
	for j in range(12):
		var p:=a.lerp(b, (j+0.38)/12.0)
		var bar:=box(p+Vector3.UP*.018,Vector3(2.74,.045,.080),"pump_rebar")
		bar.rotation.x=theta
	# Low rails are visible silhouettes; only the outer curb uses a collider.
	for raw in [-1.0,1.0]:
		var sx:float=float(raw)
		var off:=Vector3(sx*1.50,0,0)
		rail(a+off,b+off)
		var curb:=box(mid+off+Vector3.UP*.025,Vector3(.12,.19,delta.length()),"pump_chip",true)
		curb.rotation.x=theta
	box(a+Vector3(0,.013,0),Vector3(2.76,.031,.27),"hazard")

func build_walks() -> void:
	# A high transversal path above the first lane; opposite directions close the loop.
	ramp(-8.14,3.81,-2.64)
	ramp(8.14,-11.72,-5.38)
	box(Vector3(-8.14,UPPER-.17,-7.65),Vector3(2.98,.34,10.05),"pump_bone",true)
	box(Vector3(8.14,UPPER-.17,-3.28),Vector3(2.98,.34,4.22),"pump_bone",true)
	box(Vector3(0,UPPER-.17,-2.68),Vector3(14.03,.34,2.31),"pump_bone",true)
	for raw in [-1.0,1.0]:
		var s:float=float(raw)
		var z:float=-2.68+s*1.18
		rail(Vector3(-6.98,UPPER,z),Vector3(6.98,UPPER,z))
		box(Vector3(0,UPPER-.08,z),Vector3(13.9,.21,.115),"pump_chip")
		for j in range(21):
			box(Vector3(-6.63+float(j)*.67,UPPER-.382,z-s*.20),Vector3(.082,.18,.28),"pump_rebar")
	rail(Vector3(-9.67,UPPER,-2.65),Vector3(-9.67,UPPER,-12.65))
	rail(Vector3(-6.59,UPPER,-3.89),Vector3(-6.59,UPPER,-11.39))
	rail(Vector3(9.68,UPPER,-5.39),Vector3(9.68,UPPER,-1.27))
	rail(Vector3(6.60,UPPER,-5.39),Vector3(6.60,UPPER,-3.86))
	for pt in [Vector3(-8.22,1.03,-5.9), Vector3(-8.22,1.03,-10.52),Vector3(8.58,1.03,-3.9)]:
		box(pt,Vector3(.26,2.06,.28),"pump_chip",true)
		box(pt+Vector3(0,1.08,0),Vector3(.47,.16,.50),"pump_rebar")
	# Exposed forward-facing rail openings remain usable with dash/jump.
	for j in range(5):
		box(Vector3(-8.14,UPPER+.012,-11.31-float(j)*.225),Vector3(.53,.022,.09),"pump_race")
	text_sign("@sign.pumpwerk.02",Vector3(0,UPPER-.16,-1.46),.0042,Color("#cad6c0"))

func cylinder(p: Vector3, r0: float, r1: float, height: float, mat_key: String, collide: bool=false) -> MeshInstance3D:
	var i:=MeshInstance3D.new()
	var m:=CylinderMesh.new()
	m.top_radius=r0
	m.bottom_radius=r1
	m.height=height
	m.radial_segments=12
	m.rings=1
	i.mesh=m
	i.material_override=mats[mat_key]
	i.position=p
	add_child(i)
	if collide:
		var b:=StaticBody3D.new()
		var col:=CollisionShape3D.new()
		var sh:=CylinderShape3D.new()
		sh.radius=maxf(r0,r1)
		sh.height=height
		col.shape=sh
		b.add_child(col)
		i.add_child(b)
	return i

func pipe(a: Vector3,b: Vector3,r: float,k: String) -> void:
	var dx:=b-a
	var i:=cylinder((a+b)*.5,r,r,dx.length(),k)
	i.quaternion=Quaternion(Vector3.UP,dx.normalized())

func build_machines() -> void:
	# The separator is real volume. The skirt is broad cover; the bent crown
	# and wraparound braces retain a readable silhouette in specular light.
	var core:=Vector3(-1.78,0,-6.47)
	cylinder(core+Vector3.UP*.24,1.58,1.74,.48,"pump_concrete",true)
	cylinder(core+Vector3.UP*2.35,1.31,1.31,3.78,"pump_rebar",true)
	cylinder(core+Vector3.UP*4.42,1.62,1.38,.41,"pump_chip")
	cylinder(core+Vector3.UP*4.83,0.85,1.62,.45,"pump_rebar")
	for v in range(12):
		var theta:=float(v)*TAU/12.0
		var d:=Vector3(sin(theta),0,cos(theta))
		box(core+d*1.36+Vector3.UP*2.53,Vector3(.16,2.64,.15),"pump_chip",false,theta)
		if v%3==0:
			box(core+d*1.456+Vector3.UP*3.04,Vector3(.075,.83,.082),"pump_race",false,theta)
	for y in [1.01,2.09,3.51]:
		cylinder(core+Vector3.UP*float(y),1.38,1.38,.15,"pump_bone")
	pipe(core+Vector3(-.25,4.87,0),core+Vector3(-.25,6.90,0),.34,"pump_chip")
	pipe(core+Vector3(-.25,6.90,0),Vector3(-9.54,6.90,-6.47),.39,"pump_chip")
	pipe(core+Vector3(.69,4.47,-.75),Vector3(5.85,4.47,-7.22),.29,"pump_rebar")
	pipe(Vector3(5.85,4.47,-7.22),Vector3(5.85,.62,-7.22),.28,"pump_rebar")
	box(core+Vector3(.0,2.16,1.50),Vector3(.91,.42,.13),"ink")
	text_sign("P  /  04",core+Vector3(.0,2.16,1.576),.0059,Color("#d6efc1"))
	# Three cover pieces have different widths and heights, never a full choke.
	cover(Vector3(-4.63,0,3.65),Vector3(1.85,1.32,1.18),.25)
	cover(Vector3(4.50,0,1.19),Vector3(1.39,1.66,1.8),-.37)
	cover(Vector3(5.2,0,-10.12),Vector3(2.32,1.44,.95),.12)
	# Drained service slot is flush: graphics read as a grate, not a snag.
	for v in range(19):
		box(Vector3(3.72+float(v)*.184,.011,-5.78),Vector3(.096,.028,1.14),"pump_rebar")
	box(Vector3(5.38,.026,-5.20),Vector3(3.61,.045,.07),"pump_chip")
	for s in [-1.0,1.0]:
		var x:float=float(s)*2.87
		box(Vector3(x,2.10,-15.0),Vector3(1.8,4.20,1.0),"pump_smoke",true)
		box(Vector3(float(s)*1.937,1.99,-14.44),Vector3(.154,3.83,.27),"hazard")
		box(Vector3(float(s)*1.78,2.04,-14.39),Vector3(.09,3.52,.11),"pump_red")
	box(Vector3(0,4.59,-15.0),Vector3(7.61,1.13,.91),"pump_rebar",true)
	box(Vector3(0,4.46,-14.47),Vector3(3.34,.32,.11),"ink")
	text_sign("@sign.pumpwerk.03",Vector3(0,4.45,-14.395),.0053,Color("#f4cbae"))
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,-15.0)
	add_child(door)
	box(Vector3(0,1.874,0),Vector3(3.78,3.748,.38),"pump_chip",true,0.0,door)
	for raw in [-1.0,1.0]:
		var s:float=float(raw)
		box(Vector3(s*1.5,1.56,.228),Vector3(.21,2.66,.08),"pump_rebar",false,0,door)
	box(Vector3(0,1.52,.21),Vector3(3.7,.28,.05),"hazard",false,0.0,door)
	box(Vector3(0,2.68,.22),Vector3(.63,.28,.068),"ink",false,0.0,door)
	box(Vector3(0,2.68,.26),Vector3(.44,.070,.033),"pump_red",false,0.0,door)
	box(Vector3(0,3.7,-16.95),Vector3(2.8,.12,.27),"hot")
	bulb(Vector3(0,3.25,-16.89),Color("#aceaa6"),8.0,7.0)
	bulb(Vector3(-8.2,3.95,-10.7),Color("#a1dfaa"),5.1,7.9)
	bulb(Vector3(8.92,3.45,.74),Color("#a1d9e7"),3.89,6.7)

func cover(base: Vector3, v: Vector3, yaw: float) -> void:
	box(base+Vector3.UP*v.y*.5,v,"pump_rebar",true,yaw)
	box(base+Vector3.UP*(v.y-.09),Vector3(v.x+.07,.18,v.z+.07),"pump_bone",false,yaw)
	var n:=Vector3(sin(yaw),0,cos(yaw))
	box(base+Vector3.UP*(v.y*.52)+n*(v.z*.5+.016),Vector3(v.x*.66,.23,.034),"pump_chip",false,yaw)
	box(base+Vector3.UP*(v.y*.55)+n*(v.z*.5+.042),Vector3(.21,.072,.020),"pump_race",false,yaw)

func build_lighting() -> void:
	warm_light=spot(Color("#bee9ae"),31.0,true)
	warm_light.name="Jadelampe"
	warm_light.position=Vector3(-5.25,6.82,1.95)
	warm_light.look_at(Vector3(-.61,.32,-4.62),Vector3.UP)
	lamp_head=fixture_for(warm_light,"hot")
	opposite_light=spot(Color("#7badf9"),34.0,true)
	opposite_light.name="Eislampe"
	opposite_light.position=Vector3(6.92,6.31,-10.83)
	opposite_light.look_at(Vector3(1.24,.78,-3.12),Vector3.UP)
	cool_head=fixture_for(opposite_light,"cool")
	for l:SpotLight3D in [warm_light,opposite_light]:
		var back:=l.position + l.transform.basis.z*.27
		var b:=box(Vector3(back.x,(back.y+9.0)*.5,back.z),Vector3(.14,9.0-back.y,.14),"pump_chip")
		b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_contrast_accents() -> void:
	var fixture:=box(Vector3(6.02,6.68,-7.12),Vector3(.98,.17,.47),"arc_core")
	fixture.name="StegLeuchte"
	fixture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool=spot(Color("#f58e77"),24.1,true)
	pool.name="Rostlampe"
	pool.position=Vector3(6.01,6.55,-7.08)
	pool.look_at(Vector3(1.81,1.48,-4.01),Vector3.UP)
	pool.spot_range=15.4
	pool.spot_angle=40.0
	pool.shadow_normal_bias=.34
	pool.shadow_bias=.063
	pool.shadow_blur=.16
	pool.light_volumetric_fog_energy=.45

func apply_contrast() -> void:
	room_env.ambient_light_color=Color("#b2ccbd")
	room_env.ambient_light_energy=.137
	room_env.tonemap_exposure=1.05
	room_env.fog_density=.0041
	room_env.fog_light_color=Color("#687d73")
	room_env.fog_light_energy=.19
	if not is_compat:
		room_env.glow_bloom=0.0
		room_env.glow_intensity=.62
		room_env.glow_hdr_threshold=1.13
		room_env.volumetric_fog_density=.0062
	ambient_fill.light_energy=.079
	for lamp in local_fills: lamp.light_energy*=.31
	for l:SpotLight3D in [warm_light,opposite_light]:
		l.shadow_blur=.17
		l.shadow_normal_bias=.38
		l.shadow_bias=.063
		l.spot_angle=37.0
		l.light_volumetric_fog_energy=.47
