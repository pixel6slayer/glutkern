extends "res://sectors.gd"
## Two connected outdoor maps. The street is open to a west flanking route
## through the tenement and a ramp to the east. The citadel is built on basalt.
var city:=false
var fires:Array[OmniLight3D]=[]
var indicators:Array[MeshInstance3D]=[]

func _init(which:int)->void:
	super(4)
	city=which==4
	tint=Color("f45115") if city else Color("fe2e12")
	trim_color=Color("ffcc80")

func block(p:Vector3,v:Vector3,k:String,hit:=false,yaw:=0.,px:=.033,light:=.0)->MeshInstance3D:
	if Doom.active:return slab(p,v,k,hit,yaw,px,light)
	var slot:="dark" if k in ["METAL1","METAL","DOORTRAK","SUPPORT3"] else ("lava" if light>.3 else ("vein" if k.contains("BRICK") else "slate"))
	return box(p,v,slot,hit,yaw)

func build_shell()->void:
	mat("lava",tint,"",tint,2.4)
	mat("rim",trim_color,"",trim_color,1.66)
	mat("vein",Color("ac8587"),"dark")
	mat("slate",Color("8d7884"),"wall")
	mat("pump_rebar",Color("686974"),"dark")
	mat("pump_bone",Color("bb8772"),"walk")
	mat("pump_chip",Color("a7b3b0"),"rust")
	mat("hot",tint,"",tint,2.1)
	mat("arc_core",trim_color,"",trim_color,2.8)
	if Doom.active:
		mats["firewall"]=material("FIREWALA",.031,1.48)
		# FIREWALA/B and FIREWALL are three successive frames.
		flows.append({"mat":mats["firewall"],"frames":[Doom.wall("FIREWALA"),Doom.wall("FIREWALB"),Doom.wall("FIREWALL")]})
		mats["magma"]=material("LAVA1",.042,1.23)
		flowing(mats.magma,"LAVA",4)
	else:
		mats["firewall"]=mats.lava
		mats["magma"]=mats.lava
		room_env.background_color=Color("b12f13")
	for s:float in [-1.,1.]:
		box(Vector3(s*12.69,8.,-2.),Vector3(.58,16.,33.),"dark",true).hide()
		box(Vector3(0,8.,-2.+16.1*s),Vector3(26.,16.,.58),"dark",true).hide()
	block(Vector3(0,-.31,-2),Vector3(26,.62,33),"FLAT5_4" if city else "DEM1_5",true)
	if city:avenue()
	else:crater()

func flame(at:Vector3,px:=.039,bright:=true)->void:
	if Doom.active:
		prop(at,"FCAN","ABC",px)
	if bright:
		bulb(at+Vector3.UP*.94,Color("ff671a"),5.85,5.75)
		fires.append(local_fills.back())

func avenue()->void:
	var asphalt:="RROCK03" if Doom.ii else "FLAT5_4"
	block(Vector3(0,.002,-.5),Vector3(9.86,.014,28.5),asphalt,false,0.,.044)
	mat("lane",Color("ddbb79"),"",Color("ffbe5e"),.075)
	for s:float in [-1.,1.]:
		block(Vector3(s*6.37,.023,-1.),Vector3(2.94,.045,29.),"FLAT5_4")
		block(Vector3(s*4.86,.06,-1.),Vector3(.23,.12,29.),"GRAY1")
		for i in range(12):
			var z:=11.8-i*2.15
			if i in [3,4,8]:continue
			box(Vector3(s*.138,.017,z),Vector3(.063,.012,1.21),"lane")
			box(Vector3(s*4.34,.017,z),Vector3(.085,.012,1.96),"lane")
		for z:float in [8.14,-4.88,-12.56]:
			var p:=Vector3(s*4.96,0,z)
			block(p+Vector3.UP*.46,Vector3(.37,.92,.39),"CEMENT2",true)
			block(p+Vector3.UP*2.86,Vector3(.11,4.2,.11),"METAL1")
			beam(p+Vector3.UP*4.2,p+Vector3(-s*.77,4.97,0),.09,.1,"dark")
			block(p+Vector3(-s*.73,4.96,0),Vector3(1.59,.12,.17),"METAL1")
			block(p+Vector3(-s*1.52,4.89,0),Vector3(.76,.19,.38),"METAL")
			box(p+Vector3(-s*1.52,4.77,0),Vector3(.67,.07,.29),"cool")
			bulb(p+Vector3(-s*1.52,4.64,0),Color("ffb065"),4.8,7.8)
		for j in range(6):
			var z:=12.7-5.22*j
			var x:=s*(10.3+.75*sin(j*6.11+2.*s))
			if j in [2,3] and s<0.:x-=5.
			if j==2 and s>0.:x+=3.86
			var height:=6.6+fposmod((j*5.+s)*3.67,9.)
			tenement(Vector3(x,0,z),Vector3(4.53,height,5.13),s,j)
		for j in range(4):
			var z:=8.2-j*6.8
			var p:=Vector3(s*6.25,0,z)
			for k in range(4):
				var rubble:=block(p+Vector3(s*(k*.331-.43),.12,sin(k*1.77+j)),Vector3(.84,.24+absf(sin(k))*.24,.62),"CEMENT5",false,.71*k)
				rubble.rotation.x=sin(j*3.1+k*.59)*.47
			if j==2 or j==0:flame(p+Vector3(-s*.28,.14,.4))
	# Looped passage behind a ruined ground floor.
	block(Vector3(-8.98,2.92,-.88),Vector3(4.9,.4,9.8),"CEMENT1",true)
	for z:float in [3.7,-.9,-5.46]:
		block(Vector3(-6.87,1.4,z),Vector3(.7,2.8,.66),"BRICK6" if Doom.ii else "STONE2",true)
		block(Vector3(-6.86,3.54,z),Vector3(.68,1.1,.56),"BRICK6" if Doom.ii else "STONE2")
		if Doom.active:panel(Vector3(-6.49,1.57,z),.62,2.62,"SUPPORT3",.12,PI*.5)
	block(Vector3(-11.82,1.75,-.98),Vector3(.86,3.55,11.6),"GSTVINE2",true)
	if Doom.active:
		panel(Vector3(-11.31,1.57,-1.34),3.12,3.05,"MARBFACE",.36,PI*.5)
		prop(Vector3(-10.28,0,-1.32),"TRED","ABCD",.037,Color("ff561e"))
		for i in range(3):prop(Vector3(-9.+i*.65,0,2.1),"BAR1","AB")
		prop(Vector3(3.21,0,-3.42),"BAR1","AB",.037)
		prop(Vector3(-3.92,0,-5.56),"BAR1","AB",.037)
		prop(Vector3(4.3,0,-8.),"TRE2","A",.048)
		prop(Vector3(-4.33,0,5.65),"TRE1","A",.045)
	# A broken street ends at a sealed warehouse.
	block(Vector3(0,2.88,14.4),Vector3(26,5.8,1.44),"BROWNPIP",true)
	for j in range(3):
		if Doom.active:panel(Vector3(-5.3+j*5.3,2.53,13.61),4.6,4.85,"BIGDOOR1",.13,PI)
	for s:float in [-1.,1.]:
		block(Vector3(s*7.82,2.1,-15),Vector3(11.25,4.2,1.74),"BRICK1" if Doom.ii else "STONE",true)
		for j in range(6):
			var height:=1.52+absf(sin(j*6.87))*(3.46 if s<0. else 2.4)
			var p:=Vector3(s*(4.42+j*1.23),3.9+height*.5,-15.08)
			block(p,Vector3(1.23,height,1.56),"BRICK6" if Doom.ii else "STONE2")
			if j%2==1:box(p+Vector3(0,-.5,.796),Vector3(.86,1.39,.04),"firewall")
		flame(Vector3(s*5.48,4.2,-13.93),.061)
	for i in range(9):
		var p:=Vector3(3.43-i*.91,.026,1.38-i*.46+.23*sin(i*3.42))
		box(p,Vector3(1.31,.014,.21+sin(i*1.41)*.08),"magma",false,-.445+.43*sin(i*3.))
		if i%2==1:box(p+Vector3(.3,0,-.42),Vector3(.12,.012,1.22),"magma",false,-.78)
	bulb(Vector3(-1.73,.46,-1.16),Color("ff4a0d"),3.65,4.8)

func tenement(p:Vector3,v:Vector3,s:float,j:int)->void:
	var tile:String=["BRICK6","BRICK10","CEMENT2","BRICK1","BIGBRIK2","BRICK6"][j] if Doom.ii else ["STONE2","GRAY5","BROWNPIP","GRAY1","STONE","BROWN1"][j]
	block(p+Vector3.UP*v.y*.5,v,tile,true,0.,.032)
	var x:float=p.x-s*(v.x*.5+.02)
	var floors:=floori(v.y/2.5)
	for k in range(floors):
		var y:=1.53+2.5*k
		block(Vector3(x,y-.88,p.z),Vector3(.23,.16,v.z+.05),"METAL")
		for r in range(3):
			var z:=p.z+(r-1)*1.46
			var fire:=posmod(k*7+r*11+int(s)+j*2,9)<3
			var pt:=Vector3(x-s*.02,y,z)
			block(pt,Vector3(.19,1.48,1.1),"SUPPORT3")
			if fire:
				box(pt+Vector3(-s*.102,0,0),Vector3(.034,1.18,.88),"firewall")
			elif Doom.active:
				panel(pt+Vector3(-s*.11,0,0),1.,1.31,"BRWINDOW" if Doom.ii else "MIDGRATE",.13,-s*PI*.5)
			if fire:block(pt+Vector3(-s*.14,0,0),Vector3(.034,1.2,.058),"METAL1")
		if k>0 and Doom.active:
			panel(Vector3(p.x,y,p.z+v.z*.5+.032),3.6,1.92,"BRWINDOW" if Doom.ii else "COMPTALL",.24)
	block(p+Vector3.UP*v.y,Vector3(v.x+.4,.38,v.z+.4),"METAL1")
	if j%2==1:
		block(p+Vector3.UP*(v.y+1.55),Vector3(.13,3.4,.15),"METAL1")
		box(p+Vector3.UP*(v.y+3.26),Vector3(.18,.24,.18),"red")
	if Doom.active and j in [1,4]:
		panel(Vector3(x-s*.22,3.65,p.z),3.25,3.24,"BIGDOOR1" if j==1 else "NUKEPOIS",.3,-s*PI*.5)

func crater()->void:
	# Sundered outer ring, liquid floor and separate bridges.
	for side:float in [-1.,1.]:
		box(Vector3(9.*side,.006,-2.),Vector3(6.,.01,30.),"magma")
		for j in range(4):
			var z:=9.85-j*7.77
			block(Vector3(side*9.24,.029,z),Vector3(6.6,.049,2.38),"MARBLE2")
			var p:=Vector3(side*10.36,0,z)
			block(p+Vector3.UP*.5,Vector3(2.24,1.,2.15),"GSTONE1",true,PI*.25)
			if Doom.active:prop(p+Vector3.UP*1.04,"TGRN","ABCD",.05,Color("53ff88"))
		for j in range(14):
			var z:=13.1-2.27*j
			var height:=1.52+absf(sin(j*.77+side))*(9.6 if j%4 else 3.4)
			var pos:=Vector3(side*(14.54+1.6*cos(j*2.39)),height*.5-1.,z)
			block(pos,Vector3(2.8,height,3.8),"ROCKRED1",false,.16*sin(j*3.1),.063)
			if j%4==0:box(pos+Vector3(-side*1.8,0,0),Vector3(.28,height,1.98),"firewall")
		block(Vector3(side*12.01,.54,-2.),Vector3(.8,1.15,32.),"GSTONE1",true)
		block(Vector3(side*7.1,2.33,-15.27),Vector3(10.24,4.75,2.),"MARBLE2",true)
		box(Vector3(side*7.74,2.14,-14.22),Vector3(4.36,3.44,.14),"firewall")
		for i in range(6):
			block(Vector3(side*(5.68+i*.84),2.,-14.),Vector3(.16,4.08,.18),"METAL1")
		block(Vector3(side*7.11,4.78,-15.31),Vector3(10.45,.42,2.4),"GSTONE1")
		for j in range(4):
			block(Vector3(side*(5.33+1.79*j),5.24,-15.37),Vector3(.82,.93,2.14),"GSTONE1")
		for z in [-9.74,5.74]:
			var p:=Vector3(6.78*side,0,z)
			block(p+Vector3.UP*.3,Vector3(2.3,.61,2.3),"MARBLE3",true,PI*.25)
			block(p+Vector3.UP*3.93,Vector3(1.75,7.,1.72),"GSTONE1",true)
			for y:float in [.58,4.53,6.52,7.36]:
				block(p+Vector3.UP*y,Vector3(2.08,.38,2.06),"METAL")
			pinnacle(p+Vector3.UP*7.45,2.,2.62)
			if Doom.active:
				panel(p+Vector3(0,2.35,.9),1.69,2.93,"GSTSATYR",.24)
				panel(p+Vector3(-side*.91,2.39,0),1.68,3.17,"MARBFAC2",.25,-side*PI*.5)
				prop(p+Vector3(-side*1.71,.05,.22),"TRED","ABCD",.038,Color("ff5217"))
			beam(p+Vector3.UP*6.,p+Vector3(6.76*side,9.24,-.05),.86,1.81,"vein")
			block(p+Vector3(side*6.92,4.6,0),Vector3(1.9,10.05,2.1),"GSTVINE1")
			pinnacle(p+Vector3(side*6.92,9.62,0),1.9,2.64)
		bulb(Vector3(side*6.46,1.3,-1.89),Color("ff3305"),8.3,7.4)
		bulb(Vector3(side*6.49,2.12,-12.97),Color("ff380c"),8.,6.6)
	block(Vector3(0,3.82,14.18),Vector3(25.3,7.64,1.45),"GSTVINE1",true)
	for i in range(-2,3):
		if Doom.active:panel(Vector3(i*4.74,3.44,13.4),4.12,5.67,"MARBFAC3" if i%2 else "MARBFACE",.21,PI)
	# Inlaid pentagram around the approach to the sanctum.
	if Doom.active:slab(Vector3(0,.022,-2.14),Vector3(8.81,.035,8.81),"GATE4",false,0.,0.,.28)
	for i in range(40):
		var angle:=TAU*i/40.
		var p:=Vector3(4.46*sin(angle),.055,4.46*cos(angle)-2.14)
		box(p,Vector3(.72,.021,.132),"magma",false,angle)
		if i%2==0:block(p+Vector3(sin(angle)*.21,0,cos(angle)*.21),Vector3(.24,.02,.22),"METAL",false,angle)

func pinnacle(p:Vector3,w:float,y:float)->void:
	var spire:=CylinderMesh.new()
	spire.radial_segments=4
	spire.rings=1
	spire.top_radius=.047
	spire.bottom_radius=w*.73
	spire.height=y
	var n:=MeshInstance3D.new()
	n.mesh=spire
	n.position=p+Vector3.UP*y*.5
	n.rotation.y=PI*.25
	n.material_override=material("METAL",.045) if Doom.active else mats.dark
	add_child(n)

func build_portal()->void:
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,-15)
	add_child(door)
	if Doom.active:
		slab(Vector3(0,1.89,0),Vector3(4.,3.78,.44),"BIGDOOR7" if not city else "BIGDOOR4",true,0.,0.,.33,door)
	else:box(Vector3(0,1.89,0),Vector3(4.,3.78,.44),"rust",true,0.,door)
	if city:
		station()
		return
	block(Vector3(0,4.16,-15.12),Vector3(6.64,.77,2.45),"METAL",true)
	block(Vector3(0,6.54,-15.87),Vector3(6.36,4.56,2.27),"GSTONE1")
	if Doom.active:
		panel(Vector3(0,6.58,-14.66),4.19,4.19,"MARBFACE" if city else "MARBFAC3",.39)
		panel(Vector3(0,4.17,-13.82),2.16,.52,"EXITSIGN",1.56)
	for s:float in [-1.,1.]:
		var x:=s*3.07
		var height:=8.95 if city else 11.84
		block(Vector3(x,height*.5,-14.64),Vector3(1.91,height,2.25),"GSTONE1",true)
		block(Vector3(x,1.92,-13.43),Vector3(1.79,3.86,.36),"MARBLE1")
		for y:float in [.42,3.87,7.86,height]:
			block(Vector3(x,y,-14.61),Vector3(2.24,.46,2.85),"METAL")
		pinnacle(Vector3(x,height+.23,-14.64),2.25,2.98)
		if Doom.active:
			panel(Vector3(x,2.09,-13.19),1.64,3.02,"GSTLION",.44)
			panel(Vector3(x,5.77,-13.42),1.28,3.18,"SP_HOT1",1.41)
			panel(Vector3(s*2.04,1.93,-13.97),.24,3.7,"DOORRED2",.88)
			prop(Vector3(x,.0,-12.13),"TRED" if city else "TGRN","ABCD",.034,Color("ff6923") if city else Color("57ff97"))
		for i in range(4):
			var p:=Vector3(s*(2.37-i*.59),8.82+i*.46,-15.66)
			block(p,Vector3(1.2,.96,2.38),"GSTVINE2")
		bulb(Vector3(s*1.48,5.59,-12.23),Color("ff6c29"),7.51,7.46)
		if not city:
			block(Vector3(s*2.9,9.2,-13.34),Vector3(.32,1.67,.42),"METAL1")
			box(Vector3(s*2.9,9.2,-13.09),Vector3(.12,1.34,.08),"lava")
	if Doom.active:prop(Vector3(0,10.72,-15.05),"FSKU","ABC",.061,Color("ff3818"))
	bulb(Vector3(0,2.18,-16.71),Color("ff7722"),10.,5.42)

func build_walks()->void:
	if not city:return
	ramp(7.7,7.38,.88)
	block(Vector3(7.7,2.19,-1.92),Vector3(3.14,.34,5.64),"CEMENT2",true)
	for z in [.49,-4.41]:
		block(Vector3(7.77,1.04,z),Vector3(.68,2.12,.64),"SUPPORT3",true)
	if Doom.active:
		prop(Vector3(7.5,2.38,-3.3),"TBLU","ABCD",.033,Color("438fff"))
		for j in range(4):prop(Vector3(-5.46,.0,-6.2-j*.85),"CAND","A",.039)
		prop(Vector3(4.94,.0,2.19),"POL1","A",.034)
		prop(Vector3(-6.07,.0,9.61),"POL2","A",.034)

func build_machines()->void:
	build_motes()
	if city:
		for j in range(4):
			var x:float=[-3.85,4.12,5.71,-4.46][j]
			var z:float=[1.43,-7.75,9.94,-8.01][j]
			var p:=Vector3(x,.0,z)
			block(p+Vector3.UP*.6,Vector3(1.39,1.2,1.35),"CRATE1" if j%2 else "CRATE2",true,.28*j,0.)
			if j==1 or j==3:flame(p+Vector3(.31,1.2,0),.035)
	else:
		for s:float in [-1.,1.]:
			if Doom.active:
				prop(Vector3(s*4.52,0,7.62),"POL3","AB",.041)
				prop(Vector3(s*4.33,0,-4.01),"CBRA","A",.042,Color("ff9f3f"))
				prop(Vector3(s*3.8,0,10.42),"FCAN","ABC",.043,Color("ff6022"))

func build_lighting()->void:
	warm_light=spot(Color("ffd69a"),43. if city else 53.,true)
	warm_light.position=Vector3(-4.33,6.61,4.3)
	warm_light.look_at(Vector3(-.25,.25,-2.41))
	lamp_head=fixture_for(warm_light,"hot")
	opposite_light=spot(Color("72badd"),39.,true)
	opposite_light.position=Vector3(5.1,5.6,-7.3)
	opposite_light.look_at(Vector3(1.,.0,1.8))
	cool_head=fixture_for(opposite_light,"cool")
	cool_head.hide()
	lamp_head.hide()

func build_contrast_accents()->void:
	super_build_pool()
	get_node("StegLeuchte").hide()
	pool.light_color=Color("f84d1d")
	pool.light_energy=58.

func apply_contrast()->void:
	super()
	room_env.ambient_light_color=Color("b1aac2") if city else Color("bb8a77")
	room_env.ambient_light_energy=.39 if city else .36
	ambient_fill.light_color=Color("ff9f67")
	ambient_fill.light_energy=.33
	ambient_fill.rotation_degrees=Vector3(-27,-43,0)
	room_env.fog_light_color=Color("fe6e2d") if city else Color("ff3622")
	room_env.fog_density=.0062 if city else .0067
	room_env.fog_light_energy=.17
	room_env.tonemap_exposure=1.21
	if not is_compat:
		room_env.volumetric_fog_density=.0031
		room_env.glow_intensity=.81

func animate(dt:float)->void:
	super(dt)
	for i in range(fires.size()):fires[i].light_energy=5.8+.9*sin(age*12.1+i)+.5*sin(age*26.2-i*.47)

func station()->void:
	# Battered UAC checkpoint in front of the burning skyline.
	block(Vector3(0,4.34,-15.08),Vector3(10.24,1.22,2.85),"CEMENT2",true)
	block(Vector3(0,5.06,-15.08),Vector3(10.56,.24,3.21),"METAL1")
	block(Vector3(0,3.79,-13.56),Vector3(10.6,.19,.23),"METAL1")
	for s:float in [-1.,1.]:
		block(Vector3(2.42*s,1.88,-14.47),Vector3(.88,3.82,1.81),"SUPPORT3",true)
		block(Vector3(3.73*s,1.88,-14.76),Vector3(1.75,3.82,1.41),"STONE2",true)
		block(Vector3(5.14*s,3.05,-14.68),Vector3(.45,6.11,1.42),"METAL1",true)
		if Doom.active:
			panel(Vector3(2.44*s,1.91,-13.53),.88,3.68,"DOORRED2",.66)
			panel(Vector3(3.78*s,1.91,-14.),1.81,3.68,"COMPTALL",.34)
			panel(Vector3(3.03*s,4.34,-13.59),2.87,.72,"LITE3",1.24)
			prop(Vector3(2.96*s,.0,-12.24),"TRED","ABCD",.037,Color("ff513a"))
		indicators.append(box(Vector3(s*2.08,1.88,-13.39),Vector3(.12,3.56,.11),"red"))
		bulb(Vector3(s*2.07,2.05,-12.92),Color("ff3912"),5.9,5.12)
	# Collapsed rooftop beacon with a little breathing room for the skyline.
	block(Vector3(-3.24,6.67,-15.46),Vector3(3.51,3.16,2.17),"BRICK12" if Doom.ii else "STONE2")
	if Doom.active:
		panel(Vector3(-3.24,6.66,-14.32),3.21,2.98,"BIGDOOR1",.29)
		panel(Vector3(0,4.35,-13.54),2.91,.73,"EXITSIGN",1.22)
		panel(Vector3(-6.48,1.95,-14.05),2.8,3.61,"MARBFACE",.36)
		panel(Vector3(6.48,1.95,-14.05),2.8,3.61,"SKINFACE",.3)
	for j in range(3):
		var n:=block(Vector3(2.4+.65*j,5.84,-15.13),Vector3(.138,2.57+j*.32,.26),"METAL")
		n.rotation.z=-.42
	flame(Vector3(.75,5.26,-14.57),.048)
	bulb(Vector3(0,2.18,-16.71),Color("ff7722"),10.,5.42)

func unlock_station()->void:
	for n in indicators:n.material_override=mats["cool"]
