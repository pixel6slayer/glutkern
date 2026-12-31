extends RefCounted
## Original nonfunctional scenery. Dimensions in game metres, ground pivots.
const Library=preload("res://hd2d_kit02/materials.gd")
const SIZES={"monitor_station":Vector3(1.7,2.1,.85),"sample_vessel":Vector3(1.7,2.85,1.7),"thermal_unit":Vector3(2.2,2.05,1.1)}
var kit=Library.new()
var parts:Dictionary={}
func box(root:Node3D,at:Vector3,size:Vector3,id:String,world_space:=true)->void:
	var key:="box"+str(size)
	if not parts.has(key):
		var b:=BoxMesh.new()
		b.size=size
		parts[key]=b
	mesh(root,at,key,id,world_space)
func drum(root:Node3D,at:Vector3,radius:float,height:float,id:String)->void:
	var key:="drum"+str([radius,height])
	if not parts.has(key):
		var b:=CylinderMesh.new()
		b.top_radius=radius
		b.bottom_radius=radius
		b.height=height
		b.radial_segments=12
		b.rings=1
		parts[key]=b
	mesh(root,at,key,id,true)
func mesh(root:Node3D,at:Vector3,key:String,id:String,world_space:bool)->void:
	var v:=MeshInstance3D.new()
	v.mesh=parts[key]
	v.material_override=kit.get_material(id,world_space)
	v.position=at
	root.add_child(v)
func spawn(id:String,root:Node3D,at:Vector3,yaw:=0.,solid:=true)->Node3D:
	if not SIZES.has(id):return null
	var size:Vector3=SIZES[id]
	var obj:=Node3D.new()
	obj.name=id
	root.add_child(obj)
	obj.position=at
	obj.rotation.y=yaw
	match id:
		"monitor_station":
			box(obj,Vector3(0,1.15,0),Vector3(1.65,1.9,.78),"pressure_bulkhead")
			box(obj,Vector3(0,1.4,.405),Vector3(1.3,1.18,.04),"instrument_rack",false)
			box(obj,Vector3(0,.1,0),Vector3(1.7,.2,.85),"cast_flange")
		"sample_vessel":
			drum(obj,Vector3(0,.15,0),.85,.3,"cast_flange")
			drum(obj,Vector3(0,1.42,0),.70,2.25,"observation_panel")
			for y in [.45,2.4]:
				drum(obj,Vector3(0,y,0),.77,.16,"pressure_bulkhead")
			for x in [-.58,.58]:
				box(obj,Vector3(x,1.45,.42),Vector3(.16,2.2,.18),"coolant_manifold")
			drum(obj,Vector3(0,2.68,0),.85,.34,"cast_flange")
		"thermal_unit":
			box(obj,Vector3(0,1.03,0),Vector3(2.14,1.96,1.04),"cast_flange")
			box(obj,Vector3(0,1.15,.54),Vector3(1.8,1.5,.04),"coolant_manifold")
			for x in [-.83,.83]:
				box(obj,Vector3(x,.08,0),Vector3(.44,.16,1.1),"pressure_bulkhead")
			box(obj,Vector3(0,2.01,0),Vector3(2.2,.08,1.1),"deck_tread")
	if solid:
		var body:=StaticBody3D.new()
		obj.add_child(body)
		var c:=CollisionShape3D.new()
		if id=="sample_vessel":
			var shape:=CylinderShape3D.new()
			shape.radius=size.x*.5
			shape.height=size.y
			c.shape=shape
		else:
			var shape:=BoxShape3D.new()
			shape.size=size
			c.shape=shape
		c.position=Vector3.UP*size.y*.5
		body.add_child(c)
	return obj
