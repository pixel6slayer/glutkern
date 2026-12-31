extends RefCounted
## Static pixels and relief. Geometry is visual only, the room owns colliders.
## One batch per material and primitive, no brittle per-instance node paths.
var batches:Dictionary={}
var stock:RefCounted
var inks:Dictionary
var root:Node3D
var pieces:=0
var rolls:=0
var cube:=BoxMesh.new()
var tube:=CylinderMesh.new()

func _init(host:Node3D,store:RefCounted,mats:Dictionary)->void:
	root=host
	stock=store
	inks=mats
	cube.size=Vector3.ONE
	tube.height=1.
	tube.top_radius=.5
	tube.bottom_radius=.5
	tube.radial_segments=12
	tube.rings=1

func press(p:Vector3,size:Vector3,key:String,basis:=Basis.IDENTITY,face:=false,circular:=false)->void:
	var name:=key+("_face" if face else "")+("_tube" if circular else "")
	if not batches.has(name):
		var mat:Material=stock.get_material(key,false) if face else inks[key]
		assert(mat!=null)
		batches[name]={"part":tube if circular else cube,"skin":mat,"poses":[]}
	batches[name].poses.append(Transform3D(basis.scaled_local(size),p))
	pieces+=1

func bar(a:Vector3,b:Vector3,width:float,key:String,depth:=-1.)->void:
	var dir:=(b-a).normalized()
	var along:=Vector3.RIGHT if absf(dir.y)>.99 else Vector3.UP
	var x:=along.cross(dir).normalized()
	press((a+b)*.5,Vector3(width,width if depth<0. else depth,a.distance_to(b)),key,Basis(x,dir.cross(x),dir))

func lid(q:Vector3,w:float,h:float,skin:String,yaw:=0.,depth:=.08)->void:
	press(q,Vector3(w,h,depth),skin,Basis(Vector3.UP,yaw),true)

func finish()->void:
	for id in batches:
		var set5:Dictionary=batches[id]
		var display:=MultiMeshInstance3D.new()
		display.name="P3_"+id
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=set5.part
		m.instance_count=set5.poses.size()
		for i in m.instance_count:m.set_instance_transform(i,set5.poses[i])
		display.multimesh=m
		display.material_override=set5.skin
		display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(display)
		rolls+=1
	batches.clear()
	root=null
