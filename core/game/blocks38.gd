extends "res://city37.gd"
## Street kit. Every footprint is a union of lots. Only exposed edges get
## walls, so re-entrant corners are physical, with no hidden rectangular room.
var plant:=preload("res://machinery38.gd").new()
var lots:Array[Rect2]=[]
var faces:Array=[]
var puddles:Array=[]
var district:=0
var lamps:Array[Vector3]=[]
var skyline_y:=0.
var combat_rails:Array=[]
var focus:=Color.WHITE
const CLADDING=[["BRICK12","CEMENT2","MODWALL1"],["METAL5","BRICK6","PIPE2"],["STUCCO1","BIGBRIK2","PANEL6"],["TEKGREN2","MODWALL4","CEMENT7"],["SPACEW3","TEKLITE","CEMENT4"],["PIPEWAL1","CEMENT5","STONE3"],["BROWNPIP","TEKBRON1","METAL7"]]
const SHOPFRONT=["COMPSTA1","BIGDOOR1","PANBOOK","COMPTALL","LITEBLU4","PIPE4","PIPES"]
func _init(which:int)->void:
	super(0)
	index=which
	district=which/3
func v(x:float,z:float,y:=0.)->Vector3:return Vector3(x,y,z)
func skin(i:int)->String:return CLADDING[district][posmod(i,3)] if Doom.ii else "STONE2"
func lots_build(data:Array)->void:
	var xs:Array=[]
	var zs:Array=[]
	for b in data:
		lots.append(Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1]))
		for x in [b[0],b[2]]:
			if x not in xs:xs.append(x)
		for z in [b[1],b[3]]:
			if z not in zs:zs.append(z)
	xs.sort()
	zs.sort()
	for i in xs.size()-1:
		for j in zs.size()-1:
			var w:float=xs[i+1]-xs[i]
			var d:float=zs[j+1]-zs[j]
			var at:=v(xs[i]+w*.5,zs[j]+d*.5)
			if not within(at):continue
			block(at-Vector3.UP*.45,Vector3(w,.9,d),"FLOOR4_8" if district in [1,3,4,6] else "FLAT5_4",true,0.,.05)
			puddles.append([at,w,d])
			for dir:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				var edge:=at+dir*Vector3(w,0,d)*.5
				if not within(edge+dir*.2):front(edge,-dir,d if dir.x!=0 else w)
func within(p:Vector3)->bool:
	for r in lots:
		if r.has_point(Vector2(p.x,p.z)):return true
	return false
func front(p:Vector3,n:Vector3,span:float)->void:
	var right:=Vector3.UP.cross(n)
	var yaw:=atan2(n.x,n.z)
	var count:=maxi(1,roundi(span/9.))
	var w:=span/count
	for j in count:
		var b:=p+right*(w*(j+.5)-span*.5)
		var k:=posmod(faces.size()*11+index*3,17)
		var height:=10.+k*.52
		if district==3:height+=14.
		if index==16:height=13.
		block(b-n*1.6+Vector3.UP*(height*.5-.5),Vector3(w,height+1.,3.2),skin(k),true,yaw,.044)
		faces.append([b,n,w,height])
		if Doom.active and w>3.:
			panel(b+n*.04+Vector3.UP*2.,minf(w*.83,6.),3.81,SHOPFRONT[district] if k%3 else "BIGDOOR2",.15,yaw)
			if k%4==0:panel(b+n*.07+Vector3.UP*4.32,w*.82,.52,"LITE3" if k%8 else "LITEBLU4",.9,yaw)
func road(x:float,z:float,w:float,d:float)->void:
	var p:=v(x,z,.009)
	block(p,Vector3(w,.016,d),"RROCK03",false,0.,.05)
	var size:=maxf(w,d)
	var yaw:=PI*.5 if w>d else 0.
	for j in int(size/3.):
		box(p+Vector3(0,.026,1.5+j*3.-size*.5).rotated(Vector3.UP,yaw),Vector3(.14,.02,1.7),"lane",false,yaw)
	for side:float in [-1.,1.]:
		box(p+Vector3(side*(minf(w,d)*.5-.14),.018,0).rotated(Vector3.UP,yaw),Vector3(.12,.014,size),"lane",false,yaw)
func deck(x:float,z:float,h:float,w:float,d:float,k:="CEMENT2",deep:=.54)->void:
	var pt:=v(x,z,h)
	block(pt-Vector3.UP*deep*.5,Vector3(w,deep,d),k,true,0.,.044)
	for s:float in [-1.,1.]:
		box(pt+Vector3(0,-.17,s*d*.5),Vector3(w,.082,.062),"cool")
func slope(from:Vector3,to:Vector3,w:=4.,steps:=false)->void:
	var delta:=to-from
	var along:=delta.normalized()
	var across:=Vector3.UP.cross(along).normalized()
	var basis3:=Basis(across,along.cross(across),along)
	var mid:=from.lerp(to,.5)
	var mesh:=box(mid-basis3.y*.14,Vector3(w,.28,delta.length()+.07),"walk",true)
	mesh.basis=basis3
	for s:float in [-1.,1.]:
		box(mid+across*s*(w*.5-.12)+basis3.y*.05,Vector3(.13,.1,delta.length()),"cool").basis=basis3
	if steps:
		var count:=int(delta.length()/.46)
		for j in count:box(from.lerp(to,(j+.5)/count),Vector3(w-.4,.088,.14),"trim").basis=basis3
	access.append([from,to])
func overpass(x:float,z:float,y:float,w:float,d:float)->void:
	deck(x,z,y,w,d,"CEMENT5",.65)
	for s:float in [-1.,1.]:
		var p:=v(x+w*.33*s if w>d else x,z if w>d else z+d*.33*s)
		block(p+Vector3.UP*(y*.5),Vector3(1.34,y,1.34),"CEMENT7",true)
		box(p+Vector3.UP*(y-.88),Vector3(2.26,.55,2.26),"rust")
		box(v(x,z,y+.02)+Vector3(0,0,s*(d*.5-.17)),Vector3(w,.04,.16),"lane")
func local_frame(at:Vector3,yaw:float)->Node3D:
	var root:=Node3D.new()
	add_child(root)
	root.position=at
	root.rotation.y=yaw
	return root
func car(x:float,z:float,yaw:=0.)->void:
	var root:=local_frame(v(x,z),yaw)
	box(Vector3.UP*.71,Vector3(2.2,1.3,4.52),"rust",true,0.,root)
	box(Vector3(0,1.57,.14),Vector3(1.93,.63,2.44),"ink",true,0.,root)
	box(Vector3(.16,1.94,.18),Vector3(2.1,.12,2.65),"trim",false,.13,root)
	for s:float in [-1.,1.]:
		box(Vector3(.74*s,.86,2.28),Vector3(.52,.25,.07),"hot",false,0.,root)
		for f:float in [-1.,1.]:box(Vector3(1.1*s,.39,1.34*f),Vector3(.29,.76,.81),"ink",false,0.,root)
	flame(v(x,z-1.6,1.39),.035,false)
func cabin(x:float,z:float,across:bool,air:=false,y:=0.,length:=14.)->void:
	# Two open ends and mid-car doors. Opposite windows leave a firing lane.
	var root:=local_frame(v(x,z,y),PI*.5 if across else 0.)
	var w:=5.6 if air else 4.4
	var color:="concrete" if air else "rust"
	box(Vector3.UP*.065,Vector3(w,.13,length),"walk",true,0.,root)
	box(Vector3.UP*3.1,Vector3(w,.4,length),color,true,0.,root)
	box(Vector3.UP*2.88,Vector3(.31,.045,length-.5),"white",false,0.,root)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			var mid:=Vector3(s*w*.5,0,t*(length+3.)*.25)
			var ext:=(length-3.)*.5
			box(mid+Vector3.UP*.62,Vector3(.23,1.24,ext),color,true,0.,root)
			box(mid+Vector3.UP*2.71,Vector3(.23,.52,ext),color,true,0.,root)
			box(mid+Vector3(s*.121,1.13,0),Vector3(.05,.17,ext),"cool" if air else "red",false,0.,root)
			for k in 4:
				box(mid+Vector3(0,1.85,ext*(k/3.-.5)),Vector3(.24,1.31,.16),"trim",true,0.,root)
			box(mid-Vector3(.4*s,-.41,0),Vector3(.65,.62,ext-.2),"ink",true,0.,root)
			if air:
				box(mid+Vector3(s*.33,.95,0),Vector3(.54,.65,ext),"concrete",false,0.,root).rotation.z=s*.48
			else:
				box(Vector3(s*1.38,.03,t*length*.46),Vector3(.38,.09,length*.7),"dark",false,0.,root)
	if air:
		box(Vector3(0,3.54,-length*.37),Vector3(11.8,.46,1.95),"concrete",true,0.,root)
		box(Vector3(0,5.,-length*.41),Vector3(.5,4.,2.46),"concrete",true,0.,root).rotation.x=-.44
		box(Vector3(0,6.45,-length*.46),Vector3(.59,.62,1.64),"red",false,0.,root)
	elif Doom.active:panel(Vector3(0,3.11,length*.5+.04),3.7,.35,"LITE3",.6,0.,root)
func turbine(x:float,z:float)->void:
	for j in 3:
		var mesh:=CylinderMesh.new()
		mesh.top_radius=1.42 if j==0 else (1.18 if j==1 else 1.)
		mesh.bottom_radius=mesh.top_radius
		mesh.height=[3.5,.23,.1][j]
		var fan:=MeshInstance3D.new()
		fan.mesh=mesh
		fan.material_override=mats[["trim","rust","ink"][j]]
		fan.rotation.x=PI*.5
		fan.position=v(x,z+[0.,1.75,1.89][j],1.42)
		add_child(fan)
	box(v(x,z,1.28),Vector3(2.35,2.56,3.51),"dark",true).hide()
	for j in 5:box(v(x,z+1.97,1.42),Vector3(.12,1.78,.07),"trim").rotation.z=j*PI/5.
func store_room(x:float,z:float,yaw:float,office:=false)->void:
	var r:=local_frame(v(x,z),yaw)
	box(Vector3.UP*3.96,Vector3(10.,.48,7.),"concrete",true,0.,r)
	box(Vector3(0,1.9,-3.36),Vector3(10.,3.8,.28),"wall",true,0.,r)
	for s:float in [-1.,1.]:
		box(Vector3(4.85*s,1.9,1.94),Vector3(.3,3.8,3.),"rust",true,0.,r)
		box(Vector3(2.68*s,.58,-1.15),Vector3(2.25,1.16,.94),"walk",true,0.,r)
		if Doom.active:
			panel(Vector3(2.48*s,1.87,-3.14),4.5,3.24,"COMPSTA2" if office else "PANBOOK",.26,0.,r)
			panel(Vector3(2.59*s,1.67,-.99),1.53,.94,"COMPTALL" if office else "CRATELIT",.32,0.,r)
	box(Vector3(0,3.56,3.51),Vector3(10.24,.54,.27),"arc38" if office else "red",false,0.,r)
func rubble(x:float,z:float,w:=5.)->void:
	for j in 3:
		var h:=1.1+j*.94
		block(v(x,z-2.25*j,h*.5),Vector3(w-.5*j,h,2.25),skin(j),true)
		box(v(x,z-2.25*j,h-.09),Vector3(w,.23,2.36),"concrete",false,.12*(j-1))
		for s:float in [-1.,1.]:box(v(x+s*w*.32,z-2.25*j,h+.24),Vector3(.066,.84,.066),"rust").rotation.z=s*.52
func kiln(x:float,z:float,live:=true)->void:
	block(v(x,z,3.),Vector3(4.7,6.,4.7),"PIPEWAL1",true)
	for i in 4:box(v(x,z,1.4*i+1.),Vector3(5.,.28,5.),"rust")
	block(v(x,z,9.2),Vector3(2.7,6.4,2.7),"METAL4")
	for j in 3:box(v(x,z,10.6+j*.76),Vector3(2.76,.19,2.76),"hot" if live else "trim")
	if live:
		block(v(x,z+2.42,1.69),Vector3(3.54,2.45,.16),"FIREWALA",false,0.,.04,1.1)
		flame(v(x,z+2.73),.046)
	else:box(v(x,z+3.4,1.45),Vector3(3.,2.88,5.),"dark",true,.51)
func belt(x:float,z:float,length:float,speed:float)->void:
	plant.carrier("belt",v(x,z,.128),Vector3.BACK*speed,Vector2(3.4,length))
func tactical(x:float,z:float,sideways:=false,y:=0.)->void:
	combat_rails.append([v(x,z,y+2.98),Vector3.RIGHT if sideways else Vector3.FORWARD])
