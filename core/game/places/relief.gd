extends RefCounted
# Hand-cut loom patterns, reflected along the vertical axis. Each texel in
# these reliefs is one actual pixel, no external graphics or embedded flats.
const SIGILS=[
["...........4","..........45","......222455",".....2255555","....25566666","...256665444","..2566544222","..25654422.2",".2565443.2.2",".265444352.2","..2.444352.2","..2.464352.2","..2.444352.2","..2.464352.2","..2.444352.2","..25444352.2","..2655555555","..2655544444","...266555555","....25566666",".....2355555","......233333"],
["...........5","..........56",".........564",".........564",".....2..5644","....25..5644","...265..5644",".22255.25644",".65555.25444","...355256444","..2555255444",".36554255333",".25552555333","...525555555","..2525555555","..2525523322","..252522..25","...2522..255",".....2..2544","........2524","........22.4","...........2"],
["...........2",".....2244..2","....24555522","...255422255","..24422.2254",".254.2.25442",".254..2542..",".254.2542..4","..243542..45","...35532.455","..254562.456",".25445462456",".25423552455","..2452552.45","..2452452..4","..2442452...","...2452542..","....24525422",".....2254555","........2255","..........22","...........2"],
[".5.........5",".45.......54",".455.....544","..5655..5555","..2555556666","...235656666",".2..25544445",".25..2443454","..25.2555455","..2555533334","...255236623","...255233662","...355523223","....23554435","...255554454","...253355455","....22425454","......235424","......254424",".....2542.24",".....242..22",".....22....4"],
["...........6","..........56","..5.......56","..45.....565","..455....565","...455..5665",".5..456.5655",".455.4565544","..4565255442","...455555442","....24455424",".....2554245","..3455554245","...455255424","....45225542",".....4522554","......452254",".......42255",".........245","..........24","...........4","...........5"]]
const RAMPS=[
 ["141820","2d2b31","544436","926844","e8a351","ffdf9a","fff2d6"],
 ["0e1611","2a352a","55664c","95875e","e37924","ffb445","ffde9e"],
 ["120f29","272247","544087","7365bf","22afda","a3e6fc","f1fffe"],
 ["130606","340c07","623125","9a563c","d68754","fcb775","ffedb9"],
 ["262438","4f3c54","8c613f","c79446","e0b46a","fff0b5","fbffef"]]
static func cast(m,wall:bool)->String:
	var name:="crest42"+str(wall)
	if m.a.mats.has(name):return name
	var plate:=Image.create_empty(64,68,false,Image.FORMAT_RGBA8)
	var light:=Image.create_empty(64,68,false,Image.FORMAT_RGBA8)
	var trim:Array=RAMPS[m.z]
	var glyph:Array=SIGILS[m.z]
	for y in 68:
		for x in 64:
			var u:=mini(x,63-x)
			var v:=mini(y,67-y)
			var edge:=mini(u,v)
			var relief:int=0
			var noise:=posmod(x*9+y*67+x*y*3,23)
			if edge<2:relief=2
			elif edge==2:relief=5 if y<34 else 1
			elif edge==4:relief=3
			elif v<9 and (u/3)%2:relief=2
			elif edge<7 and v>11:relief=2
			if u>=8 and y>=12 and y<56:
				var token:String=glyph[(y-12)/2][(u-8)/2]
				if token!=".":relief=int(token)
			if (Vector2(u,v)-Vector2(5,5)).length()<1.85:relief=4 if v<5 else 1
			if noise<2 and relief>2:relief-=1
			var col:=Color(trim[relief])
			if x>=32 and wall:col=col.darkened(.17)
			plate.set_pixel(x,y,col.darkened(noise%4*.035))
			if relief>=4:light.set_pixel(x,y,col*(.17*(relief-3)))
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(plate)
	mat.uv1_scale=Vector3(3.,2.,1.)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.emission_enabled=true
	mat.emission_texture=ImageTexture.create_from_image(light)
	mat.emission_energy_multiplier=1.28 if wall else .61
	mat.roughness=.69
	m.a.mats[name]=mat
	return name
static func attach(m,r):
	var exit:Vector3=m.a.links[r.id].axis if r.id<m.a.links.size() else m.exit_axis
	var p:Vector3=r.p+r.half*exit
	if r.id>=m.a.links.size():return
	m.frame(p,-exit)
	var tile=cast(m,true)
	m.part(-5.71,2.1,1.05,2.17,2.27,.14,tile)
	m.part(-5.71,2.1,.94,2.33,2.46,.17,m.edge)
	# Position the route indicator a little above the floor hardware.
	for i in 2:
		var mid:Vector3=p-exit*(2.45+i*1.08)
		for j in m.SIDES:
			var axis:Vector3=-exit+exit.cross(Vector3.UP)*j*1.11
			m.strut(mid+Vector3.UP*.079,mid+Vector3.UP*.079+axis*.68,.094,"signal")
static func station(m):
	var a=m.a
	var z:int=m.z
	m.frame(a.destination.position,-m.exit_axis)
	var casing:String=["METAL4","TEKGREN2","SPACEW3","STONE6","SHAWN3"][z]
	if Doom.active:
		var gate:String=["BIGDOOR4","BIGDOOR2","SPCDOOR2","BIGDOOR7","DOORYEL2"][z]
		for child in a.door.get_children():
			if child is MeshInstance3D:child.material_override=a.material(gate,0.,.26)
	m.brick(m.pos(0,4.87,-3.),Vector3(6.,1.16,4.7),casing,m.rot,true)
	m.brick(m.pos(0,1.87,-4.88),Vector3(5.96,4.74,.46),casing,m.rot,true)
	for j in m.SIDES:
		m.brick(m.pos(2.46*j,1.85,-3.04),Vector3(1.,4.89,3.8),casing,m.rot,true)
		m.part(j*1.9,1.74,-3.33,.16,3.62,.26,"signal")
		m.part(3.28*j,2.61,-1.34,1.27,5.23,1.59,casing)
		m.part(3.26*j,2.36,-.39,1.72,1.83,.24,cast(m,false))
		m.part(3.28*j,.62,-1.14,1.68,1.23,2.12,m.edge)
		match z:
			0:
				m.part(j*3.23,5.5,-.88,1.38,.29,3.57,"CEMENT4")
				m.sign_at("EVAC",j*3.26,4.32,-.36,2.06)
			1:
				m.tube(4.44*j,2.6,-1.12,.61,5.2,"PIPE2")
				for k in range(1,6):m.part(j*3.26,k*.42+2.9,-.42,.84,.12,.17,"lane",.44*j)
			2:
				m.strut(m.pos(j*4.29,1.79,-.56),m.pos(j*2.71,5.92,-.56),.48,"SHAWN2")
				m.part(j*3.22,4.16,-.51,1.42,.8,.21,"COMPBLUE")
			3:
				m.strut(m.pos(j*3.51,4.6,-.61),m.pos(j*5.48,7.53,-.34),.83,"SKSPINE1")
				m.strut(m.pos(j*5.48,7.53,-.34),m.pos(j*5.44,9.23,-.27),.46,"SKSPINE2")
				m.stand(j*3.07,0,.62,"TRED","ABCD",.047)
			4:
				for k in 4:m.part(j*(3.92+k*.54),4.+.72*k,-.73,.46,4.21,.84,"BRONZE2" if k%2==0 else "SILVER3",-.37*j)
	if z>=2:m.hoop(m.pos(0,3.72,-1.13),3.29,.49,1.21,casing,m.rot,12,PI)
	if a.local_id>=21:
		m.part(0,6.12,-.43,2.56,2.72,.21,cast(m,true))
		for j in m.SIDES:m.part(j*2.15,5.42,-.33,1.52,.23,.23,"district")
