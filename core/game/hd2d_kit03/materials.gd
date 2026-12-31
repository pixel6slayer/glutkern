extends RefCounted
## P3. Keep explicit preload edges so the export does not depend on raw PNG access.
const TILES:={
	"bay01":[preload("res://hd2d_kit03/textures/bay01.png"),0.035,0.46,0.25,0.69,preload("res://hd2d_kit03/textures/bay01_e.png")],
	"bay02":[preload("res://hd2d_kit03/textures/bay02.png"),0.035,0.46,0.25,0.69,preload("res://hd2d_kit03/textures/bay02_e.png")],
	"cage_light":[preload("res://hd2d_kit03/textures/cage_light.png"),0.035,0.49,0.18,1.1,preload("res://hd2d_kit03/textures/cage_light_e.png")],
	"climb_delta":[preload("res://hd2d_kit03/textures/climb_delta.png"),0.035,0.73,0.11,0.0,null],
	"coil_bank":[preload("res://hd2d_kit03/textures/coil_bank.png"),0.035,0.49,0.48,0.0,null],
	"dock_glass":[preload("res://hd2d_kit03/textures/dock_glass.png"),0.072,0.24,0.21,0.0,null],
	"dual_meter":[preload("res://hd2d_kit03/textures/dual_meter.png"),0.035,0.52,0.38,1.3,preload("res://hd2d_kit03/textures/dual_meter_e.png")],
	"extractor":[preload("res://hd2d_kit03/textures/extractor.png"),0.035,0.52,0.42,0.0,null],
	"feeder":[preload("res://hd2d_kit03/textures/feeder.png"),0.035,0.46,0.25,0.69,preload("res://hd2d_kit03/textures/feeder_e.png")],
	"fire_main":[preload("res://hd2d_kit03/textures/fire_main.png"),0.035,0.44,0.45,0.0,null],
	"freight_fins":[preload("res://hd2d_kit03/textures/freight_fins.png"),0.035,0.65,0.23,0.0,null],
	"kiln_brick":[preload("res://hd2d_kit03/textures/kiln_brick.png"),0.029,0.81,0.02,0.0,null],
	"night_offices":[preload("res://hd2d_kit03/textures/night_offices.png"),0.19,0.66,0.08,0.56,preload("res://hd2d_kit03/textures/night_offices_e.png")],
	"north":[preload("res://hd2d_kit03/textures/north.png"),0.035,0.46,0.25,0.69,preload("res://hd2d_kit03/textures/north_e.png")],
	"quay":[preload("res://hd2d_kit03/textures/quay.png"),0.035,0.46,0.25,0.69,preload("res://hd2d_kit03/textures/quay_e.png")],
	"rain_asphalt":[preload("res://hd2d_kit03/textures/rain_asphalt.png"),0.052,0.41,0.03,0.0,null],
	"ramp_groove":[preload("res://hd2d_kit03/textures/ramp_groove.png"),0.035,0.68,0.22,0.0,null],
	"satin_shutter":[preload("res://hd2d_kit03/textures/satin_shutter.png"),0.035,0.46,0.39,0.0,null],
	"storm_drain":[preload("res://hd2d_kit03/textures/storm_drain.png"),0.035,0.56,0.52,0.0,null],
	"tie_holes":[preload("res://hd2d_kit03/textures/tie_holes.png"),0.055,0.86,0.0,0.0,null],
}
var cache:Dictionary={}

func get_material(id:String,world_space:=true)->StandardMaterial3D:
	if not TILES.has(id):return null
	var cache_key:=id+("_world" if world_space else "_uv")
	if cache.has(cache_key):return cache[cache_key]
	var spec:Array=TILES[id]
	var m:=StandardMaterial3D.new()
	m.resource_name=id
	m.albedo_texture=spec[0]
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness=spec[2]
	m.metallic=spec[3]
	m.metallic_specular=.28
	m.uv1_triplanar=world_space
	m.uv1_world_triplanar=world_space
	if world_space:
		var repeat:float=1./(float(m.albedo_texture.get_width())*float(spec[1]))
		m.uv1_scale=Vector3.ONE*repeat
	else:
		# Godot BoxMesh uses a 3x2 face atlas.
		m.uv1_scale=Vector3(3.,2.,1.)
	if float(spec[4])>0.:
		m.emission_enabled=true
		m.emission=Color.WHITE
		m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier=float(spec[4])
		m.emission_texture=spec[5]
	cache[cache_key]=m
	return m


# Explicit material semantics, not an automatic replacement for local source materials.
