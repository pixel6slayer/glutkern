extends "res://pumpwerk.gd"
var id:int
var ice:bool
var furnace:bool
var tint:Color
var trim_color:Color
var orbit:Array[Node3D]=[]
var motes:MultiMeshInstance3D
var age:=0.0
func _init(which:int) -> void:
	id=mini(which,4)
	ice=id==3
	furnace=id==2
	tint=[Color("ff680e"),Color("42e6ff"),Color("ff2b0b")][id-2]
	trim_color=[Color("ffc266"),Color("d4fffc"),Color("ffd573")][id-2]

func build_shell() -> void:
	mat("lava",tint,"",tint,3.8)
	mat("pump_race",trim_color,"",trim_color,2.4)
	mat("rim",trim_color,"",trim_color,2.4)
	mat("vein",Color("6793b4") if ice else Color("99615b"),"concrete")
	mat("slate",Color("729cb0") if ice else Color("ac8587"),"dark")
	mat("pump_rebar",Color("686974"),"dark")
	mat("pump_bone",Color("aad4ff") if ice else Color("bb8772"),"walk")
	mat("pump_chip",Color("a7b3b0"),"rust")
	mat("hot",tint,"",tint,3.1)
	mat("arc_core",trim_color,"",trim_color,3.6)
	mat("obsidian",Color("50445c"),"concrete")
	mat("brass",Color("c28256"),"rust")
	# The final sky is installed once by Exposure.bind().
	# Keep aerial dashes within the arena without hiding the horizon.
	for side:float in [-1.,1.]:
		box(Vector3(side*12.77,6.,-2.),Vector3(.66,12.,33.),"dark",true).hide()
		box(Vector3(0,6.,-2.+16.1*side),Vector3(26.,12.,.74),"dark",true).hide()
	box(Vector3(0,-.35,-2),Vector3(26,.7,33),"deck" if id!=4 else "vein",true)
	box(Vector3(0,2,14),Vector3(26,4,.85),"wall",true)
	box(Vector3(0,1.6,-18),Vector3(26,3.2,.9),"slate",true)
	for s:float in [-1.,1.]:
		box(Vector3(s*12.7,1.65,-2),Vector3(.65,3.3,32),"slate",true)
		box(Vector3(s*12.29,3.29,-2),Vector3(.2,.08,32),"lava")
		for i in range(7):
			var z:=12.0-4.8*i
			var height:=10.0 if furnace else (5.0+2.6*sin(i*1.7) if ice else 11.0+3*sin(i*2.7))
			var x:=s*11.88
			box(Vector3(x,height*.5,z),Vector3(1.02,height,1.24),"vein",true)
			box(Vector3(x*.943,height*.51,z),Vector3(.22,height*.92,.66),"slate")
			box(Vector3(x*.93,height*.5,z),Vector3(.11,height*.78,.105),"lava")
			if not ice:
				beam(Vector3(x,height*.60,z),Vector3(x*.7,height+.8,z),.46,.46,"brass")
				beam(Vector3(x,height*.64,z),Vector3(x*.96,height*.88,z-2.4),.28,.28,"slate")
			if furnace:
				box(Vector3(x*1.025,5.9,z-2.36),Vector3(.5,5.1,3.7),"rust")
				for k in range(5):
					box(Vector3(x,4.2+k*.64,z-2.36),Vector3(.12,.22,2.88),"lava")
			if i%2==1: bulb(Vector3(x*.84,2.0,z),tint,5.3,7.)
		for i in range(13):
			box(Vector3(s*2.25,.011,10-i*1.92),Vector3(.09,.018,1.26),"rim" if i%4==0 else "floorline")
			box(Vector3(s*2.45,.012,10-i*1.92),Vector3(.32,.021,.065),"floorline")
	if furnace:
		box(Vector3(0,11,-2),Vector3(26,.7,33),"dark",true)
		box(Vector3(0,6.6,-18),Vector3(26,8,.95),"rust",true)
		for i in range(6):
			box(Vector3(0,10.2,11-i*4.8),Vector3(25,.8,.82),"dark")
			box(Vector3(0,9.76,11-i*4.8),Vector3(8,.1,.15),"lava")
	else:
		for i in range(38):
			var a:=TAU*i/38.0
			var b:=Vector3(sin(a)*33,0,cos(a)*33)
			var height:=3.7+6.*absf(sin(i*12.31))
			if absf(b.x)<8: height*=.29
			box(b+Vector3.UP*(height*.5-1.0),Vector3(2.0,height,2.0),"obsidian",false,a)
			if not ice: box(b+Vector3.UP*height*.6,Vector3(.62,height,1.2),"obsidian",false,a)

func build_portal() -> void:
	for s:float in [-1.,1.]:
		box(Vector3(7.23*s,1.96,-15.),Vector3(10.55,3.92,1.08),"slate",true)
		box(Vector3(2.17*s,2.18,-14.38),Vector3(.47,4.38,.49),"brass",true)
		box(Vector3(1.93*s,2.0,-14.04),Vector3(.11,4.0,.14),"rim")
		for k in range(6):
			box(Vector3(s*(3.25+k*1.48),1.95,-14.36),Vector3(.2,3.48,.24),"vein")
			box(Vector3(s*(3.25+k*1.48),3.29,-14.18),Vector3(.08,.72,.07),"lava")
	box(Vector3(0,4.18,-15),Vector3(5.2,.74,1.15),"dark",true)
	text_sign(["@sign.sectors.00","@sign.sectors.01","@sign.sectors.02"][id-2],Vector3(0,4.2,-14.36),.006,trim_color)
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,-15)
	add_child(door)
	box(Vector3(0,1.875,0),Vector3(3.92,3.75,.41),"wall",true,0.,door)
	for i in range(5):
		box(Vector3(0,1.2+i*.28,.23),Vector3(1.8-i*.3,.1,.08),"lava",false,0,door)
	bulb(Vector3(0,2.4,-16.5),Color("62ffcd"),9.,6.)

func build_walks() -> void:
	if furnace:
		for s:float in [-1.,1.]:
			ramp(s*8.15,8.,1.)
			ramp(s*8.15,-12.,-5.)
			box(Vector3(s*8.15,UPPER-.17,-2),Vector3(2.9,.34,6.1),"walk",true)
			box(Vector3(s*6.68,UPPER-.09,-2),Vector3(.06,.13,6.),"rim")
			for z:float in [1.,-5.]:
				box(Vector3(s*8.15,1.,z),Vector3(1.81,2.1,.41),"rust",true)
	elif ice:
		ramp(-8,8,1)
		ramp(8,-11,-4)
		for s:float in [-1.,1.]:
			box(Vector3(s*8,UPPER-.17,-1.5),Vector3(2.9,.34,5.05),"walk",true)
		box(Vector3(0,UPPER-.17,-1.5),Vector3(13.16,.34,2.6),"walk",true)
		for z:float in [-2.84,-.16]:
			box(Vector3(0,UPPER-.14,z),Vector3(16,.13,.06),"lava")
		for x:float in [-5.,5.]:
			box(Vector3(x,1,-1.5),Vector3(.66,2,.75),"dark",true)
	else:
		for s:float in [-1.,1.]:
			for z:float in [-8.,3.]:
				var p:=Vector3(s*6.78,0,z)
				for k in range(3):
					var size:=2.5-.44*k
					box(p+Vector3.UP*(.33+k*.67),Vector3(size,.66,size),"vein",true,PI*.25)
				box(p+Vector3.UP*4.,Vector3(1.03,5.,1.03),"obsidian",true,PI*.25)
				box(p+Vector3.UP*4.,Vector3(.14,4.3,1.49),"lava")
				beam(p+Vector3.UP*6.,p+Vector3(-s*1.4,8,z*.12),.65,.65,"brass")
				bulb(p+Vector3.UP*2.3+Vector3(-s,.1,.65),tint,6.,5.)

func build_machines() -> void:
	if furnace:
		for s:float in [-1.,1.]:
			var p:=Vector3(s*4.4,0,2.4 if s<0 else -6.8)
			cylinder(p+Vector3.UP*3.8,1.22,1.22,7.6,"slate",true)
			cylinder(p+Vector3.UP*4.25,1.26,1.26,5.12,"lava")
			for i in range(12):
				var a:=TAU*i/12
				box(p+Vector3(sin(a)*1.32,4.,cos(a)*1.32),Vector3(.35,6.2,.22),"dark",false,a)
			for y:float in [.5,1.55,4.,6.86,7.63]:
				cylinder(p+Vector3.UP*y,1.52,1.52,.38,"brass")
			pipe(p+Vector3.UP*7.,p+Vector3.UP*10.4,.85,"rust")
			bulb(p+Vector3(-s*1.7,2.3,.5),tint,12.,7.)
			cover(Vector3(-s*4.1,0,p.z),Vector3(2.6,1.25,1.32),s*.25)
		for s:float in [-1.,1.]:
			box(Vector3(s*6.4,6.7,-16.8),Vector3(4.,6.9,.45),"lava")
			for i in range(11):box(Vector3(s*(4.4+i*.4),6.7,-16.43),Vector3(.14,7.,.34),"ink")
	elif ice:
		for s:float in [-1.,1.]:
			var p:=Vector3(s*5.,0,-8 if s<0 else 4)
			cylinder(p+Vector3.UP*.94,1.35,1.35,1.88,"slate",true)
			for k in range(5):
				cylinder(p+Vector3.UP*(.28+k*.38),1.37,1.37,.073,"rim")
			bulb(p+Vector3.UP*2.24,tint,7.,7.)
			for k in range(0 if Doom.active else 3): ring(p+Vector3.UP*3.9,1.15+k*.38,k)
	else:
		for k in range(3): ring(Vector3(0,6.36,-14.65),1.32+k*.26,k)
		for k in range(2):
			for i in range(36):
				var a:=TAU*i/36.
				var rad:=4.4+.68*k
				box(Vector3(sin(a)*rad,.013,cos(a)*rad-2),Vector3(.61,.021,.087 if k==1 else .27),"lava" if k==1 else "brass",false,a)
	for i in range(4):
		var x:float=[-3.7,3.7,-4.,4.][i]
		var z:=6.6 if i<2 else -10.7
		box(Vector3(x,.015,z),Vector3(1.7,.025,1.7),"slate")
		for s:float in [-1.,1.]:
			box(Vector3(x+s*.73,.041,z),Vector3(.06,.04,1.48),"cool")
	build_motes()

func ring(p:Vector3,r:float,k:int) -> void:
	var link:=Node3D.new()
	add_child(link)
	link.position=p
	orbit.append(link)
	for i in range(28):
		var a:=i*TAU/28.
		var part:=box(Vector3(sin(a)*r,cos(a)*r,0),Vector3(r*.205,.09 if i%4 else .34,.11),"rim" if i%4 else "lava",false,0.,link)
		part.rotation.z=-a
	link.rotation.x=k*.52

func build_motes() -> void:
	motes=MultiMeshInstance3D.new()
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	var shard:=BoxMesh.new()
	shard.size=Vector3(.024,.043,.024)
	shard.material=mats["rim"]
	batch.mesh=shard
	batch.instance_count=164
	motes.multimesh=batch
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

func animate(dt:float) -> void:
	age+=dt
	for i in range(orbit.size()):
		orbit[i].rotation.z=age*(.28+i*.056)*(-1 if i%2 else 1)
		orbit[i].rotation.y=sin(age*.57+i)*.62
	for i in range(164):
		var y:=fposmod(i*1.976+age*(.58+i%5*.18)*(-1 if ice else 1),10.)
		var p:=Vector3(fposmod(i*6.07,21.)-10.5+sin(age+i)*.49,y,fposmod(i*3.791,26.)-14.)
		motes.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))

func build_lighting() -> void:
	warm_light=spot(trim_color,49.,true)
	warm_light.position=Vector3(-4.4,5.9,4.8)
	warm_light.look_at(Vector3(0,.35,-2.7))
	lamp_head=fixture_for(warm_light,"hot")
	opposite_light=spot(Color("8badff"),38.,true)
	opposite_light.position=Vector3(6,5.6,-7.3)
	opposite_light.look_at(Vector3(0,0,0))
	cool_head=fixture_for(opposite_light,"cool")
	for lamp:SpotLight3D in [warm_light,opposite_light]:
		beam(lamp.position,Vector3(signf(lamp.position.x)*11.8,lamp.position.y+1.,lamp.position.z),.14,.14,"trim")
func build_contrast_accents() -> void:
	super_build_pool()
func super_build_pool() -> void:
	var bar:=box(Vector3(0,5.4,-14.31),Vector3(2.6,.15,.23),"rim")
	bar.name="StegLeuchte"
	bar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool=spot(tint,48.,true)
	pool.position=Vector3(0,5.22,-14.15)
	pool.look_at(Vector3(.5,.2,-6.8))
	pool.shadow_blur=.16
	pool.spot_angle=40.
	pool.shadow_normal_bias=.28
	pool.shadow_bias=.06
func apply_contrast() -> void:
	room_env.ambient_light_color=Color("82bcff") if ice else Color("c29bbd")
	room_env.ambient_light_energy=.18
	ambient_fill.light_energy=.105
	ambient_fill.light_color=Color("b1dcff") if ice else Color("ffc5ad")
	room_env.fog_light_color=tint
	room_env.fog_light_energy=.3
	room_env.fog_density=.006
	if not is_compat:
		room_env.glow_bloom=0.
		room_env.glow_intensity=.62
		room_env.volumetric_fog_density=.004
	for l:SpotLight3D in [warm_light,opposite_light]:
		l.shadow_blur=.12
		l.shadow_normal_bias=.3
		l.shadow_bias=.05
		l.spot_angle=41.
