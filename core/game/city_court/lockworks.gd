extends "res://hd2d_kit03/port.gd"
## Harbor Loop — floodgate works, rail hoist and break-bulk berth.
## Thin trim sits on existing solids. The warehouse yard and both ramps
## retain their physics shape. Structural spans clear the aerial lane.
const BAND="metal.burnished_rib"
const CASE="metal.lock_case"
const BOARD="timber.skid"
const DIAL="dial"
const LABEL="pier"
const RIGHT="ramp_right"
const LEFT="works_left"

func disk(p:Vector3,r:float,h:float,skin:String,axis:=Vector3.UP)->void:
	var direction:=Basis.IDENTITY
	if axis==FACE:direction=Basis(SIDE,PI*.5)
	elif axis==SIDE:direction=TIRE
	pen.press(p,Vector3(r*2,h,r*2),skin,direction,false,true)

func slip(p:Vector3,size:Vector2,key:String,yaw:=0.,depth:=.08)->void:
	var frame:=Basis(UP,yaw)
	pen.press(p,Vector3(size.x,size.y,depth),key,frame)

func badge(p:Vector3,side:float,key:String,yaw:=0.)->void:
	var b:=Basis(UP,yaw)
	slip(p,Vector2.ONE*(side+.12),"tar",yaw,.17)
	slip(p+b.z*.097,Vector2.ONE*side,key,yaw,.062)
	for sign7 in [-1,1]:
		slip(p+b.y*(side*.5+.068)*sign7,Vector2(side+.32,.105),"cast_flange",yaw,.3)

func fit()->void:
	track()
	crossbeam()
	loft()
	machine_room()
	compressor()
	sluice()
	berth()
	harbour()
	return_face()

func track()->void:
	# Two inset rails terminate in the dry dock. Preserve the zebra crossing.
	for s in [-1,1]:
		for spec in [[-24.8,12.12],[14.28,24.8]]:
			var mid:float=(spec[0]+spec[1])*.5
			var d:float=spec[1]-spec[0]
			stamp(Vector3(s*.775,.014,mid),.222,.021,d,"tar")
			stamp(Vector3(s*.788,.029,mid),.103,.015,d,"cast_flange")
			stamp(Vector3(s*.829,.04,mid),.027,.008,d,"chalk")
		for z in [-22.,-18.,-13.,-9.,-4.,1.,6.,11.,16.8,21.8]:
			stamp(Vector3(s*.78,.023,z),.4,.035,.16,"oxide")
			for x in [.643,.92]:stamp(Vector3(x*s,.045,z),.071,.035,.09,"cast_flange")
	for z in [-23.65,-22.81,-7.2,-6.8,7.23,7.68,15.7,16.15,23.21]:
		for x in [-.42,.42]:
			stamp(Vector3(x,.009,z),.43,.013,.32,BOARD)
	# Mark the two powered routes at the actual corners of the split.
	badge(Vector3(-7.82,3.8,12.48),1.88,LEFT)
	slip(Vector3(8.,4.47,3.749),Vector2(1.76,.88),RIGHT,0.,.024)
	for x in [-8.39,-7.24]:
		stamp(Vector3(x,4.48,12.26),.13,3.03,.19,"cast_flange")
		pen.bar(Vector3(-8.14,5.92,12.02),Vector3(x,4.7,12.28),.115,"ochre")

func crossbeam()->void:
	# The service truck carries the end of the winch, a tow clevis and two
	# wipers. Keep all of this below the existing roof and behind the bumper.
	var car:=Vector3(-4.3,0,3.35)
	for s in [-1,1]:
		var w:=car+Vector3(s*.47,1.235,2.41)
		stamp(w,.96,.129,.15,"ochre")
		pen.bar(w+UP*.066-SIDE*.29,w+UP*.33+SIDE*.25,.042,"tar")
		pen.bar(w+UP*.083-SIDE*.39,w+UP*.2-SIDE*.06,.047,"tar")
		stamp(car+Vector3(s*.93,.42,2.61),.129,.287,.086,"tar")
		disk(car+Vector3(s*.73,.36,2.64),.066,.165,"ochre",FACE)
		stamp(car+Vector3(s*1.04,.78,-.31),.092,.39,.87,"caution_band")
	stamp(car+Vector3(0,.35,2.629),.49,.22,.11,"tar")
	disk(car+Vector3(0,.33,2.71),.079,.32,"ochre",SIDE)
	# Travelling bridge spanning the pump truck, shoes on two runway beams.
	for x in [-7.65,21.48]:
		stamp(Vector3(x,10.52,3.6),.35,.67,16.48,"ochre")
		for y in [10.16,10.86]:stamp(Vector3(x,y,3.6),.61,.12,16.55,"cast_flange")
		for z in [-3.61,3.93,7.06,11.31]:
			pen.bar(Vector3(x,10.08,z),Vector3(x+signf(x)*.63,8.48,z),.31,"cast_flange")
		stamp(Vector3(x,11.14,2.1),.76,.46,3.25,"tar")
		for z in [.98,3.24]:disk(Vector3(x,11.17,z),.32,.82,"cast_flange",SIDE)
	for z in [1.01,3.22]:
		stamp(Vector3(7.,10.72,z),28.96,1.05,.34,"ochre")
		for y in [10.17,11.28]:stamp(Vector3(7.,y,z),29.12,.15,.78,"cast_flange")
		for i in 12:
			var x:float=-7.28+2.55*i
			stamp(Vector3(x,10.69,z),.112,1.12,.58,"tar")
			if z>2.:pen.bar(Vector3(x,11.28,z),Vector3(x,12.08,z),.075,"tar")
	pen.bar(Vector3(-7.35,12.09,3.22),Vector3(20.8,12.09,3.22),.085,"edge")
	# Trolley and reeved load block. Hoist hangs above the back of the truck.
	var base:=Vector3(-4.3,10.42,2.16)
	stamp(base,3.78,.93,2.9,CASE)
	stamp(base+UP*.86,3.51,.91,1.98,"ochre")
	for s in [-1,1]:
		disk(base+SIDE*(1.21*s)-UP*.52,.51,1.94,"cast_flange",FACE)
		var lower:=Vector3(-4.3+s*.45,6.52,2.24)
		for dz in [-.11,.11]:
			pen.bar(lower+FACE*dz,base+SIDE*(1.17*s)+FACE*(dz*4.),.078,"tar")
		disk(lower,.43,.45,"oxide",FACE)
	var dog:=Vector3(-4.3,6.39,2.32)
	stamp(dog,1.73,.95,.48,"ochre")
	for n in 5:pen.bar(dog+Vector3(n*.33-.78,-.42,.26),dog+Vector3(n*.33-.45,.42,.26),.146,"tar",.05)
	disk(dog-UP*.7,.21,.56,"cast_flange")
	for i in 9:
		var theta:=i*.53+PI*.5
		var point:=dog-UP*1.35
		pen.bar(point+Vector3(cos(theta),sin(theta),0)*.39,point+Vector3(cos(theta+.53),sin(theta+.53),0)*.39,.175,"cast_flange")
	badge(base+Vector3(0,-.17,1.73),1.83,"hoist18")
	# Overlooking control cage on the seaward end. Keep clear of the pad apex.
	var cab:=Vector3(18.64,9.42,2.19)
	stamp(cab,3.04,2.41,2.48,"ochre")
	stamp(cab+UP*.31,3.13,1.13,2.57,"kiln_lights")
	for xx in [-1,0,1]:stamp(cab+Vector3(xx*1.48,.33,1.32),.15,1.26,.14,"tar")
	for yy in [-1.23,1.31]:stamp(cab+UP*yy,3.58,.22,2.93,"cast_flange")
	stamp(cab+Vector3(0,-1.35,.47),1.48,.09,.26,"signal")
	# Parallel feed cables carry power back to the switch house.
	for z in [1.12,1.47]:
		cable(Vector3(-7.63,10.15,z),Vector3(-4.32,10.48,z),1.08,.063)

func loft()->void:
	# North-light sawteeth. The ridge changes pitch at the damaged end.
	for j in 4:
		var z:=11.97-j*4.
		var top:=14.83 if j!=1 else 13.93
		var a:=Vector3(-15,12.,z)
		var b:=Vector3(-15,top,z-3.74)
		roof_panel(a,b,14.24)
		stamp(Vector3(-15,(top+12)*.5,z-3.79),14.,top-12.,.19,"kiln_lights")
		pen.bar(b-SIDE*7.12,b+SIDE*7.12,.21,"cast_flange")
		for x in [-21.98,-8.05]:
			pen.bar(Vector3(x,12.,z),Vector3(x,top,z-3.74),.23,"ochre")
			stamp(Vector3(x,(top+12.)*.5,z-3.73),.25,top-12.,.25,"cast_flange")
	for pair in [[-18.,19.38],[-20.,24.12]]:
		var x:float=pair[0]
		var y:float=pair[1]
		disk(Vector3(x,(y+12)*.5,-1.),.73,y-12.,"bond")
		for dy in [.48,1.16,2.39,4.71]:disk(Vector3(x,y-dy,-1.),.78,.32,"chalk" if dy<2. else "tar")
		disk(Vector3(x,y,-1.),.84,.46,"tar")
	# A cooler, an exhaust duct and tiered header tie the left wall to bay 01.
	for z in [-3.43,3.97,7.86,11.69]:
		# Deep piers start above the counter sight line. The returns below
		# are recessed into the wall rather than widening its corners.
		stamp(Vector3(-7.81,7.44,z),.49,8.92,.55,"bond")
		stamp(Vector3(-8.111,1.49,z),.232,2.98,.506,"bond")
		for h in [3.05,4.,6.,11.84]:stamp(Vector3(-7.78,h,z),.62,.26,.68,BAND)
	for z in [5.9,9.76]:
		slip(Vector3(-7.64,8.33,z),Vector2(3.21,3.56),"impact" if z<6. else "kiln_lights",PI*.5)
		for y in [6.41,10.22]:
			stamp(Vector3(-7.54,y,z),.83,.21,3.6,BAND)
	for y in [1.4,2.15]:
		stamp(Vector3(-7.85,y,6.27),.22,.47,3.74,"wash_tile")
	for z in [5.41,9.95]:
		pen.bar(Vector3(-7.89,6.42,z),Vector3(-6.52,6.42,z),.143,"cast_flange")
		pen.bar(Vector3(-7.88,7.28,z),Vector3(-6.54,6.44,z),.105,"tar")
		disk(Vector3(-6.6,6.19,z),.25,.51,"lamp5")
		disk(Vector3(-6.6,6.56,z),.46,.21,"ochre")
	for i in [-1,1]:
		var x:=float(-15+i*4.05)
		stamp(Vector3(x,7.42,12.27),.69,9.06,.58,"bond")
		stamp(Vector3(x,1.45,11.904),.69,2.9,.23,"bond")
		stamp(Vector3(x,5.45,12.69),.65,.63,.36,BAND)
		stamp(Vector3(x,4.056,12.7),.09,2.07,.094,"lamp5")
		for y in [2.96,7.14,10.92]:stamp(Vector3(x,y,12.56),.78,.18,.37,"cast_flange")
	# Covered entrance, structural tie rods into the masonry.
	stamp(Vector3(-15,4.85,13.13),7.59,.23,2.19,"reef")
	stamp(Vector3(-15,4.73,14.19),7.78,.33,.2,"ochre")
	for x in [-18.15,-11.85]:
		pen.bar(Vector3(x,4.9,14.07),Vector3(x,7.74,12.39),.104,"cast_flange")
		stamp(Vector3(x,4.59,13.97),.55,.088,.32,"lamp5")
	for i in range(-2,3):
		pen.bar(Vector3(-15+i*1.43,4.65,12.08),Vector3(-15+i*1.43,4.65,14.02),.104,"cast_flange")
	for x in [-20.72,-9.72]:
		badge(Vector3(x,3.1,12.17),1.23,"freight_id" if x< -15. else "anchor")
	# Blast through two lights above the canopy. Broken muntins and a
	# single dropped blind hang in the reveal, well above the entry.
	slip(Vector3(-16.41,9.52,12.29),Vector2(3.28,3.28),"impact")
	slip(Vector3(-20.62,6.37,12.11),Vector2(2.42,2.46),"spall")
	pen.bar(Vector3(-17.88,10.94,12.53),Vector3(-16.61,8.35,12.93),.16,"tar")
	pen.bar(Vector3(-17.83,10.43,12.52),Vector3(-16.96,9.92,12.65),.14,"cast_flange")
	pen.bar(Vector3(-17.89,8.09,12.53),Vector3(-15.27,8.27,12.73),.21,"ochre")
	for i in 3:
		stamp(Vector3(-14.69+1.31*i,9.61,12.34),.116,3.43,.17,"cast_flange")

func roof_panel(a:Vector3,b:Vector3,width:float)->void:
	var v:=(b-a).normalized()
	pen.press((a+b)*.5,Vector3(width,.24,a.distance_to(b)),"reef",Basis(-SIDE,v.cross(-SIDE),v))

func machine_room()->void:
	# The rear exit and side cut remain open. Runners sit against the two
	# service islands, all hanging plant is higher than the transverse ribs.
	for s in [-1,1]:
		var x:=float(-15+s*2.52)
		for y in [4.1,4.52]:stamp(Vector3(x,y,4.04),.26,.105,15.78,"ochre")
		stamp(Vector3(x,4.32,4.04),.12,.42,15.78,"cast_flange")
		for z in [-3.23,1.56,6.18,10.87]:
			pen.bar(Vector3(x+float(s)*.31,3.54,z),Vector3(x-s*.69,4.37,z),.16,BAND,.23)
			stamp(Vector3(x,4.01,z),.39,.16,.28,"lamp5")
		# Pit runners under the axles, isolated from the actual contact tile.
		for zz in [-1.53,7.82]:
			var length:=4.17 if zz>0. else 3.76
			for dx in [-.11,.11]:
				stamp(Vector3(-15+float(s)*1.12+dx,.014,zz),.083,.022,length,"ochre")
			stamp(Vector3(-15+float(s)*1.12,.013,zz),.153,.014,length,"storm_drain")
		# Service jack shoes mark both ends.
		for z in [4.64,8.18]:
			stamp(Vector3(x,1.52,z),.27,3.12,.37,"ochre")
			stamp(Vector3(x,2.38,z),.34,.66,.54,CASE)
			stamp(Vector3(x,.66,z),.31,1.,.51,"caution_band")
	# Ceramic splashback, scarred tool racks and two side-mounted flywheels.
	# There is an active cross lane on the east wall from z -0.9 to 3.7.
	for z in [3.91,8.92]:
		stamp(Vector3(-17.82,1.45,z),.23,2.88,2.37,"wash_tile")
	for z in [5.74,8.91]:
		stamp(Vector3(-12.015,1.38,z),.108,2.68,2.65,"wash_tile")
		slip(Vector3(-12.09,1.964,z),Vector2.ONE*1.41,"toolboard",-PI*.5,.035)
		stamp(Vector3(-12.19,.98,z),.42,.122,2.24,BOARD)
		for j in [-1,1]:stamp(Vector3(-12.19,.49,z+j*.93),.23,.98,.15,"cast_flange")
		stamp(Vector3(-12.14,2.99,z),.21,.13,1.74,"lamp5")
		for yy in [.52,.79]:
			stamp(Vector3(-12.185,yy,z),.34,.206,1.64,"reef")
			stamp(Vector3(-12.36,yy,z),.076,.046,.73,"chalk")
	badge(Vector3(-17.61,1.93,9.12),1.72,"impeller",PI*.5)
	badge(Vector3(-17.56,2.,4.11),1.52,DIAL,PI*.5)
	# Extraction hood and furnace, inset beside the breakable grating.
	stamp(Vector3(-9.31,1.81,-7.35),3.18,3.56,.36,CASE)
	stamp(Vector3(-9.31,1.97,-7.11),2.63,1.4,.15,"furnace")
	for i in range(-3,4):
		stamp(Vector3(-9.31+.36*i,1.99,-7.005),.116,1.68,.112,"tar")
	for s in [-1,1]:
		stamp(Vector3(-9.31+1.35*s,1.84,-7.16),.22,3.58,.27,"ochre")
		stamp(Vector3(-9.31,1.97+.78*s,-7.),3.04,.16,.18,"cast_flange")
	stamp(Vector3(-9.31,3.31,-7.),3.19,.53,.74,"tar")
	stamp(Vector3(-9.31,4.91,-7.15),1.78,2.74,.61,"reef")
	stamp(Vector3(-9.31,6.46,-7.02),2.04,.45,.83,BAND)
	for x in [-9.74,-8.92]:disk(Vector3(x,8.45,-7.01),.31,3.78,"fire_main")
	for z in [-12.72,-9.41]:
		for s in [-1,1]:
			badge(Vector3(-13.5+2.01*s,2.21,z),1.22,"anchor" if z< -11 else "freight_id",-PI*.5*s)
	# Piping either side of the lateral doorway follows real jambs.
	for z in [-1.21,4.03]:
		for x in [-8.39,-11.63]:stamp(Vector3(x,2.3,z),.46,4.6,.33,CASE)
		stamp(Vector3(-10,4.01,z),3.54,.19,.22,"ochre")
	# Beam above open side door, not a wall at player height.
	stamp(Vector3(-8.02,4.31,1.47),.39,.59,4.95,"ochre")
	stamp(Vector3(-7.71,4.26,1.47),.09,.139,3.45,"lamp5")

func compressor()->void:
	# Two winding packs back onto the climbable rack. The lip and forward
	# grab surface are untouched. Short retaining feet meet the floor.
	for x in [4.1,5.9]:
		slip(Vector3(x,1.71,3.20),Vector2.ONE*1.43,"winding",PI,.029)
		for y in [.49,2.95]:stamp(Vector3(x,y,3.1),1.74,.19,.24,BAND)
		for x2 in [x-.62,x+.62]:
			stamp(Vector3(x2,.48,3.12),.18,.96,.16,"cast_flange")
			stamp(Vector3(x2,2.71,3.13),.13,.53,.14,"fire_main")
	# Diagonal knee braces terminate at the deck girder instead of floating.
	for x in [3.,20.]:
		for z in [-10.,0.]:
			var s:=1. if x<11. else -1.
			pen.bar(Vector3(x,2.56,z),Vector3(x+1.22*s,3.28,z),.244,"ochre",.31)
			stamp(Vector3(x+.41*s,3.12,z),1.84,.23,.69,"cast_flange")
	for z in [-11.78,-7.18,-2.61,2.65]:
		for x in [6.8,15.6]:stamp(Vector3(x,3.09,z),.41,.4,1.09,"reef")
	for x in [8.14,8.42,14.98]:
		disk(Vector3(x,3.06,-4.),.122,15.67,"fire_main",FACE)
		for z in [-10.,-5.,.04,3.4]:disk(Vector3(x,3.06,z),.16,.145,"cast_flange",FACE)
	# Narrow faces on the retaining blocks. Keep the pad's gap at x 10.9 clear.
	for x in [8.,14.]:
		if x>10.:
			for i in [-1,1]:stamp(Vector3(x+i*.79,4.45,3.743),.13,.91,.09,BAND)
		stamp(Vector3(x,3.46,4.12),1.24,.15,.23,"signal")
	for i in range(6):
		var x:=2.48+3.46*i
		pen.bar(Vector3(x,3.92,4.008),Vector3(x+.37,3.4,4.008),.084,"tar")
	for s in [-1,1]:
		var x:float=11.+s*2.33
		stamp(Vector3(x,4.51,-11.27),1.3,.73,.11,CASE)
		stamp(Vector3(x,4.66,-11.17),1.13,.052,.11,"signal")
		for p in [Vector3(10.91,0.,9.71),Vector3(11,4.,-4.)]:
			for j in 3:
				# Flush runway end dots. Never cover the action surface itself.
				stamp(p+Vector3(s*2.17,.029,-.72+.72*j),.28,.022,.14,"signal")
	for z in [-9.23,1.24]:
		stamp(Vector3(2.26,4.88,z),.25,.148,4.73,"ochre")
		for i in range(3):stamp(Vector3(2.26,4.47,z-2.+2.*i),.25,.916,.16,BAND)
	# Berth-side racks, clipped to a guarded portion of the east wall.
	for z in [-7.87,-3.69,.49]:
		stamp(Vector3(21.83,1.48,z),.34,2.93,4.02,"reef")
		for dy in [.38,2.57]:
			stamp(Vector3(21.57,dy,z),.27,.28,4.05,"ochre")
		for j in [-1,1]:stamp(Vector3(21.59,1.5,z+1.66*j),.16,2.88,.18,"cast_flange")
		badge(Vector3(21.49,1.48,z),1.38,"impeller" if z<0. else "freight_id",-PI*.5)

func sluice()->void:
	# Near view at eye height. The label rides INSIDE the pocket clearance
	# with the existing door. No independent timer, animation or collider.
	var door:Node3D=pen.root.door5
	var plate:=MeshInstance3D.new()
	plate.name="GatePlate7"
	var face7:=BoxMesh.new()
	face7.size=Vector3(1.58,1.58,.03)
	plate.mesh=face7
	plate.position=Vector3(0,-.31,.104)
	plate.material_override=pen.inks[LABEL]
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(plate)
	# Heavily stepped floodgate portal. Nothing in the 4.34 m moving slot.
	# A pair of spoked drums and counterweights forms the drive.
	for s in [-1,1]:
		var x:float=s*4.68
		stamp(Vector3(x,5.98,-24.86),3.42,11.98,.65,"bond")
		stamp(Vector3(x,2.05,-24.41),2.93,4.1,.69,CASE)
		for y in [.34,3.89,6.01,10.63,12.11]:
			stamp(Vector3(x,y,-24.45),3.57,.246,.89,BAND)
		for off in [-.85,.85]:
			disk(Vector3(x+off,2.04,-24.03),.293,3.34,"fire_main")
			disk(Vector3(x+off,3.89,-24.03),.387,.68,"cast_flange")
			disk(Vector3(x+off,4.96,-24.03),.158,1.72,"chalk")
		for k in [-1,1]:
			stamp(Vector3(x+1.34*k,6.98,-24.03),.22,9.83,.47,"ochre")
		for j in 5:stamp(Vector3(x,1.64+j*.3,-24.01),1.13,.103,.38,"tar")
		disk(Vector3(x,7.79,-24.12),1.53,.81,"tar",FACE)
		disk(Vector3(x,7.79,-23.69),1.37,.31,"cast_flange",FACE)
		disk(Vector3(x,7.79,-23.51),1.09,.16,"oxide",FACE)
		for k in 6:
			var a:=k*PI/6.
			var d:=Vector3(cos(a),sin(a),0)*1.25
			var centre:=Vector3(x,7.79,-23.32)
			pen.bar(centre-d,centre+d,.123,"ochre")
		disk(Vector3(x,7.79,-23.26),.43,.31,"tar",FACE)
		disk(Vector3(x,7.79,-23.08),.24,.113,"lamp5",FACE)
		# Lamp states still come exclusively from the two switches and gate.
		for j in 3:
			var xp:float=s*(2.63+.18*j)
			stamp(Vector3(xp,2.18,-24.5+j*.16),.15,4.36,.18,BAND)
		pen.bar(Vector3(s*2.24,4.02,-24.29),Vector3(s*3.1,5.37,-24.29),.23,"ochre")
		stamp(Vector3(s*2.66,5.17,-24.12),.44,1.22,.19,"lamp5")
		for z in [-26.,-28.47,-31.12]:
			stamp(Vector3(2.14*s,1.92,z),.2,3.78,.26,BAND)
			stamp(Vector3(2.04*s,2.92,z),.067,.97,.16,"signal")
	# Raised letters on a physical steel sign, with a folded shadow lip.
	stamp(Vector3(0,7.92,-24.34),6.02,4.08,.46,CASE)
	for k in [-1,1]:
		stamp(Vector3(0,7.92+1.99*k,-23.98),6.36,.22,.52,BAND)
		stamp(Vector3(2.86*k,7.92,-23.98),.115,3.83,.36,"ochre")
		stamp(Vector3(2.56*k,7.92,-23.96),.052,2.57,.112,"signal")
		for h in [-1,1]:disk(Vector3(2.61*k,7.92+h*1.68,-23.94),.082,.125,"cast_flange",FACE)
	var rows:=["111110011111","110011000011","110011000011","111110001110","110000000011","110000000011","110000011110"]
	for y in rows.size():
		var j:=0
		while j<12:
			if rows[y][j]=="0":
				j+=1
				continue
			var first:=j
			while j<12 and rows[y][j]=="1":j+=1
			var p:=Vector3((first+j-12)*.18,7.92+(3-y)*.405,-23.88)
			stamp(p+Vector3(.058,-.084,-.127),(j-first)*.36+.07,.485,.32,"tar")
			stamp(p,(j-first)*.36,.406,.24,"ivory7")
	# Counterbalanced lip and upper gatehouse.
	stamp(Vector3(0,10.62,-24.48),6.84,.73,.97,"ochre")
	stamp(Vector3(0,11.63,-24.81),6.52,1.23,.46,"kiln_lights")
	stamp(Vector3(0,12.43,-24.61),7.44,.36,1.36,"tar")
	for x in [-2.4,-1.2,0.,1.2,2.4]:
		stamp(Vector3(x,11.59,-24.47),.146,1.46,.38,"cast_flange")
	# Continuous conductor on the tunnel wall terminates at the last frame.
	for z in [-25.6,-27.9,-30.46]:
		stamp(Vector3(0,3.41,z),.88,.13,.48,"ivory7")
		for i in [-1,1]:
			pen.bar(Vector3(i*.87,3.84,z),Vector3(i*1.98,2.65,z),.182,"ochre")
	badge(Vector3(0,1.99,-31.68),2.33,LABEL)


func berth()->void:
	# The continuous eastern collider backs a steel-framed glazed loading bay.
	# Side returns still meet the original warehouse end walls at z=+/-25.
	for pair in [[-19.5,11.],[15.5,19.]]:
		stamp(Vector3(22.4,6.,pair[0]),.8,12.,pair[1],"kiln_brick")
	stamp(Vector3(22.4,2.52,-4.),.8,5.04,20.,"bond")
	stamp(Vector3(22.4,11.31,-4.),.8,1.38,20.,"reef")
	stamp(Vector3(21.93,5.08,-4.),.53,.29,20.31,"cast_flange")
	stamp(Vector3(21.95,10.53,-4.),.74,.35,20.34,"ochre")
	# Glass is confined to this aperture, one unlit, shadow-free batch.
	for j in 5:
		var z:=j*4.-12.
		stamp(Vector3(22.12,7.77,z),.044,5.23,3.98,"glass7")
		stamp(Vector3(22.,7.78,z),.18,5.23,.093,"tar")
		for y in [5.59,9.42]:stamp(Vector3(22.,y,z),.19,.079,4.,"tar")
		if j in [0,4]:pen.bar(Vector3(21.91,5.21,z-1.91),Vector3(21.91,10.43,z+1.91),.142,"cast_flange")
	for z in [-14.,-10.,-6.,-2.,2.,6.]:
		stamp(Vector3(22.,7.74,z),.5,6.43,.34,"cast_flange")
		stamp(Vector3(21.74,7.83,z),.055,5.42,.16,"ochre")
		stamp(Vector3(21.86,5.34,z),.53,.68,.69,CASE)
		pen.bar(Vector3(21.85,9.04,z),Vector3(20.49,10.53,z),.19,"cast_flange")
		stamp(Vector3(21.33,10.59,z),2.03,.22,.46,BAND)
	# The glass top is also the rail for the external crane.
	stamp(Vector3(22.32,12.31,-4.),1.79,.51,22.26,"ochre")
	# The high rack at the ramp entrance belongs to the lower solid wall.
	for z in [8.44,12.52,18.16]:
		stamp(Vector3(21.77,3.23,z),.64,6.46,.46,"bond")
		stamp(Vector3(21.58,2.12,z),.41,4.24,.16,BAND)
		stamp(Vector3(21.57,4.95,z),.34,1.44,.41,"signal")
	# Heavy cowl, deck power and twin lit railheads over the eastern ascent.
	for i in [0,1]:
		var z:float=10.39+i*8.46
		stamp(Vector3(21.41,7.11,z),1.41,3.58,3.56,"ochre")
		badge(Vector3(20.66,7.08,z),2.91,"impeller",-PI*.5)
		for y in [5.4,8.81]:stamp(Vector3(21.4,y,z),1.91,.21,3.71,BAND)
	# North end of the ramp. Pallet faces replace two blank shutters.
	for j in range(3):
		var x:=10.1+3.*j
		stamp(Vector3(x,1.72,-24.63),2.96,3.44,.53,BOARD)
		for a in [-1,1]:
			stamp(Vector3(x+a*1.25,1.75,-24.29),.14,3.5,.18,"cast_flange")
		pen.bar(Vector3(x-1.23,.17,-24.23),Vector3(x+1.23,3.27,-24.23),.19,"sleepers")
		if j==1:badge(Vector3(x,2.16,-24.01),1.39,"hoist18")

func harbour()->void:
	# Outside the arena only. Ballasted coaster and a quayside gantry
	# obstruct the far industrial shore at different distances from the glass.
	const TIDE:=2.46
	stamp(Vector3(43.,TIDE-.38,-4.),41.8,.27,70.,"slipwater")
	stamp(Vector3(24.,TIDE-.1,-4.),3.8,1.33,52.,"tie_holes")
	for j in range(-4,5):
		var z:=j*5.-3.
		disk(Vector3(25.46,TIDE+.86,z),.28,.97,"tar")
		disk(Vector3(25.46,TIDE+1.38,z),.48,.19,"ochre")
		disk(Vector3(26.04,TIDE+.39,z),.55,.47,"tar",SIDE)
	stamp(Vector3(40,TIDE+1.26,-3),6.2,3.43,27.,"oxide")
	stamp(Vector3(40,TIDE+2.69,-3),6.48,1.55,27.35,"reef")
	stamp(Vector3(40,TIDE+3.47,-3),6.52,.23,27.63,"chalk")
	for j in range(9):disk(Vector3(36.75,TIDE+2.46,j*3.-15),.365,.3,"tar",SIDE)
	for s in [-1,1]:
		pen.bar(Vector3(25.46,TIDE+1.22,-3+s*15),Vector3(37.03,TIDE+3.96,-3+s*12),.108,"tar")
	# Bow taper, wheelhouse, radar and striped funnel.
	for k in range(4):stamp(Vector3(40,TIDE+2.37,10.96+k*.79),5.87-k*1.48,2.32,.81,"oxide")
	stamp(Vector3(40,TIDE+5.47,-12.),5.9,3.93,6.92,"chalk")
	stamp(Vector3(40,TIDE+7.61,-12.),6.25,1.42,7.03,"kiln_lights")
	stamp(Vector3(40,TIDE+8.46,-12.),7.08,.44,7.67,"tar")
	for z in [-14.,-12.1,-10.2]:
		stamp(Vector3(36.97,TIDE+6.19,z),.31,1.46,1.39,"dock_glass")
	badge(Vector3(36.91,TIDE+4.74,-11.99),1.37,"anchor",-PI*.5)
	for z in [-14.,-10.2]:
		disk(Vector3(36.93,TIDE+4.62,z),.38,.22,"tar",SIDE)
		disk(Vector3(36.81,TIDE+4.62,z),.284,.17,"dock_glass",SIDE)
	for z in [-15.22,-8.84]:
		stamp(Vector3(36.87,TIDE+5.33,z),.19,3.71,.19,"ochre")
	disk(Vector3(40,TIDE+10.29,-12.),.13,4.26,"tar")
	stamp(Vector3(40,TIDE+12.23,-12.),.75,.24,2.84,"chalk")
	disk(Vector3(40,TIDE+6.68,-7.76),1.01,6.72,"oxide")
	for y in [7.6,8.13,9.86]:disk(Vector3(40,TIDE+y,-7.76),1.062,.45,"chalk" if y<9. else "tar")
	for j in 3:
		for i in (2 if j!=1 else 1):
			var p:=Vector3(40,TIDE+4.83+2.42*i,-4.43+5.33*j)
			stamp(p,4.8,2.38,5.22,["reef",BOARD,"ochre"][(i+2*j)%3])
			for dz in [-2.49,2.49]:stamp(p+Vector3(-2.41,0,dz),.14,2.4,.13,"cast_flange")
	# Quay crane, hinged jib and return cables.
	var hinge:=Vector3(31.,10.,10.)
	for z in [7.5,12.5]:
		for x in [29.,33.]:
			pen.bar(Vector3(x,0,z),hinge+Vector3((x-31.)*.4,0,(z-10.)*.24),.61,"ochre")
	stamp(hinge,4.47,1.71,4.41,"tar")
	stamp(hinge+UP*1.5,3.68,1.61,4.21,"kiln_lights")
	var end:=hinge+Vector3(2.,6.85,-23.41)
	truss(hinge+UP*2.,end,1.4,10,"ochre")
	pen.bar(hinge,hinge+UP*9.,.37,"oxide")
	pen.bar(hinge+UP*9.,end,.105,"tar")
	for n in [-1,1]:pen.bar(end+FACE*n*.26,end+FACE*n*.26-UP*5.,.077,"tar")
	stamp(end-UP*5.41,.63,.94,1.08,"ochre")
	for i in 7:
		var x:=61.+sin(i*51.)*2.
		var top:=7.+float((13*i)%11)
		var z:=9.*i-30.
		stamp(Vector3(x,top*.5,z),7.92,top,9.21,"bond")
		stamp(Vector3(x-.25,top*.76,z),8.16,1.91,8.86,"kiln_lights")
		if i%2:disk(Vector3(x,top+4.,z),.88,10.,"bond")

func return_face()->void:
	# Passenger-side weighbridge. Line of sight to the track throat remains open.
	for s in [-1,1]:
		var x:float=s*3.52
		stamp(Vector3(x,3.29,24.64),1.09,6.55,.89,"bond")
		stamp(Vector3(x,1.12,24.15),.87,2.24,.24,"caution_band")
		stamp(Vector3(x,4.17,24.13),.71,1.68,.37,"lamp5")
		pen.bar(Vector3(x,5.3,24.21),Vector3(x,6.81,22.41),.23,"cast_flange")
		for j in 3:
			var p:=Vector3((j+2)*s*3.77,2.39,24.63)
			stamp(p,3.58,4.73,.54,"reef" if j!=1 else "ochre")
			stamp(p+Vector3(0,0,-.31),3.12,3.84,.22,BOARD)
			for xx in [-1.22,1.22]:stamp(p+Vector3(xx,0,-.48),.17,4.46,.19,"cast_flange")
			if j!=1:badge(p+Vector3(.34,.47,-.64),1.28,"freight_id" if j==2 else "anchor",PI)
			else:pen.bar(p+Vector3(-1.39,-1.7,-.45),p+Vector3(1.39,1.7,-.45),.23,"ochre")
	stamp(Vector3(0,3.04,24.65),6.,6.04,.69,"reef")
	stamp(Vector3(0,6.89,23.41),9.39,.33,2.54,"ochre")
	for x in [-2.33,0.,2.33]:stamp(Vector3(x,6.68,23.12),1.69,.13,.14,"lamp5")
	for i in range(-2,3):
		stamp(Vector3(i*5.48,8.63,24.77),5.31,3.88,.59,"kiln_lights")
		stamp(Vector3(i*5.48-2.77,8.63,24.4),.28,5.7,.35,"cast_flange")
	for s in [-1,1]:
		stamp(Vector3(s*2.7,8.61,24.02),.32,3.71,1.24,"tar")
	badge(Vector3(0,8.61,23.53),3.09,"anchor",PI)
