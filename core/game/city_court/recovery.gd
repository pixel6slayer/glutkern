extends RefCounted
## Deck 02, impounded saloon on the deployed recovery plate. Local +X is aft.
## A single opaque surface. Flat role per triangle, never shared across seams.
const ENAMEL=preload("res://hd2d_shared/spalled_concrete.gdshader")
const PITCH:=.024
enum Coat { PAINT=18, MACHINE=20, RUBBER=21, GLASS=22, AMBER=23, RED=24 }
var tool:=SurfaceTool.new()

# Profiles are in XY, the extrusion follows the axle. Concave wheel arches
# use real cut-outs. Godot front faces are clockwise from outside.
func panel(tag:int,outline:Array,z:float,width:float)->void:
	var line:=PackedVector2Array()
	for i in range(0,outline.size(),2):
		line.append(Vector2(outline[i],outline[i+1]))
	if Geometry2D.is_polygon_clockwise(line):line.reverse()
	var indices:=Geometry2D.triangulate_polygon(line)
	assert(indices.size()==3*(line.size()-2))
	var low:=z-width*.5
	var high:=z+width*.5
	tool.set_uv2(Vector2(tag/255.,0.))
	for k in range(0,indices.size(),3):
		if width>0. or z<0.:
			for j in [0,1,2]:point(line[indices[k+j]],low)
		if width>0. or z>0.:
			for j in [0,2,1]:point(line[indices[k+j]],high)
	# Flush wheel markings only have an outboard face.
	if width==0.:return
	for k in line.size():
		var a:=line[k-1]
		var b:=line[k]
		point(a,low)
		point(a,high)
		point(b,high)
		point(a,low)
		point(b,high)
		point(b,low)

func point(v:Vector2,z:float)->void:
	tool.set_uv(v)
	tool.add_vertex(Vector3(v.x,v.y,z))

func strip(tag:int,x:float,y:float,z:float,w:float,h:float,d:float)->void:
	panel(tag,[x,y,x+w,y,x+w,y+h,x,y+h],z,d)

func wheel(x:float,s:float)->void:
	# Rubber, dished steel and hub. The outside stays within the former rim.
	for ring in [[.346,.695,.29,Coat.RUBBER],[.234,.841,.033,Coat.MACHINE],
			[.184,.859,0.,Coat.RUBBER],[.094,.863,0.,Coat.MACHINE]]:
		var circle:=[]
		for i in 12:
			var a:Vector2=Vector2(x,.348)+Vector2.from_angle(PI*i/6.)*ring[0]
			circle.append_array([a.x,a.y])
		panel(ring[3],circle,s*ring[1],ring[2])
	for i in 5:
		var spoke:=[]
		for vertex in [Vector2(.065,-.028),Vector2(.2,-.051),Vector2(.2,.011),Vector2(.065,.026)]:
			var r:Vector2=Vector2(x,.348)+vertex.rotated(i*TAU/5.)
			spoke.append_array([r.x,r.y])
		panel(Coat.MACHINE,spoke,s*.861,0.)
	# Roll the edge of the fender back into the arch.
	var arch:=[]
	for radius in [.424,.372]:
		for i in range(7):
			var angle:=PI*(i if radius>.4 else 6-i)/6.
			var p:Vector2=Vector2(x,.348)+Vector2.from_angle(angle)*radius
			arch.append_array([p.x,p.y])
	panel(Coat.MACHINE,arch,s*.823,.036)

func shell()->void:
	# Axle well liner recessed behind the wheel, a deep sill under the doors.
	strip(Coat.RUBBER,-2.,.154,0.,4.,.595,1.14)
	panel(Coat.PAINT,[-2.064,.305,-1.709,.255,-1.685,.47,-1.526,.664,-1.325,.729,
		-1.124,.664,-.966,.47,-.94,.229, .967,.229,.985,.47,1.145,.664,1.345,.729,
		1.546,.664,1.704,.47,1.73,.251,1.979,.26,2.067,.43,2.067,.813,1.94,.868,
		1.24,.879,-.87,.879,-1.52,.829,-1.955,.801,-2.064,.696],0.,1.62)
	# A dark continuous greenhouse, lower at the rear. Pillars wrap over it.
	panel(Coat.GLASS,[-1.475,.86,1.75,.86,1.279,1.343,-.86,1.343],0.,1.512)
	panel(Coat.PAINT,[-.981,1.279,1.365,1.279,1.326,1.367,1.19,1.401,
		-.74,1.401,-.922,1.365],0.,1.601)
	for s:float in [-1.,1.]:
		wheel(-1.325,s)
		wheel(1.345,s)
		panel(Coat.PAINT,[-1.496,.855,-1.351,.855,-.783,1.292,-.997,1.292],s*.768,.081)
		panel(Coat.PAINT,[1.033,1.302,1.358,1.302,1.815,.855,1.483,.855],s*.769,.076)
		panel(Coat.RUBBER,[.011,.86,.144,.86,.237,1.294,.096,1.294],s*.76,.066)
		strip(Coat.RUBBER,-1.382,.845,s*.795,2.89,.072,.054)
		strip(Coat.RUBBER,-.904,1.234,s*.784,2.11,.056,.046)
		panel(Coat.RUBBER,[-1.386,.89,-1.264,.89,-.808,1.247,-.929,1.247],s*.778,.063)
		panel(Coat.RUBBER,[1.014,1.243,1.114,1.243,1.506,.89,1.395,.89],s*.781,.067)
		strip(Coat.RUBBER,-.947,.191,s*.782,1.91,.132,.102)
		strip(Coat.MACHINE,-.902,.268,s*.837,1.811,.048,.024)
		for at in [-.901,.036,.89]:
			strip(Coat.RUBBER,at,.315,s*.81,.021,.53,.013)
		for at in [-.222,.592]:
			strip(Coat.RUBBER,at,.718,s*.812,.202,.064,.023)
			strip(Coat.MACHINE,at,.745,s*.835,.164,.038,.033)
		# Side repeaters and dark, unpowered lamp clusters. No beacon colours.
		strip(Coat.AMBER,-1.975,.608,s*.803,.206,.099,.037)
		strip(Coat.GLASS,-2.063,.587,s*.578,.069,.118,.433)
		strip(Coat.RED,1.815,.62,s*.803,.216,.139,.032)
		strip(Coat.RED,2.056,.62,s*.552,.055,.139,.436)
	strip(Coat.RUBBER,-2.071,.413,0.,.042,.305,.727)
	for y in [.483,.554,.625]:strip(Coat.MACHINE,-2.099,y,0.,.046,.028,.679)
	strip(Coat.MACHINE,-2.062,.279,0.,.153,.138,1.654)
	strip(Coat.MACHINE,2.,.313,0.,.151,.133,1.638)
	strip(Coat.RUBBER,2.063,.509,0.,.033,.211,.651)

func secure(pen:RefCounted,p:Vector3)->void:
	# Outboard three-jaw wheel restraint on the loaded axle. Do not copy
	# a signal lamp or give the lock an interactable surface.
	var centre:=p+Vector3(-1.325,.348,.888)
	for i in 3:
		var jaw:=Basis(Vector3.BACK,i*TAU/3.+.16)
		pen.press(centre+jaw.y*.168,Vector3(.077,.34,.044),"ochre",jaw)
		pen.press(centre+jaw.y*.333-Vector3.BACK*.041,Vector3(.092,.066,.119),"edge",jaw)
	pen.press(centre+Vector3.BACK*.018,Vector3(.19,.168,.049),"edge")
	pen.press(centre+Vector3.BACK*.049,Vector3(.079,.086,.029),"cast_flange")
	# Paired salvage slashes across the passenger door, below the handles.
	for dx in [-.71,-.56]:
		pen.press(p+Vector3(dx,.519,.812),Vector3(.069,.316,.012),"chalk",Basis(Vector3.BACK,-.48))

func fit(pen:RefCounted,p:Vector3)->void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	shell()
	tool.generate_normals()
	tool.index()
	var coat:=ShaderMaterial.new()
	coat.resource_name="port.recovery_02"
	coat.shader=ENAMEL
	coat.set_shader_parameter("centre",p+Vector3(.048,.384,0))
	coat.set_shader_parameter("pixel_pitch",PITCH)
	# Same sampler bindings as the scale deck. The P16/P17 vehicle roles
	# replace the entire base colour and never read masonry into the paint.
	for key in ["service_panels","rusted_lattice","refractory_block","pressure_bulkhead"]:
		coat.set_shader_parameter(key,pen.stock.get_material(key).albedo_texture)
	pen.batches["recovery02"]={"part":tool.commit(),"skin":coat,"poses":[Transform3D(Basis.IDENTITY,p)]}
	pen.pieces+=1
	secure(pen,p)
	# Steel tread bars and a split ochre threshold follow the EXISTING plate.
	var a:=p-Vector3.RIGHT*3.72
	var d:=Vector3(2.88,1.43,0)
	var up:=d.normalized().cross(Vector3.FORWARD)
	var frame:=Basis(Vector3.FORWARD,up,d.normalized())
	for i in 9:
		var q:=a+d*((i+.54)/9.)+up*.008
		pen.press(q,Vector3(1.43,.016,.083),"cast_flange",frame)
	for s in [-1,1]:
		pen.press(a+d*.058+up*.017+frame.x*s*.427,Vector3(.523,.012,.167),"ochre",frame)
		pen.press(a+d*.952+up*.014+frame.x*s*.57,Vector3(.225,.021,.253),"ochre",frame)
