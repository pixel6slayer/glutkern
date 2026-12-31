extends RefCounted
# Per-zone energy, fog scattering, sheen and heat refraction.
# Preserve authored train/map tints and HDR display curves.
const PROFILE=[
	[.78,.0051,.39,.06,"8bbcdf"],[.71,.0071,.29,.12,"80d5ce"],
	[.84,.0067,.53,.88,"ff985b"],[.82,.0049,.26,.0,"b9bdff"],
	[.79,.0054,.32,.28,"91c5ef"],[.87,.0069,.45,1.,"ff8757"],
	# The five endless districts share chapter 4. Index by the actual
	# district, also for the travelling variant and the fixed campaign.
	[.81,.0049,.26,.27,"89bcf8"],[.76,.0057,.32,.49,"c0b29c"],
	[.84,.0018,.22,.0,"9086fa"],[.88,.0062,.48,1.,"ff7645"],
	[.79,.0031,.28,.05,"ffe1ad"]]
const KEY=["ff993f","ffbf76","b49aff","ff6224","ffd990"]
const FILL=["6fcaff","64cfed","65bcff","b284fc","89bdff"]
static func profile(a:Node)->int:
	if "zone_id" in a:return 6+clampi(a.zone_id,0,4)
	if "sector" in a and "route" in a:return 6+clampi(a.sector,0,4)
	return clampi(a.chapter,0,5)

static func bind(a:Node,grade:ShaderMaterial,design:Node=null)->void:
	var z:int=profile(a)
	var row:Array=PROFILE[z]
	var rim:=Color(KEY[z-6]) if z>=6 else Color(preload("res://exposure.gd").WARM[z])
	var bounce:=Color(FILL[z-6]) if z>=6 else Color(preload("res://exposure.gd").COLD[z])
	a.set_meta("rim55",rim)
	a.set_meta("bounce55",bounce)
	var env:Environment=a.room_env
	if not env:return
	var host:Node=a.get_parent()
	var level:int=host.hardware.index
	if host.web_mobile_render_trim or host.compact_ui:level=3
	var full:bool=not a.is_compat and level<2
	if grade:
		a.set_meta("stock55",grade)
		grade.set_shader_parameter("shimmer55",row[3] if full else 0.)
	if not a.is_compat:
		polish61(env,row,full and level==0)
		env.volumetric_fog_albedo=Color(row[4]).lerp(Color("9096a8"),.54)
	for key in ["deck","walk","trim","stage","floorline","brass","arc_core","hot","warning_core","cool"]:
		var m:Material=a.mats.get(key)
		if not m is StandardMaterial3D:continue
		if m.emission_enabled:
			m.emission_energy_multiplier=minf(7.5,m.emission_energy_multiplier*1.31)
		else:
			m.roughness=clampf(row[2]+(.19 if key in ["walk","stage"] else 0.),.22,.81)
			m.metallic_specular=.48
			m.metallic=.23 if key in ["trim","brass"] else .08
	if design==null or a.is_compat:return
	var added:=0
	for lamp in a.local_fills:
		if added>=7:break
		if lamp.position.y<2.8 or lamp.light_energy<1.:continue
		var top:Vector3=lamp.position
		var fall:=minf(4.6,maxf(1.3,top.y-.12))
		var foot:=top+Vector3(.34 if added%2 else -.34,-fall,.27)
		var ink:Color=lamp.light_color.lerp(Color(row[4]),.33)
		design.haze(top,foot,1.18+(z%6)*.097,ink,.24,.085,.61)
		design.shafts.back().set_meta("extra55",added)
		design.shafts.back().visible=full and host.shafts_on and (level==0 or added<2)
		added+=1
	a.set_meta("design55",weakref(design))

# A preset change always derives its values from authored data. Repeated
# switches never compound reflection strength or change the display curve.
static func polish61(env:Environment,row:Array,rich:bool)->void:
	env.glow_intensity=row[0]*(1.14 if rich else 1.)
	env.glow_strength=1.24 if rich else 1.16
	env.glow_hdr_scale=1.71 if rich else 1.51
	env.glow_bloom=.026 if rich else .023
	env.volumetric_fog_density=row[1]*(1.08 if rich else 1.)
	env.volumetric_fog_anisotropy=.43 if rich else .32

static func quality(h:Node)->void:
	var a:Node=h.arch
	var z:int=profile(a)
	var level:int=h.hardware.index
	var full:bool=not a.is_compat and level<2 and not h.web_mobile_render_trim and not h.compact_ui
	var rich:=full and level==0
	if not a.is_compat and a.room_env and a.has_meta("rim55"):
		polish61(a.room_env,PROFILE[z],rich)
	if a.has_meta("stock55"):
		a.get_meta("stock55").set_shader_parameter("shimmer55",PROFILE[z][3]*(1.17 if rich else 1.) if full else 0.)
	if a.has_meta("design55"):
		var design:Node=a.get_meta("design55").get_ref()
		if design:
			for film in design.films61:
				film.set_shader_parameter("power",film.get_meta("stock61")*(1.19 if rich else 1.))
			for shaft in design.shafts:
				shaft.visible=h.shafts_on
				if shaft.has_meta("extra55"):
					shaft.visible=full and h.shafts_on and h.hardware.choices[3]!=1 and (level==0 or shaft.get_meta("extra55")<2)
