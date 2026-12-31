extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Physical THINGS are retained in a per-level roster. The six combat slots
## belong only to nearby encounters. Sleeping actors keep their own health.
const Recovery=preload("res://flow53/recovery4.gd")
const Map=preload("res://second/map.gd")
const KIND={3004:"POSS",9:"SPOS",65:"CPOS",3001:"TROO",3002:"SARG",58:"SARG",3003:"BOSS",69:"BOS2",3005:"HEAD",3006:"SKUL",64:"VILE",66:"SKEL",67:"FATT",68:"BSPI",71:"PAIN",7:"SPID",16:"CYBR",84:"CPOS"}
const LIGHT=["POSS","SPOS","TROO","CPOS","SKUL","MEZB","GRGL","PROW"]
const GUARD=["WARD","CYMA","HUNT","IRON"]
var detachment:=0
var supplies:=0
var world
var m
var h:Node
var mob:Array=[]
var loop:=0.
var timer:=0.
var cooldown:=1.3
var counter:=0
var figures:Array=[]
var brain:Dictionary={}
var cubes:Array=[]
var center:=Vector3.ZERO
var cube_time:=1.5
var index:=0
var resolved:Dictionary={}
var reserves:=0
var delays:Dictionary={}
var probe:=CapsuleShape3D.new()
var threat:=false
var mark:Dictionary={}

func setup(w):
	world=w
	m=w.m
	h=w.h
	probe.radius=.32
	probe.height=1.72
func read(t):
	var s=m.sectors[t.s]
	if t.type in KIND:
		var k:String=KIND[t.type]
		mob.append({"k":k,"p":t.p,"s":t.s,"angle":t.angle,"ambush":bool(t.flags&8),"status":0,"slot":-1,"id":t.id,"memory":{},"teleported":false})
	if t.type==72:
		var n:=Doom.billboard(world,Map.xyz(t.p,s.c)-Vector3.UP*1.35,"KEENA0",.04)
		figures.append({"t":t,"obj":n,"hp":70,"life":0.})
	if t.type==87:cubes.append(t)
	if t.type==89:center=Map.xyz(t.p,s.f+13.)
	if t.type==88:
		var pos:=Map.xyz(t.p,s.f+20.)
		var n:=Doom.billboard(world,pos,"BBRNA0",.04)
		brain={"pos":pos,"obj":n,"hp":3,"s":s.id}

func begin():
	pens()
	for a in h.enemies:
		a.alive=false
		a.remains=false
		a.node.hide()
		a["record43"]=-1
		a["last43"]=Vector3.INF
	h.fight.score.hot=false
	timer=0.
func shot(a:Vector3,b:Vector3,amount:int):
	for f in figures:
		if f.hp<=0:continue
		var p:Vector3=f.obj.position
		var near:=Geometry3D.get_closest_point_to_segment(p,a,b)
		if absf(near.y-p.y)>1.33 or (near-p).length_squared()>1.9 or Map.xy(near).distance_to(f.t.p)>14.:continue
		f.hp-=amount
		f.obj.texture=Doom.gfx("KEENB0")
		if f.hp<=0:
			h.fight.brink59.payout(h.fight,p,2,false)
			h.fight.beep("KEENDT")
			if figures.all(func(v):return v.hp<=0):world.ops.boss(666)
		else:f.life=-.21
func explode(p:Vector3,source:String):
	for f in figures:
		if f.hp>0 and p.distance_to(f.obj.position)<3.5 and h.footing.ray(p,f.obj.position).is_empty():shot(p,f.obj.position,100)
	if brain.is_empty() or brain.hp<=0 or source!="rocket":return
	# Splash must actually reach the exposed target through the skull slit.
	if p.distance_to(brain.pos)>5.6 or not h.footing.ray(p,brain.pos).is_empty():return
	brain.hp-=1
	h.fight.beep("BOSPN")
	h.fight.shot_fx.explosion(brain.pos)
	if brain.hp<=0:
		h.fight.brink59.payout(h.fight,brain.pos,10,false)
		brain.obj.hide()
		world.ops.next_map=0
	else:brain.obj.texture=Doom.gfx("BBRNB0")
func vacant()->Array:
	var out:=[]
	for a in h.enemies:
		if a.alive or (h.fight.moves.active() and h.fight.moves.target==a.id):continue
		if a.record43>=0:
			var r=mob[a.record43]
			if r.status==1:
				r.status=2
				r.slot=-1
				m.revision+=1
			a.record43=-1
		if delays.get(a.id,0.)<=timer:out.append(a.id)
	return out
func remaining(k:String)->int:
	var count:=0
	for r in mob:
		if r.k==k and r.status!=2:count+=1
	return count
func unleash(i:int,k:String,p:Vector3,id:=-1):
	h.fight.spawn(i,1,k,p)
	var e=h.enemies[i]
	e.spawn=p
	e.record43=id
	e.last43=e.node.position
	delays[i]=timer+.65
	if id<0:return
	var record=mob[id]
	record.slot=i
	record.status=1
	e.heading=deg_to_rad(record.angle)
	for field in record.memory:e[field]=record.memory[field]
	# A streamed-in body has a fresh generation. Keep damage but never
	# restore an attack, stagger or vulnerability from a previous life.
	if k=="WARD":
		e.exposed=0.
		e.stagger07=0.
		e.stun48=0.
		e.fire=0.
		e.frozen=0.
func sleep(e):
	if e.get("pinned50",false):h.fight.saw.flight.recall(h.fight)
	if e.record43>=0:
		var r=mob[e.record43]
		r.status=0
		r.p=Map.xy(e.node.position)
		r.s=m.sector(r.p).id
		r.slot=-1
		# Recovery belongs to the sleeping record, never to its recycled slot.
		r.memory.rest4=Recovery.REST if e.armed4 else e.rest4
		r.memory.after_stun4=e.after_stun4
		if e.key=="WARD" and e.after_stun4:
			# WARD clears exposure/stun on re-entry. Keep the entire debt.
			r.memory.rest4=Recovery.REST+e.stun48
			r.memory.after_stun4=false
		for field in ["paid57","yield55","loss","hp","total","plate","wounds","fire","frozen","stagger07","heading","hardpoints","flying","act40","repair40","exposed","sequence","calls","raises","guard41","flurries48","stun48","guard53","veil53"]:
			if e.has(field):r.memory[field]=e[field]
	e.record43=-1
	e.alive=false
	e.node.hide()
func helper():
	var p:Vector3=h.player.position
	var dir:=Vector3.FORWARD.rotated(Vector3.UP,h.player.rotation.y)
	for dist in [4.1,2.4,1.5]:
		for turn in [.84,-.84,1.6,-1.6,2.8,0.]:
			var xy:=Map.xy(p+dir.rotated(Vector3.UP,turn)*dist)
			var q:Vector3=m.ground(xy)+Vector3.UP*.025
			if absf(q.y-p.y)>.9 or not world.within(q) or not world.guide.clear(Map.xy(p),xy):continue
			if not h.footing.ray(p+Vector3.UP,q+Vector3.UP).is_empty():continue
			if h.enemies.any(func(e):return e.alive and e.node.position.distance_to(q)<1.17):continue
			var query:=PhysicsShapeQueryParameters3D.new()
			query.shape=probe
			query.transform=Transform3D(Basis.IDENTITY,q+Vector3.UP*.90)
			query.collision_mask=h.player.collision_mask
			query.exclude=[h.player.get_rid()]
			if h.player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return q
	return Vector3.INF

func phase(dt:float):
	if m.id==7:
		if remaining("FATT")==0 and not world.ops.bosses.has(666):
			world.ops.boss(666)
			h.fight.say(Lex.t("roster.00"),1.6)
		if world.ops.bosses.has(666) and remaining("BSPI")==0 and not world.ops.bosses.has(667):
			world.ops.boss(667)
			h.fight.say(Lex.t("roster.01"),1.8)
	for f in figures:
		if f.hp<=0 and f.life<1.2:
			f.life+=dt
			f.obj.texture=Doom.gfx("KEEN"+"BCDEFGHIJKL"[clampi(int(f.life*11.),0,10)]+"0")
		elif f.hp>0 and f.life<0.:
			f.life+=dt
			if f.life>=0.:f.obj.texture=Doom.gfx("KEENA0")
# Monsters in remote holding pens cannot see the player. A noise door
# or moving floor releases the original roster through monster-only lines.
# The gate sectors are local to the retail layout. No encounter is cloned.
const PENS={8:{57:[58]},16:{48:[49,55],50:[49,55],64:[65,66]},20:{74:[75]}}
var vents:Array=[]
var vent_time:=0.
var arrivals:=0
func pens():
	if not PENS.has(m.id):return
	for j in m.triggers:
		var w=m.lines[j]
		if w.act not in [125,126] or not m.tele.has(w.tag) or not PENS[m.id].has(w.s):continue
		var waiting:=[]
		for i in mob.size():
			if mob[i].s==w.s:waiting.append(i)
		if waiting.is_empty():continue
		vents.append({"line":w,"gate":PENS[m.id][w.s],"queue":waiting,"dest":m.tele[w.tag]})

func release(free:Array,reserved:int,p:Vector3)->Dictionary:
	if free.size()<=reserved or vents.is_empty() or timer<vent_time:return {}
	for shift in vents.size():
		var valve=vents[(shift+arrivals)%vents.size()]
		var w=valve.line
		if w.used or valve.queue.is_empty():continue
		var ready:=false
		for k in valve.gate:
			if k in world.ops.activated and k<m.sectors.size() and m.sectors[k].c-m.sectors[k].f>=48.:
				ready=true
				break
		if not ready:continue
		var loc=valve.dest
		var s=m.sectors[loc.s]
		var at:=Map.xyz(loc.p,s.f)+Vector3.UP*.021
		if s.c-s.f<52. or at.distance_squared_to(p)>900. or at.distance_squared_to(p)<3.24:continue
		if h.enemies.any(func(e):return e.alive and at.distance_squared_to(e.node.position)<2.56):continue
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=probe
		query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.9)
		query.collision_mask=h.player.collision_mask
		if not h.player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():continue
		while not valve.queue.is_empty():
			var pick:int=valve.queue.pop_front()
			var r=mob[pick]
			if r.status!=0 or r.teleported or r.s!=w.s:continue
			if not world.ops.trigger(w.j,"walk",true,true):return {}
			r.teleported=true
			r.s=loc.s
			r.p=loc.p
			r.angle=loc.angle
			unleash(free.pop_front(),r.k,at,pick)
			h.fight.shot_fx.anim("TFOG","ABCDEFGHIJ",at+Vector3.UP,.039,.41)
			h.fight.beep("TELEPT")
			vent_time=timer+.73
			arrivals+=1
			return r
	return {}

func wake(r,p:Vector3)->float:
	var s=m.sectors[r.s]
	if s.c-s.f<47:return INF
	var q:=Map.xyz(r.p,s.f)
	var dist:=p.distance_squared_to(q)
	if r.has("extra"):
		if dist>324. or timer<1.6:return INF
		if r.k in GUARD and h.enemies.any(func(e):return e.alive and (e.kind==4 or e.key in GUARD)):return INF
	if dist>43.*43. and not (m.id==7 or r.k in ["SPID","CYBR"]):return INF
	if m.id==7 and r.k=="BSPI" and not world.ops.bosses.has(666):return INF
	if not h.footing.ray(h.eye.global_position,q+Vector3.UP*1.16).is_empty():
		if dist>10.*10. or r.ambush or not world.guide.clear(Map.xy(p),r.p):return INF
	if r.has("extra"):return dist*1.21
	return dist*.24 if r.k in ["SPID","CYBR","FATT","BSPI","VILE"] else dist
func fire_cube(i:int,pos:Vector3):
	unleash(i,["TROO","SKEL","SARG","HEAD","BOS2","FATT"][index%6],pos)
	h.fight.trace(center,pos+Vector3.UP,Color("ffff70"),.105)
	h.fight.beep("BOSPIT")
	index+=1
	cube_time=5.1

func tick(dt:float):
	timer+=dt
	loop-=dt
	phase(dt)
	if loop>0:return
	loop=.22
	var free:=vacant()
	var p:Vector3=h.player.position
	var icon:bool=m.id==30 and not brain.is_empty() and brain.hp>0 and p.z<31.
	var boss:bool=icon or (m.id==7 and not world.ops.bosses.has(667))
	var heavy:bool=icon
	var food:=0
	var count:=0
	var far:Dictionary={}
	var distance:=0.
	for e in h.enemies:
		if not e.alive:continue
		var dist:float=e.node.position.distance_to(p)
		var sight:bool=h.footing.ray(h.eye.global_position,e.node.position+Vector3.UP).is_empty()
		if not sight and dist>10. and not e.stagger07>0. and h.fight.arsenal.hook.is_empty() and not h.fight.moves.active() and not tracked50(e):
			sleep(e)
			free.append(e.id)
			continue
		count+=1
		if e.kind==4 or e.key in GUARD:boss=true
		if e.key not in LIGHT:heavy=true
		elif dist<12. and sight and absf(e.node.position.y-p.y)<1.45 and world.guide.clear(Map.xy(p),Map.xy(e.node.position)):food+=1
		var priority:float=dist+(18. if not sight else 0.)
		if priority>distance and e.key in LIGHT and not e.stagger07>0. and not tracked50(e):
			far=e
			distance=priority
	var req:=2 if boss else 1
	var arrival=release(free,maxi(0,req-food),p)
	if not arrival.is_empty():
		count+=1
		if arrival.k not in LIGHT:heavy=true
	var candidates:=[]
	if free.size()>maxi(0,req-food) or count==0:
		for i in mob.size():
			var r=mob[i]
			if r.status!=0:continue
			var d:=wake(r,p)
			if d!=INF:candidates.append([d,i])
		candidates.sort_custom(func(a,b):return a[0]<b[0])
		for item in candidates:
			var r=mob[item[1]]
			if r.k in ["SPID","CYBR"] or r.k in GUARD:req=2
			if free.is_empty() or (free.size()<=maxi(0,req-food) and count>0):break
			var pos:=Map.xyz(r.p,m.sectors[r.s].f)+Vector3.UP*.016
			if pos.distance_to(p)<.88:continue
			if r.has("extra") and (pos.distance_to(p)<2.05 or h.enemies.any(func(e):return e.alive and e.node.position.distance_to(pos)<1.52)):continue
			unleash(free.pop_front(),r.k,pos,item[1])
			count+=1
			if r.k not in LIGHT:heavy=true
			elif not r.k=="GRGL" and pos.distance_to(p)<11. and absf(pos.y-p.y)<.8 and world.guide.clear(Map.xy(p),r.p):food+=1
	if icon and not cubes.is_empty():
		cube_time-=.22
		if cube_time<=0. and free.size()>maxi(0,req-food):
			var t=cubes[index%cubes.size()]
			var pos:=Map.xyz(t.p,m.sectors[t.s].f)+Vector3.UP*.03
			fire_cube(free.pop_front(),pos)
	threat=heavy
	if heavy and req>food:
		cooldown-=.22
		if cooldown<=0.:
			if free.is_empty() and not far.is_empty() and distance>12 and h.fight.arsenal.hook.is_empty() and not h.fight.moves.active():
				sleep(far)
				free.append(far.id)
			if not free.is_empty():
				var q:Vector3=helper()
				if q.is_finite():
					unleash(free.pop_back(),"POSS",q)
					reserves+=1
					cooldown=.65
	else:cooldown=1.1
	h.fight.score.hot=heavy or count>0

func cross(a,old:Vector3,node):
	var x:=Map.xy(old)
	var y:=Map.xy(node.position)
	if x.is_equal_approx(y):return
	for j in m.around(y,6.):
		var w=m.lines[j]
		if w.act not in Map.WARP or w.v.cross(x-w.a)>0 or w.v.cross(y-w.a)<=0:continue
		if Geometry2D.segment_intersects_segment(x,y,w.a,w.b)!=null and world.ops.trigger(j,"walk",true,true):
			var t=world.ops.warp
			if a.record43>=0:mob[a.record43].teleported=true
			node.position=Map.xyz(t.p,m.sectors[t.s].f)+Vector3.UP*.03
			h.fight.shot_fx.anim("TFOG","ABCDEFGHIJ",node.position+Vector3.UP,.039,.41)
			return
# Each additional guard owns a distinct dormant record. No extra boss tags.
# Refuse the suggestion if a different WAD revision relocated this subsector.
func layers44():
	var roster_plan:Array=world.dressing.art.foes
	for pair in roster_plan:
		if pair[1]>=m.leaves.size():continue
		var cell=m.leaves[pair[1]]
		var k:String=pair[0]
		var s=m.sectors[cell.s]
		if h.difficulty==0 and (detachment>0 or k in GUARD):continue
		if cell.s!=pair[2] or s.dynamic or s.act==9 or s.c-s.f<(106. if k in GUARD or k=="GRGL" else 78.):continue
		if cell.links.is_empty() or not Geometry2D.is_point_in_polygon(cell.p,cell.poly):continue
		var clear:=100.
		for ix in cell.poly.size():
			clear=minf(clear,cell.p.distance_to(Geometry2D.get_closest_point_to_segment(cell.p,cell.poly[ix-1],cell.poly[ix])))
		if clear<20. or mob.any(func(r):return r.p.distance_to(cell.p)<24.):continue
		var dir:Vector2=cell.p.direction_to(m.start.p)
		mob.append({"k":k,"extra":pair[1],"p":cell.p,"s":s.id,"angle":rad_to_deg(dir.angle()),"ambush":true,"status":0,"slot":-1,"id":m.things.size()+detachment,"memory":{},"teleported":false})
		detachment+=1
		var stock:=[2008]
		if k in GUARD:stock.append_array([2047,2011])
		elif k=="WHIP":stock=[2047]
		for ix in stock.size():
			var off:Vector2=dir.rotated([.72,-.72,0.][ix])*minf(43.,clear*.78)
			world.pickup({"p":cell.p+off,"s":cell.s,"type":stock[ix],"extra":true})
			supplies+=1

# A green missile in play keeps its owner resident. A pinned actor stays
# in the active set until recall, death or a room transition.
func tracked50(e:Dictionary)->bool:
	if e.get("pinned50",false):return true
	for shot in h.fight.orbs:
		if shot.get("green",false) and shot.get("owner",-1)==e.generation:return true
	return false
