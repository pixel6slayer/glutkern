extends RefCounted
## A30 / Trümmerstrom. Static kit parts go through Craft.bake. Moving salvage
## uses its own object space, so neither the hull paint nor the rivets swim.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const BOTH=[-1.,1.]
const RIB="cast_flange"
const SKIN="orbital_hull"
const BUS="coolant_manifold"
const OXIDE="ochre"
const CELL="solar_collector"
const GRIP="deck_tread"
const ROCK="breccia"
var origin:Vector3
var kit:RefCounted
var bank:RefCounted
var inks:Dictionary
var load_body:Node3D
var bundles:Dictionary

func start(pen:RefCounted,p:Vector3)->void:
	origin=p
	kit=pen
	bank=preload("res://hd2d_shared/catalog.gd").new(preload("res://hd2d_kit03/stock.gd").new())
	add_ink(ROCK,preload("res://places/ore.gd").fracture())
	for it in [["filament","ffe6a1","ff912d",1.58],["ion","b4eeff","49caff",1.78],
			["trip","fb6729","f53d14",1.12],["seal","141826","000000",0.]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(it[1])
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.emission_enabled=it[3]>0.
		m.emission=Color(it[2])
		m.emission_energy_multiplier=it[3]
		add_ink(it[0],m)

func add_ink(id:String,m:StandardMaterial3D)->String:
	var name:="wreck216_"+id
	kit.a.mats[name]=m
	inks[id]=name
	return name

func ink(id:String)->String:
	if inks.has(id):return inks[id]
	var base:StandardMaterial3D=bank.surface(id)
	assert(base!=null,id)
	return add_ink(id,base)

func finish()->void:
	# Leave the global exposure palette and light budget alone.
	for k in inks.values():kit.a.mats.erase(k)
	kit=null
	bank=null

func part(p:Vector3,size:Vector3,id:String,orient:=Basis.IDENTITY,hit:=false)->MeshInstance3D:
	if load_body==null:return kit.brick(origin+p,size,ink(id),orient,hit)
	assert(not hit)
	var skin:=ink(id)
	var local_id:="ship_"+id
	if not inks.has(local_id):
		var m:StandardMaterial3D=kit.a.mats[skin].duplicate()
		m.uv1_world_triplanar=false
		add_ink(local_id,m)
	var mesh:MeshInstance3D=kit.a.box(p,size,inks[local_id],false,0.,load_body)
	mesh.basis=orient
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not bundles.has(id):bundles[id]=[]
	bundles[id].append(mesh)
	return mesh

func strut(a:Vector3,b:Vector3,w:float,id:String)->void:
	var v:=b-a
	part((a+b)*.5,Vector3(w,v.length(),w),id,Basis(Quaternion(U,v.normalized())))

func lead(a:Vector3,b:Vector3,sag:Vector3,w:=.08)->void:
	var p:=a
	for i in range(1,9):
		var t:=i/8.
		var q:=a.lerp(b,t)+sag*(4.*t*(1.-t))
		strut(p,q,w,"seal")
		if i in [2,6]:strut(p,p.lerp(q,.29),w*1.4,OXIDE)
		p=q

func collar(p:Vector3,r:float,w:float,d:float,id:String,n:=10,axis:=Basis.IDENTITY)->void:
	for j in n:
		var b:=axis*Basis(Z,TAU*(j+.5)/n)
		part(p+b.x*r,Vector3(w,2.*r*tan(PI/n)+.01,d),id,b)

func weld()->void:
	# Batch in carrier coordinates, one material per surface. No collision or
	# ship motion in this pass. Scene42 inspects the individual source boxes.
	if not kit.a.get_parent().has_meta("inspect_meshes42"):
		for id in bundles:
			var s:=SurfaceTool.new()
			for m:MeshInstance3D in bundles[id]:
				s.append_from(m.mesh,0,m.transform)
				m.free()
			var hull:=MeshInstance3D.new()
			hull.name="Tug_"+id
			hull.mesh=s.commit()
			hull.material_override=kit.a.mats[inks["ship_"+id]]
			hull.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			load_body.add_child(hull)
	bundles.clear()
	load_body=null

func tug(body:Node3D)->void:
	# Reuse the original 7.25 x 7.25 carrier shape, drift, ledge velocity
	# and deck height. The tow engine lost the port bell and its upper bow.
	load_body=body
	for child in body.get_children():
		if child is MeshInstance3D:child.hide()
	part(-U*.24,Vector3(7.25,.48,7.25),SKIN)
	part(-U*.91,Vector3(5.18,1.21,6.42),BUS)
	part(-U*1.54-Z*.53,Vector3(3.35,.86,5.75),RIB)
	part(-U*1.94-Z*.69,Vector3(1.37,.37,4.89),OXIDE)
	part(U*.007,Vector3(3.45,.019,7.21),GRIP)
	# The central capstan and recessed towing strips are flush with the deck.
	var up:=Basis(X,PI/2.)
	collar(U*.022,1.24,.17,.028,OXIDE,16,up)
	collar(U*.022,.86,.43,.031,RIB,12,up)
	part(U*.027,Vector3(.89,.025,.89),BUS,Basis(U,.79))
	for s:float in BOTH:
		part(Vector3(s*1.82,.012,0),Vector3(.19,.035,7.24),OXIDE)
		part(Vector3(s*3.43,.012,0),Vector3(.36,.04,7.24),RIB)
		part(Vector3(s*2.88,-.75,.15),Vector3(1.39,1.23,6.5),OXIDE,Basis(Z,s*.31))
		part(Vector3(s*3.13,-1.13,.14),Vector3(.56,.54,5.8),RIB,Basis(Z,s*.31))
		part(Vector3(s*2.54,.014,-.31),Vector3(.95,.03,3.54),BUS)
		for j in [-1,0,1]:
			part(Vector3(s*3.45,.043,j*2.7),Vector3(.16,.037,.91),"filament")
		for t:float in BOTH:
			part(Vector3(s*2.2,-.18,t*3.615),Vector3(2.8,.4,.068),OXIDE)
			part(Vector3(s*1.48,-.045,t*3.64),Vector3(1.12,.154,.059),"filament")
			part(Vector3(s*2.51,.018,t*2.88),Vector3(.91,.037,.84),RIB)
		var nozzle:=Vector3(s*2.16,-1.14,3.19)
		part(nozzle-Z*.28,Vector3(1.58,1.21,.94),"seal")
		collar(nozzle,.81,.19,.95,RIB)
		collar(nozzle+Z*.31,.65,.14,.56,SKIN)
		collar(nozzle+Z*.36,.45,.11,.21,"ion" if s>0 else "trip")
		part(nozzle+Z*.3,Vector3(.5,.53,.2),RIB,Basis(Z,.72))
		if s<0:
			lead(nozzle-X*.28,nozzle+Vector3(-.69,.45,-2.36),Vector3(-.52,-2.43,.54))
			for j in 3:
				part(nozzle+Vector3(-.71+j*.27,-.88,j*.15),Vector3(.21,.76,.14),OXIDE,Basis(Z,-.36+j*.12))
		else:collar(nozzle+Z*.52,.78,.14,.31,OXIDE)
		# Bow shear, visible from the return trip.
		part(Vector3(s*1.74,-.85,-3.22),Vector3(2.83,.77,1.2),SKIN,Basis(U,s*.26))
		for j in 4:
			part(Vector3(s*(.55+j*.69),-.67,-3.16),Vector3(.16,.52,1.61-j*.21),RIB,Basis(X,.11*j))
	# Fractured thrust frame, feed lines and a torn tow socket.
	part(Vector3(0,-.96,3.36),Vector3(2.4,1.63,.52),RIB)
	part(Vector3(0,-.82,3.64),Vector3(1.86,.8,.09),BUS)
	for s:float in BOTH:
		strut(Vector3(s*1.21,-.37,3.61),Vector3(s*.61,-1.98,3.61),.22,SKIN)
		strut(Vector3(s*1.93,-1.62,2.88),Vector3(0,-2.62,1.44),.4,RIB)
		part(Vector3(s*3.23,-1.01,1.37),Vector3(.23,1.63,3.44),SKIN,Basis(Z,s*.37)*Basis(X,.24))
	lead(Vector3(-1.16,-1.2,3.74),Vector3(.78,-1.56,3.42),Vector3(-.21,-1.69,.55),.13)
	collar(Vector3(.23,-1.5,3.66),.29,.14,.56,OXIDE,8)
	weld()

func quarry(p:Vector3,size:Vector3)->StaticBody3D:
	# The landing is the sawn face of the bolted rock itself. The split
	# strata below have no invisible square skirt for a failed jump to catch.
	var floor_node:=part(p-U*size.y*.5,size,ROCK,Basis.IDENTITY,true)
	part(p+Vector3(.32,-2.36,-.19),Vector3(4.4,3.8,4.2),ROCK,Basis(U,.22)*Basis(X,.21))
	part(p+Vector3(1.02,-4.5,-.35),Vector3(2.94,3.2,3.51),ROCK,Basis(Z,.31)*Basis(U,-.4))
	for j in 13:
		var b:=Basis(U,j*TAU/13.)
		var h:=1.52+(j*13%9)*.35
		var point:=p+b.x*(2.18+.16*sin(1.7*j))-U*(h*.62+.39)
		part(point,Vector3(1.12,h,1.56),ROCK,b*Basis(Z,.28-.09*(j%3))*Basis(X,.16*cos(j)))
		part(point+b.x*.52-U*.29,Vector3(.44,h*.51,.75),ROCK,b*Basis(Z,.39))
	# Remains of the ore clamp. Anchor on the outboard side, open inward.
	for s:float in BOTH:
		var cut:=p+Vector3(1.97,-.12,s*1.85)
		part(cut,Vector3(1.54,1.87,1.36),ROCK,Basis(U,.26*s)*Basis(Z,-.43),true)
		part(cut+Vector3(.36,-.84,s*.76),Vector3(.97,2.89,.88),ROCK,Basis(X,-.28*s)*Basis(Z,.18))
		part(p+Vector3(-1.4,-.54,s*2.1),Vector3(1.62,.79,.69),ROCK,Basis(U,.24*s)*Basis(Z,.17))
	var jaw:=p+X*2.39
	part(jaw-U*.27,Vector3(.54,.65,3.74),OXIDE)
	for s:float in BOTH:
		var point:=jaw+Z*(s*.76)
		part(point,Vector3(.72,.36,.78),RIB)
		part(point+U*.19,Vector3(.47,.1,.47),SKIN,Basis(U,PI*.25))
		part(point-X*.39+U*.09,Vector3(.11,.14,.56),"filament")
		for i in 3:
			part(p+Vector3(1.02-i*.82,.009,s*1.83),Vector3(.32,.021,.065),OXIDE)
	lead(jaw+Z*.76,Vector3(9.9,-1.02,.52),Vector3(-.2,-2.88,-.15),.13)
	lead(jaw-Z*.76,Vector3(11.02,.78,-9.6),Vector3(.73,-2.37,0.),.09)
	kit.a.bulb(origin+jaw+U*.83-X*.7,Color("ff942f"),1.95,4.4)
	return floor_node.get_child(0)

func wing(base:Vector3,angle:Basis,leaves:int)->void:
	var v:=angle.x
	var span:=leaves*1.72
	strut(base,base+v*span,.32,RIB)
	for s:float in BOTH:
		var root:=base+angle.z*(s*1.81)
		strut(root,root+v*span,.15,SKIN)
		for j in leaves:
			var pos:=base+v*(j*1.72+.86)+angle.z*(s*.93)
			if s<0 and j==leaves-1:
				# Fractured, exposed joists with one corner missing.
				part(pos+angle.z*.39,Vector3(1.59,.07,.63),CELL,angle*Basis(X,-.23))
				continue
			part(pos,Vector3(1.57,.091,1.61),CELL,angle)
			part(pos+v*.85,Vector3(.115,.19,1.76),RIB,angle)
		for j in [0,leaves/2,leaves]:
			part(root+v*(1.72*j),Vector3(.13,.21,.23),OXIDE,angle)

func collector(p:Vector3,size:Vector3)->StaticBody3D:
	# Station radiator torn off the starboard trunnion. Its maintenance
	# spine is walkable. Cant the remaining cells steeply OUT of the lane.
	var floor_node:=part(p-U*size.y*.5,size,SKIN,Basis.IDENTITY,true)
	part(p-U*.69,Vector3(3.68,.64,4.12),BUS)
	part(p-U*1.21,Vector3(2.12,.59,3.94),RIB,Basis(X,-.13))
	part(p+U*.011,Vector3(1.57,.03,4.38),"maintenance_grate")
	for s:float in BOTH:
		part(p+X*s*.91+U*.014,Vector3(.14,.038,4.39),OXIDE)
		for j in 3:
			var hatch:=p+Vector3(s*1.6,.01,(j-1)*1.37)
			part(hatch,Vector3(1.07,.03,1.27),CELL)
			part(hatch+X*s*.56,Vector3(.13,.045,1.08),RIB)
		var clip:=p+Z*s*2.19
		part(clip-U*.32,Vector3(4.54,.45,.14),RIB)
		part(clip-U*.09,Vector3(2.12,.26,.18),OXIDE)
		for j:float in BOTH:
			part(clip+X*j*.76,Vector3(.48,.13,.21),"filament")
			part(clip+Vector3(j*1.55,-.33,0.),Vector3(.48,.09,.19),"ion")
	var pin:=p+X*2.54-U*.39
	part(pin-X*.38,Vector3(.88,.7,3.94),RIB)
	for s:float in BOTH:collar(pin+Z*1.46*s,.48,.21,.59,OXIDE)
	var hinge:=pin+X*.21
	var angle:=Basis(Z,.98)*Basis(X,.13)
	# The intact inner panel has a sloping metal back. Its outer broken
	# corner stays open. Do not silently let the player through the cells.
	part(hinge+angle*Vector3(2.58,-.12,0.),Vector3(5.16,.14,3.61),RIB,angle,true)
	wing(hinge,angle,4)
	lead(p+Vector3(-1.32,-.6,1.79),p+Vector3(-1.98,-.38,-1.75),Vector3(.25,-3.04,.91))
	for j in 4:
		part(p+Vector3(-1.96+j*.21,-1.6,-1.07),Vector3(.16,2.38-j*.31,.47),RIB,Basis(Z,-.29+j*.11))
	return floor_node.get_child(0)

func moorings()->void:
	# Battered abutment under the original ore shore.
	for x in [-3.4,3.4,5.63]:
		part(Vector3(x,-.35,.93),Vector3(1.,.76,2.1),RIB)
		part(Vector3(x,.033,.78),Vector3(.58,.066,1.77),OXIDE)
		part(Vector3(x,.069,.17),Vector3(.74,.051,.23),"filament")
		strut(Vector3(x,-.12,-.05),Vector3(x,-2.76,1.46),.29,OXIDE)
	for i in 4:
		part(Vector3(4.14+i*.34,.02,.78),Vector3(.17,.032,.98),GRIP,Basis(U,-.41))
	# Remains of a split pressure collar. The left rib and cables belong
	# to the destination hull. The missing half frames the route to the bus.
	var base:=Vector3(0,1.2,-15.)
	part(base-U*.67,Vector3(24.,1.32,.37),SKIN)
	part(base-U*1.52,Vector3(27.,.51,.59),BUS)
	for s:float in BOTH:
		for j in 8:
			part(base+Vector3(s*(.55+j*1.68),-1.11,.22),Vector3(.31,2.12,.52),RIB,Basis(Z,-s*.29))
		for j in 4:
			var latch:=base+Vector3(s*(2.15+j*1.06),-.13,.05)
			part(latch,Vector3(.91,.34,.47),OXIDE)
			part(latch+Z*.24,Vector3(.52,.12,.08),"filament")
		var heel:=base+X*(-8.4 if s<0 else 12.63)
		part(heel-U*1.4,Vector3(2.25,4.2,1.21),RIB,Basis.IDENTITY,true)
		part(heel-U*1.55+Z*.57,Vector3(1.61,3.5,.39),OXIDE)
		strut(heel-U*3.4,heel+X*3.74*s-U*.4,.43,SKIN)
		var prev:=heel
		for j in (7 if s<0 else 2):
			var rot:=Basis(Z,s*(-.29+j*.224))
			var pos:=prev+rot.y*1.
			part(pos,Vector3(1.09,2.05,1.51),SKIN,rot,j<2)
			part(pos+rot.z*.68,Vector3(.66,1.87,.25),RIB,rot)
			part(pos-rot.x*s*.56,Vector3(.13,1.47,.58),"ion",rot)
			part(pos+rot.y*.91,Vector3(1.33,.25,1.68),OXIDE,rot)
			part(pos+rot.z*.85,Vector3(.37,1.09,.12),BUS,rot)
			prev+=rot.y*2.
		for j in 4:
			var start:=prev+X*(j*.26-.51)
			strut(start-U*.26,start+Vector3(.09*j,1.46-j*.27,-.32*j),.18,RIB)
		lead(prev,heel+U*2.7+Z*.73,Vector3(-1.16*s,-2.55,1.21),.132)
		part(prev+Z*.61,Vector3(.46,.22,.28),"trip")
	var mast:=base+Vector3(-12.2,-1.,-.74)
	strut(mast-U*1.66,mast+U*3.4,.65,OXIDE)
	wing(mast+U*3.32,Basis(Z,2.79)*Basis(X,.57),5)
	lead(mast+U*3.1,base+Vector3(-9.,4.,.23),Vector3(-.67,-4.21,.69))
	kit.a.bulb(origin+base+Vector3(-6.43,2.48,1.62),Color("66bdff"),2.65,7.4)
	# Outboard breakup, well below the kill plane. A spatial reference on
	# downward looks without a horizontal, apparently reachable landing.
	for i in 7:
		var q:=Vector3(13.45+i*1.74,-11.-(i*7%5),-9.+i*.72)
		var angle:=Basis(X,i*.77)*Basis(Z,i*.41)
		part(q,Vector3(1.2+i*.34,1.4+i*.52,1.34+i*.31),ROCK,angle)
		part(q+angle.y*.93,Vector3(1.84,.86+i*.4,2.04),ROCK,angle*Basis(U,.61))
