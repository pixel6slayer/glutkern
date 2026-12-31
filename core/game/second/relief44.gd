extends RefCounted
## Static, chunked reliefs on solid, inert surfaces only. All positions are
## reconstructed from a mounted IWAD. No bodies, replacement floors or doors.
const Map=preload("res://second/map.gd")
const Atlas=preload("res://second/locations44.gd")
var w
var m
var art:Dictionary
var fire:Color
var ice:Color
var sites:Array=[]
var high:Array=[]
var bins:Dictionary={}
var paint:Array=[]
var tools:Dictionary
var frame:Transform3D
var prim:=0
var triangles:=0
var chunks:=0
var nid:=0
var sid:=0
var trim:=false
var b:=0.
var h:=0.
var casing:=Color.WHITE
var dark:=Color(.2,.22,.24)
var patina:=Color(.67,.63,.58)
var light:=Color(.9,.95,1.)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
func cell(pos:Vector3):
	var id:=Vector2i(floori(pos.x/26.),floori(pos.z/26.))
	if not bins.has(id):bins[id]={}
	tools=bins[id]
func surface(k:int)->SurfaceTool:
	if not tools.has(k):
		var g:=SurfaceTool.new()
		g.begin(Mesh.PRIMITIVE_TRIANGLES)
		g.set_material(paint[k])
		tools[k]=g
	return tools[k]

func face(k:int,p:Vector3,u:Vector3,v:Vector3,c:Color,mark:=-1):
	var g:=surface(k)
	var o:=Vector2.ZERO
	var sz:=Vector2(maxf(.04,u.length()*.58),maxf(.04,v.length()*.88))
	if mark>=0:
		o=Vector2(mark%2,mark/2)*.5+Vector2.ONE*.013
		sz=Vector2.ONE*.474
	var normal:=u.cross(v).normalized()
	var p0:=p-u-v
	var p1:=p-u+v
	var p2:=p+u+v
	var p3:=p+u-v
	var uv:=o+Vector2(0,sz.y)
	var ur:=o+Vector2(sz.x,0)
	for j in [0,1,2,0,2,3]:
		g.set_normal(normal)
		g.set_color(c)
		match j:
			0:g.set_uv(uv);g.add_vertex(p0)
			1:g.set_uv(o);g.add_vertex(p1)
			2:g.set_uv(ur);g.add_vertex(p2)
			3:g.set_uv(o+sz);g.add_vertex(p3)
	triangles+=2

# z is the exposed front. Angles in the local elevation, not on the floor.
func block(k:int,x:float,y:float,z:float,sx:float,sy:float,th:=.052,c:=Color.WHITE,r:=0.,mark:=-1):
	if sx<.003 or sy<.003:return
	var p:=frame*Vector3(x,y,z)
	var a:=frame.basis.x
	var d:=frame.basis.y
	var e:=frame.basis.z
	var u:Vector3=(a*cos(r)+d*sin(r))*(sx*.5)
	var v:Vector3=(d*cos(r)-a*sin(r))*(sy*.5)
	face(k,p,u,v,c,mark)
	prim+=1
	if th<=.001:return
	var q:=e*(th*.5)
	var under:=c*.66
	var rim:=c*.84
	face(k,p-q+v,u,-q,c)
	face(k,p-q-v,u,q,under)
	face(k,p-q+u,-q,v,rim)
	face(k,p-q-u,q,v,rim)
	if z-th>.03 and (th>.15 or z>.35):face(k,p-q*2.,-u,v,under)
func bar(k:int,x:float,y:float,xx:float,yy:float,z:float,width:float,col:=Color.WHITE,depth:=.08):
	block(k,(x+xx)*.5,(y+yy)*.5,z,Vector2(xx-x,yy-y).length()+.018,width,depth,col,atan2(yy-y,xx-x))
func ring(x:float,y:float,r:float,k:int,th:float,z:float,start:=0.,arc:=TAU,n:=12):
	for j in n:
		var a:=(j+.5)/n*arc+start
		block(k,x+cos(a)*r,y+sin(a)*r,z,r*2.*tan(arc*.5/n)+.012,th,(.43 if z<0. else minf(z,.125)),Color.WHITE,a+PI*.5)
func glyph(x:float,y:float,size:float,mark:int,z:=.231):
	block(3,x,y,z,size,size,0.,Color.WHITE,0.,mark)
func lead(x:float,y:float,xx:float,yy:float,slack:float,z:float,k:=1,wide:=.054):
	var p:=Vector2(x,y)
	for j in range(1,7):
		var t:=j/6.
		var q:=Vector2(lerpf(x,xx,t),lerpf(y,yy,t)-4.*slack*t*(1.-t))
		bar(k,p.x,p.y,q.x,q.y,z,wide,patina,wide)
		p=q
func lamp(x:float,y:float,z:float,width:float,mode:=4,angle:=0.):
	block(1,x,y,z-.013,width+.12,.19,.096,dark,angle)
	block(mode,x,y,z,width,.073,0.,Color.WHITE,angle)
func shine(x:float,y:float,z:float,mode:=4,power:=4.8):
	var at:=frame*Vector3(x,y,z)
	w.builder.accents.append([at,fire if mode==4 else ice,power,sid,true,art.air])
func prepare():
	for t in art.skin:
		var mat:StandardMaterial3D=w.builder.make((t if Doom.lib.defs.has(t) else "METAL2")+"|0|0|")
		paint.append(mat)
	var die:=StandardMaterial3D.new()
	die.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	die.albedo_texture=preload("res://second/etch44.gd").metal(m.id,fire)
	die.metallic=.18
	die.roughness=.38
	die.vertex_color_use_as_albedo=true
	die.vertex_color_is_srgb=true
	die.emission_enabled=true
	die.emission=Color.WHITE
	die.emission_texture=die.albedo_texture
	die.emission_energy_multiplier=.24
	paint.append(die)
	for col:Color in [fire,ice]:
		var bar_mat:=StandardMaterial3D.new()
		bar_mat.albedo_texture=Doom.wall("SHAWN2")
		bar_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		bar_mat.albedo_color=col
		bar_mat.emission_enabled=true
		bar_mat.emission_texture=bar_mat.albedo_texture
		bar_mat.emission=col
		bar_mat.emission_energy_multiplier=3.55
		paint.append(bar_mat)

func install(host):
	w=host
	m=w.m
	art=Atlas.PLACES[m.id]
	fire=Color(art.tint[0])
	ice=Color(art.tint[1])
	trim=w.h.web_mobile_render_trim or w.h.hardware.index==2
	prepare()
	for k in art.walls.size():
		var pair=art.walls[k]
		if pair.line>=m.lines.size():continue
		var l=m.lines[pair.line]
		if l.q>=0 or l.act or l.s!=pair.sector or l.flags&32:continue
		var s=m.sectors[l.s]
		if s.dynamic or s.act==9 or s.c-s.f<58 or l.v.length()<64:continue
		var right:=Map.xyz(l.v,0.).normalized()
		var p:=Map.xyz((l.a+l.b)*.5,s.f)
		var normal:=right.cross(Y)
		frame=Transform3D(Basis(right,Y,normal),p)
		nid=k
		sid=s.id
		cell(p)
		b=minf(5.9,l.v.length()*Map.X*.43)
		h=minf(10.,(s.c-s.f)*Map.Y-.12)
		var radius:=minf(8.,pair.depth*Map.X)
		var site:={"frame":frame,"id":l.j,"s":sid,"b":b,"h":h,"depth":radius,"kit":art.kit}
		sites.append(site)
		if k==0 or k%3==1 or (b>4. and h>3.5 and k%2==0):
			district()
			if k==0 or (b>=2.74 and h>3.32 and k%3==1 and not trim):detail44()
			crown()
		else:trim_wall(k)
		if k%3!=2:shine(0,minf(h-.32,3.8),minf(.86,radius*.72),5 if k%4==1 else 4)
	for triple in art.high:
		if triple[0]>=m.leaves.size():continue
		var f=m.leaves[triple[0]]
		if f.s!=triple[1] or f.poly.size()<3:continue
		var s=m.sectors[f.s]
		if s.dynamic or s.c-s.f<96 or not Geometry2D.is_point_in_polygon(f.p,f.poly):continue
		var radius:=float(triple[2])
		var longest:=Vector2.RIGHT
		for j in f.poly.size():
			var edge:Vector2=f.poly[j-1]-f.poly[j]
			if edge.length_squared()>longest.length_squared():longest=edge
			radius=minf(radius,f.p.distance_to(Geometry2D.get_closest_point_to_segment(f.p,f.poly[j-1],f.poly[j])))
		if radius<24.:continue
		var r:=Map.xyz(longest,0.).normalized()
		var sky:bool=s.roof=="F_SKY1"
		var pos:=Map.xyz(f.p,s.f if sky else s.c)
		frame=Transform3D(Basis(r,Y,r.cross(Y)),pos)
		sid=s.id
		cell(pos)
		b=minf(6.7,radius*Map.X*.78)
		h=minf(4.5,(s.c-s.f)*Map.Y-2.84)
		high.append({"p":pos,"sky":sky,"s":sid,"cell":triple[0]})
		if sky:apron()
		else:overhead()
	edges()
	horizon44()
	for id in bins:
		var mesh:=ArrayMesh.new()
		for k in bins[id]:
			var st:SurfaceTool=bins[id][k]
			st.index()
			st.commit(mesh)
		if mesh.get_surface_count()==0:continue
		var obj:=MeshInstance3D.new()
		obj.name="Relief_%s_%s"%[id.x,id.y]
		obj.mesh=mesh
		obj.visibility_range_end=132.
		obj.visibility_range_end_margin=7.
		obj.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		w.add_child(obj)
		chunks+=1
	bins.clear()
	tools={}
	paint.clear()
func trim_wall(k:int):
	var y:=minf(3.35,h-.27)
	var cold:=5 if k%2 else 4
	match art.crown:
		"chain","ribs":
			for signum in [-1,1]:
				var u:float=b*.6*signum
				bar(1,u*.63,.33,u,y,.112,.14)
				bar(2,u*.61,.32,u*.98,y-.07,.181,.045)
				lamp(u,y*.5,.20,.27,cold,1.57)
			if not trim:lead(-b*.62,y,b*.62,y,.65,.15)
		"rack","duct","press","drum":
			var count:=2 if trim else 3
			for i in count:
				var pos:=y-.13*i
				block(1,0,pos,.108,2.*b,.086,.091,patina)
			for side in [-b*.77,b*.77]:
				block(0,side,y-.13,.15,.21,.53,.129)
			glyph(0,y-.49,.57,k%4,.163)
		_:
			block(1,0,y,.102,b*1.9,.18,.097)
			for j in [-1,1]:
				block(0,j*b*.84,y*.5,.127,.22,y,.126)
			lamp(.0,y-.09,.17,b*.62,cold)
	if k%2==0 and not trim:
		block(2,-b*.51,.247,.062,b*.47,.49,.055,patina)
		glyph(-b*.51,.24,.31,0,.066)
func district():
	var t:=minf(h-.23,3.8)
	var y:=minf(t*.58,2.1)
	var r:=minf(.86,t*.31)
	var a:=minf(1.47,b*.49)
	var run:=b*.88
	var base:=maxf(.17,y-r)
	match art.kit:
		"port":
			block(1,0,y,.09,b*1.95,2.*r+.21,.086,dark)
			for i in 5:
				var p:float=(i-2)*b*.354
				block(0,p,y,.142,b*.34,r*1.95)
				block(2,p,y+.16,.17,b*.29,r*1.22)
				glyph(p,y-.4*r,minf(.44,.27*b),[2,0,1,2,3][i],.18)
			for i in 3:lamp(b*.48*(i-1),y+r+.12,.235,b*.43,5 if i==2 else 4)
			for side in [-b*.96,b*.96]:
				block(1,side,y,.213,.18,r*2.7,.21)
			if not trim:lead(-run,y+r,0,y+r,.38,.225)
		"sluice","fuel":
			var tank:bool=art.kit=="fuel"
			for i in 3:
				var pos:float=(i-1)*b*.59
				var span:=minf(1.65,b*.52)
				if tank:
					block(1,pos,t*.51,.155,span,t*.92,.14)
					block(0,pos,t*.51,.17,span*.7,t*.92)
					for f in [.17,.8]:block(1,pos,t*f,.211,span*1.05,.15)
				else:
					block(2,pos,y,.104,span,1.91*r,.095)
					for dy in [-.67,.67]:block(1,pos,y+dy*r,.172,span*1.1,.143)
				if i!=1:glyph(pos,y,minf(.49,span*.74),i,.192)
			ring(0,y,r*.54,1,.091,.213)
			for i in 3:block(1,0,y,.241,r*1.05,.055,.05,patina,i*PI/3.)
			lamp(.0,t,.221,a,4)
			for i in 5:block(4,-run,.43+i*.248,.18,.15 if i%2 else .25,.033,.0)
		"nest","bastion","keep":
			block(1,0,y,.067,b*1.93,r*1.38,.061,dark)
			for j in 5:
				var pos:float=(j-2)*b*.36
				if art.kit=="keep":
					block(1,pos,y,.154,.103,r*1.65,.068)
					bar(2,pos-.16,y-.43*r,pos,y-.76*r,.14,.12)
					bar(2,pos+.16,y-.43*r,pos,y-.76*r,.14,.12)
				else:
					block(2,pos,y,.116,b*.28,r*.55)
					block(0,pos,y+.46*r,.185,b*.334,r*.51)
					if art.kit=="bastion":
						block(0,pos,y+r,.212,b*.33,r*.55,.21)
						block(1,pos,y+.13*r,.214,b*.11,r*.36,.116)
					else:block(1,pos,y-.49*r,.18,b*.355,r*.42,.16)
			block(1,0,base,.173,b*1.96,.21,.17)
			if art.kit=="keep":
				for j in 3:glyph((j-1)*.52,t-.15,.448,0,.203)
			else:
				for x in [-run,run]:lamp(x,y,.191,.32,4,1.57)
		"relay","stairs":
			for i in 5:
				var pos:float=(i-2)*b*.39
				var v:=y if art.kit=="relay" else (i+1)*t*.16
				block(1,pos,v,.09,b*.38,r*1.9 if art.kit=="relay" else .51,.09,dark)
				block(2,pos,v,.142,b*.34,r*1.44 if art.kit=="relay" else .34)
				if art.kit=="relay":
					for j in 3:
						block(1,pos+(j-1)*b*.079,v-.25,.188,.08,r*.69)
					lead(pos+.17,v+.32,pos+.35,v+.71,.33,.2,1,.044)
				else:
					block(1,pos,v-.246,.188,b*.39,.08)
					glyph(pos,v,.293,2,.19)
				lamp(pos,v+(.36 if art.kit=="relay" else .244),.189,b*.17,4 if i<4 else 5)
			if art.kit=="stairs":bar(1,-run,.54,run,t+.11,.214,.067)
		"grille","cask":
			var grate:bool=art.kit=="grille"
			block(2,0,y,.061,run*2.,r*1.91,.055,dark)
			var n:=clampi(int(b*3),5,16) if grate else 4
			for i in n:
				var x:=run*((i+.5)*2./n-1.)
				if grate:block(1,x,y,.129,.072,r*1.97,.111)
				else:
					ring(x,y,minf(r*.8,run*.219),1,.108,.174)
					block(0,x,y-.75*r,.133,run*.39,.11,.09)
			block(1,0,y+r,.164,2.*run,.16,.154)
			for x in [-run,run]:
				block(1,x,y,.165,.23,r*2.35,.143)
				glyph(x,y+r*.7,.44,3,.196)
			lamp(0,y+r,.219,.55)
		"piston","shaft":
			var press:bool=art.kit=="piston"
			for i in [-1,1]:
				var x:float=i*b*.49
				block(0,x,t*.52,.082,.66,t,.081,dark)
				block(1,x,t*.57,.135,.24,t*.82)
				block(2,x,t*(.68 if press else (.6+i*.21)),.18,.54,t*.33)
				block(1,x,t*.9,.192,.68,.15)
			if press:
				block(2,0,t*.414,.205,b*1.47,.38,.2)
				for k in 5:glyph((k-2)*b*.254,t*.414,.34,3,.217)
				block(1,0,.21,.168,b*1.64,.35,.15)
			else:
				for i in 7:block(1,0,.28+(t-.35)*i/7.,.138,a,.059,.127)
				glyph(run-.13,t-.42,.66,1)
			lamp(0,t,.203,a)
		"iris","veil","vault","arch":
			var chapel:bool=art.kit in ["vault","arch"]
			block(2,0,y,.072,2.*r,2.*r,.069,dark)
			if chapel:
				for x in [-r,r]:
					block(0,x,y*.5,.151,.32,y,.144)
					block(1,x,base-.03,.199,.49,.25,.192)
				ring(0,y,r,0,.34,.165,0.,PI,9)
				ring(0,y,r*.79,1,.09,.207,0.,PI,9)
				for i in range(-2,3):block(1,i*r*.26,y*.69,.185,.049,y*.95)
				for x in [-b*.76,b*.76]:lamp(x,y,.19,.39,4,1.57)
			else:
				if art.kit=="veil":
					for i in 7:
						bar(1,(i-3)*r*.31,y-.9*r,(i-3)*r*.24,y+.86*r,.124,.12,dark)
						bar(4,(i-3)*r*.31,y-.85*r,(i-3)*r*.32-.092,y-r*.55+(i%3)*.29,.17,.036)
				ring(0,y,r,1,.17,.182)
				ring(0,y,r*.82,4,.034,.195,.0,PI*1.33)
				glyph(0,y,r*.78,0)
		"runway","office","house","gallery":
			var floors:=clampi(int(h/1.82),1,5)
			var count:=clampi(int(b*1.18),3,8)
			for j in floors:
				var v:=1.4+j*1.79
				var row:=b*1.92/count
				for i in count:
					var x:float=(i-(count-1)*.5)*row
					block(1,x,v,.08,row*.92,1.32,.074,dark)
					block(2,x,v,.111,row*.74,1.04,.04,patina)
					if art.kit=="house":
						block(0,x-row*.305,v,.197,row*.27,1.11,.162,patina,-.084)
						lead(x-.14,v+.13,x+.3,v+.12,.21,.182)
						block(1,x+.02,v-.19,.203,.22,.35,.06,light,.12)
					elif art.kit=="gallery":
						for q in 3:block(0,x+(q-1)*row*.23,v-.29,.173,.091,.5)
						block(1,x,v,.21,row,.105)
					else:
						var active:bool=(i*17+j*31+nid)%4!=0
						if active:glyph(x,v,minf(row*.68,.951),3,.14)
						if art.kit=="runway":block(1,x,v,.186,.08,1.12)
					if (i+j*3)%3==0:lamp(x,v+.49,.162,row*.54,4 if j%2==0 else 5)
				var ledge:=.44 if j>0 else .196
				block(0,0,v-.68,ledge,2.*b,.167,ledge-.01)
		"line","freight","mine","strut":
			for i in [-1,1]:
				block(1,i*run*.83,t*.5,.179,.235,t,.17,patina,.05*i)
				bar(1,0,t*.54,i*run*.84,t,.161,.176,light)
			block(0,0,t,.209,b*1.98,.271,.199)
			if art.kit=="line":
				for j in 7:
					var x:float=(j-3)*b*.232
					ring(x,.76,minf(.27,b*.088),1,.08,.137,0.,TAU,8)
				for v in [.45,1.07]:block(1,0,v,.182,run*2.,.105,.18)
			elif art.kit=="freight":
				lead(-.08,t,.07,y,.0,.205)
				ring(.234,y-.04,.188,1,.073,.199,PI*.8,PI*1.38,7)
				for j in 3:block(2,-b*.61+.82*j,.41,.158,.8,.814,.155)
			elif art.kit=="mine":
				for j in 4:block(1,b*.31,.11+j*.211,.102,.94+j*.14,.16,.099,patina,(j%2)*.072)
				ring(-b*.3,y,.51,1,.15,.221)
			else:
				for i in [-1,1]:
					bar(1,i*run*.83,.14,0,t*.54,.131,.137)
					lead(i*run*.81,t,i*run*.51,.57,.53,.195)
			lamp(0,t-.11,.223,a)
		_:underworld(t,y,r,run)
func underworld(t:float,y:float,r:float,run:float):
	match art.kit:
		"fuse":
			for s in [-1,1]:
				for i in 4:
					block(1,s*run*.73,y+(i-1)*.168,.189,.39,.093,.15)
				lead(s*run*.73,y+.36,s*.36,y+.16*s,.58,.161,1,.072)
				bar(4,s*.36,y+.16*s,s*.22,y+.18*s+.14,.175,.057)
				block(0,s*run*.73,y,.081,.235,r*1.76,.08)
		"crypt","shelf":
			for j in 3:
				var x:float=(j-1)*run*.61
				block(2,x,y,.09,run*.55,1.8*r,.08,patina)
				for s in [-1,1]:
					block(1,x+s*run*.29,y,.153,.149,r*2.35,.143)
				if art.kit=="crypt":
					ring(x,y+r*.73,minf(r*.46,run*.24),1,.182,.194,0.,PI,7)
					glyph(x,y-.33,.34,0,.189)
					block(0,x,y-r,.193,run*.55,.2,.17)
				else:
					for k in 4:block(1,x,y-r+k*r*.67,.147,run*.56,.09)
					if j==1:
						for k in 6:
							bar(0,-.52,y-r*.87+k*.24,.51,y-r*.57+k*.19,.212,.139,patina)
						ring(0,y,r*.54,4,.065,.223)
				lamp(x,y-r*.86,.23,.27)
		"falls":
			for i in 3:
				var x:float=(i-1)*run*.58
				var v:=t*(.94 if i==1 else .68)
				block(2,x,v*.5,.087,run*.34,v,.082)
				for k in [-1,1]:
					block(0,x+k*run*.194,v*.5,.151,.148,v,.14)
					bar(1,x+k*run*.2,v+.12,x+k*run*.128,v-.29,.208,.12,light,.12)
				block(1,x,v,.179,run*.5,.14,.161)
				block(4,x,v-.08,.224,run*.27,.033,0.)
		"spine","heart":
			block(2,0,y,.102,2.*r,t-.26,.1)
			for i in 7:
				var v:=.33+i*(t-.46)/6.
				var span:float=run*(.31+.46*sin(i*.45))
				for side in [-1,1]:
					bar(1,side*.18,v,side*span*.8,v+.24,.172,.158,light,.128)
					bar(1,side*span*.8,v+.24,side*span,v-.06,.183,.095,patina,.089)
				block(2,0,v,.207,.445,.214)
			if art.kit=="heart":
				ring(0,y,r*.61,4,.087,.24)
				for s in [-1,1]:lead(.0,y,s*run,y+.42,.71,.213,2,.173)
			else:glyph(0,y,.36,0,.212)
		"cliff":
			for j in 7:
				var height:=t*(.89-.183*absi(j-3))
				block(0,(j-3)*b*.255,height*.5,.184-.034*absi(j-3),b*.24,height,.079)
			for i in [-1,1]:
				lead(0,t*.84,i*run,t*.53,.553,.20)
				block(1,i*run*.65,y,.193,.48,.2,.19)
				block(4,i*run*.65,y+.21,.146,.231,.26,.12,light,.52)
		"standard":
			for i in range(-1,2):
				var x:float=i*b*.584
				for j in 4:
					var v:=t-.48-(.13 if (i+j)%3 else .47)
					block(0,x+(j-1.5)*.24,t-.11-v*.5,.095,.239,v,.088,Color(.9,.48,.35) if j%2 else Color(.65,.38,.32))
				glyph(x,t-.85,.63,0,.108)
				block(1,x,t,.206,1.38,.123,.192)
			lamp(.0,t+.114,.156,.41)

# Roof-space infrastructure. Keep the lowest edge above the locomotion band.
func overhead():
	var y:=-minf(.45,h*.4)
	var r:=minf(.715,h*.31)
	match art.crown:
		"duct","drum","rack":
			for i in [-1,1]:
				var z:float=i*b*.31
				block(1,0,y,z+.145,b*2.,.26,.29)
				for j in [-1,1]:
					block(0,j*b*.71,y,z+.208,.139,.31,.413)
					block(1,j*b*.71,y*.5,z+.08,.11,-y,.156)
			block(1,0,y+.04,.056,b*2.,.16,.11,patina)
			if art.crown=="rack":lead(-b*.9,y,b*.9,y,minf(.36,h*.33),.16)
			if art.crown=="drum":
				ring(0,y,r,1,.11,.44)
				block(2,0,y,.33,r*1.36,r*1.36,.71)
		"winch","chain","press":
			block(1,0,-.12,.15,b*2.,.245,.32)
			for i in [-1,1]:
				var x:float=b*.41*i
				if art.crown=="chain":
					for j in 6:
						block(1,x,-h*(j+.48)/6.,.08,.112 if j%2 else .057,h*.18,.12 if j%2==0 else .046)
				else:
					block(1,x,-h*.43,.08,.066,h*.82,.148)
			if art.crown=="winch":
				block(2,0,-h*.68,.1,b*.95,.128,.21)
				ring(0,-h*.71,r*.58,1,.09,.22,1.,PI*1.38,8)
			elif art.crown=="press":
				block(2,0,-h*.6,.44,b*.97,.26,.9)
				for j in range(-1,2):glyph(j*b*.26,-h*.59,.219,3,.456)
		"ribs":
			for side in [-1,1]:
				bar(2,.0,-.12,side*b*.58,-h*.33,.102,.22,patina,.21)
				bar(2,side*b*.58,-h*.33,side*b*.92,-h*.89,.103,.188,light,.196)
			block(1,0,-.17,b*.65,.22,.33,b*1.3)
		_:
			for z in [-b*.4,b*.4]:
				block(1,0,-.155,z+.09,b*2.,.32,.19)
			for j in range(-2,3):block(0,j*b*.41,-.09,.46*b,.125,.18,b*.92)
			if art.crown=="bridge":
				for i in [-1,1]:bar(1,i*b,y-.15,i*b*.37,-.09,b*.42,.09)
	lamp(0,y-.06,.17,minf(b,1.89),4)
	shine(0,y-.34,.0)
func apron():
	# Paint on a convex floor. Nothing protrudes beyond its incircle.
	var span:=b*.63
	if art.crown in ["chain","ribs"]:
		for i in 10:
			var u:float=TAU*i/10.
			face(1,frame*Vector3(cos(u)*span,.009,sin(u)*span),frame.basis*Vector3(-sin(u),0,cos(u))*span*.28,frame.basis*Vector3(cos(u),0,sin(u))*.12,dark)
	else:
		for j in range(-2,3):
			for side in [-1,1]:
				face(1,frame*Vector3(j*b*.36,.012,span*side),frame.basis.x*b*.136,-frame.basis.z*.065,patina)
				if m.id==11:face(4,frame*Vector3(j*b*.36,.014,span*side),frame.basis.x*.083,-frame.basis.z*.039,light)
	if m.id==11:shine(0,.35,0,4,2.4)
func weather():
	var fog:=Color(art.tint[2])
	var env:Environment=w.room_env
	env.fog_light_color=fog
	env.fog_density=art.haze*.00031
	env.ambient_light_color=Color("c4d2df").lerp(ice,.215)
	env.fog_light_energy=.82
	if not w.is_compat:
		env.volumetric_fog_albedo=fog.lerp(Color.WHITE,.47)
		env.volumetric_fog_density=art.haze*.000394
		env.glow_intensity=.74
		env.glow_hdr_threshold=1.05
		env.ssr_depth_tolerance=.18
	var panorama:ShaderMaterial=env.sky.sky_material
	panorama.set_shader_parameter("air",fog)
	panorama.set_shader_parameter("glint",fire)
	panorama.set_shader_parameter("location",float(m.id))
	for l in [w.warm_light,w.pool,w.opposite_light]:
		l.shadow_bias=.046
		l.shadow_normal_bias=.59
		l.shadow_blur=.72
		l.light_volumetric_fog_energy=.46
	for f in w.motes:
		var mist:bool=art.air=="vapour" or art.air=="dust"
		var wet:bool=art.air=="drip"
		f.amount=10 if mist else 15
		f.lifetime=1.74 if mist else (.7 if wet else 1.05)
		f.emission_box_extents=Vector3(.34,.18,.34) if not mist else Vector3(.81,.43,.81)
		f.direction=Vector3.DOWN if wet else Vector3.UP
		f.gravity=Vector3(0,-6,0) if wet else Vector3(.13,.25 if mist else -.74,0.)
		f.initial_velocity_min=.19 if mist else .7
		f.initial_velocity_max=.44 if mist else 2.1
		f.scale_amount_min=.4
		f.scale_amount_max=1.2
		var shader:=StandardMaterial3D.new()
		shader.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		shader.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		shader.albedo_color=ice if wet or mist else fire
		shader.vertex_color_use_as_albedo=true
		shader.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		var shape:=QuadMesh.new()
		shape.size=Vector2(.016,.14) if wet else (Vector2(.025,.027) if art.air!="vapour" else Vector2(.42,.42))
		if art.air=="vapour":
			var puff:=GradientTexture2D.new()
			puff.fill=GradientTexture2D.FILL_RADIAL
			puff.fill_from=Vector2(.5,.5)
			puff.fill_to=Vector2(1.,.5)
			puff.gradient=Gradient.new()
			puff.gradient.colors=PackedColorArray([Color(1,1,1,.18),Color(1,1,1,0)])
			puff.width=12
			puff.height=12
			shader.albedo_texture=puff
			shader.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		shape.material=shader
		f.mesh=shape
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.21,.68,1.])
		var col:=Color(1.7,1.4,1.06,1) if not mist else Color(.85,.89,.97,.56)
		ramp.colors=PackedColorArray([Color(1,1,1,0),col,col,Color(1,1,1,0)])
		f.color_ramp=ramp
		f.visibility_aabb=AABB(Vector3(-3,-5,-3),Vector3(6,11,6))
		f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var margins:=0
var lightpoints:Array=[]
# Openings are never resized. Add visible thickness to the closed bands on
# either side, outside the aperture, choosing the side that sees the drop.
func edges():
	var candidates:=[]
	for l in m.lines:
		if l.q<0 or l.q==l.s or l.act or l.flags&32 or l.v.length()<47. or l.has("ledge"):continue
		var s=m.sectors[l.s]
		var q=m.sectors[l.q]
		if s.dynamic or q.dynamic or s.act==9 or q.act==9:continue
		var cap:bool=absf(s.c-q.c)>=14. and not (s.roof=="F_SKY1" and q.roof=="F_SKY1")
		var rise:=absf(s.f-q.f)>=17.
		if not cap and not rise:continue
		var mid:Vector2=(l.a+l.b)*.5
		var dist:=mid.distance_to(m.start.p)
		var weight:float=minf(256.,l.v.length())+550./(1.+dist/240.)+30.*int(rise and cap)
		candidates.append([weight,l,cap,rise,mid])
	candidates.sort_custom(func(a1,a2):return a1[0]>a2[0])
	var count:=0
	for k in candidates:
		var l=k[1]
		var mid:Vector2=k[4]
		var s=m.sectors[l.s]
		var q=m.sectors[l.q]
		for top in [true,false]:
			if (top and not k[2]) or (not top and not k[3]):continue
			var front:bool=s.c>q.c if top else s.f<q.f
			var side=m.sides[l.r if front else l.l]
			var tex:String=side.up if top else side.lo
			if tex=="-" or tex.begins_with("SW") or tex.begins_with("EXIT") or tex.begins_with("DOOR") or tex.begins_with("ZZZ") or "FALL" in tex or "FIRE" in tex or tex.begins_with("SKY"):continue
			var from=s if front else q
			var to=q if front else s
			var z:=Map.xyz(l.v,0.).normalized()*(1. if front else -1.)
			var normal:=z.cross(Y)
			var pos:=Map.xyz(mid,to.c if top else to.f)
			if m.sector(Map.xy(pos+normal*.18)).id!=from.id:continue
			frame=Transform3D(Basis(z,Y,normal),pos)
			sid=from.id
			cell(pos)
			var span:=minf(8.6,l.v.length()*Map.X*.485)
			var sy:=1. if top else -1.
			var height:=minf(2.92,absf((from.c-to.c) if top else (from.f-to.f))*Map.Y-.04)
			var gothic:bool=m.id in [14,18,19,21,22,25,27,28,29,30,31,32]
			var stripe:bool=m.id in [1,3,4,6,9,10,11,12,15,23,24,26]
			block(1,0,sy*.147,.115,span*2.,.18,.114,patina if not gothic else light)
			block(0,0,sy*.294,.077,span*2.,.094,.075,dark)
			if stripe:
				for x in [-span*.78,span*.78]:
					block(1,x,sy*.23,.128,.31,.375,.122,dark)
					glyph(x,sy*.23,.278,3,.132)
			if height>1.17:
				for x in [-span*.86,span*.86]:
					bar(1,x,sy*(height-.028),x,sy*.27,.151,minf(.22,span*.09),patina,.15)
					if top or gothic:
						bar(1,x,sy*minf(height-.05,1.31),x*.64,sy*.247,.165,.124,light,.12)
					elif not trim:
						block(0,x,sy*(height-.16),.163,.58,.29,.151)
				if gothic:
					for j in range(-1,2):block(2,j*span*.541,sy*.51,.145,.16,.53,.144,patina,.26)
			if lightpoints.size()<22 and not lightpoints.any(func(p):return p.distance_squared_to(pos)<34.):
				if gothic:
					for x in [-span*.79,span*.79]:lamp(x,sy*.28,.201,.276,4 if top else 5,.0)
				else:lamp(0,sy*.18,.147,minf(span*.62,1.64),5 if top else 4)
				shine(0,sy*.21,.44,5 if top else 4,3.8)
				lightpoints.append(pos)
			margins+=1
		count+=1
		if count>=(32 if trim else 59):break

# Anchor into a broad band of the original wall. Projection into headroom
# is reserved for heights above the player. A skyline needs a silhouette.
func crown():
	if h<3.12 or b<1.6:return
	var y:=h-.17
	var outward:=minf(1.64,b*.39)
	if art.crown=="mast" or art.crown=="awning":
		block(1,0,y,outward,b*2.,.19,outward)
		block(0,0,y+.112,outward+.02,b*2.03,.12,outward)
		for j in [-1,1]:
			var x:float=j*b*.82
			block(1,x,y-.22,outward,.103,.38,outward,patina)
			if h>4.5:block(0,x,y-.86,.14,.21,1.4,.136)
		lamp(0,y-.1,outward+.047,b*.82,5)
		if h>5.2:
			for j in [-1,1]:
				block(1,j*b*.71,y-.89,.235,.12,1.77,.16)
			block(1,0,y-1.77,.26,b*1.52,.194,.23)
			for i in 7:
				block(4 if i<4 else 5,(i-3)*b*.171,y-1.77,.271,b*.118,.066,.0)
	elif art.crown in ["press","rack","drum","duct"]:
		for j in [-1,1]:
			var pos:float=j*b*.578
			block(0,pos,y-.14,outward,.389,.24,outward)
			block(1,pos,y-.17,outward+.047,.55,.31,.095)
		for k in 3:block(1,0,y-.19,k*.22+.28,b*1.93,.16,.158)
		if h>4.:lead(-b*.56,y-.24,b*.56,y-.14,.68,.39)
	elif art.crown=="winch":
		block(1,0,y,outward,b*1.72,.23,outward)
		for j in [-1,1]:
			var x:float=j*b*.64
			block(0,x,y-.1,outward+.05,.72,.44,.28)
			ring(x,y-.05,.17,1,.087,outward+.114,0.,TAU,8)
		if h>4.3:lead(-b*.6,y-.14,b*.6,y-.14,.86,outward+.03)
	elif h>4.1:
		for j in [-1,1]:
			bar(1,b*.95*j,y-1.28,b*j*.58,y,.47,.23,light,.46)
			bar(0,b*.58*j,y,b*j*.04,y-.21,.42,.29,patina,.41)
			block(1,b*j*.94,y-1.31,.53,.48,.19,.52)
			if art.crown=="ribs":
				bar(2,b*.73*j,y-.24,b*.71*j,y-.98,.42,.177)
		if art.crown=="chain":lead(-b*.94,y-1.33,b*.94,y-1.33,.58,.415)

var ridges:=0
var horizon:Array=[]
# Silhouettes on inert, one-sided outdoor walls. The whole depth of the set
# must fit on the far side of the line, without crossing another linedef.
func horizon44():
	var orders:=[]
	for l in m.lines:
		if l.q>=0 or l.act or l.flags&32 or l.v.length()<107.:continue
		var s=m.sectors[l.s]
		if s.roof!="F_SKY1" or s.dynamic or s.act==9:continue
		var mid:Vector2=(l.a+l.b)*.5
		var depth:=mid.distance_to(m.start.p)
		orders.append([minf(284,l.v.length())+1234./(1.+depth/180.),l,mid])
	orders.sort_custom(func(i,j):return i[0]>j[0])
	for pair in orders:
		var l=pair[1]
		var s=m.sectors[l.s]
		var origin:Vector3=Map.xyz(pair[2],s.c)
		if horizon.any(func(q):return q.distance_squared_to(origin)<265.):continue
		var right:=Map.xyz(l.v,0.).normalized()
		var normal:=right.cross(Y)
		frame=Transform3D(Basis(right,Y,normal),origin)
		var room:=minf(7.92,l.v.length()*Map.X*.389)
		var safe:=true
		var bounds:=Rect2(Vector2(-room,-4.9),Vector2(room*2.,4.89))
		for other in m.around(pair[2],193.):
			if l.j==other:continue
			var edge=m.lines[other]
			var p:=Map.xyz(edge.a,0.)-origin
			var q:=Map.xyz(edge.b,0.)-origin
			if bounds.intersects(Rect2(Vector2(p.dot(right),p.dot(normal)),Vector2((q-p).dot(right),(q-p).dot(normal))).abs().grow(.028)):
				safe=false
				break
		if not safe:continue
		horizon.append(origin)
		cell(origin)
		b=room*.91
		var idx:int=(l.j*11+m.id*31)%9
		var height:=3.6+idx*.76
		var stone:bool=m.id in [14,18,19,21,22,25,27,29]
		var homes:bool=m.id in [11,13,16,17]
		if homes and m.id==13:height=height*1.78+5.
		if stone:
			# Tapering nave or ruined keep. A broken arch frames real sky.
			var broken:bool=m.id>20
			var x:float=b*.57
			var r:=b*.47
			for i in [-1,1]:
				var top:float=height+(1.33 if i>0 else 0.)
				block(0,x*i,top*.5-1.,-.51,b*.47,top+2.,2.52,patina)
				for k in 3:
					block(1,x*i,top-.24-k*1.12,-.29,b*(.54-k*.05),.28,.97)
				for k in 3:
					block(0,x*i,top+.31+k*.49,-.61,b*(.41-k*.13),.65,1.83,light)
				if broken:
					bar(2,x*i,height-.2,x*.32*i,height+2.3,-.25,.25,patina,.22)
					block(4,x*i,top-.83,-.2,.086,.79,0.)
			ring(0,height*.54,r,1,.48,-.41,.0,PI,12)
			if not broken:block(0,0,.07,-.49,b*1.84,.93,2.38)
		elif homes:
			var rows:=clampi(int(height/2.6),2,8)
			block(0,0,height*.5-1.,-.4,b*1.84,height+2.,3.55)
			for j in rows:
				var v:=height-.92-j*2.42
				block(1,0,v-.72,-.16,b*1.87,.17,1.05)
				block(1,0,v,-.31,b*1.72,1.17,.085,dark)
				for i in 6:
					var x:float=(i-2.5)*b*.29
					block(0,x-b*.139,v,-.24,.15,1.21,.15)
					if (idx*11+j*7+i*19)%7<=2:
						glyph(x,v,minf(b*.237,.94),3,-.23)
						if (i+j)%3==0:block(4,x,v+.42,-.19,b*.164,.064,0.)
			block(1,0,height,-.23,b*1.94,.34,4.14)
			if m.id==16:
				for side in [-1,1]:bar(0,0,height+2.4,side*b,height,-.31,.27,light,2.56)
				block(1,b*.53,height+.92,-.6,.6,2.85,.86)
			else:
				block(1,-b*.31,height+.55,-.81,b*.42,1.11,2.3)
				block(1,b*.5,height+1.6,-1.2,.124,3.55,.14)
				block(4,b*.5,height+3.4,-1.17,.139,.129,.19)
		elif m.id in [10,12,15,20,23,26]:
			# Travelling bridge, hanging freight and a return cable.
			var pivot:float=b*.51
			var y:=height*.74
			for j in [-1,1]:
				var x:float=pivot+j*b*.165
				block(1,x,y*.5-1.,-.75,.31,y+2.,.57)
				bar(1,x,y,pivot,height+.87,-.72,.24)
			for k in 4:
				bar(1,pivot-b*.165,y*k*.25,pivot+b*.165,y*(k+1)*.25,-.6,.112)
			block(0,0,y,-.41,b*1.89,.63,1.93)
			for x in [-b*.92,b*.92]:
				bar(1,x,y+.21,pivot,height+.77,-.27,.101)
			block(2,-b*.62,y-.53,-.36,1.43,.57,.99)
			for j in [-1,1]:block(1,-b*.62+j*.33,y-1.42,-.32,.08,1.68,.083)
			block(1,-b*.62,y-2.21,-.35,.95,.18,.44)
			lamp(pivot,height+.69,-.23,.27)
		else:
			var ht:=height*.72
			for j in [-1,1]:
				var cx:float=j*b*.46
				var sy:float=height if j<0 else ht
				block(0,cx,sy*.5-.71,-.87,b*.32,sy+1.42,1.47,patina)
				for level in [sy*.33,sy*.8,sy]:
					block(1,cx,level,-.49,b*.43,.33,2.22,light)
				if m.id in [5,6,9]:block(5,cx,sy-.32,-.44,b*.33,.079,0.)
			block(1,0,ht*.55,-1.,b,.43,1.31)
			if m.id in [1,3,7]:
				block(1,0,ht*.55+1.45,-1.1,.18,2.91,.236)
				ring(0,ht*.55+3.,minf(.87,b*.31),1,.13,-.68,PI,PI,8)
				block(4,0,ht*.55+3.,-.35,.186,.17,0.)
		ridges+=1
		if ridges>=(5 if trim else 11):break


# Close views for the imposing end of a district. Kept in the same mesh
# batches as the walls. No extra physics object or per-frame function.
func detail44():
	var y:=minf((minf(h-.23,3.8))*.58,2.1)
	var t:=minf(h-.23,3.8)
	var r:=minf(.86,t*.31)
	var run:=b*.88
	var span:=minf(b*.54,1.66)
	match m.id:
		2,5:
			var water:=y-.28*r
			block(1,0,water,.258,b*1.93,.035,0.,light)
			for i in 12:
				block(1,run*.81,water+(i-4)*.085,.267,.13 if i%3 else .29,.026,0.,light)
			for j in 3:
				lead(-run*.72+j*.085,y+.65*r,-run*.23,water,.2+j*.075,.251,1,.031)
			lamp(run*.81,y+.62*r,.293,.48,5)
		3:
			for i in range(-2,3):
				var x:float=i*b*.36
				block(5 if i==-1 else 4,x,y+.095,.158,b*.231,.035,0.)
				block(1,x,y,.169,.054,r*.51,.035)
				for s in [-1,1]:
					block(1,x+b*.151*s,y-.12,.224,.098,r*1.96,.21)
			for j in range(-2,3):bar(2,j*.36,y-r*.88,j*.36+.19,y-r*.48,.194,.079,light,.041)
		7:
			# Narrow observation ports, recessed twin bores and heat shield.
			for j in [-1,1]:
				for i in [1,2]:
					var x:float=j*i*b*.36
					block(4,x,y-.082,.202,b*.19,.052,.044)
					ring(x,y+.12,r*.22,1,.093,.256,0.,TAU,8)
					block(1,x,y+.105,.258,.174,.163,.054,dark)
				bar(1,j*b*.85,t-.16,j*b*.68,y+.7*r,.27,.15,patina,.18)
			glyph(0,y+.38*r,.53,0,.24)
		9,24:
			var x:=run*.57
			for i in 9:
				var sy:float=.36+i*(t-.51)/9.
				block(1,x,sy,.259,.53 if i%3==0 else .22,.059,.03,light)
				if i%3==0:block(5,x,sy,.271,.24,.044,0.)
			if m.id==24:
				block(1,-x,y,.25,.23,t*.79,.191)
				for k in range(-2,3):
					bar(1,-x-.31,y+.36*k,-x+.29,y+.36*k,.305,.078,light,.14)
				block(5,0,t-.16,.273,minf(1.71,b*.75),.059,0.)
				for j in [-1,1]:lamp(j*run*.83,y,.241,.52,5,PI*.5)
		12,15:
			if m.id==12:
				# Forging tongs over the rollers.
				for i in [-1,1]:
					var x:float=i*span*.51
					bar(1,x,t-.16,x*.54,y,.242,.225,light,.215)
					bar(2,x*.55,y,x*.83,y-.33,.235,.175)
					ring(x*.55,y,.154,1,.085,.261,0.,TAU,8)
				block(4,0,1.141,.246,b*1.71,.053,.015)
				glyph(0,t-.49,.629,3,.239)
			else:
				for i in [-1,1]:
					block(1,i*.31,y+(t-y)*.5,.251,.086,t-y,.115)
					lead(i*run*.75,t-.17,i*run*.57,1.35,.32,.243)
				block(1,0,y+.218,.246,.78,.41,.136)
				glyph(0,y+.227,.35,2,.259)
				for j in 3:block(1,-b*.61+.82*j,.418,.191,.096,.762)
				block(5,0,t-.089,.287,span*1.72,.071,0.)
			for k in [-1,1]:lamp(k*run*.827,t*.73,.241,.608,4,PI*.5)
		13,17:
			for i in 7:
				glyph((i-3)*b*.226,.51,minf(.397,b*.19),3 if m.id==13 else 0,.26)
			block(1,0,.268,.268,b*1.81,.061)
		20:
			for s in [-1,1]:
				var x:float=s*run*.73
				var g:=4 if s==1 else 5
				block(1,x,y,.135,.55,1.64,.127)
				block(g,x,y-.47,.23,.27,.055,0.)
				block(g,x,y+.64,.235,.27,.092,0.)
				block(0,x,y-.75,.162,.72,.16,.14)
				for i in range(3):
					var loc:float=s*(.22+i*.056)
					lead(x,y+.24+i*.116,loc,y+.42*s+i*.083,.68+.13*i,.213,1,.046)
					bar(g,loc,y+.42*s+i*.083,loc-.113*s,y+.4*s+.16+i*.081,.224,.038)
				glyph(x,y+.99,minf(.45,b*.19),3,.247)
			block(2,0,y+.15,.085,.61,1.98,.082,dark)
			for i in 4:
				bar(2,.25*(i%2)-.14,y-.7+i*.43,.25*((i+1)%2)-.14,y-.27+i*.43,.169,.098)
			shine(0,y-.31,.76,4,3.15)
		23:
			for j in 4:
				var cx:float=(j-1.5)*run*.447
				block(1,cx,y+.83*r,.22,.115,r*.82)
				block(4,cx,y+.56*r,.26,.087,.15,0.)
			block(2,0,.36,.19,run*1.85,.18)
		26:
			for side in [-1,1]:
				block(1,side*b*.72,y,.235,.13,t*.82,.148)
				for z in range(7):
					var x:float=b*side*.72
					block(1,x,.37+z*(t-.59)/7.,.269,.259 if z%2 else .085,.143,.093)
			lead(-b*.77,t-.11,b*.26,t-.11,.47,.3,1,.081)
			lamp(-b*.31,t-.58,.31,.521)
		27,28,29:
			for k in [-1,1]:
				var x:float=k*b*.66
				for z in 6:
					var v:float=t*(z+1)/7.
					var amp:float=sin((z+1)*PI/7.)*.535
					bar(1,x,v,x-k*amp,v+.18,.199,.12,light,.153)
					bar(2,x-k*amp,v+.18,x-k*amp*.81,v+.31,.209,.081)
					if z==2 or z==5:block(4,x,v,.263,.081,.127,0.)
		32:
			for j in range(-1,2):
				for k in [-1,1]:
					var x:float=j*run*.61+k*.25
					bar(1,x,y-.57,x,y+.66,.239,.059,patina)
					block(4,x,y+.18,.243,.04,.419,0.)

