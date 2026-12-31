extends RefCounted
## Shared original HD-2D material library. No WAD or local Eternal dependencies.
const TILES := {
    "cast_concrete": [preload("res://hd2d_kit/textures/cast_concrete.png"), 0.035, 0.88, 0.0, 0.0, null],
    "brick_bond": [preload("res://hd2d_kit/textures/brick_bond.png"), 0.035, 0.93, 0.0, 0.0, null],
    "service_panels": [preload("res://hd2d_kit/textures/service_panels.png"), 0.035, 0.56, 0.36, 0.0, null],
    "ribbed_shutter": [preload("res://hd2d_kit/textures/ribbed_shutter.png"), 0.035, 0.62, 0.32, 0.0, null],
    "station_ceramic": [preload("res://hd2d_kit/textures/station_ceramic.png"), 0.035, 0.42, 0.06, 0.0, null],
    "pavement": [preload("res://hd2d_kit/textures/pavement.png"), 0.035, 0.86, 0.0, 0.0, null],
    "maintenance_grate": [preload("res://hd2d_kit/textures/maintenance_grate.png"), 0.035, 0.61, 0.45, 0.0, null],
    "caution_band": [preload("res://hd2d_kit/textures/caution_band.png"), 0.035, 0.8, 0.0, 0.0, null],
    "traction_control": [preload("res://hd2d_kit/textures/traction_control.png"), 0.035, 0.52, 0.25, 1.6, preload("res://hd2d_kit/textures/traction_control_e.png")],
    "cargo_reinforced": [preload("res://hd2d_kit/textures/cargo_reinforced.png"), 0.035, 0.71, 0.19, 0.0, null],
    "glazed_facade": [preload("res://hd2d_kit/textures/glazed_facade.png"), 0.035, 0.23, 0.14, 0.0, null],
    "rusted_lattice": [preload("res://hd2d_kit/textures/rusted_lattice.png"), 0.035, 0.87, 0.17, 0.0, null],
}

# Shared resources, not material per mesh. World-space scale matches
# architecture.material(...,.035), avoids stretched texture on long walls.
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


# Only a suggested palette: local source semantics or an explicit art
# assignment must choose the surface usage. Unknown is never fabricated.
func by_role(role:String,usage:String="")->StandardMaterial3D:
	var id:=""
	match usage:
		"floor": id="maintenance_grate" if role=="grate" else "pavement"
		"shutter": id="ribbed_shutter"
		"control": id="traction_control"
		"brick": id="brick_bond"
		"station_tile": id="station_ceramic"
		"hazard": id="caution_band"
	if id.is_empty():
		id=str({"metal":"service_panels","concrete":"cast_concrete","grate":"maintenance_grate","glass":"glazed_facade"}.get(role,""))
	return get_material(id,usage!="control")
