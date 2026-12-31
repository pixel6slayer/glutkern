extends "res://sectors.gd"
## Playable rebuild of the two supplied blockouts. West and east spines are
## continuous slopes. The offset central landings are optional shortcuts.
const R=preload("res://arena.gd")
var signal_map:bool
var height:float
var width:float
var depth:float
var focus_point:Vector3
var beacon:Node3D
func _init(stage:int)->void:
	signal_map=stage==7
	super(3 if signal_map else 2)
	height=9. if signal_map else 6.
	width=24. if signal_map else 21.
	depth=30. if signal_map else 24.
	focus_point=Vector3(-5,0,-22.3) if signal_map else Vector3(0,0,-14.5)

func build_shell()->void:
	mat("lava",tint,"",tint,2.4)
	mat("rim",trim_color,"",trim_color,2.65)
	mat("signal",Color("58e8ff"),"",Color("22d7ff"),3.2)
	mat("alarm",Color("fa6922"),"",Color("ff4009"),3.2)
	mat("slate",Color("9fb5bb"),"dark")
	mat("vein",Color("ad7763"),"rust")
	mat("pump_race",trim_color,"",trim_color,2.7)
	mat("pump_rebar",Color("676e73"),"dark")
	mat("pump_bone",Color("98a6bb"),"walk")
	mat("pump_chip",Color("b38a69"),"rust")
	slab(Vector3(0,-.31,0),Vector3(width*2.,.62,depth*2.),"FLAT5_4" if signal_map else "RROCK03",true,0.,.042)
	var skin:="CEMENT2" if signal_map else "GSTONE1"
	for side:float in [-1.,1.]:
		slab(Vector3(side*(width+.46),3.01,0),Vector3(.92,6.1,depth*2.),skin,true)
		slab(Vector3(0,3.01,side*(depth+.46)),Vector3(width*2.,6.1,.92),skin,true)
		for j in 11:
			var z:=lerpf(-depth+1.,depth-1.,j*.1)
			var ht:=9.+fposmod(5.*j+side*2.,8.)
			var x:=side*(width+1.6)
			slab(Vector3(x,ht*.5,z),Vector3(3.2,ht,2.81),"METAL1" if signal_map else "MARBLE2")
			box(Vector3(x-side*1.63,ht*.53,z),Vector3(.16,ht*.87,.35),"signal" if signal_map else "alarm")
			for n in 3:
				box(Vector3(x-side*1.61,ht-1.-n*.35,z),Vector3(.11,.16,2.6),"cool" if signal_map else "hot")
			if j%2==0:
				bulb(Vector3(x-side*2.5,5.,z),tint,9.,12.)
				prop(Vector3(side*(width-1.11),0,z),"TBLU" if signal_map else "TRED","ABCD",.047)
		for j in 18:
			box(Vector3(side*(width*.5-.85),.015,depth-2.-j*(depth*2.-4.)/17.),Vector3(.11,.022,1.52),"hot" if not signal_map else "cool")
		for j in 5:
			var anchor:=Vector3(side*(width-1.),12.+j%3,-depth+6.+j*9.)
			beam(anchor,anchor+Vector3(side*6.,8.,-2.),.38,.29,"rust")
			if j<4:beam(anchor,anchor+Vector3(0.,.55,9.),.091,.10,"ink")
	for i in 12:
		var p:=Vector3(-width+1.+i*(2.*width-2.)/11.,0.,-depth-4.)
		var ht:=10.+fposmod(i*7.8,12.)
		slab(p+Vector3.UP*ht*.5,Vector3(3.6,ht,4.7),skin)
		for q in 3:box(p+Vector3(.51,ht-1.-q*.48,2.39),Vector3(1.72,.2,.11),"alarm" if q==0 else "hot")
	for j in 21:
		var z:=depth-3.-j*(depth-.6)/13.
		for s:float in [-1.,1.]:
			box(Vector3(s*2.53,.014,z),Vector3(.089,.019,1.66),"trim")
		if j%3==0:
			for s:float in [-1.,1.]:box(Vector3(s*.36,.026,z),Vector3(.84,.018,.13),"rim",false,-.52*s)

func build_portal()->void:
	var z:float=-depth+2.9
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,z)
	add_child(door)
	slab(Vector3(0,height+2.,0),Vector3(4.65,4.,.35),"BIGDOOR4" if signal_map else "BIGDOOR7",true,0.,.034,.55,door)
	for s:float in [-1.,1.]:
		slab(Vector3(s*3.,height+2.5,z),Vector3(1.4,5.,1.64),"SUPPORT3",true)
		box(Vector3(s*2.4,height+2.19,z+.91),Vector3(.15,4.4,.15),"signal")
		box(Vector3(s*6.8,height+1.7,z-.38),Vector3(6.,3.4,.67),"wall",true)
		for j in 3:box(Vector3(s*(4.7+j*.84),height+2.,z),Vector3(.37,2.,.11),"signal",false,s*.39)
	slab(Vector3(0,height+4.9,z),Vector3(7.4,1.78,1.78),"METAL1",true)
	panel(Vector3(0,height+4.93,z+.94),3.28,1.22,"EXITSIGN",1.3)
	bulb(Vector3(0,height+3.36,z+2.),Color("68f5ff"),20.,10.)

func build_walks()->void:
	if not signal_map:
		for s:float in [-1.,1.]:
			var x:=15. if s>0 else -13.75
			R.slope(self,x,18.,.95,0.,3.,7.)
			R.deck(self,x,3.,-5.19,7.,12.34)
			R.slope(self,x,-11.31,-19.05,3.,6.,7.)
		R.deck(self,0.,6.,-21.5,37.,5.)
		R.deck(self,4.25,3.,-8.,14.5,4.)
		R.deck(self,-3.75,3.,4.,9.,6.)
		R.deck(self,-7.55,1.31,9.12,3.55,3.29)
	else:
		for x:float in [-18.,15.]:
			var edge:=-.5 if x<0. else -1.5
			var end:=-17.5 if x<0. else -12.5
			var w:=7. if x<0. else 12.
			R.slope(self,x,19.5,edge,0.,5.,w)
			R.deck(self,x,5.,(edge+end)*.5,w,edge-end+.12)
			R.slope(self,x,end,-24.57,5.,9.,w)
		R.deck(self,0.,9.,-27.25,43.,5.5)
		R.deck(self,-4.2,5.,-7.,10.6,5.)
		R.deck(self,4.8,3.67,-1.5,4.6,3.6)
		R.deck(self,3.41,1.7,3.21,4.89,3.2)
	for x:float in [-1.,1.]:
		for z:float in [-8.,-2.]:
			box(Vector3(x*(18. if signal_map else 14.5),height*.248,z),Vector3(.72,height*.5,.68),"rust",true)
			box(Vector3(x*(18. if signal_map else 14.5),height*.26,z+.36),Vector3(.18,height*.43,.08),"cool")
		for j in 4:
			var z:float=-depth+1.
			slab(Vector3(x*(3.+j*4.9),height*.48,z),Vector3(1.65,height,2.),"SUPPORT3",true)

func cover_unit(x:float,z:float,w:float,ht:float,d:float)->void:
	slab(Vector3(x,ht*.5,z),Vector3(w,ht,d),"CRATE1" if signal_map else "METAL1",true)
	box(Vector3(x,ht,z),Vector3(w+.03,.07,d+.03),"trim")
	for s:float in [-1.,1.]:
		box(Vector3(x+s*(w*.5-.2),ht*.56,z+d*.5+.03),Vector3(.14,ht*.63,.058),"hot" if x<0. else "cool")

func build_machines()->void:
	for x:float in [-1.,1.]:
		cover_unit(x*6.4,10.6+x*2.3,3.15,2.12 if x>0 else 1.64,2.)
		cover_unit(x*7.3,-12.15+x*1.63,3.3,2.8,2.1)
		cover_unit(x*(12. if signal_map else 9.32),2.72*x,1.68,1.64,3.1)
	beacon=Node3D.new()
	add_child(beacon)
	beacon.position=focus_point
	if signal_map:
		for s:float in [-1.,1.]:
			for k:float in [-1.,1.]:
				var foot:=focus_point+Vector3(s*2.,0,k*2.)
				beam(foot,focus_point+Vector3(s*.38,19.,k*.38),.3,.3,"trim")
				beam(foot+Vector3.UP*5.,foot+Vector3(s*5.,6.,13.),.081,.081,"dark")
		for j in 8:
			box(focus_point+Vector3.UP*(2.+j*2.26),Vector3(4.-j*.38,.24,4.-j*.38),"cool" if j%2 else "dark")
		for j in 3:
			var t:=TorusMesh.new()
			t.inner_radius=2.21+j*.53
			t.outer_radius=t.inner_radius+.14
			t.ring_segments=6
			t.rings=46
			var ring:=MeshInstance3D.new()
			ring.mesh=t
			ring.material_override=mats.signal
			beacon.add_child(ring)
			ring.position.y=13.+j*1.23
			ring.rotation.z=.33*(j-1)
		box(focus_point+Vector3.UP*10.,Vector3(1.63,20.,1.63),"dark",true)
		box(focus_point+Vector3.UP*21.,Vector3(.23,6.,.23),"signal")
	else:
		cylinder(focus_point+Vector3.UP*5.2,2.42,2.42,10.4,"dark",true)
		for j in 14:
			var t:=TAU*j/14.
			var rad:=Vector3(sin(t),0,cos(t))
			box(focus_point+rad*2.47+Vector3.UP*5.8,Vector3(.72,7.63,.19),"alarm",false,t)
			box(focus_point+rad*2.64+Vector3.UP*5.8,Vector3(.15,10.6,.24),"rust",false,t)
		for j in 4:cylinder(focus_point+Vector3.UP*(1.9+j*2.72),2.82,2.82,.38,"trim")
		for s:float in [-1.,1.]:
			pipe(focus_point+Vector3(s*2.,6.,0),focus_point+Vector3(s*11.,6.,0),.34,"rust")
			for j in 5:
				var p:=Vector3(s*3.54,.02,-3.54+j*1.78)
				box(p,Vector3(1.08,.03,1.55),"alarm")
				for k in 6:box(p+Vector3(0,.03,.24*k-.6),Vector3(1.1,.058,.097),"ink")
		for n in 5:prop(focus_point+Vector3(n*.64-1.28,10.41,0),"TRED","ABCD",.084)
	bulb(focus_point+Vector3.UP*11.,tint,44.,15.)

func build_lighting()->void:
	super()
	for s:float in [-1.,1.]:
		for z:float in [-16.,-5.,7.,17.]:
			var x:float=s*(16. if signal_map else 14.)
			bulb(Vector3(x,8.6,z),Color("7edaff") if signal_map else Color("ffaa63"),18.,13.4)
	warm_light.position=Vector3(-4.4,9.,12.)
	warm_light.spot_range=36.
	warm_light.look_at(Vector3(0,0,-2.))
	lamp_head.position=warm_light.position

func detail_pass()->void:
	# Lamps and braces outline the start of each of the two continuous routes.
	var paint:="signal" if signal_map else "alarm"
	for s:float in [-1.,1.]:
		var x:float=15. if s>0 else (-18. if signal_map else -13.75)
		var z0:float=19.5 if signal_map else 18.
		for j in 3:
			for dir:float in [-1.,1.]:
				box(Vector3(x+dir*.54,.037,z0+.89+j*.61),Vector3(1.23,.045,.16),"signal",false,-dir*.41)
		for j in 6:
			var z:=depth-3.-j*(depth*2.-6.)*.2
			var col:=Vector3(s*(width-.19),4.,z)
			slab(col,Vector3(.51,8.,1.55),"SUPPORT3")
			slab(col+Vector3(-s*.36,-.87,0.),Vector3(.28,3.8,1.7),"COMPBLUE" if signal_map else "SKINFACE")
			box(col+Vector3(-s*.36,3.82,0),Vector3(.42,.27,2.),paint)
			beam(col+Vector3(0,4.,0),col+Vector3(-s*1.56,5.12,0),.32,.37,"rust")
		for z:float in [-16.,-4.,10.,19.]:
			var p:=Vector3(s*(width-1.6),9.2,z)
			beam(p,p+Vector3(s*2.7,1.,0),.46,.45,"trim")
			box(p,Vector3(.6,.21,2.24),paint)
		for j in 3:
			var step:=Vector3(s*2.5,.032,depth-4.-j*4.)
			slab(step,Vector3(.29,.037,3.06),"STEP1")
		for j in 4:
			var pos:=Vector3(s*(7.8+j*3.89),height+.025,-depth+3.1)
			box(pos,Vector3(1.94,.04,.16),"signal")
			for sign_z:float in [-1.,1.]:
				box(pos+Vector3(-s*.68,.016,sign_z*.31),Vector3(.91,.047,.13),"white",false,-sign_z*s*.69)
		for j in 3:
			var pos:=Vector3(s*(width*.31+1.91*j),.02,depth-1.)
			slab(pos+Vector3.UP*2.,Vector3(1.89,4.,.23),"TEKWALL4" if signal_map else "GSTONE1")
			box(pos+Vector3(0,3.85,-.13),Vector3(1.62,.11,.07),paint)
		if signal_map:
			for wire in 4:
				var p:=Vector3(s*width,9.1+wire*.25,-13.7)
				beam(p,focus_point+Vector3.UP*(15.6+wire*.16),.057,.069,"ink")
		else:
			prop(Vector3(3.21*s,height,-depth+4.),"TRED","ABCD",.058)
			pipe(Vector3(s*width,4.,-depth),Vector3(s*width,4.,depth),.25,"rust")
	for z:float in [-3.1,7.6,16.7]:
		for s:float in [-1.,1.]:
			var p:=Vector3(s*(width-3.),11.,z)
			beam(p,p+Vector3(s*4.,2.,0),.5,.4,"dark")
			slab(p+Vector3(s*.36,-1.,0),Vector3(1.,2.,1.),"METAL1")
			box(p+Vector3(s*.36,-2.,0),Vector3(.77,.1,.77),paint)
	for j in 3:
		slab(Vector3(0,height+5.33+j*.47,-depth+2.39),Vector3(10.-j*2.,.29,.87),"METAL1")
	box(Vector3(0,height+6.85,-depth+2.39),Vector3(5.,.13,.77),"signal")

func animate(dt:float)->void:
	age+=dt
	beacon.rotation.y+=dt*.41
