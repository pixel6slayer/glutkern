extends RefCounted
## Cargo deck 02, one room-local material and two passive, flag-driven lamps.
## All moving actors still use the garage's original solids and route graph.
const CAST=preload("res://hd2d_shared/spalled_concrete.gdshader")
const PITCH=.032
const WEST=Vector3(2.77,4.,-4.)
const NORTH=Vector3(5.,4.,-11.48)
var deck:MeshInstance3D
var cement:ShaderMaterial
var workshop:MeshInstance3D
var lock:MeshInstance3D

func surface(slab:MeshInstance3D,store:RefCounted,lean:bool)->void:
	deck=slab
	# I11 concrete, tag 6 only on this unbaked box. The original, independent
	# BoxShape3D remains the only walkable floor. Do not edit the bank in place.
	var arrays:=slab.mesh.surface_get_arrays(0)
	var uv2:=PackedVector2Array()
	uv2.resize(arrays[Mesh.ARRAY_VERTEX].size())
	uv2.fill(Vector2(6./255.,0.))
	arrays[Mesh.ARRAY_TEX_UV2]=uv2
	var shell:=ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	slab.mesh=shell
	var dry:StandardMaterial3D=store.get_material("pavement").duplicate(false)
	dry.uv1_scale=Vector3.ONE/(64.*PITCH)
	dry.albedo_color=Color("cad3d9")
	cement=ShaderMaterial.new()
	cement.resource_name="concrete.quay_02"
	cement.shader=CAST
	cement.set_meta("stock7",dry)
	cement.set_shader_parameter("centre",Vector3(11,4,-4))
	cement.set_shader_parameter("pixel_pitch",PITCH)
	cement.set_shader_parameter("cement",Color("80827d"))
	cement.set_shader_parameter("damage",.53)
	# Dry here. The small east apron owns its rain reflection separately.
	cement.set_shader_parameter("oil_film",0.)
	for key in ["service_panels","rusted_lattice","refractory_block","pressure_bulkhead"]:
		cement.set_shader_parameter(key,store.get_material(key).albedo_texture)
	quality(lean)

func quality(lean:bool)->void:
	if is_instance_valid(deck):
		deck.material_override=cement.get_meta("stock7") if lean else cement

func indicate(mats:Dictionary,flags:Dictionary)->void:
	# A dark sill means no recommendation. P3 never lights on the second
	# plate alone: the two encounters must have cleared and power returned.
	if not is_instance_valid(workshop):return
	workshop.material_override=mats.lamp5 if flags.has("roof") and not flags.has("pit") else mats.tar
	lock.material_override=mats.signal if flags.has("power") else mats.tar

func sill(p:RefCounted,at:Vector3,yaw:float)->void:
	var frame:=Basis(Vector3.UP,yaw)
	p.press(at+Vector3.UP*.009,Vector3(3.77,.018,.46),"storm_drain",frame)
	for s in [-1,1]:
		p.press(at+frame.x*(s*1.64)+Vector3.UP*.021,Vector3(.34,.018,.43),"ochre",frame)

func marker(p:RefCounted,z:float,key:String,side:float)->MeshInstance3D:
	# Vertical lens on the route side of the enamel plate. Legible from
	# shallow angles, even with no reflections or positional lights.
	var b:=Basis(Vector3.UP,PI*.5)
	p.press(Vector3(2.39,4.46,z),Vector3(1.48,.85,.063),"tar",b)
	p.lid(Vector3(2.434,4.46,z-side*.113),1.03,.754,key,PI*.5,.035)
	var lamp:MeshInstance3D=p.root.box(Vector3(2.437,4.46,z+side*.554),Vector3(.04,.71,.164),"tar")
	lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamp

func chevron(p:RefCounted,tip:Vector3,back:Vector3,ink:String)->void:
	# Point directly through the opening. Use separated halves to avoid
	# coplanar faces. 01 has a double arrow, the P3 lane single, spaced Vs.
	var across:=Vector3.UP.cross(back)
	for s in [-1,1]:
		var edge:Vector3=across*s
		p.bar(tip+edge*.09,tip+edge*.74+back*.49,.217,ink,.014)

func fit(p:RefCounted)->void:
	var q:Vector3=p.root.TARGET
	# Locked scale rim. Preserve the 3.40 m grille, lamps and A7 runway dots.
	for i in 4:
		var b:=Basis(Vector3.UP,i*PI*.5)
		p.press(q+b.z*2.08+Vector3.UP*.006,Vector3(3.4,.012,.75),"tar",b)
		p.press(q+b.z*2.08+Vector3.UP*.012,Vector3(3.34,.011,.59),"deck_tread",b)
		p.press(q+b.z*1.825+Vector3.UP*.021,Vector3(3.27,.011,.075),"ochre",b)
		var pin:=q+(b.x+b.z)*2.08
		p.press(pin+Vector3.UP*.009,Vector3(.75,.018,.75),"ochre",b)
		p.press(pin+Vector3.UP*.021,Vector3(.48,.015,.48),"cast_flange",b)
		for s in [-1,1]:
			p.press(pin+b.x*(s*.29)+Vector3.UP*.023,Vector3(.073,.018,.42),"tar",b)
	# Wheel tracks, metering ticks, two gridded cable ducts to the load dial.
	for sign25 in [-1,1]:
		var x:float=q.x+1.47*sign25
		p.press(Vector3(x,4.007,1.12),Vector3(.57,.014,5.25),"deck_tread")
		p.press(Vector3(x+.36*sign25,4.009,1.12),Vector3(.10,.018,5.25),"edge")
		p.press(Vector3(x,4.008,-8.79),Vector3(.44,.016,4.58),"storm_drain")
		p.press(Vector3(x,4.019,-8.79),Vector3(.057,.012,4.49),"ochre")
		for j in 6:
			p.press(Vector3(x,4.018,-1.23+.40*j),Vector3(.43 if j%3==0 else .22,.012,.074),"chalk")
	# Painted bay number, facing the pad landing. Segmented stencil, not a HUD.
	for i in [0,1]:
		var x:float=10.45+1.1*i
		for z in [-1.08,.61]:
			p.press(Vector3(x,4.011,z),Vector3(.88,.02,.26),"chalk")
		if i==0:
			for dx in [-.32,.32]:
				p.press(Vector3(x+dx,4.011,-.235),Vector3(.24,.02,1.37),"chalk")
		else:
			p.press(Vector3(x,4.011,-.235),Vector3(.88,.02,.25),"chalk")
			for s in [-1,1]:
				p.press(Vector3(x+s*.32,4.011,-.235-s*.42),Vector3(.24,.02,.52),"chalk")
	# Readout built into the north headboard. Back the inspection light
	# with the existing steel guard, under the 02 plate, clear of the ramp.
	for s in [-1,1]:
		var x:float=q.x+1.17*s
		p.press(Vector3(x,4.52,-11.225),Vector3(1.,.89,.19),"metal.lock_case")
		p.press(Vector3(x,4.52,-11.116),Vector3(.81,.8,.046),"dial" if s<0 else "hoist18")
		p.press(Vector3(x,4.986,-11.13),Vector3(1.09,.12,.43),"ochre")
		p.press(Vector3(x,4.9,-10.984),Vector3(.65,.069,.094),"lamp5")
	# A bend, not an arrow into the north parapet. Branch at x=5.
	sill(p,WEST,PI*.5)
	sill(p,NORTH,0.)
	workshop=marker(p,-.75,"bay01",-1.)
	lock=marker(p,-7.26,"quay",-1.)
	for x in [3.25,4.02,6.12,6.89]:
		chevron(p,Vector3(x,4.012,-4.),Vector3.RIGHT,"edge")
	for z in [-6.5,-8.58,-10.52]:
		chevron(p,Vector3(5.,4.012,z),Vector3.BACK,"chalk")
	# Open apron drains into the east sill. No raised obstacle or fake steps.
	p.press(Vector3(15.27,4.008,-.79),Vector3(.28,.016,9.),"storm_drain")
	# Replaceable steel wheel stop strip, between the apron and the scale.
	# The cross-traffic here stays flush, including the two tie-down pockets.
	p.press(Vector3(14.25,4.005,-3.96),Vector3(1.64,.01,4.77),"deck_tread")
	for x in [13.58,14.92]:
		p.press(Vector3(x,4.014,-3.96),Vector3(.132,.012,4.77),"metal.burnished_rib")
	for z in [-5.98,-1.94]:
		p.press(Vector3(14.25,4.014,z),Vector3(1.17,.012,.52),"caution_band")
		p.press(Vector3(14.25,4.023,z),Vector3(.45,.012,.32),"tar")
		p.press(Vector3(14.25,4.031,z),Vector3(.118,.01,.34),"cast_flange")
	for x in [15.86,19.92]:
		p.press(Vector3(x,4.009,-.93),Vector3(.115,.018,9.43),"chalk")
	indicate(p.root.mats,{})
