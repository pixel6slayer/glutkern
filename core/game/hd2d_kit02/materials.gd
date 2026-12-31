extends RefCounted
## Shared original HD-2D material library. No WAD or local Eternal dependencies.
const TILES := {
    "pressure_bulkhead": [preload("res://hd2d_kit02/textures/pressure_bulkhead.png"), .035, 0.56, 0.36, 0.0, null],
    "lab_cladding": [preload("res://hd2d_kit02/textures/lab_cladding.png"), .035, 0.48, 0.06, 0.0, null],
    "deck_tread": [preload("res://hd2d_kit02/textures/deck_tread.png"), .035, 0.67, 0.24, 0.0, null],
    "coolant_manifold": [preload("res://hd2d_kit02/textures/coolant_manifold.png"), .035, 0.55, 0.42, 0.0, null],
    "observation_panel": [preload("res://hd2d_kit02/textures/observation_panel.png"), .035, 0.23, 0.08, 0.0, null],
    "instrument_rack": [preload("res://hd2d_kit02/textures/instrument_rack.png"), .035, 0.5, 0.24, 1.8, preload("res://hd2d_kit02/textures/instrument_rack_e.png")],
    "refractory_block": [preload("res://hd2d_kit02/textures/refractory_block.png"), .035, 0.91, 0.0, 0.0, null],
    "cast_flange": [preload("res://hd2d_kit02/textures/cast_flange.png"), .035, 0.68, 0.37, 0.0, null],
    "orbital_hull": [preload("res://hd2d_kit02/textures/orbital_hull.png"), .035, 0.78, 0.17, 0.0, null],
    "solar_collector": [preload("res://hd2d_kit02/textures/solar_collector.png"), .035, 0.38, 0.14, 0.0, null],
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


# Explicit material semantics, not an automatic replacement for local source materials.
func by_role(role:String,usage:String="")->StandardMaterial3D:
	var id:String=str({"pressure_wall":"pressure_bulkhead","lab_wall":"lab_cladding",
		"floor":"deck_tread","cooling":"coolant_manifold","observation":"observation_panel",
		"control":"instrument_rack","refractory":"refractory_block","casing":"cast_flange",
		"outer_hull":"orbital_hull","solar":"solar_collector"}.get(usage,""))
	if id.is_empty():return null
	return get_material(id,usage!="control")
