extends RefCounted
## Inferno City 18, receiving bay only. All dimensions in metres from room.p.
## N = -Z. Hot strip enters between the drive towers. The crosshead gives
## access to their service side and catches the stock east swing.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const H=2.86
const EDGE=-8.05
const REAR=-12.85
const WEST=-9.2
const REWIND=-4.35
const RAIL=6.24
const SIGN=[-1.,1.]
var origin:Vector3
var kit:RefCounted
var bank:RefCounted

func stations()->Array[Vector3]:
	# Same initial firing lanes. Move the rear marksman to the inspection deck.
	# Keep the approach clear of the drives and the existing supply drops.
	var sites:Array[Vector3]=[]
	for off:Vector3 in [Vector3(0,H,-9.45),Vector3(4.94,0,7.29),
			Vector3(-4.94,0,7.29),Vector3(0,0,7.83),
			Vector3(-7.3,H,-4.75),Vector3(5.,0,-5.7),
			Vector3(0,0,-1.25),Vector3(7.5,H,-11.2),
			Vector3(-1.,0,-16.),Vector3(-6.76,0,12.42),Vector3(6.76,0,12.42)]:
		sites.append(origin+off)
	return sites

func build(m:RefCounted,room:Dictionary)->void:
	origin=room.p
	kit=m
	bank=preload("res://hd2d_shared/catalog.gd").new(preload("res://hd2d_kit03/stock.gd").new())
	# The hall still has the same safe centre, east gate, supplies and gold bar.
	service()
	stands()
	line_bed()
	kit=null
	bank=null

func part(p:Vector3,size:Vector3,id:String,solid:=false,axis:=Basis.IDENTITY)->void:
	var key:="mill18_"+id
	if not kit.a.mats.has(key):
		var surface:Material=bank.surface(id)
		assert(surface!=null,id)
		kit.a.mats[key]=surface
	kit.brick(origin+p,size,key,axis,solid)

func strip(p:Vector3,span:Vector3,guidance:=false,b:=Basis.IDENTITY)->void:
	kit.brick(origin+p,span,"signal" if guidance else "lane",b)

func slope(x:float,width:float,toe:float,crown:float)->void:
	# Bury the underside. No narrow walkable wedge beneath a sheet of steel.
	var a:=Vector3(x,0,toe)
	var b:=Vector3(x,H,crown)
	var run:=(b-a).normalized()
	var side:=U.cross(run).normalized()
	var normal:=run.cross(side)
	var axis:=Basis(side,normal,run)
	var centre:=a.lerp(b,.5)
	var length:=a.distance_to(b)
	part(centre-normal*1.52,Vector3(width,3.04,length+.012),"ramp_groove",true,axis)
	for s:float in SIGN:
		part(centre+X*s*(width*.5-.19)+normal*.014,Vector3(.34,.026,length),"ochre",false,axis)
		for f:float in [.19,.33,.72]:
			strip(a.lerp(b,f)+X*s*.42+normal*.026,Vector3(.96,.025,.13),false,axis*Basis(U,.47*s*side.x))

func service()->void:
	slope(WEST,7.15,11.65,1.6)
	slope(REWIND,4.35,-21.6,REAR)
	# Massive west motor housings, with a fan bank visible from the underpass.
	part(Vector3(WEST,H*.5,(1.6+REAR)*.5),Vector3(7.15,H,1.6-REAR),"service_panels",true)
	part(Vector3(WEST,H-.049,-5.62),Vector3(7.18,.107,14.44),"deck_tread")
	for z:float in [-.2,-3.6,-7.,-10.4]:
		part(Vector3(-5.59,1.4,z),Vector3(.08,2.24,2.24),"impeller",false,Basis(U,PI*.5))
		part(Vector3(-5.58,1.39,z-1.42),Vector3(.13,2.74,.23),"ochre")
	# Upper service run. 2.58 m of clearance along the main delivery aisle.
	var nose:=Vector3(1.81,H-.14,(EDGE+REAR)*.5)
	part(nose,Vector3(14.87,.28,EDGE-REAR),"deck_tread",true)
	for s:float in SIGN:
		var z:=nose.z+2.42*s
		part(Vector3(1.81,H-.15,z),Vector3(14.85,.29,.07),"ochre")
		for x:float in [-3.6,0.,RAIL]:
			strip(Vector3(x,H-.1,z+s*.05),Vector3(1.62,.052,.04))
	for x:float in [-3.57,3.54,8.52]:
		part(Vector3(x,1.28,nose.z),Vector3(1.1,2.6,4.72),"cast_flange",true)
		part(Vector3(x,1.5,nose.z+2.4),Vector3(1.12,1.64,.12),"caution_band")
	# A swinging player needs braking space *after* first contact. The
	# inspection lid extends above the coiler, not across the return aisle.
	part(Vector3(RAIL,H-.14,-14.76),Vector3(6.,.28,3.82),"deck_tread",true)
	part(Vector3(RAIL,H-.15,-16.7),Vector3(6.,.31,.1),"ochre")
	for s:float in SIGN:
		part(Vector3(RAIL+2.72*s,H+.018,-14.74),Vector3(.34,.03,3.78),"caution_band")
	# Idle coilers guard the two original machine footprints, leaving the east return aisle.
	for x:float in [-7.93,6.6]:
		var pin:=Vector3(x,1.05,-15.45)
		kit.corner(origin+pin-U*1.05,Vector3(2.62,2.1,2.75),"mill18_cast_flange")
		kit.hoop(origin+pin,1.05,.41,2.7,"mill18_cast_flange",Basis.IDENTITY,12)
		for s:float in SIGN:
			part(pin+Z*s*1.39,Vector3(1.94,1.94,.09),"impeller")
	# Inspection rail is carried by two ceiling stays at the ends of the stock grip.
	for x:float in [RAIL-2.67,RAIL+2.67]:
		part(Vector3(x,5.77,-2.15),Vector3(.104,5.76,.104),"cast_flange")
		part(Vector3(x,3.11,-2.15),Vector3(.21,.46,.21),"ochre")
		part(Vector3(x,8.38,-2.15),Vector3(.58,.65,.59),"service_panels")
	# Recessed cable ducts form a low sight break on the outer edge only.
	for z:float in [-2.7,-8.7]:
		part(Vector3(-11.68,H+.84,z),Vector3(1.62,1.68,5.68),"coolant_manifold",true)
		for y:float in [H+.33,H+1.31]:
			part(Vector3(-10.82,y,z),Vector3(.16,.27,5.44),"ochre")
	kit.light(origin+Vector3(.12,2.13,-9.69),Color("8dcffa"),1.52,5.45)

func stands()->void:
	for s:float in SIGN:
		var x:=s*2.83
		var z:=3.58
		# Two roll housings straddle the steel strip, two covered pockets at floor level.
		part(Vector3(x,2.97,z),Vector3(1.84,5.94,3.57),"cast_flange",true)
		for y:float in [.34,4.8,5.89]:
			part(Vector3(x,y,z),Vector3(2.04,.42,3.72),"ochre")
		for d:float in SIGN:
			var face:=Vector3(x,2.48,z+d*1.81)
			part(face,Vector3(1.47,3.58,.13),"winding")
			for y:float in [1.75]:
				var pin:=Vector3(x,y,z+1.94*d)
				kit.hoop(origin+pin,.68,.193,.21,"mill18_ochre",Basis.IDENTITY,10)
				part(pin,Vector3(1.17,1.17,.23),"impeller")
			part(face+U*.98+Z*d*.09,Vector3(1.41,1.56,.12),"freight_fins")
			for edge:float in SIGN:
				part(face+X*edge*.83,Vector3(.16,4.6,.25),"service_panels")
			part(Vector3(x,5.36,z+1.84*d),Vector3(1.62,.31,.12),"furnace")
		part(Vector3(x,7.4,z),Vector3(1.54,2.78,1.72),"coolant_manifold")
		part(Vector3(x,6.48,z),Vector3(1.95,.49,2.13),"service_panels")
		# Exposed ram and thrust collars show through the vent recess.
		for dx:float in [-.36,0.,.36]:
			part(Vector3(x+dx,3.5,5.59),Vector3(.21,1.83,.21),"cast_flange")
		part(Vector3(x,3.1,5.59),Vector3(1.23,.69,.32),"ochre")
	# Fixed upper roll and extractor clear the ground route. No damage volume.
	part(Vector3(0,4.85,3.58),Vector3(3.84,1.86,2.2),"pressure_bulkhead",true)
	kit.hoop(origin+Vector3(0,4.39,4.61),.49,.18,3.87,"mill18_cast_flange",Basis(U,PI*.5),12)
	part(Vector3(0,5.38,4.74),Vector3(1.29,.79,.12),"hoist18")
	for s:float in SIGN:
		part(Vector3(s*1.36,5.16,4.75),Vector3(.67,.14,.12),"furnace")
	kit.light(origin+Vector3(0,3.87,4.),Color("ff843d"),2.4,6.2)

func line_bed()->void:
	# Flush feed rails and service covers, outside the swing and aiming corridor.
	for s:float in SIGN:
		part(Vector3(s*1.4,.001,4.),Vector3(.43,.02,41.5),"cast_flange")
		part(Vector3(s*1.15,.011,4.),Vector3(.064,.021,41.5),"ochre")
	for z:float in [13.5,7.55,3.58,-4.4,-9.5,-17.]:
		part(Vector3(0,.001,z),Vector3(2.23,.019,3.6),"maintenance_grate")
	# Broken ochre run-up stripes lead past the right stand to the grip.
	for z:float in [10.,8.,6.,4.]:
		for s:float in SIGN:
			strip(Vector3(RAIL+s*.41,.023,z),Vector3(.91,.028,.14),false,Basis(U,-s*.51))
	# Cool chevrons always point to the existing first link (east).
	for x:float in [4.1,8.85,10.05,11.25]:
		for s:float in SIGN:
			strip(Vector3(x,.022,s*.38),Vector3(.135,.026,.92),true,Basis(U,-s*.55))

# Only the walkable links of this bay. The normal controller still decides
# whether to move, how fast, evade or attack. A flying pass over open floor
# or a jump above a lane is not an upper floor. Ramps include both landings.
const LOWER=0
const UPSTAIRS=1
const FEED=2
const BACK=3
const CROSS=-10.55
const FEED_X=-7.65

func zone(q:Vector3)->int:
	if q.x< -5.57 and q.z>1.6 and q.z<=11.65:return FEED
	if absf(q.x-REWIND)<2.21 and q.z<REAR and q.z>=-21.6:return BACK
	if q.y>H-.32 and (q.x< -5.57 and q.z>=REAR and q.z<=1.6 or
			q.x>=-5.67 and q.x<=9.32 and q.z<=EDGE+.08 and (q.z>=REAR or q.x>3.2 and q.z>=-16.72)):
		return UPSTAIRS
	return LOWER

func heading(pos:Vector3,dest:Vector3,wish:Vector3)->Vector3:
	var p:=pos-origin
	var q:=dest-origin
	var here:=zone(p)
	var there:=zone(q)
	if here==LOWER and there==LOWER:
		# A turn directly at the toe can send a pursuer up the side again.
		if p.z>=11.65 and p.x< -5.2 and q.z<11.65:
			return Vector3(1.,0,.18).normalized()
		if p.z>7.5 and p.x<5.4 and q.x>9.2 and absf(q.z)<5.:
			return Vector3(6.-p.x,0,8.35-p.z).normalized()
		if p.z>7.5 and p.x< -1.6 and absf(q.x)<1.9 and q.z<4.:
			return Vector3(-p.x,0,8.35-p.z).normalized()
		if p.z<=-21.6 and p.z>=-23.55 and absf(p.x-REWIND)<2.78 and q.z> -21.6 and absf(q.x-REWIND)>2.17:
			return Vector3(signf(q.x-REWIND),0,-.17).normalized()
		return wish
	if here==there and here!=UPSTAIRS:return wish
	var aim:=q
	if here==LOWER:
		# Approach the toe from the floor. Never cut across a sloping side.
		if there==BACK or (there==UPSTAIRS and p.z< -7.):
			if p.z> -18.3 and p.x>4.:
				aim=Vector3(10.65,0,-19.8)
			elif p.z> -18.3 and p.x< -6.5:
				aim=Vector3(-10.,0,-20.)
			elif p.z> -21. and absf(p.x-REWIND)>1.35:
				aim=Vector3(p.x,0,-23.65)
			elif absf(p.x-REWIND)>1.35:aim=Vector3(REWIND,0,-22.85)
			else:aim=Vector3(REWIND,0,CROSS)
		elif p.z<7.2 and p.x>1.82:
			aim=Vector3(6.,0,9.)
		elif p.z<7.2:
			aim=Vector3(-.6 if p.x> -2. else -4.65,0,9.)
		elif p.z<12.15 and p.x> -6.3:
			aim=Vector3(-4.75,0,13.65)
		elif p.x> -6.3:aim=Vector3(FEED_X,0,13.4)
		else:aim=Vector3(FEED_X,0,.25)
	elif here==FEED:
		aim=Vector3(FEED_X,0,13.2 if there==LOWER else .15)
	elif here==BACK:
		aim=Vector3(REWIND,0,-23.15 if there==LOWER else CROSS)
	else:
		# Both ramps meet on the beam. Turn only inside the common width.
		if there==LOWER:
			aim=Vector3(REWIND,0,-22.9) if q.z< -7. else Vector3(FEED_X,0,13.)
		if p.z<REAR and (aim.z>=REAR or aim.x<3.):aim=Vector3(RAIL,0,CROSS)
		elif p.z>EDGE and (aim.x> -5.64 or aim.z<REAR):aim=Vector3(FEED_X,0,CROSS)
		elif aim.z>EDGE and p.x> -6.53:aim=Vector3(FEED_X,0,CROSS)
		elif aim.z<REAR and absf(p.x-aim.x)>1.25:aim=Vector3(aim.x,0,CROSS)
		elif here==there:return wish
	var delta:=(aim-p)*Vector3(1.,0.,1.)
	return delta.normalized() if delta.length_squared()>.04 else wish
