extends "res://traversal3/motion.gd"
## Runtime records belong to one stage. Only explicitly opted-in sessions use this file.
signal fired(id:String,kind:String)
var authored_modules:=false
var relics:=preload("res://traversal3/relics.gd").new()
var mods:=preload("res://traversal3/modules.gd").new()
const ZONES=["module","hammer","blade","unmaykr","pad","portal","refill","water","goo","hazard","rad","air","suit","checkpoint",
	"trigger","collect","life","power","encounter","rescue","current","crumble","supply"]
const OBJECTS=["break","switch","shot","gate","lift","block","crumble"]
const TYPES=["wall","hook","counter","timer"]
var owner:Node
var inside:Dictionary={}
var waits:Dictionary={}
var plates:Dictionary={}
var remaining:Dictionary={}
var taken:Dictionary={}
var waves:Dictionary={}
var last_id:=""
var anchor:=Vector3.ZERO
var oxygen:=12.
var radiation:=0.
var damage_clock:=0.
var lives:=0
var boost:=""
var duration:=0.
var rescues:=0
var lock:=0.
var error:=""
var groups:Array=[]

func valid(m:Dictionary,tag2:bool)->bool:
	if typeof(m.get("id"))!=TYPE_STRING or m.id.is_empty():return false
	var k:String=m.get("kind","") if m.get("kind") is String else ""
	if k not in ZONES and k not in OBJECTS and k not in TYPES:return false
	if not (m.get("needs",[]) is Array):return false
	if m.has("unless") and not m.unless is String:return false
	if m.has("count") and not m.count is int:return false
	if m.has("amount") and not m.amount is int:return false
	for key in m.get("needs",[]):
		if not key is String:return false
	for field in ["high","mantle","air","jump"]:
		if m.has(field) and not m[field] is bool:return false
	if m.has("dot") and (not Arc.positive(m.dot) or m.dot>1.):return false
	if m.has("item") and not m.item is Node3D:return false
	if m.has("body") and not m.body is StaticBody3D:return false
	if m.has("action") and m.action not in ["dash","punch","shot"]:return false
	if k in ZONES:
		if typeof(m.get("zone"))!=TYPE_AABB or not m.zone.is_finite() or not m.zone.has_volume():return false
	for field in ["target","at","flow","direction","offset","velocity","normal"]:
		if m.has(field) and not Arc.finite_point(m[field]):return false
	for field in ["cooldown","duration","speed","range","reach","height","interval","amount","time","count"]:
		if m.has(field) and not Arc.positive(m[field]):return false
	if m.has("direction") and not m.direction.is_normalized():return false
	if m.has("yaw") and (typeof(m.yaw) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(m.yaw)):return false
	if k in ["wall","hook"] and not m.has("at"):return false
	if k=="wall":
		if not m.has("normal") or absf(m.normal.y)>.001 or not m.normal.is_normalized():return false
		if typeof(m.get("span"))!=TYPE_VECTOR2 or not m.span.is_finite() or m.span.x<.6 or m.span.y<1.38 or m.get("reach",.86)>1.3:return false
	if k=="pad" and Arc.solve(m,m.zone.get_center()).is_empty():return false
	if k=="counter" and m.get("count",1)>m.get("needs",[]).size():return false
	if m.get("amount",1)<1:return false
	if k=="current" and not m.has("flow"):return false
	if k in ["hook","hammer"] and not tag2:return false
	if k=="module" and m.get("mod","") not in mods.SLOT:return false
	if k=="power" and m.get("effect") not in ["overdrive","onslaught","berserk","shield"]:return false
	if k in ["portal","checkpoint"] and not m.has("target"):return false
	if k in OBJECTS:
		if k=="gate" and not m.get("view") is MeshInstance3D:return false
		if not m.get("body") is StaticBody3D or not m.get("view",m.body) is Node3D:return false
		if k in ["lift","block","crumble"] and (not m.body is AnimatableBody3D or not m.has("offset")):return false
	if k=="encounter":
		if not m.get("actors") is Array or m.actors.is_empty():return false
		var positions:Array=[]
		for a in m.actors:
			if not a is Dictionary or a.get("key") not in h.story.KIND or not Arc.finite_point(a.get("at")):return false
			for pos in positions:
				if pos.distance_to(a.at)<1.7:return false
			positions.append(a.at)
	return true

func install(host:Node,stage:Node,entries:Array,tag2:=false)->bool:
	if host.arch!=stage or not is_instance_valid(stage) or host.field3!=null or owner!=null:return false
	h=host
	error=""
	var ids:Dictionary={}
	for src in entries:
		if not src is Dictionary or not valid(src,tag2) or ids.has(src.id):
			error="marker %d"%ids.size()
			return false
		ids[src.id]=true
	for src in entries:
		for key in src.get("needs",[])+([src.unless] if src.has("unless") else []):
			if key==src.id or not ids.has(key):
				error="unknown "+key
				return false
	owner=stage
	p=h.player
	c=h.fight
	mods=c.modules9
	for src in entries:
		var m:Dictionary=src.duplicate(true)
		if m.kind=="wall" and m.get("body") is AnimatableBody3D:
			m.local=m.body.to_local(m.at)
		if m.kind in OBJECTS:
			m.origin=m.body.global_position
			m.layer=m.body.collision_layer
			m.shown=m.get("view",m.body).visible
		markers.append(m)
	h.field3=self
	reset()
	return true

func reset()->void:
	clear_motion()
	relics.reset(c)
	mods.reset(c)
	mods.configure([],c.rules6==null and (authored_modules or markers.any(func(item):return item.kind=="module")))
	flags.clear()
	inside.clear()
	waits.clear()
	plates.clear()
	remaining.clear()
	taken.clear()
	waves.clear()
	for participant in groups:
		if participant.i<h.enemies.size():
			var e:Dictionary=h.enemies[participant.i]
			if e.generation==participant.generation and e.alive:
				e.alive=false
				e.node.hide()
	groups.clear()
	last_id=""
	anchor=owner.entry if "entry" in owner else p.global_position
	lives=0
	oxygen=12.
	radiation=0.
	damage_clock=0.
	duration=0.
	boost=""
	lock=0.
	rescues=0
	launches=0
	rejected=0
	grabs=0
	swings=0
	for m in markers:
		m.erase("elapsed")
		if m.kind in OBJECTS and is_instance_valid(m.body):
			m.body.collision_layer=m.layer
			m.get("view",m.body).visible=m.shown
			if m.body is AnimatableBody3D:
				var sync:bool=m.body.sync_to_physics
				m.body.sync_to_physics=false
				m.body.global_position=m.origin
				PhysicsServer3D.body_set_state(m.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,m.body.global_transform)
				m.body.set_meta("ledge_velocity",Vector3.ZERO)
				m.body.sync_to_physics=sync
		if m.has("item") and is_instance_valid(m.item):m.item.show()

func remove()->void:
	if is_instance_valid(owner):reset()
	if is_instance_valid(h) and h.field3==self:h.field3=null
	markers.clear()
	owner=null

func mark(m:Dictionary)->void:
	flags[m.id]=true
	last_id=m.id
	if m.has("time"):remaining[m.id]=float(m.time)
	fired.emit(m.id,m.kind)

func expose(m:Dictionary,on:bool)->void:
	if (m.body.collision_layer!=0)==on:return
	if on:
		# Refuse to close a timed door through the player or an actor.
		var mesh:Node3D=m.get("view",m.body)
		var bounds:AABB=mesh.global_transform*mesh.get_aabb() if mesh is MeshInstance3D else AABB()
		if not bounds.has_volume() or bounds.grow(.35).intersects(AABB(p.global_position-Vector3(.3,0,.3),Vector3(.6,1.8,.6))):return
		for e in h.enemies:
			if e.alive and bounds.grow(1.3).has_point(e.node.position+UP):return
	m.body.collision_layer=m.layer if on else 0
	m.get("view",m.body).visible=on

func use_surface(max_distance:float,action:String)->bool:
	var eye:Vector3=h.eye.global_position
	var ray:Dictionary=h.footing.ray(eye,eye-h.eye.global_basis.z*max_distance)
	if ray.is_empty():return false
	# A live target between the crosshair and a switch has melee priority.
	for e in h.enemies:
		if not e.alive:continue
		var point:Vector3=e.node.position+UP*.94
		var nearest:=Geometry3D.get_closest_point_to_segment(point,eye,ray.position)
		if nearest.distance_to(point)<.71:return false
	for m in markers:
		if m.kind not in ["shot","switch","break","block"] or m.body!=ray.collider or not ready_for(m):continue
		if m.kind=="shot" and action!="shot":continue
		if m.kind!="shot" and (action=="shot" or (action=="dash" and m.kind!="break")):continue
		if m.get("action",action)!=action or (flags.has(m.id) and not m.has("time")):continue
		if m.kind=="break":expose(m,false)
		mark(m)
		c.beep("fx50_steel")
		return true
	return false

func punch()->bool:
	if climbing:
		drop()
		return true
	if h.ledge.busy(h) or h.ledge.active:return false
	return use_surface(1.65,"punch") or grab()

func relocate(to:Vector3)->bool:
	if not Arc.supported(h,to):return false
	for e in h.enemies:
		if e.alive and e.node.position.distance_to(to)<1.1:return false
	clear_motion()
	h.ledge.reset()
	h.footing.clear()
	h.transit.release=0.
	h.transit.tick=-1.
	c.arsenal.detach()
	c.moves.dash_time=0.
	p.global_position=to
	p.velocity=Vector3.ZERO
	h.air_jump=true
	h.floor_grace=.1
	lock=.26
	return true

func rescue()->void:
	if relocate(anchor) or (("entry" in owner) and relocate(owner.entry)):
		rescues+=1
		c.moves.dash_stock=2
		oxygen=12.
	else:h.reset_player()

func spawn_group(m:Dictionary)->bool:
	var slots:Array=[]
	for i in h.enemies.size():
		if not h.enemies[i].alive:slots.append(i)
	if slots.size()<m.actors.size():return false
	for a in m.actors:
		if not Arc.supported(h,a.at) or p.global_position.distance_to(a.at)<1.9:return false
		for e in h.enemies:
			if e.alive and e.node.position.distance_to(a.at)<1.7:return false
	var group:Dictionary={}
	for i in m.actors.size():
		var a:Dictionary=m.actors[i]
		c.spawn(slots[i],1,a.key,a.at)
		group[slots[i]]=h.enemies[slots[i]].generation
		groups.append({"i":slots[i],"generation":group[slots[i]]})
	waves[m.id]={"actors":group,"left":m.get("duration",INF)}
	fired.emit(m.id,"started")
	return true

func tick_group(m:Dictionary,dt:float)->void:
	var g:Dictionary=waves[m.id]
	if g.left<=0.:return
	var live:=false
	for i in g.actors:
		var e:Dictionary=h.enemies[i]
		if e.alive and e.generation==g.actors[i]:live=true
	if not live:
		mark(m)
		waves.erase(m.id)
		return
	g.left-=dt
	if g.left<=0.:fired.emit(m.id,"expired")

func move_solid(m:Dictionary,dt:float)->void:
	var body:AnimatableBody3D=m.body
	var current:Transform3D=PhysicsServer3D.body_get_state(body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
	var start:=current.origin
	var active:bool=flags.has(m.id) if m.kind!="lift" else ready_for(m)
	var end:Vector3=m.origin+(m.offset if active else Vector3.ZERO)
	if start.is_equal_approx(end):
		body.set_meta("ledge_velocity",Vector3.ZERO)
		return
	var change:=start.move_toward(end,dt*m.get("speed",2.5))-start
	# A rider is carried by CharacterBody3D. Freeze under an overhang and
	# before sweeping another body. No application of a second player delta.
	var foot:Dictionary=h.footing.ray(p.global_position+UP*.18,p.global_position-UP*.16)
	var rider:bool=foot.get("collider")==body
	if rider and change.y>0. and p.test_move(p.global_transform,change):return
	var sweep:=PhysicsTestMotionParameters3D.new()
	sweep.from=current
	sweep.motion=change
	sweep.margin=.001
	if rider:sweep.exclude_bodies=[p.get_rid()]
	if PhysicsServer3D.body_test_motion(body.get_rid(),sweep):return
	body.global_position=start+change
	body.set_meta("ledge_velocity",change/dt)

func grant(m:Dictionary)->bool:
	match m.kind:
		"refill":
			c.moves.dash_stock=2
			c.moves.dash_recharge=0.
			if m.get("jump",false):h.air_jump=true
		"air":oxygen=12.
		"suit":radiation=maxf(radiation,m.get("duration",25.))
		"module":
			if c.rules6!=null:return c.rules6.grant(c,m.mod,m.id)
			mods.unlock(m.mod)
		"life":lives+=1
		"hammer","blade","unmaykr":
			if not relics.get_item(m):return false
		"power":
			boost=m.effect
			duration=m.get("duration",15.)
		"supply":
			c.hp=maxi(c.hp,h.story.life())
			c.armor=maxi(c.armor,h.story.shield())
			for i in c.ammo.size():c.ammo[i]=maxi(c.ammo[i],h.story.cap(i))
		"checkpoint":
			if not Arc.supported(h,m.target):return false
			anchor=m.target
		"portal":
			if lock>0. or not relocate(m.target):return false
			p.rotation.y=m.get("yaw",p.rotation.y)
			p.velocity=m.get("velocity",Vector3.ZERO)
			flying=not p.velocity.is_zero_approx()
		"pad":
			if not launch(m):return false
			plates[m.id]=true
		"rescue":rescue()
		"encounter":return spawn_group(m)
	if m.has("item") and is_instance_valid(m.item):m.item.hide()
	if m.has("cooldown"):waits[m.id]=float(m.cooldown)
	elif m.kind not in ["portal","pad","rescue","trigger","crumble"]:taken[m.id]=true
	mark(m)
	return true

func tick(dt:float)->void:
	relics.step(dt)
	mods.tick(dt)
	lock=maxf(0.,lock-dt)
	duration=maxf(0.,duration-dt)
	if duration<=0.:boost=""
	damage_clock=maxf(0.,damage_clock-dt)
	for id in remaining.keys():
		remaining[id]-=dt
		if remaining[id]<=0.:
			remaining.erase(id)
			flags.erase(id)
	for m in markers:
		if waits.has(m.id):
			waits[m.id]-=dt
			if waits[m.id]<=0.:
				waits.erase(m.id)
				if m.has("item") and is_instance_valid(m.item):m.item.show()
		match m.kind:
			"encounter":
				if waves.has(m.id):tick_group(m,dt)
			"gate":expose(m,not ready_for(m))
			"lift","block","crumble":move_solid(m,dt)
			"counter","timer":
				if flags.has(m.id) or taken.has(m.id):continue
				var n:=0
				for key in m.get("needs",[]):
					if flags.has(key):n+=1
				if m.kind=="counter":
					if n>=m.get("count",1):mark(m)
				elif ready_for(m):
					m.elapsed=m.get("elapsed",0.)+dt
					if m.elapsed>=m.get("duration",1.):
						mark(m)
						taken[m.id]=true
				else:m.elapsed=0.

func before(dt:float,stick:Vector2,d:Vector3,other:bool)->bool:
	tick(dt)
	for m in markers:
		if m.kind!="wall" or not m.has("local"):continue
		if not is_instance_valid(m.body):
			if wall==m:drop()
			continue
		var point:Vector3=m.body.to_global(m.local)
		if climbing and wall==m and not point.is_equal_approx(m.at) and p.move_and_collide(point-m.at)!=null:drop()
		m.at=point
	if other or h.ledge.active:
		clear_motion()
		return false
	if climbing and (c.saw.held or c.wait_fire>0. or c.melee.active()):drop()
	return move(dt,stick,d)

func after(dt:float,old:Vector3,dash:bool)->void:
	if c.ended!=0 or c.moves.active() or h.ledge.active or h.transit.tick>=0.:return
	if dash and not climbing and -p.global_basis.z.dot(c.moves.heading)>.45:
		if not use_surface(1.32,"dash") and not c.counter56.paid:grab()
	var here:=p.global_position
	var harm:=0
	var interval:=.7
	wet={}
	sludge=false
	for m in markers:
		if m.kind not in ZONES:continue
		var z:AABB=m.zone
		var now:=z.has_point(here)
		var entered:bool=not inside.has(m.id) and (now or z.intersects_segment(old,here)!=null)
		if now:inside[m.id]=true
		else:inside.erase(m.id)
		if plates.has(m.id):
			# Leaving only in Y is not a new approach. Require the footprint
			# to be vacated even after a full vertical flight and landing.
			if Rect2(z.position.x,z.position.z,z.size.x,z.size.z).grow(.05).has_point(Vector2(here.x,here.z)):continue
			plates.erase(m.id)
		if not ready_for(m) or waits.has(m.id) or taken.has(m.id):continue
		match m.kind:
			"water":
				if now:
					wet=m
					flying=false
			"goo":
				if now:
					sludge=true
					c.moves.dash_time=0.
					flying=false
			"current":
				if now and not climbing:p.move_and_collide(m.flow*dt)
			"hazard","rad":
				if now:
					if m.kind=="rad" and radiation>0.:
						radiation=maxf(0.,radiation-dt)
					elif m.get("amount",8)>harm:
						harm=m.get("amount",8)
						interval=m.get("interval",.7)
			_:
				if not entered and not (now and m.kind=="encounter"):continue
				if m.has("direction") and (here-old).dot(m.direction)<=.00001:continue
				if m.kind=="encounter" and (flags.has(m.id) or waves.has(m.id)):continue
				if m.kind=="pad" and (climbing or not tether.is_empty() or not c.arsenal.hook.is_empty()):continue
				if grant(m) and m.kind in ["pad","portal","rescue"]:return
	if wet.is_empty() or not wet.zone.has_point(h.eye.global_position):oxygen=12.
	elif wet.get("air",true):
		oxygen=maxf(0.,oxygen-dt)
		if oxygen<=0.:harm=maxi(harm,12)
	if harm>0 and damage_clock<=0.:
		damage_clock=interval
		c.injury(harm,p.global_position,true,true)
