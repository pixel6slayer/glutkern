extends Node3D
## Separate colour design for each sector. All dimensions in world metres.
var arch:Node3D
var grade:ShaderMaterial
var zone:int
var warm:Color
var frost:Color
var films61:Array[ShaderMaterial]=[]
var shafts:Array[MeshInstance3D]=[]
const WARM=["ff942f","ff8740","ff6b0d","ed83fb","ff8025","ff5011"]
const COLD=["70dcff","52efcd","9d9aff","48ebff","5ebdff","a382ff"]
func bind(a:Node3D)->void:
	arch=a
	zone=arch.chapter
	warm=Color(WARM[zone])
	frost=Color(COLD[zone])
	var world:Environment=arch.room_env
	world.ambient_light_color=Color(["7298bc","67c9bd","8e72cd","7292ef","5c89c7","9772e4"][zone])
	world.ambient_light_energy=[.16,.145,.12,.19,.23,.2][zone]
	arch.ambient_fill.light_color=frost
	arch.ambient_fill.light_energy=.105 if zone<3 else .165
	arch.ambient_fill.rotation_degrees=Vector3(-36,157,0)
	world.fog_enabled=true
	world.fog_density=[.012,.013,.012,.011,.012,.013][zone]
	world.fog_light_color=Color(["507a9c","239f87","e45321","657ecd","5389cb","dd5344"][zone])
	world.fog_light_energy=[.26,.23,.16,.26,.20,.19][zone]
	world.fog_sky_affect=.006
	world.tonemap_exposure=1.06
	world.tonemap_white=5.5
	if not arch.is_compat:
		world.glow_enabled=true
		world.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
		world.glow_intensity=.54 if zone==2 or zone==3 else .67
		world.glow_strength=1.06
		world.glow_bloom=.014
		world.glow_hdr_threshold=.9
		world.glow_hdr_scale=1.42
		for i in range(7):world.set_glow_level(i,[.0,.38,.29,.25,.19,.18,.1][i])
		world.volumetric_fog_enabled=true
		world.volumetric_fog_density=.0065 if zone<3 else .0045
		world.volumetric_fog_length=30.
		world.volumetric_fog_ambient_inject=0.
		world.volumetric_fog_albedo=Color("9298a9")
		world.volumetric_fog_sky_affect=.02
		world.ssao_enabled=true
		world.ssao_radius=.72
		world.ssao_intensity=2.35
		world.ssao_power=1.35
		world.ssao_detail=.32
		var lens:=CameraAttributesPractical.new()
		lens.dof_blur_far_enabled=true
		lens.dof_blur_near_enabled=false
		lens.dof_blur_far_distance=32. if a.get_parent().stage_id==4 else (12.8 if zone>=3 else 10.3)
		lens.dof_blur_far_transition=19.5
		lens.dof_blur_amount=.064
		for node in arch.get_children():
			if node is WorldEnvironment:node.camera_attributes=lens
	for m:Material in arch.mats.values():
		if m is StandardMaterial3D:
			m.roughness=.97
			m.metallic_specular=.11
			if m.emission_enabled:
				if m==arch.mats.get("firewall"):
					m.emission_energy_multiplier=3.9
				elif m==arch.mats.get("magma"):m.emission_energy_multiplier=3.9
				elif m.emission_energy_multiplier<.46:m.emission_energy_multiplier*=.23
				else:m.emission_energy_multiplier*=1.68
	for lamp in arch.local_fills:
		if zone==4 and lamp.position.y>4.5 and lamp.position.y<4.75:
			lamp.light_color=Color("70ceff")
			lamp.light_energy=5.9
			lamp.light_volumetric_fog_energy=.88
		else:
			lamp.light_volumetric_fog_energy=.36
			lamp.light_energy*=1.64 if zone<4 else 1.28
	arch.warm_light.light_color=Color(["ff9f4b","74efc3","ff9e38","87f6ff","9ed7ff","ffa667"][zone])
	arch.warm_light.light_energy=[41.,42.,58.,36.,28.,44.][zone]
	arch.pool.light_color=frost if zone!=4 else warm
	arch.pool.light_energy=48.
	if zone>=3:
		var sky:=Sky.new()
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://occultation.gdshader")
		shade.set_shader_parameter("sun_axis",[Vector3(-.26,.45,-1.),Vector3(.058,.462,-1.),Vector3(.025,.548,-1.)][zone-3])
		shade.set_shader_parameter("ember",[Vector3(.26,.65,1.),Vector3(1.,.315,.052),Vector3(1.,.132,.024)][zone-3])
		shade.set_shader_parameter("ash",[Vector3(.2,.055,.39),Vector3(.024,.095,.21),Vector3(.19,.035,.16)][zone-3])
		shade.set_shader_parameter("radius",[.187,.126,.151][zone-3])
		sky.sky_material=shade
		sky.radiance_size=Sky.RADIANCE_SIZE_32
		sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
		world.sky=sky
		world.background_mode=Environment.BG_SKY
		world.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var pigment:=CanvasLayer.new()
	pigment.layer=1
	add_child(pigment)
	var sheet:=ColorRect.new()
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pigment.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade=ShaderMaterial.new()
	grade.shader=preload("res://stock.gdshader")
	grade.set_shader_parameter("blue",[Vector3(.75,.99,1.11),Vector3(.67,1.04,1.12),Vector3(.94,.82,1.16),Vector3(.82,.92,1.17),Vector3(.72,.93,1.16),Vector3(.87,.75,1.18)][zone])
	sheet.material=grade
	if a.has_method("finish_exposure"):
		a.finish_exposure(self)
		return
	if a.get_parent().stage_id>=6:
		var arena_id:int=a.get_parent().stage_id
		if arena_id>=8:
			var dome:ShaderMaterial=world.sky.sky_material
			dome.set_shader_parameter("sun_axis",Vector3(.51,.32,-1.) if arena_id==8 else Vector3(-.72,.44,-1.))
			dome.set_shader_parameter("radius",.142 if arena_id==8 else .087)
			dome.set_shader_parameter("ember",Vector3(.4,.99,1.) if arena_id==8 else Vector3(1.,.04,.02))
			dome.set_shader_parameter("ash",Vector3(.035,.12,.19) if arena_id==8 else Vector3(.163,.029,.116))
			world.fog_density=.005
		if not arch.is_compat:
			drift(false)
			var cold:bool=a.signal_map
			var accent:Color=Color("69e4ff") if cold else Color("ff7636")
			plane(Vector3(0,.026,1.),a.width*1.93,a.depth*1.91,1.08,.46,.39)
			for s:float in [-1.,1.]:
				var side:float=a.R.rail(arena_id,s>0.)
				plane(Vector3(side,a.R.mid(arena_id)+.02,-6.),6.,9.,.79,.58,.11)
				for z:float in [-16.,-4.,10.,19.]:
					var p:=Vector3(s*(a.width-1.6),9.2,z)
					haze(p,p+Vector3(-s*10.4,-9.6,2.),9.,accent,.37,.11,.68)
					gleam(p,4.,accent,.7,false,.7)
				for z:float in [6.,-10.]:
					gleam(Vector3(s*5.2,.37,z),5.,warm,.25,not cold)
				var high:=Vector3(s*4.4,a.height+4.8,-a.depth+4.5)
				gleam(high,4.2,Color("53f7ff"),.82,false,.84)
				haze(high,high+Vector3(s*1.7,-5.7,.45),4.8,Color("52fdfe"),.41,.2)
			gleam(a.focus_point+Vector3.UP*(19.5 if cold else 11.6),13.,accent,.48,not cold)
			world.fog_density=.007
			for node in a.get_children():
				if node is WorldEnvironment:
					node.camera_attributes.dof_blur_far_distance=39. if arena_id>=8 else 27.
					node.camera_attributes.dof_blur_far_transition=36.
					node.camera_attributes.dof_blur_amount=.022 if arena_id>=8 else .044
		return
	var staging:=preload("res://tiers.gd").new()
	add_child(staging)
	staging.build(a,self)
	if arch.is_compat:return
	if zone==4:
		arch.wet_streets(self)
		if arch.has_method("room_for"):return
	elif zone==5:fortress()
	elif zone==3:summit()
	else:industrial()
	accents()
	drift(false)
	if zone==4:drift(true)

func plane(p:Vector3,w:float,d:float,power:float,coverage:float,ripple:float)->void:
	var obj:=MeshInstance3D.new()
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(w,d)
	obj.mesh=mesh
	var m:=ShaderMaterial.new()
	m.shader=preload("res://rain.gdshader")
	m.set_shader_parameter("glint",frost)
	m.set_shader_parameter("power",power)
	m.set_meta("stock61",power)
	films61.append(m)
	m.set_shader_parameter("coverage",coverage)
	m.set_shader_parameter("ripple",ripple)
	m.render_priority=-10
	obj.material_override=m
	obj.position=p
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)

func light_card(shader:Shader,pos:Vector3,dims:Vector2,color:Color,gain:float)->MeshInstance3D:
	var q:=QuadMesh.new()
	q.size=dims
	var obj:=MeshInstance3D.new()
	obj.mesh=q
	var m:=ShaderMaterial.new()
	m.shader=shader
	m.set_shader_parameter("tint",color)
	m.set_shader_parameter("gain",gain)
	obj.material_override=m
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.position=pos
	obj.extra_cull_margin=dims.length()*.58
	add_child(obj)
	return obj

func haze(top:Vector3,foot:Vector3,w:float,col:Color,energy:float,fraction:=.14,broken:=.0)->void:
	var axis:Vector3=(top-foot).normalized()
	var cross_axis:=axis.cross(Vector3.FORWARD if absf(axis.z)<.92 else Vector3.RIGHT).normalized()
	var q:=light_card(preload("res://shaft.gdshader"),(top+foot)*.5,Vector2(w,foot.distance_to(top)),col,energy)
	q.basis=Basis(cross_axis,axis,cross_axis.cross(axis))
	q.material_override.set_shader_parameter("spread",fraction)
	q.material_override.set_shader_parameter("broken",broken)
	shafts.append(q)

func gleam(at:Vector3,w:float,c:Color,energy:float,fire:=false,line:=.0)->void:
	var q:=light_card(preload("res://flare.gdshader"),at,Vector2.ONE*w,c,energy)
	q.material_override.set_shader_parameter("fire",1. if fire else 0.)
	q.material_override.set_shader_parameter("seed",at.x+at.z*3.7)
	q.material_override.set_shader_parameter("anamorphic",line)

func accents()->void:
	for l:OmniLight3D in arch.local_fills:
		if l.position.y<.7:continue
		if zone==4 and l.position.y>4.5 and l.position.y<4.75:continue
		var strength:=clampf(l.light_energy*.052,.1,.36)
		gleam(l.position,2.17,l.light_color,strength,true)
	for lamp in [arch.warm_light,arch.pool]:
		lamp.light_volumetric_fog_energy=.73
		if zone<4:
			gleam(lamp.position-lamp.basis.z*.26,1.9,lamp.light_color,.33,false,.7)

func city()->void:
	plane(Vector3(0,.015,-.5),9.68,27.7,1.29,.40,.73)
	for s:float in [-1.,1.]:
		plane(Vector3(s*6.37,.052,-.5),2.65,26.8,1.,.48,.42)
		for z in [8.14,-4.88,-12.56]:
			var p:=Vector3(s*3.44,4.7,z)
			gleam(p,2.45,frost,.86,false,.8)
			haze(p,p+Vector3(-s*.88,-5.7,-.54),4.15,frost,.42,.18)
		for j in range(4):
			var z:=9.-j*6.5
			arch.beam(Vector3(s*7.9,3.98,z),Vector3(s*6.78,4.89,z),.096,.096,"dark")
			arch.beam(Vector3(s*7.9,4.86,z),Vector3(s*6.41,4.86,z),.1,.1,"dark")
		haze(Vector3(s*4.1,10.6,-11.6),Vector3(-s*1.8,-1.,-.1),7.8,warm,.21,.23,1.)
func fortress()->void:
	plane(Vector3(0,.011,7.88),11.74,10.9,.75,.51,.02)
	for s:float in [-1.,1.]:
		for z in [5.74,-9.74]:
			var p:=Vector3(s*6.76,9.3,z)
			haze(p,Vector3(s*3.6,-.6,z+3.9),6.5,warm,.24,.25,.5)
		for i in range(4):
			gleam(Vector3(s*7.4,.48,6.1-i*7.55),6.,warm,.23,true)
func summit()->void:
	plane(Vector3(0,.006,-2.),21.,29.,.83,.47,.12)
	for s:float in [-1.,1.]:
		haze(Vector3(s*9.7,11.,-12.),Vector3(s*2.8,-2.,-.8),10.5,frost,.26,.38,.76)
func industrial()->void:
	var ht:float=[6.9,8.94,10.52][zone]
	plane(Vector3(0,.009,-2.5),19.,27.,.78 if zone!=1 else 1.15,.49 if zone!=1 else .42,.4)
	for s:float in [-1.,1.]:
		for k in range(3):
			var z:=3.7-6.02*k+s*.4
			var x:=s*(5.68 if zone==0 else 6.37)
			var p:=Vector3(x,ht,z)
			var col:Color=frost if s<0 or k==1 else warm
			arch.box(p-Vector3.UP*.14,Vector3(1.93,.32,3.02),"dark")
			var core:MeshInstance3D=arch.box(p-Vector3.UP*.329,Vector3(1.73,.062,2.8),"white")
			core.material_override=glass(col,6.)
			for j in range(5):arch.box(p+Vector3(0,-.415,(j-2.)*.61),Vector3(1.97,.148,.115),"ink")
			var src:=p-Vector3.UP*.43
			var end:=Vector3(.34*s,-.65,z+1.6)
			haze(src,end,5.24,col,.43,.45,1.)
			gleam(src-Vector3.UP*.1,3.9,col,.32,false,.53)
			var lamp:=SpotLight3D.new()
			add_child(lamp)
			lamp.position=src
			lamp.look_at(end)
			lamp.spot_range=15.
			lamp.spot_attenuation=1.49
			lamp.spot_angle=19.
			lamp.light_energy=26.
			lamp.light_volumetric_fog_energy=2.2
			lamp.light_color=col
func glass(col:Color,energy:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=col
	m.emission_enabled=true
	m.emission=col
	m.emission_energy_multiplier=energy
	return m

func drift(falling:bool)->void:
	var obj:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://drift.gdshader")
	mat.set_shader_parameter("tint",Color("87d2ff") if falling else (frost if zone==1 or zone==3 else warm))
	mat.set_shader_parameter("height",10. if zone>1 else (6.7 if zone==0 else 8.6))
	mat.set_shader_parameter("rain",falling)
	mat.set_shader_parameter("soot",zone==2 or zone>=4)
	quad.material=mat
	mm.mesh=quad
	mm.instance_count=1060 if falling else 438
	var rng:=RandomNumberGenerator.new()
	rng.seed=7765
	for i in mm.instance_count:
		var x:=6.1 if falling else 11.
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-x,x),rng.randf_range(.0,10.),rng.randf_range(-14.,13.))))
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),.0,1.))
	obj.multimesh=mm
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
