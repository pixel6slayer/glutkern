extends "res://hd2d_kit03/port.gd"
## Harbor Loop P3. Primary route colours are amber 01 and ice 02.
## All positions refer to real floors, walls and mounting beams in garage.gd.
func fit()->void:
	var level:Node=pen.root
	level.yard7.install(pen)
	# Overlay panes and separate masonry reveals replace the east wall's
	# drawn face. Its original continuous StaticBody remains authoritative.
	level.east_wall7.visible=false
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color(.28,.64,.92,.123)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	pen.inks["glass7"]=glass
	var lettering:=StandardMaterial3D.new()
	lettering.albedo_color=Color("ffe7ba")
	lettering.emission_enabled=true
	lettering.emission=Color("ffdaa1")
	lettering.emission_energy_multiplier=1.06
	pen.inks["ivory7"]=lettering
	streets()
	service()
	podium()
	north()
	quayside()
	preload("res://city_court/lockworks.gd").new(pen).fit()
	preload("res://city_court/extraction.gd").new(pen).fit()
	level.yard7.assign_roles(pen)
	pen.finish()

func streets()->void:
	pumper(Vector3(-4.3,0,3.35),true)
	for sign5 in [-1,1]:
		stamp(Vector3(sign5*1.35,.007,1.25),.09,.014,45.4,"chalk")
		for i in range(-23,23,3):
			if i in [-5,1,13]:continue
			stamp(Vector3(sign5*.115,.013,i),.058,.01,1.68,"edge")
		for j in range(2,20,3):
			stamp(Vector3(sign5*j,.014,17.),1.8,.009,.1,"chalk")
		for j in range(8):
			stamp(Vector3(sign5*(2.2+j*.61),.012,13.2),.36,.009,1.88,"chalk")
		stamp(Vector3(sign5*12.,.011,22.72),19.,.01,.42,"storm_drain")
	for i in [-18,-11,-4,6,16]:
		stamp(Vector3(i,2.1,24.934),5.6,4.2,.15,"satin_shutter")
		pen.lid(Vector3(i,4.6,24.87),3.7,.4,"cage_light",PI)
		stamp(Vector3(i,7.88,24.88),5.3,3.85,.29,"dock_glass")
		stamp(Vector3(i,5.51,24.67),6.2,.21,.78,"cast_flange")
	# Inlaid drives. Large breaks in the stripe show the cross-traffic lanes.
	for i in range(4,17,3):
		stamp(Vector3(-i,.017,18.75),2.16,.013,.13,"edge")
		stamp(Vector3(i,.017,18.75),2.16,.013,.13,"chalk")
	stop_line(Vector3(-8.1,.022,16.),PI*.5,"edge")
	stop_line(Vector3(15.1,.022,19.87),-PI*.5,"chalk")
	stop_line(Vector3(1.,.017,-20.4),0.,"chalk")
	for i in range(4):
		stamp(Vector3(-15,.011,4.+i*3.),.13,.01,1.81,"edge")
	stamp(Vector3(-3.1,.012,-3.15),1.2,.015,.64,"storm_drain")
	stamp(Vector3(6.,.012,17.92),1.42,.015,.5,"storm_drain")
	# Clipped runs of pipe under the depot's street facade.
	for y in [4.23,4.56]:
		stamp(Vector3(-7.82,y,4.02),.25,.25,15.95,"fire_main")
	for z in [-3.6,.12,3.45,7.41,11.67]:
		stamp(Vector3(-7.72,4.43,z),.13,.86,.16,"cast_flange")
	for z in [4.5,8.,11.1]:
		pen.lid(Vector3(-8.018,1.7,z),1.02,2.32,"freight_fins",PI*.5,.05)
	for z in [-1.6,2.,5.6,9.2]:
		stamp(Vector3(-7.93,8.5,z),.23,5.14,3.12,"dock_glass")
		stamp(Vector3(-7.83,6.1,z),.48,.21,3.19,"cast_flange")
	placard(Vector3(-7.68,3.,7.53),1.56,"bay01",PI*.5)
	placard(Vector3(-7.72,5.79,1.1),1.77,"bay01",PI*.5)
	for z in [-20.5,7.,16.,23.]:
		stamp(Vector3(21.86,5.9,z),.31,11.8,.67,"tie_holes")
		stamp(Vector3(21.86,11.65,z),.74,.81,.94,"service_panels")
	for i in [0,4]:
		var z:float=i*8.6-17.
		stamp(Vector3(21.948,7.8,z),.17,4.43,6.94,"dock_glass")
		stamp(Vector3(21.86,5.54,z),.34,.22,7.16,"tar")
		pen.lid(Vector3(21.87,5.21,z),4.8,.26,"cage_light",-PI*.5)
		stamp(Vector3(21.925,2.37,z),.17,4.15,6.94,"satin_shutter")
	stamp(Vector3(21.88,11.9,0),.64,.45,50.,"cast_flange")

func service()->void:
	# Two-way repair bay below occupied floors.
	for offset in [-1,1]:
		var station:float=-15.+offset*3.23
		stamp(Vector3(station,2.35,11.92),.407,4.7,.166,"service_panels")
		stamp(Vector3(station,.75,11.95),.41,1.49,.115,"caution_band")
		stamp(Vector3(station,3.32,12.05),.14,2.31,.1,"lamp5")
		stamp(Vector3(-15+offset*2.35,.01,5.),.17,.012,13.86,"edge")
		stamp(Vector3(-15+offset*2.62,.009,4.),.28,.012,14.61,"storm_drain")
		stamp(Vector3(-15+offset*1.66,4.47,4.),.4,.46,15.89,"fire_main")
	for xx in [-20.,-10.]:
		stamp(Vector3(xx,2.16,11.99),3.14,4.32,.05,"satin_shutter")
		stamp(Vector3(xx,4.32,12.26),3.5,.4,.59,"pressure_bulkhead")
		stamp(Vector3(xx,4.34,12.6),2.37,.11,.08,"lamp5")
		pen.lid(Vector3(xx,7.8,12.09),2.75,2.97,"extractor")
	for z in [-3.51,.49,4.49,8.49,11.56]:
		stamp(Vector3(-15.,4.47,z),6.,.44,.22,"cast_flange")
		stamp(Vector3(-15.,4.25,z),2.76,.08,.23,"lamp5")
		stamp(Vector3(-17.88,2.28,z),.26,4.41,.2,"cast_flange")
	stamp(Vector3(-15.,6.38,12.46),6.68,2.54,1.07,"pressure_bulkhead")
	placard(Vector3(-15.,6.51,13.12),2.05,"bay01")
	for i in [-1,1]:
		for j in range(1,4):
			pen.bar(Vector3(-15+i*(1.+j*.49),5.91,13.015),Vector3(-15+i*(1.39+j*.49),6.95,13.015),.15,"edge")
	stamp(Vector3(-15.,9.26,12.09),6.98,3.82,.22,"dock_glass")
	stamp(Vector3(-15,11.87,12.03),14.14,.42,.67,"cast_flange")
	relay(Vector3(-17.76,0,1.31),PI*.5)
	placard(Vector3(-17.34,3.44,1.31),.96,"bay01",PI*.5)
	for z in [-1.8,4.33,9.83]:
		pen.lid(Vector3(-17.93,1.42,z),1.7,2.78,"coil_bank",PI*.5)
	for i in [0,1]:
		pen.lid(Vector3(-12.08,2.83,6.99+3.46*i),.88,.84,"extractor" if i else "dual_meter",-PI*.5)
	for i in [-20.,-17.3,-9.6,-7.]:
		stamp(Vector3(i,2.1,-7.505),1.88,4.2,.05,"satin_shutter")
		stamp(Vector3(i,4.13,-7.3),2.64,.16,.34,"lamp5")
	stamp(Vector3(-14.,6.02,-7.43),14.8,2.63,.18,"dock_glass")
	placard(Vector3(-13.50,4.96,-7.21),1.29,"north")
	for x in [-15.62,-11.38]:
		stamp(Vector3(x,1.97,-11.28),.16,3.89,6.37,"service_panels")
		stamp(Vector3(x,1.1,-11.28),.22,.16,6.4,"edge")
		stamp(Vector3(x,2.,-14.56),.27,4.,.23,"caution_band")
		stamp(Vector3(x,3.47,-14.76),.135,.91,.11,"lamp5")
	for z in [-9.1,-11.58,-14.02]:
		stamp(Vector3(-13.5,3.76,z),4.42,.25,.31,"cast_flange")
		stamp(Vector3(-13.5,3.56,z),2.3,.12,.17,"lamp5")
		stamp(Vector3(-13.5,.012,z),3.72,.016,.28,"storm_drain")
	placard(Vector3(-13.5,4.76,-14.76),1.34,"bay01",PI)
	for x in [-20.,-17.38,-9.92,-7.32]:
		stamp(Vector3(x,2.,-14.61),2.31,4.,.21,"coil_bank")
		pen.lid(Vector3(x,3.13,-14.82),1.68,1.56,"extractor",PI)
	stamp(Vector3(-14.,7.6,-14.53),15.08,3.84,.23,"dock_glass")
	for x in [-15.15,-11.85]:
		stamp(Vector3(x,.015,-15.4),.15,.019,13.8,"edge")
	for x in [-13.5,-9.5,-5.5]:stop_line(Vector3(x,.02,-19.29),-PI*.5,"chalk")
	for x in [-15.,-10.,-5.]:stop_line(Vector3(x,.021,-5.61),-PI*.5,"edge")
	stamp(Vector3(-5.92,5.,-11.),.21,9.92,1.82,"fire_main")
	for i in 3:pen.lid(Vector3(-5.84,3.47+i*2.,-8.74),1.71,1.73,"extractor",PI*.5)

func podium()->void:
	for p:Vector3 in pen.root.CARS:
		if p==pen.root.CARS[0]:
			preload("res://city_court/recovery.gd").new().fit(pen,p)
		else:
			wreck(p)
		for y in [-.9,.9]:
			stamp(p+Vector3(2.46,.06,y*.59),.19,.12,.74,"caution_band")
		for i in 11:
			var spot:=p+Vector3(-2.51+.14*(i%3),.015,sin(2.8*i)*1.12)
			pen.press(spot,Vector3(.076+.016*i,.028,.09),"cast_flange" if i%3 else "oxide",Basis(UP,1.37*i))
	# The deck is a structural box with a visible expansion seam, beams,
	# four piers and a real opening between the retaining blocks for the pad.
	for z in [-11.9,3.91]:
		stamp(Vector3(11.5,3.6,z),19.09,.54,.24,"service_panels")
		stamp(Vector3(11.5,3.87,z),19.14,.115,.29,"edge")
	for z in [-9.97,-4.76,.01]:
		stamp(Vector3(11.53,3.236,z),16.7,.14,.49,"cast_flange")
		for x in [6.,11.,16.]:stamp(Vector3(x,3.152,z),2.87,.056,.26,"signal")
	for side in [3.,20.]:
		for z in [-10.,0.]:
			var p:=Vector3(side,0,z)
			stamp(p+UP*.17,.88,.34,.88,"cast_flange")
			stamp(p+UP*3.149,.74,.248,.74,"cast_flange")
			# Stop short of the four corners. A wrapped .66 m box clips
			# grazing counter sight lines past the .65 m load-bearing pier.
			for i in 4:
				var face:=Basis(UP,i*PI*.5)
				pen.press(p+UP*.84+face.z*.325,Vector3(.58,.53,.005),"caution_band",face)
			stamp(p+UP*2.2,.68,.2,.68,"chalk")
	for z in range(-9,3,3):
		for x in [5.4,17.7]:
			stamp(Vector3(x,.012,z),5.,.019,.089,"chalk")
		stamp(Vector3(12.4,.012,z),.15,.019,1.61,"edge")
	for z in [-8.52,-2.62]:
		# Flush fascia: keep the grazing sight line during the west drop.
		stamp(Vector3(2.066,3.58,z),.16,.52,6.55,"service_panels")
		stamp(Vector3(1.981,3.56,z),.021,.089,4.99,"signal")
	for k in [0,1]:
		var top:=4. if k==0 else -12.
		var bottom:=17. if k==0 else -22.
		var x:=18. if k==0 else 5.
		var rot:=Basis(SIDE,atan(4./(bottom-top)))
		var center:=Vector3(x,2.,(top+bottom)*.5)
		var length:=Vector2(bottom-top,4.).length()
		for s in [-1,1]:
			pen.press(center+rot.y*.014+SIDE*1.98*s,Vector3(.10,.024,length-.25),"chalk",rot)
			for j in range(1,7):
				var up:Vector3=center+rot.z*(length*(j/7.-.5))+rot.y*.248+SIDE*2.38*s
				pen.press(up,Vector3(.13,.009,.54),"signal",rot)
		for j in [-1,1]:
			pen.press(center+rot.y*.023+rot.z*length*.27*j,Vector3(1.13,.032,1.54),"climb_delta",rot*Basis(UP,k*PI),true)
	for y in [3.58,3.76]:stamp(Vector3(10.9,y,4.095),3.69,.085,.081,"signal")
	pen.lid(Vector3(14.,4.43,3.773),.846,.84,"bay02",0.,.03)
	pen.lid(Vector3(2.135,4.44,-8.32),.866,.846,"bay02",-PI*.5,.04)
	# Electric conduit has the same colour as circuit 02. Ground and roof
	# use different spacing so the player can read the level at a glance.
	for x in [2.83,7.15]:
		stamp(Vector3(x,3.637,4.),.21,.65,.23,"cast_flange")
		stamp(Vector3(x,3.646,4.14),.09,.55,.09,"edge")
	for x in [9.,12.8]:
		stamp(Vector3(x,.011,9.7),.12,.018,3.51,"chalk")
	# Integral mounting rail on the north parapet.
	stamp(Vector3(11,4.55,-11.44),5.12,.76,.14,"coil_bank")
	placard(Vector3(11,4.78,-11.18),1.06,"bay02")
	pen.root.weighbridge.fit(pen)
	stamp(Vector3(11.,.013,-4),3.68,.016,2.21,"deck_tread")
	stop_line(Vector3(11.4,.029,1.18),0.,"chalk")
	stamp(Vector3(11.4,2.44,-24.94),5.7,4.81,.16,"freight_fins")
	stamp(Vector3(18.,2.44,-24.94),5.7,4.81,.16,"satin_shutter")
	placard(Vector3(5.,3.5,-24.72),1.82,"bay02")
	for x in [7.6,13.9,20.87]:
		stamp(Vector3(x,5.75,-24.8),.64,11.5,.55,"fire_main")

func north()->void:
	# Entrance visible from both ramps. A broad clipped yellow stripe leads
	# below the lintel and becomes the tunnel's wall markings on either side.
	for x in [-1,1]:
		stamp(Vector3(x*2.7,2.1,-24.83),.54,4.2,.35,"pressure_bulkhead")
		stamp(Vector3(x*2.74,.94,-24.62),.56,1.88,.125,"caution_band")
		stamp(Vector3(x*2.19,1.17,-28.64),.09,.21,6.42,"edge")
		stamp(Vector3(x*1.79,3.8,-28.6),.31,.27,6.49,"fire_main")
		stamp(Vector3(x*1.93,.014,-28.38),.3,.019,6.41,"storm_drain")
		pen.lid(Vector3(x*1.33,4.72,-24.59),1.04,.45,"cage_light")
	for z in [-25.65,-27.64,-29.64,-31.6]:
		stamp(Vector3(0,3.83,z),4.4,.22,.21,"cast_flange")
		stamp(Vector3(0,3.69,z),1.98,.12,.19,"signal")
		stamp(Vector3(0,.01,z),3.49,.018,.11,"edge")
	stamp(Vector3(0,4.81,-24.83),5.95,1.62,.45,"service_panels")
	placard(Vector3(0,4.91,-24.42),1.68,"north")
	for x in [-18.,-10.]:
		stamp(Vector3(x,2.63,-24.82),7.4,5.26,.43,"coil_bank")
		for i in range(-1,2):
			pen.lid(Vector3(x+i*2.27,3.63,-24.53),2.12,2.17,"extractor")
			stamp(Vector3(x+i*2.27,1.24,-24.51),1.43,2.45,.24,"fire_main")
	stamp(Vector3(0,8.48,-24.97),43.87,4.32,.19,"dock_glass")
	stamp(Vector3(0,6.25,-24.68),43.96,.28,.76,"cast_flange")
	for x in range(-20,22,4):stamp(Vector3(x,8.51,-24.68),.34,4.51,.59,"tie_holes")
	# Guide beacons live on the jambs. No false green overlay.
	for z in [-15.,-9.,-3.,3.,9.]:
		stamp(Vector3(1.33,.018,z),.13,.01,.38,"signal")

func quayside()->void:
	# Backdrop is outside the drivable boundary. Different roof heights,
	# setback, banks of dim lights and ventilation distinguish scale.
	for site in [[-34,13,25,11,16],[-26,-23,18,8,14],[-30,-39,36,13,14],[26,-34,19,12,21],[14,-51,28,13,17],
			[51,27,19,13,15],[16,45,33,9,16],[-29,36,32,14,10],[1,46,19,15,12]]:
		var v:=Vector3(site[0],0,site[1])
		var w:float=site[3]
		var d:float=site[4]
		var height:float=site[2]
		stamp(v+UP*height*.5,w,height,d,"night_offices")
		stamp(v+UP*height,w+.4,.59,d+.54,"tar")
		stamp(v+UP*(height+1.35),w*.58,2.71,d*.68,"coil_bank")
		stamp(v+UP*(height*.71),w+.18,1.68,d+.16,"cast_flange")
		for s in [-1,1]:
			stamp(v+UP*height*.5+SIDE*(w*.5-.72)*s,1.09,height,d+.28,"tie_holes")
		stamp(v+UP*(height+3.4),.15,5.85,.15,"tar")
		stamp(v+UP*(height+6.32),.34,.31,.34,"lamp5")
	derrick(Vector3(-12.,0.,-37.))
	truss(Vector3(-24,14.55,32),Vector3(26,14.55,32),2.36,18)
	for x in [-22.,-13.,4.,13.,23.]:stamp(Vector3(x,7.,32.),2.46,15.,3.71,"tie_holes")
	# Bolted spans support all three fixtures. No lamp floats in mid-air.
	truss(Vector3(-22,12.41,17),Vector3(22,12.41,17),1.84,16,"cast_flange")
	truss(Vector3(-22,10.43,-20),Vector3(22,10.43,-20),1.48,18,"cast_flange")
	for i in [3.,17.]:
		stamp(Vector3(i,11.02,-20),1.18,1.65,.58,"coil_bank")
	pen.bar(Vector3(17,11.42,-20),Vector3(17,11.42,17),.44,"cast_flange")
	pen.bar(Vector3(17,11.42,17),Vector3(17,12.65,17),.41,"cast_flange")
	for x in [8.,13.]:
		cable(Vector3(x,11.74,-20),Vector3(x,13.75,17),1.58,.045)
	for z in [-16,21]:
		cable(Vector3(-22,11.65,z),Vector3(22,11.65,z),1.9,.073)
	# Remaining wall below the flyover is the wayfinding beacon for the pad.
	placard(Vector3(-21.75,6.8,16.),3.42,"bay01",PI*.5)
	placard(Vector3(21.54,7.62,15.46),3.43,"bay02",-PI*.5)
