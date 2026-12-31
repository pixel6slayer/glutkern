extends RefCounted
const Lex=preload("res://i18n/lex.gd")
const Map=preload("res://second/map.gd")
var world
var m
var ops
var survey:=false
var skill:=1
var pin:=Vector3.INF
var label:=""
func setup(w):
	world=w
	m=w.m
	ops=w.ops
	index()
var busy:=false
var slice_end:=0
var refresh:=0.
var previous_pin:=Vector2.INF
var live:=false
func budget()->bool:
	if not live or Time.get_ticks_usec()<slice_end:return true
	if not is_instance_valid(world) or not world.is_inside_tree():return false
	await world.get_tree().physics_frame
	if not is_instance_valid(world) or not world.is_inside_tree():return false
	slice_end=Time.get_ticks_usec()+1280
	return true

func clear(a:Vector2,b:Vector2,jump:=false)->bool:
	for j in m.around((a+b)*.5,a.distance_to(b)*.51+2):
		var w=m.lines[j]
		if Geometry2D.segment_intersects_segment(a,b,w.a,w.b)==null:continue
		if w.q<0 or w.flags&1:return false
		var s=m.sectors[w.s]
		var t=m.sectors[w.q]
		if minf(s.c,t.c)-maxf(s.f,t.f)<48. or absf(t.f-s.f)>(66. if jump else 24.):return false
	return true

# Forward chaining over real portals. The first dependency of a hypothetical
# route is returned as the current objective. Only its already open prefix
# can generate HUD pins. Recompute on a change of cell or mechanism state.
const Op=preload("res://second/actions.gd")
const NAMES={1:"BLAUER SCHLÜSSEL",2:"GELBER SCHLÜSSEL",4:"ROTER SCHLÜSSEL"}
var points:Dictionary={}
var goal:Dictionary={}
var path:Array=[]
var previous:Dictionary={}
var access:Dictionary={}
var pending:Array=[]
var unlocked:Dictionary={}
var cards:Dictionary={}
var waiting:Dictionary={}
var opened:Dictionary={}
var from_cell:=-1
var change:=-1
var last_calc:=-1.
var cache:Dictionary={}
var debug:=""
var secret_run:=false
var floor_guard:Dictionary={}
var stops:Dictionary={}
var skip:Dictionary={}
var by_sector:Dictionary={}
var tries:=0

func add(cell:int,target:Dictionary):
	if not points.has(cell):points[cell]=[]
	points[cell].append(target)
func index():
	for t in m.things:
		if t.type in Map.KEY and not t.flags&16 and t.flags & (1 << (world.h.difficulty if world!=null else skill)):
			var bit:int=Map.KEY[t.type]
			add(t.cell,{"cell":t.cell,"j":-bit,"p":t.p,"kind":"key","name":NAMES[bit]})
	for j in m.triggers:
		var w=m.lines[j]
		for k in ops.targets(w):
			if w.act in Op.LOWER+Op.RAISE+Op.STAIRS+Map.LIFTS:
				floor_guard[k]=true
			if not by_sector.has(k):by_sector[k]=[]
			by_sector[k].append(j)
		if w.act in Map.WARP or w.act in [35,13,138,139,3,16,42,49,73,77,94,110,116,141]:continue
		var named:="SCHALTER"
		var kind:="use"
		if w.act in Map.EXITS:
			kind="exit"
			named="AUSGANG"
		elif w.act in [46,47]:
			kind="shot"
			named="SCHUSS-SCHALTER"
		elif w.act in Map.LIFTS:named="AUFZUG"
		elif w.act in Map.MANUAL:named="TÜR"
		elif w.act not in Map.USE:
			kind="walk"
			named="DURCHGANG"
		var cells:Array=w.cells.duplicate()
		if w.act in [11,51] or w.act in Map.USE or w.act in [46,47]:
			var center:Vector2=w.a.lerp(w.b,.5)
			for distance in [9.,19.,27.]:
				var u:Vector2=center+w.v.orthogonal().normalized()*distance
				var x=m.locate(u)
				var sec=m.sectors[m.leaves[x].s]
				if x not in cells and sec.c-sec.f>=48. and absf(sec.f-m.sectors[w.s].f)<=56. and Geometry2D.is_point_in_polygon(u,m.leaves[x].poly):
					var allowed:=true
					for j2 in m.around(u,32.):
						var z=m.lines[j2]
						if j2!=j and Geometry2D.segment_intersects_segment(u,center,z.a,z.b)!=null and (z.q<0 or z.flags&1 or minf(m.sectors[z.s].c,m.sectors[z.q].c)-sec.f<46.):allowed=false
					if allowed:cells.append(x)
		if cells.is_empty() or kind=="walk" or w.act in [52,124]:
			for d in [1.,-1.]:
				var c:int=m.locate((w.a+w.b)*.5+w.v.orthogonal().normalized()*d)
				if c not in cells:cells.append(c)
		for c in cells:
			var p:=Geometry2D.get_closest_point_to_segment(m.leaves[c].p,w.a,w.b)
			var mid:Vector2=w.a.lerp(w.b,.5)
			if m.locate(mid+w.v.orthogonal().normalized())==c:p=p.lerp(mid,.75)
			add(c,{"cell":c,"j":j,"kind":kind,"name":named,"p":p})
	for c in m.leaves:
		for link in c.links:
			var q=m.leaves[link.to]
			var w=m.lines[link.j] if link.j>=0 else {}
			link.warp=-1
			if link.j>=0 and w.act in [39,97] and m.tele.has(w.tag) and w.v.cross(link.dir)>0:
				link.warp=m.tele[w.tag].cell
			link.closed=link.j>=0 and bool(w.flags&32) and not (m.id==32 and (m.sectors[q.s].tag==666 or m.sectors[c.s].tag==666))
			link.secret=m.sectors[q.s].act==9 and c.s!=q.s
			link.safe=true
			if link.width<18.:
				for j in m.around(link.p,6.):
					var wall=m.lines[j]
					if wall.q>=0 and not wall.flags&1:continue
					if Geometry2D.get_closest_point_to_segment(link.p,wall.a,wall.b).distance_to(link.p)<5.05:
						link.safe=false
						break
func warp_edge(link)->bool:return link.warp>=0 and not m.lines[link.j].used
func pass_edge(a,b,link)->bool:
	if a==b or link.has("ledge"):return true
	if link.has("jump"):return absf(a.f-b.f)<=60. and b.c-b.f>=48.
	if minf(a.c,b.c)-maxf(a.f,b.f)<48.:return false
	if b.f-a.f<=24.1:return true
	if b.f-a.f>81.:return false
	if b.id in floor_guard and b.tag and b.f==b.floor0 and not b.id in ops.jobs and b.id not in opened:return false
	return true

func visit(queue:Array,at:int,reason:Dictionary,prev:int=-1,via:Dictionary={}):
	if at in access:return
	access[at]=reason
	queue.append(at)
	if prev>=0:previous[at]=[prev,via]
func predict(s,req:Dictionary)->Vector3:
	# Min/max support while the mechanism is moving and max ceiling.
	var lo:float=s.f
	var hi:float=s.f
	var top:float=s.c
	if s.id in ops.jobs:
		var job=ops.jobs[s.id]
		if job.axis=="f":
			lo=minf(lo,minf(job.goal,job.home))
			hi=maxf(hi,maxf(job.goal,job.home))
		else:top=maxf(top,maxf(job.goal,job.home))
	elif not req.is_empty():
		var w=m.lines[req.j]
		var d=ops.adjacent(s)
		if w.act in Map.DOORS:top=maxf(top,d.upper-4.)
		elif w.act in Map.LIFTS or w.act in Op.LOWER:lo=d.low
		elif w.act in Op.RAISE or w.act in Op.STAIRS:hi=maxf(hi,d.high)
		elif w.act==87:
			lo=d.low
			hi=d.high
	return Vector3(lo,minf(hi,top-48.),top)
func allowed_goal(q)->bool:
	if q.j<0:return not ops.keys&(-q.j)
	var w=m.lines[q.j]
	if w.used:return false
	if q.j in skip:return false
	if q.kind=="exit":return (w.act in [51,124])==secret_run and not ops.blocked_passage(w)
	if w.flags&32 and not secret_run and w.q>=0 and m.sectors[w.q].act==9:return false
	return true
# Primary objectives, not a recorded trail. A marker is only proposed if a
# live path through the currently loaded map exists. The final destination
# still comes from the mounted linedefs. Optional secrets never get a pin.
const FIRST={2:[-4,-1],3:[-1,-4],5:[-4,-1,-2],6:[-1,-4,-2],9:[-1,-2],11:[-4,-1],12:[-1,-2,609],14:[-4,-1],15:[-2,-1,1259,1370,1369],16:[-1,-4,756],17:[-4,254,491,-1,-2,1101,1135,1199,1227,1228,1229],19:[-1,-4,-2,1176,1185],20:[557,513],21:[-2,316,303,-4,-1,293,204],22:[-1,13,-4],25:[-1],26:[-1,-4,-2],27:[-2,-1,718,717,716,715,727,-4],29:[508,770,786]}
var index_by_id:Dictionary={}
func solve(start:int,custom:Array=[],secret:=false,loose:=false)->Dictionary:
	if points.is_empty():index()
	if not secret and custom.is_empty() and not loose and m.id in FIRST:
		if index_by_id.is_empty():
			for list in points.values():
				for q in list:
					if not q.j in index_by_id:index_by_id[q.j]=[]
					index_by_id[q.j].append(q)
		for j in FIRST[m.id]:
			if m.id==19 and j==-2 and ops.keys&1:continue
			if j not in index_by_id or not allowed_goal(index_by_id[j][0]):continue
			if j>=0 and m.lines[j].act in Map.LOCK and not ops.keys&Map.LOCK[m.lines[j].act]:continue
			if j>=0 and ops.targets(m.lines[j]).any(func(k):return k in ops.activated):
				if not (m.id==15 and j==1369 and m.sectors[8].c<280.):continue
			var attempt=await solve(start,index_by_id[j],false,true)
			if not attempt.is_empty() or live and not is_instance_valid(world):return attempt

	secret_run=secret
	if points.is_empty():index()
	access={}
	previous={}
	waiting={}
	opened=ops.activated
	pending=[]
	cards={}
	unlocked={}
	stops={}
	var extra:={}
	for q in custom:extra[q.cell]=q
	var queue:=[]
	var pos:=0
	var deferred:=[]
	var target:Dictionary={}
	var fallback:Dictionary={}
	var smallest:=INF
	visit(queue,start,{})
	for step in 55:
		while pos<queue.size():
			if live and pos%12==0 and not await budget():return {}
			var id:int=queue[pos]
			pos+=1
			var c=m.leaves[id]
			var s=m.sectors[c.s]
			var dep=access[id]
			if id in extra:
				target=extra[id] if dep.is_empty() else dep
				break
			for q in points.get(id,[]):
				if not allowed_goal(q):continue
				if q.kind=="exit":
					if custom.is_empty():
						target=q if dep.is_empty() else dep
						break
				elif q.kind=="key":
					if not cards.has(-q.j):cards[-q.j]=q if dep.is_empty() else dep
					if fallback.is_empty():fallback=q if dep.is_empty() else dep
				else:pending.append(q)
			if not target.is_empty():break
			for link in c.links:
				if not loose and not link.safe:continue
				if link.j>=0 and ops.blocked_passage(m.lines[link.j]):continue
				if not secret_run and link.secret and not (m.id==19 and m.leaves[link.to].s==52) and m.sectors[c.s].act!=9 and not (m.id==7 and m.sectors[m.leaves[link.to].s].tag==667):continue
				var next:int=link.warp if warp_edge(link) else link.to
				if next in access:continue
				var t=m.sectors[m.leaves[link.to].s]
				if pass_edge(s,t,link):
					visit(queue,next,dep,id,link)
				else:deferred.append([id,next,link,c.s,t.id])
		if not target.is_empty():break
		for i in range(pending.size()-1,-1,-1):
			if live and i%8==0 and not await budget():return {}
			var q=pending[i]
			var w=m.lines[q.j]
			var lock:int=Map.LOCK.get(w.act,0)
			var dep=access[q.cell]
			if lock!=0 and not ops.keys&lock:
				if not cards.has(lock):continue
				if dep.is_empty():dep=cards[lock]
			pending.remove_at(i)
			for k in ops.targets(w):
				var s=m.sectors[k]
				if w.act in Map.DOORS and s.c-s.f>=48. and not k in ops.jobs:continue
				if w.act in Map.LIFTS and s.f<=ops.adjacent(s).low and k not in ops.jobs:continue
				if k in ops.jobs:continue
				if w.act in Op.LOWER and s.f<=ops.adjacent(s).low:continue
				var reason=q if dep.is_empty() else dep
				var chain:Array=ops.stair_chain(k) if w.act in Op.STAIRS else [k]
				for x in chain:
					if not unlocked.has(x):unlocked[x]=[q,reason]
		var follow:=[]
		var ticket:=0
		for edge in deferred:
			ticket+=1
			if live and ticket%8==0 and not await budget():return {}
			if edge[1] in access:continue
			var k:int=edge[4]
			var s=m.sectors[edge[3]]
			var t=m.sectors[k]
			var via=edge[2]
			var req:Dictionary={}
			var ra:Array=unlocked.get(s.id,[])
			var rb:Array=unlocked.get(t.id,[])
			if not ra.is_empty() or not rb.is_empty() or s.id in ops.jobs or k in ops.jobs:
				var u:=predict(s,{} if ra.is_empty() else ra[0])
				var v:=predict(t,{} if rb.is_empty() else rb[0])
				if minf(u.z,v.z)-maxf(u.x,v.x)>=47.95 and v.x-u.y<=81. and u.y>=u.x and v.y>=v.x:
					if not rb.is_empty() and t.f>s.f+24. or not rb.is_empty() and t.c-t.f<48.:req=rb[1]
					elif not ra.is_empty():req=ra[1]
					elif not rb.is_empty():req=rb[1]
					else:req={"cell":edge[0],"p":via.p,"j":-999,"kind":"wait","name":"AUFZUG / TÜR"}
					if req.j>=0 and m.lines[req.j].act in Map.LIFTS and access[edge[0]].is_empty():
						var close:=INF
						for alt in by_sector.get(t.id,[]):
							var door=m.lines[alt]
							if door.used or door.act not in Map.LIFTS:continue
							for pts in door.cells:
								if not pts in access or not access[pts].is_empty():continue
								var platform_point:Vector2=(door.a+door.b)*.5
								if platform_point.distance_to(via.p)<close:
									close=platform_point.distance_to(via.p)
									req={"j":alt,"cell":pts,"p":platform_point,"kind":"use" if door.act in Map.USE else "walk","name":"AUFZUG"}
					if via.j>=0 and m.lines[via.j].act in Map.LIFTS and req.j>=0 and m.lines[req.j].tag==m.lines[via.j].tag and access[edge[0]].is_empty():
						req={"cell":edge[0],"p":via.p,"j":via.j,"kind":"use" if m.lines[via.j].act in Map.USE else "walk","name":"AUFZUG"}
			if not req.is_empty():
				var dep=access[edge[0]]
				visit(queue,edge[1],req if dep.is_empty() else dep,edge[0],via)
			else:
				follow.append(edge)
				stops[k]=true
		deferred=follow
		if pos>=queue.size():break
	if target.is_empty() and not loose:return await solve(start,custom,secret,true)
	if target.is_empty() and not custom.is_empty() and loose and custom[0].j in FIRST.get(m.id,[]):return {}
	if target.is_empty() and not fallback.is_empty():target=fallback
	if target.is_empty():
		for edge in deferred:
			for k in [edge[3],edge[4]]:
				if k in ops.jobs and access[edge[0]].is_empty():
					target={"cell":edge[0],"p":edge[2].p,"j":-999,"kind":"wait","name":"MECHANIK"}
					break
			if not target.is_empty():break
	if target.is_empty():
		for id in access:
			if not access[id].is_empty():continue
			for q in points.get(id,[]):
				if q.j<0 or not allowed_goal(q) or q.kind=="exit":continue
				var w=m.lines[q.j]
				if w.act in Map.MANUAL or w.act in Map.LIFTS or w.act in Map.LOCK and not ops.keys&Map.LOCK[w.act]:continue
				if w.flags&32 or ops.targets(w).any(func(k):return m.sectors[k].act==9):continue
				if w.tag==0 or w.j in skip:continue
				var score:float=m.leaves[start].p.distance_to(q.p)
				if score<smallest:
					smallest=score
					target=q
	path=[]
	if not target.is_empty():
		var at:int=target.cell
		while previous.has(at):
			var step=previous[at]
			path.push_front(step[1])
			at=step[0]
	goal=target
	return goal

func objectives()->Array:
	var custom:=[]
	if m.id==7 and not ops.bosses.has(667):
		var k:="BSPI" if ops.bosses.has(666) else "FATT"
		for r in world.roster.mob:
			if r.k!=k or r.status==2:continue
			var p:Vector2=Map.xy(world.h.enemies[r.slot].node.position) if r.slot>=0 else r.p
			custom.append({"cell":m.locate(p),"p":p,"kind":"guard","name":"ARACHNOTRONS" if k=="BSPI" else "MANCUBI","j":-100})
	if m.id==32 and not ops.bosses.has(666):
		for f in world.roster.figures:
			if f.hp>0:custom.append({"cell":f.t.cell,"p":f.t.p,"kind":"guard","name":"FESSEL LÖSEN","j":-100})
	if m.id==30:
		if not m.lines[40].used:
			for c in m.lines[40].cells:custom.append({"cell":c,"p":(m.lines[40].a+m.lines[40].b)*.5,"kind":"use","name":"PFEILER HEBEN","j":40})
		else:
			var w=m.lines[41]
			var p:Vector2=(w.a+w.b)*.5-w.v.orthogonal().normalized()*44.
			custom.append({"cell":m.locate(p),"p":p,"kind":"icon","name":"FEUERPOSITION","j":41})
	return custom

func align_path(cell:int)->bool:
	if cell==from_cell:return true
	for i in mini(9,path.size()):
		if path[i].to!=cell:continue
		path=path.slice(i+1)
		from_cell=cell
		return true
	return false

func tick(p:Vector2):
	if busy or world.clock43-refresh<.067:return
	refresh=world.clock43
	var current:int=m.locate(p)
	var aligned:=align_path(current)
	if change!=m.revision or not aligned or goal.is_empty() or goal.get("kind","") in ["guard","wait"] and world.clock43-last_calc>.35:
		if world.clock43-last_calc<.128:return
		if not aligned or change!=m.revision:pin=Vector3.INF
		busy=true
		live=true
		slice_end=Time.get_ticks_usec()+1280
		change=m.revision
		from_cell=current
		await solve(current,objectives())
		busy=false
		if not is_instance_valid(world) or not world.is_inside_tree():return
		last_calc=world.clock43
		p=Map.xy(world.h.player.position)
		if change!=m.revision or not align_path(m.locate(p)):
			last_calc=-1.
			pin=Vector3.INF
			return
	elif p.distance_squared_to(previous_pin)<.8 and pin.is_finite():return
	previous_pin=p
	if goal.is_empty():
		pin=Vector3.INF
		return
	var z:Vector2=goal.p
	var base:float=m.sectors[m.leaves[goal.cell].s].f
	label=goal.name
	var next:Vector2=p
	var chosen:=false
	for l in path:
		var target:Vector2=l.p+l.dir*2.
		if l.has("jump"):
			if clear(p,l.p-l.dir*2.) or p.distance_to(l.p)<30.:
				var takeoff:Vector2=l.p-l.dir*12.
				var landing:Vector2=l.jump+l.dir*16.
				pin=m.ground(landing if p.distance_to(takeoff)<39. else takeoff)+Vector3.UP*1.1
				label="SPRUNG  /  LUFT-DASH"
				return
			break
		if l.has("ledge"):
			var step=l.ledge
			var distance:=clampf(step.n.dot(p-step.p)/step.run-.68,0.,step.count-1.)
			next=step.p+step.n*distance*step.run
			if clear(p,next,true) or p.distance_to(next)<51.:
				pin=Map.xyz(next,step.top-ceilf(distance)*step.rise+25.)
				label="DOPPELSPRUNG"
				return
			break
		if warp_edge(l):
			if clear(p,l.p-l.dir):
				next=target+l.dir*9.
				label="TELEPORTER"
				chosen=true
			break
		if p.distance_to(target)>395. or not clear(p,target,true):break
		next=target
		chosen=true
	if chosen and (p.distance_to(z)>390. or not clear(p,z,true) or label=="TELEPORTER"):
		z=next
		base=m.sector(z).f
	elif not path.is_empty() and not chosen:
		z=path[0].p
		base=m.sector(p).f
	if m.id==30 and m.lines[40].used and m.sector(p).tag==2 and m.sector(p).f>315:
		pin=world.roster.center
		label="RAKETE INS SIEGEL"
		return
	var end:=Map.xyz(z,base+29.)
	var start:Vector3=world.h.eye.global_position
	var ray:Dictionary=world.h.footing.ray(start,end)
	if not ray.is_empty() and ray.position.distance_to(start)<start.distance_to(end)-.23:
		end=ray.position+ray.normal*.12
		if not path.is_empty() and not clear(p,z,true):
			end=Map.xyz(path[0].p,m.sector(p).f+25.)
	pin=end

const CUES=["BLAUER SCHLÜSSEL", "GELBER SCHLÜSSEL", "ROTER SCHLÜSSEL", "SCHALTER", "AUSGANG", "SCHUSS-SCHALTER", "AUFZUG", "TÜR", "DURCHGANG", "AUFZUG / TÜR", "MECHANIK", "ARACHNOTRONS", "MANCUBI", "FESSEL LÖSEN", "PFEILER HEBEN", "FEUERPOSITION", "SPRUNG  /  LUFT-DASH", "DOPPELSPRUNG", "TELEPORTER", "RAKETE INS SIEGEL"]
func caption()->String:
	var i:=CUES.find(label)
	return Lex.t("guide."+str(i)) if i>=0 else label
