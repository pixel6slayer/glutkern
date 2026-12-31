extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Only the directory and the requested map are read. Positions and BSP operations
## stay in the archive's XY plane, including sidedness. Z up becomes world Y.
const X:=.058
const Y:=.036
const BLOCKS:={"THINGS":10,"LINEDEFS":14,"SIDEDEFS":30,"VERTEXES":4,"SEGS":12,"SSECTORS":4,"NODES":28,"SECTORS":26}
const LOCK:={26:1,32:1,99:1,27:2,34:2,136:2,137:2,28:4,33:4,134:4,135:4}
const KEY:={5:1,40:1,6:2,39:2,13:4,38:4}
const MANUAL:=[1,26,27,28,31,32,33,34,117,118]
const EXITS:=[11,51,52,124]
const USE:=[7,11,15,18,20,23,42,45,49,51,60,61,62,63,67,68,70,71,99,102,103,112,114,115,116,123,127,131,134,135,136,137,138,139,140]
const REPEAT:=[1,26,27,28,42,45,46,60,61,62,63,67,68,70,73,74,77,83,86,87,88,89,90,91,94,97,99,105,106,114,115,116,117,120,123,126,134,136,138,139]
const DOORS:=[1,2,3,4,16,26,27,28,31,32,33,34,42,46,61,63,86,90,99,103,105,106,109,110,112,114,115,116,117,118,134,135,136,137]
const LIFTS:=[62,88,120,123]
const WARP:=[39,97,125,126]
var id:int
var things:Array=[]
var lines:Array=[]
var sides:Array=[]
var verts:=PackedVector2Array()
var sectors:Array=[]
var leaves:Array=[]
var nodes:Array=[]
var tags:Dictionary={}
var bin:Dictionary={}
var triggers:Array=[]
var start:Dictionary={}
var tele:Dictionary={}
var edges:=0
var bounds:Rect2
var archive
var revision:=0

static func xyz(p:Vector2,h:float)->Vector3:return Vector3(p.x*X,h*Y,-p.y*X)
static func xy(p:Vector3)->Vector2:return Vector2(p.x,-p.z)/X
static func lump(b:PackedByteArray,o:int)->String:return b.slice(o,o+8).get_string_from_ascii().to_upper()
static func vec(b:PackedByteArray,o:int)->Vector2:return Vector2(b.decode_s16(o),b.decode_s16(o+2))
static func next(m:int,secret:=false)->int:
	if secret and m in [15,31]:return 31 if m==15 else 32
	if m in [31,32]:return 16
	return 0 if m==30 else m+1

func read(path:String,m:int)->String:
	if m<1 or m>32:return Lex.t("map_error.00")
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<12 or f.get_buffer(4).get_string_from_ascii()!="IWAD":return Lex.t("map_error.01")
	var n:=f.get_32()
	var pos:=f.get_32()
	if n<10 or n>30000 or pos+n*16>f.get_length():return Lex.t("map_error.02")
	f.seek(pos)
	var idx:=f.get_buffer(n*16)
	var data:Dictionary={}
	var marker:="MAP%02d"%m
	var found:=false
	for i in range(0,n*16,16):
		var k:=lump(idx,i+8)
		if k==marker:
			found=true
			continue
		if not found:continue
		if not BLOCKS.has(k) or data.has(k):break
		var at:=idx.decode_u32(i)
		var length:=idx.decode_u32(i+4)
		if length==0 or length>2097152 or length%BLOCKS[k] or at+length>f.get_length():return marker+" · "+k+Lex.t("map_error.03")
		f.seek(at)
		data[k]=f.get_buffer(length)
	if data.size()!=BLOCKS.size():return marker+Lex.t("map_error.04")
	id=m
	return decode(data)

func decode(d:Dictionary)->String:
	var b:PackedByteArray=d.VERTEXES
	for i in range(0,b.size(),4):
		var p:=vec(b,i)
		bounds=Rect2(p,Vector2.ZERO) if verts.is_empty() else bounds.expand(p)
		verts.append(p)
	b=d.SECTORS
	for i in range(0,b.size(),26):
		var tag:=b.decode_u16(i+24)
		var k:=sectors.size()
		if not tags.has(tag):tags[tag]=[]
		tags[tag].append(k)
		var fl:=b.decode_s16(i)
		var ce:=b.decode_s16(i+2)
		sectors.append(dict_sec(k,fl,ce,lump(b,i+4),lump(b,i+12),b.decode_s16(i+20),b.decode_u16(i+22),tag))
	b=d.SIDEDEFS
	for i in range(0,b.size(),30):
		var s:=b.decode_u16(i+28)
		if s>=sectors.size():return Lex.t("map_error.05")
		sides.append({"uv":vec(b,i),"up":lump(b,i+4),"lo":lump(b,i+12),"mid":lump(b,i+20),"s":s})
	b=d.LINEDEFS
	for i in range(0,b.size(),14):
		var a:=b.decode_u16(i)
		var z:=b.decode_u16(i+2)
		var r:=b.decode_u16(i+10)
		var l:=b.decode_u16(i+12)
		if maxi(a,z)>=verts.size() or r>=sides.size() or (l!=65535 and l>=sides.size()):return Lex.t("map_error.06")
		var j:=lines.size()
		var s:int=sides[r].s
		var q:int=sides[l].s if l!=65535 else -1
		var act:=b.decode_u16(i+6)
		var tag:=b.decode_u16(i+8)
		var flags:=b.decode_u16(i+4)
		var w:={"j":j,"a":verts[a],"b":verts[z],"v":verts[z]-verts[a],"flags":flags,"act":act,"tag":tag,"r":r,"l":l,"s":s,"q":q,"used":false,"on":0.,"cells":[]}
		lines.append(w)
		if act and act!=48:triggers.append(j)
		sectors[s].walls.append(j)
		if q>=0 and q!=s:
			sectors[q].walls.append(j)
			if not sectors[s].near.has(q):sectors[s].near.append(q)
			if not sectors[q].near.has(s):sectors[q].near.append(s)
		var rect:=Rect2(w.a,w.v).abs().grow(3)
		for x in range(floori(rect.position.x/128),floori(rect.end.x/128)+1):
			for y in range(floori(rect.position.y/128),floori(rect.end.y/128)+1):
				var t:=Vector2i(x,y)
				if not bin.has(t):bin[t]=[]
				bin[t].append(j)
	b=d.NODES
	for i in range(0,b.size(),28):
		var ch:=[b.decode_u16(i+24),b.decode_u16(i+26)]
		for c in ch:
			if (c<32768 and c>=nodes.size()) or c>=32768+d.SSECTORS.size()/4:return Lex.t("map_error.07")
		nodes.append({"p":vec(b,i),"v":vec(b,i+4),"ch":ch})
	b=d.SSECTORS
	var g:PackedByteArray=d.SEGS
	for i in range(0,b.size(),4):
		var count:=b.decode_u16(i)
		var first:=b.decode_u16(i+2)
		if count==0 or (first+count)*12>g.size():return Lex.t("map_error.08")
		var segs:=[]
		var s:=-1
		for j in range(first*12,(first+count)*12,12):
			var k:=g.decode_u16(j+6)
			var back:=g.decode_u16(j+8)
			if k>=lines.size() or back>1 or (back and lines[k].q<0):return Lex.t("map_error.09")
			if s<0:s=lines[k].q if back else lines[k].s
			segs.append(k if not back else ~k)
		sectors[s].cells.append(leaves.size())
		leaves.append({"s":s,"id":leaves.size(),"segs":segs,"poly":PackedVector2Array(),"p":Vector2.ZERO,"links":[]})
	var rct:=bounds.grow(8.)
	if not partition(nodes.size()-1,PackedVector2Array([rct.position,Vector2(rct.end.x,rct.position.y),rct.end,Vector2(rct.position.x,rct.end.y)]),0):return Lex.t("map_error.10")
	connect_cells()
	b=d.THINGS
	for i in range(0,b.size(),10):
		var p:=vec(b,i)
		var cell:=locate(p)
		var s:int=leaves[cell].s
		var t:={"id":things.size(),"p":p,"angle":b.decode_u16(i+4),"type":b.decode_u16(i+6),"flags":b.decode_u16(i+8),"cell":cell,"s":s}
		things.append(t)
		if t.type==1:start=t
		if t.type==14 and not tele.has(sectors[s].tag):tele[sectors[s].tag]=t
	load("res://second/retrofit.gd").apply(self)
	return "" if not start.is_empty() else Lex.t("map_error.11")

static func dict_sec(k,f,c,a,b,light,act,tag)->Dictionary:
	return {"id":k,"f":float(f),"c":float(c),"floor0":f,"ceil0":c,"tile":a,"roof":b,"light":light,"act":act,"tag":tag,"near":[],"cells":[],"walls":[],"dynamic":false}

func locate(p:Vector2)->int:
	var i:=nodes.size()-1
	while i<32768:
		var n:Dictionary=nodes[i]
		i=n.ch[1 if n.v.cross(p-n.p)>0 else 0]
	return i-32768

func sector(p:Vector2)->Dictionary:return sectors[leaves[locate(p)].s]
func ground(p:Vector2)->Vector3:return xyz(p,sector(p).f)
func around(p:Vector2,r:float)->Dictionary:
	var ids:={}
	for x in range(floori((p.x-r)/128),floori((p.x+r)/128)+1):
		for y in range(floori((p.y-r)/128),floori((p.y+r)/128)+1):
			for j in bin.get(Vector2i(x,y),[]):ids[j]=true
	return ids

static func clip(poly:PackedVector2Array,a:Vector2,v:Vector2)->PackedVector2Array:
	var out:=PackedVector2Array()
	if poly.size()<3:return out
	var x:=poly[-1]
	var f:=v.cross(x-a)
	for y in poly:
		var h:=v.cross(y-a)
		if (f>0)!=(h>0):out.append(x.lerp(y,clampf(f/(f-h),0.,1.)))
		if h<=0:out.append(y)
		x=y
		f=h
	return out

func partition(i:int,poly:PackedVector2Array,depth:int)->bool:
	if depth>220:return false
	if i<32768:
		var n:Dictionary=nodes[i]
		return partition(n.ch[0],clip(poly,n.p,n.v),depth+1) and partition(n.ch[1],clip(poly,n.p,-n.v),depth+1)
	var cell:Dictionary=leaves[i-32768]
	if cell.has("visited"):return false
	cell.visited=true
	for k in cell.segs:
		var w:Dictionary=lines[k if k>=0 else ~k]
		poly=clip(poly,w.a,w.v if k>=0 else -w.v)
		if k>=0:w.cells.append(cell.id)
	var p:=Vector2.ZERO
	var pts:=PackedVector2Array()
	for x in poly:
		if pts.size() and (x.distance_squared_to(pts[-1])<.0004 or x.distance_squared_to(pts[0])<.0004):continue
		pts.append(x)
		p+=x
	if pts.size()>=3:
		cell.p=p/pts.size()
		cell.poly=pts
	return true

# Split even T-junctions at every BSP plane on the opposite side. A link
# includes the walkable interval, not just a pair of neighbouring sectors.
func connect_cells():
	for cell in leaves:
		var poly:PackedVector2Array=cell.poly
		for j in poly.size():
			var a:=poly[j-1]
			var b:=poly[j]
			if a.distance_to(b)<.5:continue
			var norm:=(b-a).orthogonal().normalized()
			var wall:=-1
			for k in cell.segs:
				var w:Dictionary=lines[k if k>=0 else ~k]
				if w.v.length_squared()>.1 and absf(w.v.normalized().cross(a-w.a))<.08 and absf(w.v.normalized().cross(b-w.a))<.08:
					wall=w.j
					break
			var shift:=norm*.25
			split(cell,a+shift,b+shift,shift,wall,nodes.size()-1)

	# A long edge can have a narrow opening at one end. Link the reverse
	# half even when the midpoint of the longer edge falls inside a wall.
	for c in leaves:
		for l in c.links:
			var target=leaves[l.to]
			var other:=false
			for r in target.links:
				if r.to==c.id and r.j==l.j:
					other=true
					break
			if not other:
				target.links.append({"to":c.id,"p":l.p,"j":l.j,"width":l.width,"dir":-l.dir})
				edges+=1

func split(c:Dictionary,a:Vector2,b:Vector2,offset:Vector2,j:int,i:int):
	while i<32768:
		var n:Dictionary=nodes[i]
		var f:float=n.v.cross(a-n.p)
		var h:float=n.v.cross(b-n.p)
		if (f>0)!=(h>0):
			var p:=a.lerp(b,f/(f-h))
			split(c,a,p,offset,j,n.ch[int(f>0)])
			a=p
		i=n.ch[int(h>0)]
	var t:Dictionary=leaves[i-32768]
	if t==c or t.poly.size()<3 or a.distance_squared_to(b)<.15:return
	# Restrict the portal to the part *inside* the other convex leaf.
	# Its centre alone misses short openings into a recessed corridor.
	var cut0:=0.
	var cut1:=1.
	for index in t.poly.size():
		var vertex:Vector2=t.poly[index-1]
		var side:Vector2=t.poly[index]-vertex
		var left:=side.cross(a-vertex)
		var right:=side.cross(b-vertex)
		if left<0 and right<0:return
		if left<0:cut0=maxf(cut0,left/(left-right))
		if right<0:cut1=minf(cut1,left/(left-right))
		if cut1<=cut0:return
	var end:=a.lerp(b,cut1)
	a=a.lerp(b,cut0)
	b=end
	if a.distance_squared_to(b)<.15:return
	var mid:Vector2=(a+b)*.5
	var m:=mid-offset
	var matched:=-1
	for k in c.segs+t.segs:
		var w:Dictionary=lines[k if k>=0 else ~k]
		if Geometry2D.get_closest_point_to_segment(m,w.a,w.b).distance_to(m)<.7:
			matched=w.j
			break
	if matched<0 and t.s!=c.s:
		for k in sectors[c.s].walls:
			var w:Dictionary=lines[k]
			if (w.q==t.s or w.s==t.s) and Geometry2D.get_closest_point_to_segment(m,w.a,w.b).distance_to(m)<2:
				matched=k
				break
		if matched<0:return
	if matched>=0 and (lines[matched].q<0 or lines[matched].flags&1):return
	c.links.append({"to":t.id,"j":matched,"p":m,"dir":offset.normalized(),"width":a.distance_to(b)})
	edges+=1
