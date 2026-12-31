extends RefCounted
## Saved map IDs stay stable. The final gate retains ID 5, even for an old save.
const ORDER=[0,1,2,3,4,6,7,8,9,5]
const ZONE=[0,1,2,3,4,5,5,3,4,5]
const WIDTH=[1.54,1.91,2.13,1.68,2.18,2.29,1.,1.,1.,1.]
const DEPTH=[1.43,1.84,1.85,1.55,2.07,2.02,1.,1.,1.,1.]
const HEIGHT=[0.,0.,0.,0.,0.,0.,6.,9.,8.,10.]
const TOP=[-15.75,-15.75,-15.75,-15.75,-15.75,-15.75,-21.91,-27.65,-25.94,-28.94]
const LANDINGS=[Vector3(-6.66,1.91,-5.7),Vector3(-8.14,2.38,-4.),Vector3(8.15,2.38,-2.),Vector3(-8.,2.38,-1.5),Vector3(7.7,2.38,-2.),Vector3(7.3,2.86,-1.1),Vector3(-13.75,3.04,-6.),Vector3(-18.,5.04,-8.),Vector3(1.,4.04,-6.),Vector3(-5.,5.54,-6.)]
static func rail(i:int,east:bool)->float:
	return [[-13.75,15.],[-18.,15.],[-17.,19.],[-21.,17.]][i-6][int(east)]
static func mid(i:int)->float:return [3.,5.,4.,5.5][i-6]
static func entry(i:int)->float:return [19.25,21.,22.45,25.24][i-6]
static func factor(i:int)->Vector3:return Vector3(WIDTH[i],1,DEPTH[i])
static func start(i:int)->Vector3:
	if i>=6:return Vector3(0,.06,[21.,27.,25.,28.][i-6])
	return Vector3(0,.07,9.3 if i==0 else 10.6)*factor(i)
static func exit(i:int)->Vector3:return Vector3(0,HEIGHT[i]+.05,-42.6 if i==4 else TOP[i]*DEPTH[i])
static func finish(i:int,p:Vector3)->bool:
	var gate:=exit(i)
	return absf(p.x)<(1.96 if i==4 else (1.7*WIDTH[i] if i<6 else 2.26)) and p.z<gate.z and p.y>=gate.y-.38
static func build(i:int,variant:int=0)->Node3D:
	# Slot 4 carries the free-form arena interface (dynamic spawn, bars and portal).
	# The same variant address works in fixed, single-map and endless play.
	if i==4:
		return preload("res://places/place.gd").new(variant)
	if i>=8:return preload("res://harbour.gd").new(i)
	if i>=6:return preload("res://caldera.gd").new(i)
	if i>=4:return preload("res://abyss.gd").new(i)
	if i>=2:return preload("res://sectors.gd").new(i)
	if i==1:return preload("res://pumpwerk.gd").new()
	return preload("res://architecture.gd").new()

static func widen(a:Node3D,i:int)->void:
	if i==4 or i>=6:return
	var f:=factor(i)
	for light:Light3D in a.find_children("*","Light3D",true,false):
		if light is SpotLight3D:light.spot_range*=1.53
		if light is OmniLight3D:light.omni_range*=1.29
		light.light_energy*=1.54
	a.room_env.fog_density*=.78
	for env:WorldEnvironment in a.find_children("*","WorldEnvironment",true,false):
		if env.camera_attributes is CameraAttributesPractical:env.camera_attributes.dof_blur_far_distance*=1.55
	# New catwalks and shortcut ledges. They keep the central dash channel open.
	match i:
		0:
			for s:float in [-1.,1.]:
				deck(a,s*4.68,1.9,-6.59,1.6,2.52)
				deck(a,s*2.99,1.,-10.14,1.83,1.72)
		1:
			for s:float in [-1.,1.]:
				deck(a,s*5.96,2.36,-5.78,1.83,3.98)
				deck(a,s*4.92,1.04,-8.77,1.61,2.02)
				slope(a,s*5.96,2.82,-1.55,0.,2.36,1.83)
		2:
			for s:float in [-1.,1.]:
				deck(a,s*6.16,2.36,-2.,2.22,2.65)
				slope(a,s*6.16,-11.2,-3.31,0.,2.36,2.22)
				deck(a,s*4.46,1.04,2.,2.,1.98)
		3:
			for s:float in [-1.,1.]:
				deck(a,s*5.99,2.36,-5.5,2.21,2.83)
				deck(a,s*3.47,1.11,-8.72,2.05,1.98)
		4:
			deck(a,5.48,2.36,-1.53,1.75,2.7)
			deck(a,-5.89,2.39,3.32,2.72,2.19)
			deck(a,-5.7,1.14,5.83,1.88,1.87)
			slope(a,-5.7,10.48,6.73,0.,1.14,1.88)
			slope(a,7.7,-10.7,-4.68,0.,2.36,2.48)
		5:
			for s:float in [-1.,1.]:
				deck(a,s*7.9,2.85,-1.33,3.81,7.18)
				slope(a,s*8.48,9.72,2.23,0.,2.85,2.64)
				slope(a,s*8.48,-12.52,-4.88,0.,2.85,2.64)
				deck(a,s*4.89,1.2,2.21,1.85,2.)
				a.box(Vector3(s*5.38,1.23,-5.22),Vector3(1.09,2.46,1.3),"rust",true)
				a.box(Vector3(s*5.38,2.48,-5.22),Vector3(1.12,.06,1.33),"hot")

	# Include the additional ramps before applying the parent transform.
	# Thickness follows the projected normal, not the sheared local Y axis.
	# Scale the architectural layout but bake collision boxes to metre sizes.
	# Jolt must not receive sheared or nonuniformly scaled physics objects.
	var bodies:=a.find_children("*","CollisionObject3D",true,false)
	for item:CollisionObject3D in bodies:
		var old:=item.global_transform
		item.top_level=true
		var forward:Vector3=(old.basis.z*f).normalized()
		var right:Vector3=(old.basis.x*f).normalized()
		var up:=forward.cross(right).normalized()
		right=up.cross(forward).normalized()
		item.global_transform=Transform3D(Basis(right,up,forward),old.origin*f)
		var size:=Vector3((old.basis.x*f).length(),absf((old.basis.y*f).dot(up)),(old.basis.z*f).length())
		for child:Node in item.get_children():
			if child is CollisionShape3D:
				child.position*=size
				child.shape=child.shape.duplicate()
				if child.shape is BoxShape3D:child.shape.size*=size
				elif child.shape is CylinderShape3D:child.shape.radius*=minf(size.x,size.z)
			elif child is Node3D:
				child.position*=size
				child.scale*=size
	a.scale=f

static func deck(a:Node3D,x:float,y:float,z:float,w:float,d:float)->void:
	a.box(Vector3(x,y-.145,z),Vector3(w,.29,d),"walk",true)
	for s:float in [-1.,1.]:
		a.box(Vector3(x,y-.065,z+s*d*.5),Vector3(w,.063,.032),"cool")
		a.box(Vector3(x+s*(w*.5-.073),y+.008,z),Vector3(.09,.018,d),"hot")
		for n in 3:a.box(Vector3(x+(n-1)*.25,y+.017,z+s*(d*.5-.21)),Vector3(.13,.036,.31),"white",false,s*.43)
	a.box(Vector3(x,y-.301,z),Vector3(w*.93,.053,d*.82),"ink")

static func slope(a:Node3D,x:float,z0:float,z1:float,y0:float,y1:float,w:float)->void:
	var del:=Vector2(absf(z1-z0),y1-y0)
	var rot:=atan2(-(y1-y0)*signf(z1-z0),absf(z1-z0))
	var mid:=Vector3(x,(y0+y1)*.5-.114,(z0+z1)*.5)
	var v:MeshInstance3D=a.box(mid,Vector3(w,.22,del.length()+.14),"walk",true)
	v.rotation.x=rot
	for s:float in [-1.,1.]:
		var edge:MeshInstance3D=a.box(mid+Vector3(s*(w*.5-.093),.136,0),Vector3(.092,.04,del.length()),"cool")
		edge.rotation.x=rot
	for j in 16:
		var t:float=(float(j)+.5)/16.
		var step:MeshInstance3D=a.box(Vector3(x,lerpf(y0,y1,t)+.018,lerpf(z0,z1,t)),Vector3(w-.25,.038,.071),"trim" if j%4 else "hot")
		step.rotation.x=rot
