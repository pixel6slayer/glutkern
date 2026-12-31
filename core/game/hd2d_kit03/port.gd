extends RefCounted
## Harbor silhouettes, bolted panels and relief. Pivot and dimensions in metres.
## A Press can combine multiple assemblies into the same opaque batches.
var pen:RefCounted
const UP=Vector3.UP
const SIDE=Vector3.RIGHT
const FACE=Vector3.BACK
const TIRE:=Basis(Vector3.FORWARD,PI*.5)

func _init(p:RefCounted)->void:pen=p

func stamp(at:Vector3,w:float,h:float,d:float,ink:String)->void:
	pen.press(at,Vector3(w,h,d),ink)

func placard(at:Vector3,size:float,key:String,yaw:=0.)->void:
	var frame:=Basis(UP,yaw)
	pen.press(at,Vector3(size+.16,size+.17,.16),"tar",frame)
	pen.lid(at+frame.z*.093,size,size,key,yaw,.056)
	pen.press(at+frame.y*(size*.5+.105)+frame.z*.06,Vector3(size+.23,.09,.38),"cast_flange",frame)

func pumper(p:Vector3,low_bed:=false)->void:
	# Two chassis colliders are owned by the caller. Low stepped hood allows
	# a cut across the lane and exposes a silhouette above the vehicle.
	stamp(p+UP*.44,2.1,.52,4.96,"tar")
	stamp(p+UP*.89,2.09,.47,4.97,"oxide")
	stamp(p+UP*(1.096 if low_bed else 1.14),2.13,.09,4.98,"edge")
	stamp(p+UP*1.81+FACE*1.33,2.1,.14,2.02,"oxide")
	stamp(p+UP*1.59+FACE*1.33,2.08,.38,1.98,"observation_panel")
	stamp(p+UP*1.81+FACE*1.03,1.24,.32,.44,"tar")
	stamp(p+UP*1.93+FACE*1.04,1.09,.12,.48,"lamp5")
	stamp(p+UP*.36+FACE*2.52,2.16,.22,.21,"cast_flange")
	stamp(p+UP*.85+FACE*2.515,1.06,.53,.105,"coil_bank")
	for z in [-1.72,-.92]:
		pen.press(p+UP*1.01+FACE*z,Vector3(.4,1.84,.4),"fire_main",TIRE,false,true)
	for x in [-1,1]:
		stamp(p+Vector3(x*(.941 if low_bed else .994),1.49,2.28),.125,.57,.13,"oxide")
		stamp(p+Vector3(x*(.936 if low_bed else .97),1.47,.40),.15,.62,.23,"oxide")
		stamp(p+Vector3(x*.757,.87,2.53),.29,.21,.08,"lamp5")
		stamp(p+Vector3(x*.741,.77,-2.5),.39,.14,.08,"oxide")
		stamp(p+Vector3(x*(1.015 if low_bed else 1.07),1.25,1.32),.044,.4,1.56,"oxide")
		stamp(p+Vector3(x*(1.027 if low_bed else 1.08),1.26,1.03),.05,.08,.23,"chalk")
		pen.lid(p+Vector3(x*1.074,.796 if low_bed else 1.27,-1.45),.84,.64 if low_bed else .72,"dual_meter",x*PI*.5)
		for z in [-1.46,1.53]:
			for spec in [[.94,1.02,"tar"],[.59,1.152,"service_panels"],[.32,1.196,"cast_flange"]]:
				pen.press(p+Vector3(x*spec[1],.46,z),Vector3(spec[0],.28,spec[0]),spec[2],TIRE,false,true)

func relay(p:Vector3,yaw:=0.)->void:
	var t:=Basis(UP,yaw)
	pen.press(p+UP*1.46,Vector3(2.42,2.88,.5),"pressure_bulkhead",t)
	pen.press(p+UP*.64+t.z*.28,Vector3(2.23,1.04,.15),"coil_bank",t)
	for x in [-.58,.58]:
		pen.lid(p+t.x*x+UP*1.92+t.z*.299,1.04,1.15,"dual_meter" if x<0 else "extractor",yaw,.14)
	pen.press(p+UP*2.78+t.z*.33,Vector3(1.62,.08,.1),"lamp5",t)
	for x in [-1.06,1.06]:
		pen.press(p+t.x*x+UP*3.47,Vector3(.19,1.23,.16),"fire_main",t)

func truss(a:Vector3,b:Vector3,height:float,n:int,ink:="oxide")->void:
	for h in [0.,height]:pen.bar(a+UP*h,b+UP*h,.24,ink)
	for i in n:
		var low:Vector3=a.lerp(b,i/float(n))
		var high:Vector3=a.lerp(b,(i+1)/float(n))
		pen.bar(low+UP*height*(i%2),high+UP*height*((i+1)%2),.12,ink)
		pen.bar(low,low+UP*height,.09,"tar")
	pen.bar(b,b+UP*height,.12,ink)

func cable(a:Vector3,b:Vector3,sag:float,width:=.05)->void:
	var last:=a
	for i in range(1,11):
		var t:=i*.1
		var point:=a.lerp(b,t)-UP*(4.*sag*t*(1.-t))
		pen.bar(last,point,width,"tar")
		last=point

func derrick(p:Vector3)->void:
	# Shoreside lattice tower with counterweight, trolley and empty slings.
	for x in [-1,1]:
		for z in [-1,1]:stamp(p+Vector3(x,12.5,z),.38,25.,.38,"oxide")
	for i in 9:
		var y:=2.6*i
		pen.bar(p+Vector3(-1,y,1),p+Vector3(1,y+2.6,1),.26,"oxide")
		pen.bar(p+Vector3(1,y,1),p+Vector3(-1,y+2.6,1),.26,"oxide")
		stamp(p+UP*y,2.4,.15,2.4,"tar")
	stamp(p+UP*24.,4.,2.,3.2,"edge")
	stamp(p+UP*24.+FACE*1.65,3.,1.,.2,"dock_glass")
	truss(p+Vector3(-9,25,0),p+Vector3(25,25,0),1.9,14,"edge")
	pen.bar(p-SIDE*1.7+UP*26.,p+UP*32.,.37,"oxide")
	pen.bar(p+SIDE*1.7+UP*26.,p+UP*32.,.37,"oxide")
	for x in [-8.,13.,24.]:pen.bar(p+UP*32.,p+SIDE*x+UP*26.9,.12,"tar")
	stamp(p+UP*32.,.55,.65,.55,"lamp5")
	stamp(p+Vector3(-7.,24,0),3.2,3.8,2.2,"freight_fins")
	for x in [18.,19.]:stamp(p+Vector3(x,22.,0),.08,6.,.08,"tar")
	stamp(p+Vector3(18.5,19.,0),1.8,.74,1.3,"edge")
	for x in [-1,1]:pen.bar(p+Vector3(18.5,18.86,0),p+Vector3(18.5+x*2.,16.,0),.12,"tar")
	stamp(p+Vector3(18.5,15.,0),4.6,2.,2.2,"freight_fins")

func stop_line(q:Vector3,angle:float,tone:String)->void:
	var rot:=Basis(UP,angle)
	pen.press(q,Vector3(.22,.012,1.85),tone,rot)
	for s in [-1,1]:
		pen.bar(q-rot.z*1.08,q-rot.z*.35+rot.x*.54*s,.19,tone,.012)

func gantry(p:Vector3,half:float,top:float,frequency:int)->void:
	for j in [-1,1]:
		stamp(p+Vector3(j*half,top*.5,0),.47,top,.54,"service_panels")
		stamp(p+Vector3(j*half,.9,0),.50,1.8,.58,"caution_band")
		pen.bar(p+Vector3(j*half,top-1.6,0),p+Vector3(j*(half-1.6),top,0),.23,"cast_flange")
	truss(p-SIDE*half+UP*top,p+SIDE*half+UP*top,1.57,frequency)

func wreck(p:Vector3)->void:
	# Battered electric saloon, nose towards -X. The passenger cell and
	# crumple zones have separate collision envelopes in the room.
	stamp(p+UP*.30,4.14,.32,1.66,"tar")
	stamp(p+UP*.662,4.17,.43,1.69,"oxide")
	stamp(p+Vector3(.16,1.077,0),2.18,.43,1.61,"dock_glass")
	stamp(p+Vector3(.16,1.35,0),2.26,.14,1.68,"oxide")
	pen.press(p+Vector3(-1.3,1.079,0),Vector3(.88,.09,1.6),"observation_panel",Basis(FACE,.59))
	pen.press(p+Vector3(1.48,1.073,0),Vector3(.73,.09,1.58),"observation_panel",Basis(FACE,-.78))
	for s in [-1,1]:
		stamp(p+Vector3(.02,1.1,s*.822),.15,.42,.074,"tar")
		for x in [-1.33,1.49]:
			pen.bar(p+Vector3(x-.36*signf(x),1.33,s*.798),p+Vector3(x+.27*signf(x),.87,s*.798),.095,"oxide")
			pen.press(p+Vector3(x,.347,s*.829),Vector3(.69,.17,.69),"tar",Basis(SIDE,PI*.5),false,true)
			pen.press(p+Vector3(x,.347,s*.928),Vector3(.37,.042,.37),"cast_flange",Basis(SIDE,PI*.5),false,true)
		stamp(p+Vector3(-2.093,.70,s*.59),.095,.197,.33,"chalk" if s<0 else "tar")
		stamp(p+Vector3(-.2,.794,s*.858),.18,.051,.035,"cast_flange")
		stamp(p+Vector3(.43,.664,s*.85),1.53,.084,.032,"chalk")
	stamp(p+Vector3(-2.09,.61,0),.093,.33,.79,"coil_bank")
	pen.press(p+Vector3(-2.099,.28,0),Vector3(.165,.16,1.66),"cast_flange",Basis(SIDE,.085))
	for i in 3:
		pen.press(p+Vector3(-1.73+.082*i,.89,.34),Vector3(.046,.027,.41),"tar",Basis(UP,.39))
