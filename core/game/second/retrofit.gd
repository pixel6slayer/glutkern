extends RefCounted
## Location-specific additions, keyed by line references. Dimensions, heights
## and wall normals are determined from the mounted level, never stored meshes.
const Map=preload("res://second/map.gd")
const LEDGES={5:[710],20:[560,558,559],21:[288,278,236],29:[940,1045],6:[242,243,218,302],8:[600,630],13:[919,929,932],15:[739,743,1128,1166,1261]}
# Explicit take-offs for a gap the planar adjacency graph can't see. A jump
# link is a navigation instruction only. No collision/warp or forced movement.
static func gap(m,j:int,k:int,t:float,u:float):
	if maxi(j,k)>=m.lines.size():return
	var a=m.lines[j]
	var b=m.lines[k]
	if a.q<0 or b.q<0 or (a.flags|b.flags)&1:return
	var x:Vector2=a.a.lerp(a.b,t)
	var y:Vector2=b.a.lerp(b.b,u)
	var dir:=x.direction_to(y)
	var from=m.leaves[m.locate(x-dir*6.)]
	var to=m.leaves[m.locate(y+dir*6.)]
	var s=m.sectors[from.s]
	var q=m.sectors[to.s]
	if x.distance_to(y)>186. or absf(q.f-s.f)>60. or m.sector((x+y)*.5).f>=minf(q.f,s.f):return
	for step in [[from,to,x,y,dir,j],[to,from,y,x,-dir,k]]:
		step[0].links.append({"to":step[1].id,"j":step[5],"width":28.,"p":step[2],"dir":step[4],"jump":step[3]})
static func apply(m):
	if m.id==29:gap(m,348,276,.38,.28)
	if m.id==22:gap(m,282,284,.5,.5)
	for j in LEDGES.get(m.id,[]):
		if j>=m.lines.size():continue
		var w=m.lines[j]
		if w.q<0 or w.flags&1 or w.v.length()<31.:continue
		var a=m.sectors[w.s]
		var b=m.sectors[w.q]
		if a.f>b.f:
			var tmp=a
			a=b
			b=tmp
		var rise:float=b.f-a.f
		if rise<70 or rise>390 or minf(a.c,b.c)-b.f<55.:continue
		var n:Vector2=w.v.orthogonal().normalized()*(1. if a.id==w.s else -1.)
		var center:Vector2=(w.a+w.b)*.5
		var count:=ceili(rise/63.)
		var width:=minf(62.,w.v.length()*.78)
		var run:=minf(33.,100./(count-1))
		var ok:=true
		for i in range(1,count):
			for side in [-.48,0.,.48]:
				var p:Vector2=center+n*(i-.1)*run+w.v.normalized()*width*side
				if m.sector(p).id!=a.id:ok=false
		if not ok:continue
		w.ledge={"p":center,"n":n,"span":width,"run":run,"rise":rise/count,"count":count,"top":b.f}
		for cell in m.leaves:
			if cell.s!=a.id:continue
			for link in cell.links:
				if link.j==j and link.p.distance_to(center)<maxf(width,w.v.length()*.49):
					link.ledge=w.ledge
	# Card in a barred slit. Touch from the front apron like the classic
	# pickup radius did, without opening collision for projectiles or actors.
	for t in m.things:
		if not t.type in Map.KEY:continue
		var s=m.sectors[t.s]
		if s.c-s.f>=48.:continue
		for j in s.walls:
			var w=m.lines[j]
			if w.q<0:continue
			var p:=Geometry2D.get_closest_point_to_segment(t.p,w.a,w.b)
			if p.distance_to(t.p)>15.:continue
			var pos:Vector2=p+w.v.orthogonal().normalized()*(8 if w.q==s.id else -8)
			var q=m.sector(pos)
			if q.c-q.f<48. or absf(q.f-s.f)>28.:continue
			t.p=pos
			t.s=q.id
			t.cell=m.locate(pos)
			break

static func build(world):
	for w in world.m.lines:
		if not w.has("ledge"):continue
		var l=w.ledge
		var angle:float=w.v.angle()
		var stone:bool=world.m.id>20
		for i in range(1,l.count):
			var p:=Map.xyz(l.p+l.n*(i-.5)*l.run,l.top-l.rise*i)
			var width:float=l.span*Map.X
			var run:float=l.run*Map.X
			var deep:float=l.rise*(l.count-i)*Map.Y
			world.slab(p-Vector3.UP*.5*deep,Vector3(width,deep,run),("STONE2" if stone else "METAL2"),true,angle)
			world.slab(p+Map.xyz(l.n,l.rise*0.)*(l.run*.5)-Vector3.UP*.096,Vector3(width,.145,.05),"STEP1" if stone else "SUPPORT3",false,angle,.034,.32)
			if not stone:
				for side in [-1,1]:
					world.box(p+Map.xyz(w.v.normalized()*l.span*side*.4,0.)+Vector3.UP*.008,Vector3(.065,.024,.52),"arc_core",false,angle)
