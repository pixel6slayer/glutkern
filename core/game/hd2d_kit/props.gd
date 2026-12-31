extends RefCounted
## Compact reusable, deliberately simple functional environment props.
## Each uses local placement at ground level, shared cached materials,
## a single intentional collision envelope and no autonomous behavior.
const Library=preload("res://hd2d_kit/materials.gd")
const SIZES:={"traction_cabinet":Vector3(1.4,2.1,.65),"cargo_case":Vector3(1.6,1.1,1.2),"rail_barrier":Vector3(2.4,1.1,.55),"vent_stack":Vector3(1.2,2.6,.9)}
var library=Library.new()
var parts:Dictionary={}

func block(root:Node3D,at:Vector3,size:Vector3,id:String)->void:
	var v:=MeshInstance3D.new()
	# Reuse identical mesh dimensions across instances.
	var key:=str(size)
	if not parts.has(key):
		var b:=BoxMesh.new()
		b.size=size
		parts[key]=b
	v.mesh=parts[key]
	v.material_override=library.get_material(id,id!="traction_control")
	v.position=at
	root.add_child(v)

func spawn(id:String,root:Node3D,at:Vector3,yaw:=0.,solid:=true)->Node3D:
	if not SIZES.has(id):return null
	var v:Vector3=SIZES[id]
	var obj:=Node3D.new()
	obj.name=id
	root.add_child(obj)
	obj.position=at
	obj.rotation.y=yaw
	match id:
		"traction_cabinet":
			block(obj,Vector3(0,1.1,0),Vector3(1.35,1.95,.58),"service_panels")
			block(obj,Vector3(0,1.2,.30),Vector3(1.06,1.45,.05),"traction_control")
			block(obj,Vector3(0,.1,0),Vector3(1.4,.2,.65),"rusted_lattice")
		"cargo_case":
			block(obj,Vector3(0,.55,0),Vector3(1.55,1.08,1.15),"cargo_reinforced")
			for s in [-1.,1.]:
				block(obj,Vector3(s*.61,.55,0),Vector3(.1,1.1,1.2),"service_panels")
		"rail_barrier":
			block(obj,Vector3(0,.55,0),Vector3(2.4,.42,.18),"caution_band")
			for s in [-1.,1.]:
				block(obj,Vector3(s*.95,.55,0),Vector3(.18,1.1,.26),"service_panels")
				block(obj,Vector3(s*.95,.08,0),Vector3(.38,.16,.55),"rusted_lattice")
		"vent_stack":
			block(obj,Vector3(0,1.25,0),Vector3(1.1,2.5,.85),"ribbed_shutter")
			block(obj,Vector3(0,1.95,.44),Vector3(.83,.74,.02),"maintenance_grate")
			block(obj,Vector3(0,2.55,0),Vector3(1.2,.1,.9),"service_panels")
	if solid:
		var body:=StaticBody3D.new()
		obj.add_child(body)
		var c:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=v
		c.shape=shape
		c.position=Vector3.UP*v.y*.5
		body.add_child(c)
	return obj
