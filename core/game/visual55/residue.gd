extends RefCounted
## The landing strip is distinct from live debris. Quantised stains lie on
## the actual tangent plane and stick to moving colliders using local space.
const Batch=preload("res://flow53/batch.gd")
const CAP=[220,132,54,30]
const CASTS=[22,14,7,4]
var mesh:MultiMesh
var records:Array[Dictionary]=[]
var cursor:=0
var casts:=0
var submitted:=0
var refresh:=0.
var total:=0
func setup(h:Node,chip:Image)->void:
	mesh=Batch.create(h,"Residue55",CAP[0],chip)
func clear()->void:
	records.clear()
	cursor=0
	submitted=0
	refresh=0.
	if mesh:mesh.visible_instance_count=0
func add(hit:Dictionary,c:Color,r:float,k:int,level:int)->void:
	var n:Vector3=hit.normal
	if n.length_squared()<.9:return
	var x:=n.cross(Vector3.UP if absf(n.y)<.95 else Vector3.RIGHT).normalized()
	var basis:=Basis(x,x.cross(n),n).rotated(n,float(total%4)*PI*.25)
	var t:=Transform3D(basis.scaled_local(Vector3(r*1.62,r,1.)),hit.position+n*.013)
	var owner:Node3D=hit.collider
	if not is_instance_valid(owner):return
	var item:={"surface":weakref(owner),"local":owner.global_transform.affine_inverse()*t,"ink":c.darkened(.42 if k==0 else .16),"ttl":(3.2 if k==0 else 1.35)+.12*(total%9)}
	if records.size()<CAP[level]:records.append(item)
	else:
		cursor=posmod(cursor,records.size())
		records[cursor]=item
		cursor+=1
	total+=1
func tick(dt:float,level:int)->void:
	casts=0
	if records.is_empty() and not submitted:return
	refresh+=dt
	if refresh<.042:return
	if records.size()>CAP[level]:records.resize(CAP[level])
	submitted=0
	for i in range(records.size()-1,-1,-1):
		var data:=records[i]
		var actor:Node3D=data.surface.get_ref()
		data.ttl-=refresh
		if not is_instance_valid(actor) or data.ttl<=0. or not actor.is_inside_tree():
			records.remove_at(i)
			continue
		var tr:Transform3D=actor.global_transform*data.local
		if data.ttl<.43:tr.basis=tr.basis.scaled_local(Vector3.ONE*(data.ttl/.43))
		mesh.set_instance_transform(submitted,tr)
		mesh.set_instance_color(submitted,data.ink)
		submitted+=1
	mesh.visible_instance_count=submitted
	refresh=0.
