extends RefCounted
## Room-local material registry. Texture IDs are unique across the four banks.
## Never read imported PNG bytes at runtime. A5's aliases remain owned by P11.
const Yard=preload("res://hd2d_kit04/tiles.gd")
const COPPER=preload("res://hd2d_shared/verdigris.gdshader")
const TIMBER=preload("res://hd2d_shared/ironwood.gdshader")
const INPUTS=["cast_flange","maintenance_grate","service_panels","refractory_block"]
const MODULES={
	"metal.lock_case":[16,"service_panels"],
	"metal.burnished_rib":[17,"cast_flange"],
	"timber.skid":[-1,"sleepers"]}
var cache:={}
var store:RefCounted
var shells:={}
var premium:Dictionary={}

func _init(stock:RefCounted)->void:store=stock

func surface(id:String)->Material:
	if cache.has(id):return cache[id]
	if MODULES.has(id):
		var data:Array=MODULES[id]
		var fallback:Material=surface(data[1])
		var skin:=ShaderMaterial.new()
		skin.resource_name=id
		skin.set_meta("stock7",fallback)
		skin.set_meta("role7",data[0])
		skin.shader=TIMBER if data[0]==-1 else COPPER
		skin.set_shader_parameter("pixel_pitch",.035)
		if data[0]==-1:
			skin.set_shader_parameter("stain",Color("a7bbcf"))
		else:
			skin.set_shader_parameter("centre",Vector3.ZERO)
			skin.set_shader_parameter("patina",.41 if data[0]==17 else .32)
			skin.set_shader_parameter("brass",Color("ca8756"))
			skin.set_shader_parameter("oxide",Color("385474"))
			for key in INPUTS:skin.set_shader_parameter(key,store.get_material(key).albedo_texture)
		cache[id]=skin
		return skin
	if not Yard.TILES.has(id):return store.get_material(id)
	var spec:Array=Yard.TILES[id]
	var base:=StandardMaterial3D.new()
	base.resource_name=id
	base.albedo_texture=spec[0]
	base.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	base.roughness=spec[2]
	base.metallic=spec[3]
	base.metallic_specular=.28
	base.uv1_triplanar=not spec[6]
	base.uv1_world_triplanar=not spec[6]
	base.uv1_scale=Vector3(3,2,1) if spec[6] else Vector3.ONE/(64.*float(spec[1]))
	if spec[5]!=null:
		base.emission_enabled=true
		base.emission_texture=spec[5]
		base.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		base.emission=Color.WHITE
		base.emission_energy_multiplier=spec[4]
	cache[id]=base
	return base

func install(pen:RefCounted)->void:
	# Leave the environment's base materials alone. In particular its
	# exposure pass must not overwrite roughness or signal masks.
	pen.inks=pen.inks.duplicate()
	for k in Yard.TILES:
		assert(not pen.inks.has(k) and not store.owner.has(k))
		pen.inks[k]=surface(k)
	for k in MODULES:pen.inks[k]=surface(k)

func assign_roles(pen:RefCounted)->void:
	# Tag only dedicated, non-lightmapped cubes. The P12 shader decodes
	# round(UV2.x * 255). No changes to imported UVs or shared cube meshes.
	for k in pen.batches:
		var b:Dictionary=pen.batches[k]
		var role:int=b.skin.get_meta("role7",-1)
		if role<0:continue
		assert(b.part==pen.cube)
		if not shells.has(role):
			var a:Array=pen.cube.surface_get_arrays(0)
			var uv:=PackedVector2Array()
			uv.resize(a[Mesh.ARRAY_VERTEX].size())
			uv.fill(Vector2(float(role)/255.,0.))
			a[Mesh.ARRAY_TEX_UV2]=uv
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			shells[role]=mesh
		b.part=shells[role]

func register_lod(host:Node)->void:
	for child in host.get_children():
		if not child is MultiMeshInstance3D:continue
		var m:Material=child.material_override
		if m!=null and m.has_meta("stock7"):premium[child]=m

func quality(lean:bool)->void:
	for n in premium:
		var full:Material=premium[n]
		n.material_override=full.get_meta("stock7") if lean else full
