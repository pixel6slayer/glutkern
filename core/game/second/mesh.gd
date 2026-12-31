extends RefCounted
## A render batch owns geometry with one transform. Moving lips belong to the
## *neighbour's* floor/ceiling. No triangle cooking is done during animation.
const Map=preload("res://second/map.gd")
var m
var root
var batches:Dictionary={}
var materials:Dictionary={}
var surfaces:Dictionary={}
var animations:Array=[]
var scroll:Array=[]
var switches:Dictionary={}
var accents:Array=[]
var triangle_count:=0
var movers:Dictionary={}
var placeholder:=0
var emissive:={"LAVA":Color("ff682e"),"FIRE":Color("ff8c35"),"NUK":Color("8ee847"),"LITE":Color("fde7b1"),"GLOW":Color("98fbea"),"TLITE":Color("ffffd8"),"FLAT17":Color("ffa050"),"BLOD":Color("ed4030"),"REDWALL":Color("ff4031"),"SW":Color("ffa458"),"EXIT":Color("ff8142"),"COMP":Color("56cfff"),"GST":Color("71dcaa"),"SFLR":Color("e84423")}
const ANIM=[["NUKAGE1","NUKAGE2","NUKAGE3"],["FWATER1","FWATER2","FWATER3","FWATER4"],["LAVA1","LAVA2","LAVA3","LAVA4"],["BLOOD1","BLOOD2","BLOOD3"],["RROCK05","RROCK06","RROCK07","RROCK08"],["SLIME01","SLIME02","SLIME03","SLIME04"],["SLIME05","SLIME06","SLIME07","SLIME08"],["SLIME09","SLIME10","SLIME11","SLIME12"],["FIREWALA","FIREWALB","FIREWALC"],["FIREBLU1","FIREBLU2"],["DBRAIN1","DBRAIN2","DBRAIN3","DBRAIN4"],["BLODGR1","BLODGR2","BLODGR3","BLODGR4"]]
func tone(tex:String)->Color:
	for prefix in emissive:
		if prefix in tex:return emissive[prefix]
	return Color.BLACK
func make(key:String)->StandardMaterial3D:
	if materials.has(key):return materials[key]
	var fields:=key.split("|")
	var tex:=fields[0]
	var mat:=StandardMaterial3D.new()
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.albedo_texture=Doom.wall(tex)
	mat.roughness=.91
	if tex.begins_with("SKY"):
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if fields[1]=="1":
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.43
	var col:=tone(tex)
	if col!=Color.BLACK:
		mat.emission_enabled=true
		mat.emission=col
		mat.emission_texture=mat.albedo_texture
		mat.emission_energy_multiplier=1.35 if ("LITE" in tex or "FIRE" in tex or "LAVA" in tex) else .43
	if "WATER" in tex or "SLIME" in tex or "NUKAGE" in tex or "BLOOD" in tex:
		mat.roughness=.18
		mat.metallic=.23
	elif "METAL" in tex or "SHAWN" in tex or "SILVER" in tex:
		mat.metallic=.34
		mat.roughness=.41
	if tex.begins_with("BFALL") or tex.begins_with("SFALL"):
		mat.roughness=.24
		mat.metallic=.14
	elif tex.begins_with("PIPE") or tex.begins_with("TEKGREN") or tex=="BRWINDOW":
		mat.metallic=.32
		mat.roughness=.28 if tex=="BRWINDOW" else .45
	elif tex in ["FLOOR4_8","FLOOR4_6","FLOOR0_1","FLAT14","FLAT20","FLAT23","FLAT5_4","CEIL5_2"]:
		mat.roughness=.34
		mat.metallic=.13
	if fields[2]=="1":scroll.append(mat)
	for seq in ANIM:
		if tex in seq:
			var frames:=[]
			for f in seq:
				if Doom.lib.directory.has(f) or Doom.lib.defs.has(f):frames.append(Doom.wall(f))
			if not frames.is_empty():animations.append([mat,frames,seq.find(tex)])
			break
	if fields[3]!="":
		var j:=int(fields[3])
		if not switches.has(j):switches[j]=[]
		var other:=tex.replace("SW1","SW2") if tex.begins_with("SW1") else tex.replace("SW2","SW1")
		if other!=tex and Doom.lib.defs.has(other):switches[j].append([mat,mat.albedo_texture,Doom.wall(other)])
	materials[key]=mat
	return mat

func batch(s,axis:String,at:Vector2)->Dictionary:
	var k:="S%d.%d"%[floori(at.x/1536),floori(at.y/1536)]
	if s.dynamic and axis!="":k=axis+str(s.id)
	if not batches.has(k):batches[k]={"hit":PackedVector3Array(),"art":{}}
	return batches[k]

func surf(pack:Dictionary,key:String)->SurfaceTool:
	if not pack.art.has(key):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(make(key))
		pack.art[key]=st
	return pack.art[key]

func vertex(st:SurfaceTool,v:Vector3,n:Vector3,uv:Vector2,col:Color):
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(v)

func shade(s)->Color:
	var l:=clampf(.27+s.light/305.,.29,1.08)
	return Color(l,l,l)

func plane(cell,s,axis:String):
	var poly:PackedVector2Array=cell.poly
	if poly.size()<3:return
	var pack:=batch(s,axis,cell.p)
	var floor_side:=axis=="f"
	var tex:String=s.tile if floor_side else s.roof
	var n:=Vector3.UP if floor_side else Vector3.DOWN
	var sky:=tex=="F_SKY1"
	var st:SurfaceTool
	if not sky:st=surf(pack,tex+"|0|0|")
	var col:=shade(s)
	# Keep the medial approach off the shared physics diagonal. A Jolt
	# ray precisely on both triangle edges can miss a large planar quad.
	var hub:=Map.xyz(cell.p.lerp(poly[0],.17).lerp(poly[1],.13),s[axis])
	for i in poly.size():
		var lhs:=Map.xyz(poly[i-1],s[axis])
		var rhs:=Map.xyz(poly[i],s[axis])
		if (lhs-hub).cross(rhs-hub).length_squared()<.000000001:continue
		pack.hit.append(hub)
		pack.hit.append(rhs if floor_side else lhs)
		pack.hit.append(lhs if floor_side else rhs)
	for i in range(2,poly.size()):
		if absf((poly[i-1]-poly[0]).cross(poly[i]-poly[0]))<.012:continue
		for j in ([0,i,i-1] if floor_side else [0,i-1,i]):
			var x:=Map.xyz(poly[j],s[axis])
			if not sky:vertex(st,x,n,poly[j]*Vector2(1,-1)/64.,col)
		triangle_count+=1

func quad(pack:Dictionary,w,a:Vector2,b:Vector2,lo:float,hi:float,s,side,tex:String,peg:float,mask:=false,solid:=true):
	if lo+.001>=hi or a.distance_squared_to(b)<.01:return
	var vs:=[Map.xyz(a,lo),Map.xyz(a,hi),Map.xyz(b,hi),Map.xyz(b,lo)]
	if solid:
		for i in [0,1,2,0,2,3]:pack.hit.append(vs[i])
	if tex=="":return
	if tex=="-" or not Doom.lib.defs.has(tex):
		tex="METAL2" if m.id<21 else "MARBLE1"
		placeholder+=1
	var dim:=Vector2(Doom.lib.defs[tex][0],Doom.lib.defs[tex][1])
	var key:=tex+"|"+str(int(mask))+"|"+str(int(w.act==48))+"|"+(str(w.j) if tex.begins_with("SW") and w.act else "")
	var st:=surf(pack,key)
	var col:=shade(s)
	var n:Vector3=(vs[2]-vs[0]).cross(vs[1]-vs[0]).normalized()
	var length:=a.distance_to(b)
	for i in [0,1,2,0,2,3]:
		var uv:Vector2=(side.uv+Vector2(length if i>=2 else 0.,peg-(hi if i in [1,2] else lo)))/dim
		vertex(st,vs[i],n,uv,col)
	triangle_count+=2
	var light:=tone(tex)
	if light!=Color.BLACK and hi-lo<640. and hi-lo>=12 and length>=14:
		accents.append([Map.xyz((a+b)*.5,(hi+lo)*.5)+n*.65,light,4. if "LITE" in tex or "FIRE" in tex else 2.2,s.id])

func height(t:String)->float:return Doom.lib.defs[t][1] if Doom.lib.defs.has(t) else 128.
func wall(w,back:bool):
	var a:Vector2=w.b if back else w.a
	var b:Vector2=w.a if back else w.b
	var side=m.sides[w.l if back else w.r]
	var s=m.sectors[side.s]
	var fixed:=batch(s,"",a)
	if w.q<0:
		quad(fixed,w,a,b,minf(s.f,s.c)-(640 if s.dynamic else 0),maxf(s.c,s.f)+(640 if s.dynamic else 0),s,side,side.mid,s.f+height(side.mid) if w.flags&16 else s.c)
		return
	var t=m.sectors[w.s if back else w.q]
	var moving:bool=s.dynamic or t.dynamic
	if w.flags&1:
		quad(fixed,w,a,b,minf(s.f,t.f)-512,maxf(t.c,s.c)+512,s,side,"",0.)
	if s!=t:
		var low:float=minf(s.f,t.f)-640 if moving else s.f
		var high:float=maxf(s.c,t.c)+640 if moving else s.c
		quad(batch(t,"f",a),w,a,b,low,t.f,s,side,side.lo,s.c if w.flags&16 else t.f)
		var sky:bool=s.roof=="F_SKY1" and t.roof=="F_SKY1"
		quad(batch(t,"c",a),w,a,b,t.c,high,s,side,"" if sky else side.up,s.c if w.flags&8 else t.c+height(side.up))
	if side.mid!="-":
		var lo:=maxf(s.f,t.f)
		var hi:=minf(s.c,t.c)
		var th:=height(side.mid)
		var top:float=(lo+th if w.flags&16 else hi)+side.uv.y
		quad(fixed,w,a,b,maxf(lo,top-th),minf(hi,top),s,side,side.mid,top-side.uv.y,true,false)

func build(world,data):
	root=world
	m=data
	for c in m.leaves:
		var s=m.sectors[c.s]
		plane(c,s,"f")
		plane(c,s,"c")
	for w in m.lines:
		wall(w,false)
		if w.q>=0:wall(w,true)
	for key in batches:
		var pack=batches[key]
		var body:=StaticBody3D.new()
		root.add_child(body)
		if key[0]!="S":
			movers[key]=body
			if key[0]=="f":body.set_meta("iwad_floor",true)
		if not pack.hit.is_empty():
			var shape:=ConcavePolygonShape3D.new()
			shape.set_faces(pack.hit)
			var col:=CollisionShape3D.new()
			col.shape=shape
			body.add_child(col)
		var mesh:=ArrayMesh.new()
		for k in pack.art:
			var st:SurfaceTool=pack.art[k]
			st.index()
			st.commit(mesh)
		if mesh.get_surface_count():
			var obj:=MeshInstance3D.new()
			obj.mesh=mesh
			body.add_child(obj)
			if key[0]=="f":surfaces[key]=obj
	batches.clear()

func sync(ops):
	for k in ops.modified:
		var s=m.sectors[k]
		for axis in ["f","c"]:
			var key:String=axis+str(k)
			if movers.has(key):movers[key].position.y=(s[axis]-(s.floor0 if axis=="f" else s.ceil0))*Map.Y
		var key:="f"+str(k)
		if surfaces.has(key) and not ops.jobs.has(k) and s.tile!="F_SKY1":
			var obj=surfaces[key]
			if obj.mesh.get_surface_count() and obj.mesh.surface_get_material(0)!=make(s.tile+"|0|0|"):
				obj.set_surface_override_material(0,make(s.tile+"|0|0|"))
	ops.modified.clear()

var last_tick:=-1
func animate(t:float):
	var now:=floori(t*5.)
	if now==last_tick:return
	last_tick=now
	for a in animations:
		a[0].albedo_texture=a[1][(now+a[2])%a[1].size()]
		if a[0].emission_enabled:a[0].emission_texture=a[0].albedo_texture
	for mat in scroll:mat.uv1_offset.x=-t*.32
	for j in switches:
		for v in switches[j]:
			v[0].albedo_texture=v[1 if not m.lines[j].on else 2]
			if v[0].emission_enabled:v[0].emission_texture=v[0].albedo_texture
