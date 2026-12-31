extends RefCounted
## Room-local cache. All three banks can be used without the Glutkern arena.
const City=preload("res://hd2d_kit/materials.gd")
const Plant=preload("res://hd2d_kit02/materials.gd")
const Harbor=preload("res://hd2d_kit03/materials.gd")
var banks:=[City.new(),Plant.new(),Harbor.new()]
var owner:Dictionary={}
var baseline:Dictionary={}

func _init()->void:
	for bank in banks:
		for id in bank.TILES:
			assert(not owner.has(id))
			owner[id]=bank

func get_material(id:String,world_space:=true)->StandardMaterial3D:
	if not owner.has(id):return null
	return owner[id].get_material(id,world_space)

func register(mats:Dictionary,tiles:Array)->void:
	for id in tiles:
		var m:=get_material(id)
		assert(m!=null and not mats.has(id))
		mats[id]=m
		baseline[id]=Vector3(m.roughness,m.metallic_specular,m.emission_energy_multiplier)

func restore(mats:Dictionary)->void:
	# Common exposure flattens the original wall library. Keep authored
	# roughness and selective emission for just the registered surfaces.
	for id in baseline:
		var m:StandardMaterial3D=mats[id]
		var spec:Vector3=baseline[id]
		m.roughness=spec.x
		m.metallic_specular=spec.y
		m.emission_energy_multiplier=spec.z

func palette()->Dictionary:
	var inks:Dictionary={}
	for id in owner:inks[id]=get_material(id)
	var chalk:={"chalk":"d4c8ae","tar":"1c252d","edge":"e3923e","oxide":"894039","lamp5":"ffe5a0"}
	for id in chalk:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(chalk[id])
		if id=="lamp5":
			m.emission_enabled=true
			m.emission=Color("ffb258")
			m.emission_energy_multiplier=1.3
		inks[id]=m
	return inks
