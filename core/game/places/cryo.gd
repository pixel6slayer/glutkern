extends RefCounted
## Deimos 201 / bay 0. North (-Z) is the existing isolation annex, west the exit.
## Coordinates below are local metres, including the original three exclusions.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const BOTH=[-1.,1.]
const TABLE=.90
const SILL=2.24
const HALF=1.80
var origin:Vector3
var kit:RefCounted
var bank:RefCounted

func build(m:RefCounted,r:Dictionary)->void:
	origin=r.p
	kit=m
	bank=preload("res://hd2d_shared/catalog.gd").new(preload("res://hd2d_kit03/stock.gd").new())
	prep()
	pumps()
	transfer()
	lanes()
	for s:float in BOTH:
		vessel(s)
	gallery()
	kit=null
	bank=null

func key(id:String)->String:
	var k:="cryo201_"+id
	if not kit.a.mats.has(k):
		var mat:Material=bank.surface(id)
		assert(mat!=null,id)
		kit.a.mats[k]=mat
	return k

func part(p:Vector3,size:Vector3,id:String,solid:=false,axis:=Basis.IDENTITY)->void:
	kit.brick(origin+p,size,key(id),axis,solid)

func pipe(a:Vector3,b:Vector3,d:float,id:String)->void:
	kit.strut(origin+a,origin+b,d,key(id))

func ring(p:Vector3,r:float,w:float,h:float,id:String,n:=12)->void:
	kit.hoop(origin+p,r,w,h,key(id),Basis(X,PI/2.),n)

func prep()->void:
	const Plates=preload("res://places/cryo_glass.gd")
	for item in [["alpha",Plates.specimen(false)],["beta",Plates.specimen(true)],["limb",Plates.limb()]]:
		kit.a.mats["cryo201_"+item[0]]=item[1]
	for id in ["instrument_rack","dual_meter","extractor"]:
		var enamel:StandardMaterial3D=bank.store.get_material(id,false)
		enamel.emission_energy_multiplier=minf(enamel.emission_energy_multiplier,.65)
		kit.a.mats["cryo201_"+id]=enamel
	# Decontamination floor, drain ring under the filling heads and pump sumps.
	part(Vector3(0,-.013,1.3),Vector3(19.2,.049,29.4),"lab_cladding")
	part(Vector3(0,.008,4.4),Vector3(14.,.027,6.45),"wash_tile")
	for s:float in BOTH:
		part(Vector3(9.26*s,.012,1.25),Vector3(.58,.026,29.6),"maintenance_grate")
		part(Vector3(5.18*s,.009,-4.18),Vector3(7.37,.029,1.58),"deck_tread")
		part(Vector3(10.24*s,-.01,-11.75),Vector3(4.,.05,3.8),"maintenance_grate")
		part(Vector3(12.7*s,-.01,-23.25),Vector3(4.6,.049,4.84),"deck_tread")
	part(Vector3(0,.012,-15.27),Vector3(5.8,.028,1.48),"maintenance_grate")
	ring(Vector3(0,.02,4.4),7.82,.33,.041,"cast_flange",36)
	# The pressurised return runs to the next sector above the west airlock.
	var a:=Vector3(-4.75,8.,4.4)
	var bend:=Vector3(-16.,8.,4.4)
	var b:=Vector3(-20.9,8.,0.)
	for dy:float in [.0,.41]:
		pipe(a+U*dy,bend+U*dy,.31,"ochre")
		pipe(bend+U*dy,b+U*dy,.31,"ochre")
	for x:float in [-4.75,-10.56,-15.91]:
		part(Vector3(x,9.23,4.4),Vector3(.19,2.95,.58),"cast_flange")
	kit.frame(origin-X*21.57,X)
	kit.part(0.,7.96,0.,13.4,1.32,.42,key("cast_flange"))
	kit.sign_at("ISOLAT",0.,7.91,.28,5.63)
	for s:float in BOTH:
		kit.part(s*6.66,3.83,.08,.51,7.63,.67,key("ochre"))
		kit.part(s*5.6,7.71,.26,1.36,.27,.25,key("cage_light"))
	kit.light(origin+Vector3(-19.,5.72,0.),Color("ffb55e"),3.45,7.4)

func pumps()->void:
	kit.corner(origin+X*15.18,Vector3(3.3,5.06,5.11),key("pressure_bulkhead"))
	for s:float in BOTH:
		var p:=Vector3(s*10.34,0,-11.73)
		kit.corner(origin+p,Vector3(2.53,1.53,2.30),key("coolant_manifold"))
		part(p+U*1.35,Vector3(2.62,.38,2.35),"lab_cladding")
		part(p+U*.20,Vector3(2.6,.38,2.39),"cast_flange")
		part(p+U*.82+Z*1.16,Vector3(1.63,.67,.085),"instrument_rack")
		ring(p+U*1.54,.73,.11,.08,"cast_flange")

# Sloped gravity feeds. Extrude below ground to close both sides under the belt.
func belt(a:Vector3,b:Vector3,w:float)->void:
	var run:=(b-a).normalized()
	var side:=U.cross(run).normalized()
	var up:=run.cross(side)
	var axis:=Basis(side,up,run)
	var centre:=a.lerp(b,.5)
	var length:=a.distance_to(b)
	part(centre-up*1.25,Vector3(w,2.5,length+.006),"pressure_bulkhead",true,axis)
	part(centre+up*.012,Vector3(w-.13,.022,length),"coolant_manifold",false,axis)
	for s:float in BOTH:
		part(centre+up*.025+side*s*(w*.5-.16),Vector3(.28,.044,length),"lab_cladding",false,axis)

func bed(z1:float,z2:float,h:float)->void:
	var p:=Z*((z1+z2)*.5)
	var d:=z1-z2
	part(p+U*(h*.5),Vector3(2*HALF,h,d),"coolant_manifold",true)
	part(p+U*(h-.15),Vector3(3.64,.29,d),"lab_cladding")
	part(p+U*.128,Vector3(3.64,.25,d),"cast_flange")
	part(p+U*h,Vector3(3.02,.024,d),"maintenance_grate")
	for s:float in BOTH:
		part(p+U*(h+.018)+X*1.35*s,Vector3(.105,.035,d),"ochre")

func transfer()->void:
	# Two independent hops across the sample trolley and a drain. Both landings
	# also have a ground approach. The main and rear chutes meet the stock sill.
	bed(-9.2,-14.4,TABLE)
	belt(Vector3(6.,0,-11.8),Vector3(HALF,TABLE,-11.8),4.4)
	belt(Vector3(0,1.76,-16.15),Vector3(0,SILL,-19.85),2*HALF)
	bed(-19.85,-23.,SILL)
	belt(Vector3(-9.87,0,-21.38),Vector3(-HALF,SILL,-21.38),3.02)
	bed(-23.73,-26.48,SILL)
	belt(Vector3(9.42,0,-25.13),Vector3(HALF,SILL,-25.13),2.65)
	# Rollers and inspection lamps distinguish the hand-off from cover.
	# Nothing extends across the gap, the floor escape or the 1.96 m opening.
	for z:float in [-9.2,-14.4]:
		var dir:=1. if z> -11. else -1.
		part(Vector3(0,.462,z+dir*.035),Vector3(3.55,.37,.09),"cast_flange")
		for s:float in BOTH:
			part(Vector3(s*1.27,.46,z+dir*.091),Vector3(.58,.14,.08),"ochre")
	part(Vector3(0,.91,-11.8),Vector3(2.39,.035,3.8),"coolant_manifold")
	for z:float in [-13.48,-12.68,-11.88,-11.08,-10.28]:
		part(Vector3(0,.944,z),Vector3(2.43,.052,.21),"lab_cladding")
	# Low edge of the steriliser, centred between two ceramic actuator cheeks.
	# The top of its unpowered slide is still the actual sloping collider.
	for s:float in BOTH:
		var x:=s*1.79
		part(Vector3(x,.79,-18.04),Vector3(.13,1.52,3.57),"cast_flange")
		part(Vector3(x,.98,-16.39),Vector3(.19,1.7,.45),"lab_cladding")
		part(Vector3(x,.95,-16.15),Vector3(.12,1.23,.09),"ochre")
		pipe(Vector3(x,1.68,-16.19),Vector3(x,2.14,-19.84),.14,"ochre")
	part(Vector3(0,1.04,-16.04),Vector3(3.49,1.1,.14),"coolant_manifold")
	part(Vector3(0,1.59,-16.12),Vector3(3.48,.21,.2),"lab_cladding")
	part(Vector3(0,.8,-15.99),Vector3(1.37,.68,.09),"dual_meter")
	# Return-side hatch lip and concentric compression seal.
	part(Vector3(0,4.59,-23.8),Vector3(4.5,.69,.18),"cast_flange")
	for s:float in BOTH:
		part(Vector3(s*2.15,3.2,-23.82),Vector3(.31,2.18,.19),"lab_cladding")
		part(Vector3(s*2.14,3.2,-23.95),Vector3(.14,1.72,.1),"ochre")

func vessel(s:float)->void:
	var p:=Vector3(s*4.75,0,4.4)
	var title:="K-01" if s<0. else "K-02"
	part(p+U*3.48,Vector3(4.4,6.96,3.2),"orbital_hull",true)
	part(p+U*3.35,Vector3(4.51,4.87,3.27),"lab_cladding")
	# Ceramic jackets, raised seals, buttressed corners, paired readouts.
	for d:float in BOTH:
		var face:=p+Z*(1.67*d)
		part(face+U*3.36,Vector3(3.21,4.45,.12),"cast_flange")
		part(face+U*3.36+Z*.069*d,Vector3(2.94,4.21,.09),"alpha" if s<0. else "beta")
		part(face+U*.72,Vector3(4.31,.86,.27),"coolant_manifold")
		part(face+U*.73+Z*.17*d,Vector3(1.84,.85,.14),"instrument_rack")
		part(face+U*6.07,Vector3(4.34,.83,.26),"lab_cladding")
		kit.frame(origin+face,Z*d)
		kit.sign_at(title,0,6.05,.17,3.35)
		for j:float in BOTH:
			var offset:=X*(1.88*j)
			part(face+offset+U*3.34,Vector3(.38,4.72,.35),"pressure_bulkhead")
			part(face+offset+U*3.34+Z*.176*d,Vector3(.14,3.75,.054),"ochre")
		var side:=p+X*2.235*d
		part(side+U*3.21,Vector3(.12,3.3,1.96),"coolant_manifold")
		part(side+U*2.15+X*d*.075,Vector3(1.64,.86,.09),"dual_meter",false,Basis(U,d*PI/2))
	for y:float in [.19,6.65]:
		part(p+U*y,Vector3(4.62,.42,3.56),"cast_flange")
	ring(p+U*.032,2.96,.21,.036,"coolant_manifold",16)
	ring(p+U*7.23,1.51,.71,.63,"lab_cladding")
	part(p+U*8.21,Vector3(2.21,2.7,2.21),"coolant_manifold")
	ring(p+U*9.39,1.52,.68,.77,"pressure_bulkhead")
	part(p+U*10.48,Vector3(2.45,1.94,2.45),"orbital_hull")
	pipe(p+U*8.,Vector3(0,8.,4.4),.62,"pressure_bulkhead")

func gallery()->void:
	# Return manifold and its two cold heads at the original east fixture.
	var pump:=Vector3(15.18,0,0)
	for s:float in BOTH:
		var at:=pump+Z*1.23*s
		part(at-X*1.675+U*1.26,Vector3(2.17,2.17,.16),"extractor",false,Basis(U,-PI/2))
		part(at-X*1.67+U*3.47,Vector3(.14,1.92,2.26),"coolant_manifold")
		part(at-X*1.74+U*4.68,Vector3(.23,.41,2.26),"lab_cladding")
		part(at+U*5.08,Vector3(1.91,.09,1.91),"maintenance_grate")
		var low:=Vector3(21.33,4.,1.23*s)
		pipe(low,at+U*4.+X*1.64,.54,"coolant_manifold")
		pipe(low,low+U*6.35,.54,"coolant_manifold")
		pipe(low+U*6.35,Vector3(4.75,10.35,4.4+1.23*s),.49,"pressure_bulkhead")
	# Transfer collar and the original walk-throughs.
	for s:float in BOTH:
		pipe(Vector3(4.75*s,10.41,4.4),Vector3(8.13*s,10.41,4.4),.36,"coolant_manifold")
		pipe(Vector3(8.13*s,10.41,4.4),Vector3(8.13*s,10.41,-22.75),.36,"coolant_manifold")
		pipe(Vector3(8.13*s,10.41,-22.75),Vector3(8.13*s,5.6,-22.75),.36,"coolant_manifold")
	kit.frame(origin-Z*22.87,Z)
	kit.part(0.,4.91,.03,44.,1.24,.24,key("pressure_bulkhead"))
	kit.part(0.,5.49,.18,43.98,.14,.23,key("lab_cladding"))
	kit.sign_at("PROBEN",0.,4.77,.23,4.52)
	for s:float in BOTH:
		kit.part(s*5.94,2.13,.02,7.81,4.26,.23,key("lab_cladding"))
		kit.part(s*2.15,3.15,.22,.33,2.17,.44,key("ochre"))
		kit.part(s*6.,2.71,.16,5.8,1.8,.25,key("observation_panel"))
		kit.part(s*6.,1.62,.28,6.1,.29,.41,key("cast_flange"))
		kit.part(s*18.36,2.3,.03,5.38,4.,.23,key("coolant_manifold"))
		for j:float in BOTH:kit.part(s*12.7+j*2.63,2.1,.3,.22,4.12,.25,key("lab_cladding"))
	# Outlook behind a pressure lattice, well above the play space.
	part(Vector3(0,8.85,-33.5),Vector3(54.,8.55,.18),"limb")
	part(Vector3(0,10.96,-22.94),Vector3(44.,1.1,1.1),"orbital_hull")
	part(Vector3(0,10.81,-28.),Vector3(44.,.54,10.52),"orbital_hull")
	for s:float in BOTH:
		part(Vector3(20.3*s,8.43,-28.),Vector3(.52,5.6,11.),"orbital_hull")
		part(Vector3(21.22*s,8.21,-23.),Vector3(1.93,5.51,.62),"lab_cladding")
		part(Vector3(16.*s,8.08,-28.6),Vector3(7.2,1.7,.19),"solar_collector",false,Basis(Z,.24*s))
		pipe(Vector3(s*17.82,5.7,-28.6),Vector3(s*16.,8.09,-28.6),.33,"cast_flange")
		for x:float in [4.6,13.,19.8]:
			var foot:=Vector3(x*s,5.57,-22.86)
			pipe(foot,foot+Vector3(.79*s,5.,0),.34,"cast_flange")
			pipe(foot+U*.12,foot+Vector3(.44*s,2.33,0),.55,"lab_cladding")
	ring(Vector3(0,7.91,4.4),2.72,.42,.49,"lab_cladding",16)
	kit.light(origin+Vector3(0,5.,5.89),Color("67edff"),3.23,7.)
	kit.light(origin+Vector3(.0,4.3,-17.35),Color("8bccff"),3.89,8.4)

# Advisory steering for this bay only. Interior waypoints go around the
# three belt footprints. Use the two full-height doors for tall pursuers.
const FLAT=Vector3(1,0,1)
const TOES=[Vector3.ZERO,Vector3(7.10,0,-11.8),Vector3(-11.,0,-21.38),Vector3(10.55,0,-25.13)]
const HEADS=[Vector3.ZERO,Vector3(0,0,-11.8),Vector3(0,0,-21.38),Vector3(0,0,-25.13)]
var blocks:Array[AABB]=[]
var aisles:=AStar3D.new()
var count:=0

func lanes()->void:
	# Leave shoulder room to both sides of the trolley, the drain and the gates.
	for v:Vector4 in [Vector4(-1.8,-14.4,6.,-9.2),Vector4(-1.8,-23.,1.8,-16.15),
			Vector4(-9.87,-23.,0.,-19.87),Vector4(-1.8,-26.48,9.42,-23.7),
			Vector4(-22.,-23.73,-15.46,-23.),Vector4(-9.94,-23.73,9.94,-23.),Vector4(15.46,-23.73,22.,-23.),
			Vector4(-11.6,-12.88,-9.07,-10.58),Vector4(9.07,-12.88,11.6,-10.58),
			Vector4(-6.95,2.8,-2.55,6.),Vector4(2.55,2.8,6.95,6.),Vector4(13.53,-2.56,16.83,2.56)]:
		blocks.append(AABB(Vector3(v.x,-1.,v.y),Vector3(v.z-v.x,2.,v.w-v.y)).grow(.68))
	for s:float in BOTH:
		for v:Vector2 in [Vector2(12.7,-26.),Vector2(12.7,-21.),Vector2(12.7,-14.8),Vector2(7.7,-14.8),
				Vector2(12.7,-8.),Vector2(7.7,-8.),Vector2(7.96,1.8),Vector2(7.96,7.1),Vector2(1.35,1.8),Vector2(1.35,7.1)]:
			connect_point(Vector3(s*v.x,0,v.y))
	for v:Vector2 in [Vector2(-3.,-8.),Vector2(-3.,-15.27),Vector2(3.,-15.27),Vector2(3.,-27.66),
			Vector2(-3.,-27.66),Vector2(10.75,-27.66),Vector2(12.,-3.74),Vector2(12.,3.74),Vector2(18.,-3.74),Vector2(18.,3.74)]:
		connect_point(Vector3(v.x,0,v.y))

func clear(a:Vector3,b:Vector3)->bool:
	for box in blocks:
		if box.intersects_segment(a,b)==null:continue
		if not box.has_point(a) and not box.has_point(b):return false
		# A push into the reserve margin must allow a way out, never a
		# shortcut through the actual footprint.
		if box.grow(-.64).intersects_segment(a,b)!=null:return false
	return true

func connect_point(p:Vector3)->void:
	aisles.add_point(count,p)
	for n in count:
		if clear(p,aisles.get_point_position(n)):aisles.connect_points(n,count)
	count+=1

func feed(p:Vector3)->int:
	if p.x>=-HALF and p.x<6.71 and p.z>=-14.4 and p.z<=-9.2:return 1
	if p.x<HALF and p.z<=-16.15 and p.z>=-23.37 and (p.x>=-HALF or (p.x>=-10.61 and p.z<=-19.87)):return 2
	if p.x>=-HALF and p.x<=10.14 and p.z< -23.37 and p.z>=-26.48:return 3
	return 0

func heading(pos:Vector3,dest:Vector3,wish:Vector3)->Vector3:
	var p:=(pos-origin)*FLAT
	var q:=(dest-origin)*FLAT
	var here:=feed(p)
	var there:=feed(q)
	if here!=0:
		if here==there:
			if here!=2 or (p.z< -20. and q.z< -20.) or (p.x> -1.6 and q.x> -1.6):return wish
			return (HEADS[here]-p).normalized()
		if here==2 and p.z> -20.6:return (HEADS[here]-p).normalized()
		return (TOES[here]-p).normalized()
	if there!=0:
		q=TOES[there]
		if p.distance_to(q)<.95:return (HEADS[there]-p).normalized()
	if clear(p,q):return wish if there==0 else (q-p).normalized()
	# The graph is immutable during combat. Keep actual steering on open
	# ground and cut corners only if the shoulder envelope passes the test.
	var start:=anchor(p)
	var goal:=anchor(q)
	if start<0 or goal<0:return wish
	var path:=aisles.get_point_path(start,goal)
	for index in range(path.size()-1,-1,-1):
		var via:=path[index]
		if via.distance_squared_to(p)>.025 and clear(p,via):
			return (via-p).normalized()
	return wish

func anchor(p:Vector3)->int:
	var closest:=aisles.get_closest_point(p)
	if clear(p,aisles.get_point_position(closest)):return closest
	var best:=-1
	var d:=INF
	for i in count:
		var q:=aisles.get_point_position(i)
		var dist:=p.distance_squared_to(q)
		if dist<d and clear(p,q):
			d=dist
			best=i
	return best
