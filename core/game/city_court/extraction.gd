extends "res://hd2d_kit03/port.gd"
## Two real elevations seen across the scale. All stamps reuse the yard's
## existing batches. Louvres and hoods stay high, outside the traversal lanes.
const RIB="metal.burnished_rib"

func fit()->void:
	# Return plenum for the three existing fans on the workshop's east face.
	# Two cheeks, sill flanges and an inspection skin alongside the fire main.
	for z in [-9.73,-7.75]:
		stamp(Vector3(-5.84,5.97,z),.4,6.99,.156,RIB)
	for y in [2.51,4.47,6.47,8.48]:
		stamp(Vector3(-5.835,y,-8.74),.41,.148,2.24,"cast_flange")
	stamp(Vector3(-5.92,7.63,-13.21),.215,5.47,2.21,"reef")
	for z in [-14.23,-12.16]:
		stamp(Vector3(-5.789,7.67,z),.132,5.59,.131,RIB)
	for y in [5.21,7.46,10.18]:
		stamp(Vector3(-5.813,y,-13.21),.255,.16,2.32,"ochre")
	# The bend leads back over the parapet into the capped exhaust.
	stamp(Vector3(-5.87,9.81,-8.74),.87,2.53,1.77,"winding")
	stamp(Vector3(-6.928,11.38,-8.74),2.946,.76,1.77,"reef")
	for y in [8.78,10.51,11.68]:
		stamp(Vector3(-5.84,y,-8.74),1.01,.172,1.952,RIB)
	for z in [-9.41,-8.07]:
		pen.bar(Vector3(-5.966,10.92,z),Vector3(-5.43,11.64,z),.103,"ochre")
	var flue:=Vector3(-7.52,12.42,-8.74)
	stamp(flue,1.43,1.66,1.525,"tar")
	for j in 4:
		stamp(flue+UP*(-.46+.33*j),1.76,.112,1.88,"cast_flange")
	stamp(flue+UP*.852,1.935,.216,2.02,"ochre")
	# Clerestory over the loading end of the north hall. Two warm panes
	# behind external pivot blades, one shut blind at the return. The
	# central sign and its actual status lights belong to the lockhouse.
	for x in [10.,14.,18.]:
		var shut:bool=x>16.
		stamp(Vector3(x,9.456,-24.831),3.612,1.976,.196,"freight_fins" if shut else "kiln_lights")
		for y in [6.61,8.502,10.533]:
			stamp(Vector3(x,y,-24.556),3.786,.168,.678,RIB)
		stamp(Vector3(x,7.53,-24.768),.108,1.903,.342,"ochre")
		for j in (5 if shut else 3):
			var y:float=10.223-j*(.34 if shut else .494)
			pen.press(Vector3(x,y,-24.484),Vector3(3.622,.087,.403),"reef",Basis(SIDE,1.18 if shut else .36))
		for s in [-1,1]:
			var edge:float=x+s*1.623
			pen.bar(Vector3(edge,10.536,-24.21),Vector3(edge,11.382,-24.952),.094,"cast_flange")
			stamp(Vector3(edge,9.54,-24.443),.095,1.978,.169,"cast_flange")
