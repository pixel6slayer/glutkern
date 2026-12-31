extends Node3D
## Optional fitted marker dress. Local mesh batches, no raycastable geometry,
## no dependency on a level's material registry or an asset archive.
var batches:Dictionary={}
var sweep:MeshInstance3D
var phase:=0.

func pixel(at:Vector3,extent:Vector3,ink:String)->void:
	if not batches.has(ink):batches[ink]=[]
	batches[ink].append(Transform3D(Basis.from_scale(extent),at))

func metal(ink:String)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(ink)
	mat.roughness=.63
	if ink not in ["1d292f","6c4439","394047"]:
		mat.emission_enabled=true
		mat.emission=Color(ink)
		mat.emission_energy_multiplier=1.6 if ink!="e8ffff" else 2.45
	return mat

func finish()->void:
	for color in batches:
		var list:Array=batches[color]
		var mesh:=BoxMesh.new()
		mesh.size=Vector3.ONE
		mesh.material=metal(color)
		var data:=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.mesh=mesh
		data.instance_count=list.size()
		for i in list.size():data.set_instance_transform(i,list[i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=data
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()

func plate(parent:Node3D,center:Vector3,span:Vector2,forward:=Vector3.FORWARD)->void:
	parent.add_child(self)
	var dir:=forward.slide(Vector3.UP).normalized()
	if dir.is_zero_approx():dir=Vector3.FORWARD
	global_transform=Transform3D(Basis(dir.cross(Vector3.UP),Vector3.UP,-dir),center)
	scale=Vector3(span.x*.25,1.,span.y/3.)
	pixel(Vector3(0,.008,0),Vector3(4.,.02,3.),"1d292f")
	for side in [-1,1]:
		pixel(Vector3(side*1.86,.027,0),Vector3(.14,.02,2.92),"54cbd8")
		for n in 3:
			for i in 6:
				pixel(Vector3((i+.5)*.24*side,.028,-1.06+n*.71+i*.145),Vector3(.248,.02,.18),"54cbd8" if n!=1 else "e8ffff")
		for i in 8:
			pixel(Vector3(1.63*side,.024,-1.27+i*.36),Vector3(.12,.021,.22),"394047")
	sweep=MeshInstance3D.new()
	var strip:=BoxMesh.new()
	strip.size=Vector3(3.3,.014,.052)
	strip.material=metal("e8ffff")
	sweep.mesh=strip
	sweep.position.y=.045
	sweep.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sweep)
	finish()

func grips(parent:Node3D,center:Vector3,normal:Vector3,span:Vector2)->void:
	parent.add_child(self)
	global_transform=Transform3D(Basis(Vector3.UP.cross(normal),Vector3.UP,normal),center)
	set_process(false)
	var rows:=clampi(roundi(span.y/.445),3,64)
	var cols:=clampi(roundi(span.x/.86),1,32)
	var w:=span.x*.91/cols
	var ht:=span.y*.95/rows
	for i in rows:
		for j in cols:
			var x:=(j-(cols-1)*.5)*w+(.09 if i%2 else -.09)*w
			var y:=(i-(rows-1)*.5)*ht
			pixel(Vector3(x,y,.028),Vector3(.81*w,.81*ht,.063),"394047" if (i+j)%3 else "6c4439")
			pixel(Vector3(x,y+.21*ht,.069),Vector3(w*(.53 if j%2 else .70),ht*.18,.044),"e69d61")
			pixel(Vector3(x,y-.05*ht,.06),Vector3(.59*w,.24*ht,.044),"1d292f")
	for side in [-1,1]:
		pixel(Vector3(.492*span.x*side,0,.03),Vector3(.014*span.x,span.y,.062),"ff802e")
	finish()

func _process(dt:float)->void:
	if not sweep:return
	phase=fposmod(phase+dt*2.15,2.74)
	sweep.position.z=1.37-phase
