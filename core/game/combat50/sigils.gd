extends RefCounted
## Only the first projectile returned by a parry may start a rune.
## Resource gain and echo damage belong exclusively to guard.gd.
const DELAYS=[3.2,4.2,5.4,5.]
const SOUNDS=["fx51_fissure","fx51_swarm","fx51_turret","fx51_storm"]
const FISSURE=52.
const AFTERSHOCK=72.
const SWARM=66.
const TURRET=72.
const STORM=9.
const MEGABURST=13.
const BLADES=[5,7,9,12]
const EDGE=[22,25,28,32]
const ROUNDS=[16,26,26,39]
const PERIOD=[.15,.15,.15,.10]
const SHOT=[9,9,9,12]
const EXTRACTIONS=3
const VOLT_SECONDS=3.
const VOLT_BONUS=1.30
# One parry snapshots one track. Changing equipment never mutates a live cast.
var grade:=0
var extracted:Dictionary={}

func length61()->float:return AFTERSHOCK if grade>=1 else FISSURE
func radius61()->float:return MEGABURST if grade>=2 else STORM
const SUN=Color(1.7,.79,.19)
const ELECTRIC=Color(.42,1.37,2.)
const SEEK=.75
const CHECK=.075
var left:=0.
var duration:=0.
var darts:Array[Dictionary]=[]
var front:Dictionary={}
var rounds:=0
var cadence:=0.
var hits:=0
var uses:=0
var fired:=0
var recent:=-1
var flash:=0.
var pending:=-1
var source:=-1
var wait:=0.
var check_in:=0.
var lost:=0.
var empty:=0.
var before:=0
var thunder:Dictionary={}

func reset()->void:
	grade=0
	extracted.clear()
	left=0.
	duration=0.
	rounds=0
	cadence=0.
	hits=0
	uses=0
	fired=0
	recent=-1
	flash=0.
	pending=-1
	source=-1
	wait=0.
	check_in=0.
	lost=0.
	empty=0.
	before=0
	thunder={}
	darts.clear()
	front={}

func activate(c:Node,index:int)->void:
	pending=-1
	recent=index
	before=hits
	left=DELAYS[index]
	duration=left
	uses+=1
	flash=.68
	empty=0.
	lost=0.
	c.beep(SOUNDS[index])
	var eye:Camera3D=c.h.eye
	var color:Color=c.kit50.TINT[index]
	c.h.flash_world.pulse(eye.global_position-eye.global_basis.z*.46,eye.global_basis.z,color,3.8,.085)

func no_contact()->void:
	# The target died to the echo itself, moved out of the way, or the
	# ground ended at a pit. Don't lock a completely empty cast.
	if hits==before:
		left=0.
		duration=0.
		empty=.55
		flash=0.

func trigger(c:Node,shot:Dictionary,index:int)->void:
	if index<0 or index>=4 or left>0. or not c.saw.active:return
	if pending>=0 or rounds>0 or not darts.is_empty() or not front.is_empty() or not thunder.is_empty():return
	grade=c.kit50.rune_rank(c,index)
	extracted.clear()
	source=shot.get("owner",-1)
	if index==3:
		# The lightning follows this particular life even around cover.
		# Its secondary arcs, unlike the echo, cannot pass through a wall.
		var slot:int=shot.get("slot",-1)
		if slot<0 or slot>=c.h.enemies.size():empty=.55;return
		var e:Dictionary=c.h.enemies[slot]
		if not e.alive or e.generation!=source:empty=.55;return
		thunder=c.arsenal.make_target(e)
		# A room pulse can purge projectiles while the sender is still alive.
		# Keep no owning reference to the orb or its pooled sprite.
		if is_instance_valid(shot.get("mesh")):thunder.echo61=weakref(shot.mesh)
		shot.thunder50=true
		activate(c,index)
		return
	pending=index
	wait=SEEK
	check_in=CHECK
	acquire(c)

func muzzle(c:Node)->Vector3:
	var eye:Camera3D=c.h.eye
	return eye.global_position+eye.global_basis*Vector3(.34,-.06,-.22)

# Query the actual immunity windows without invoking the hit handler.
# A destructible plate remains a valid target even if it absorbs all HP damage.
func vulnerable(c:Node,e:Dictionary)->bool:
	if not e.alive:return false
	if c.duel56.blocked(e):return false
	if e.stagger07>0.:return true
	if e.key=="CANT":return c.encounters.band.open_veil(e)
	return true

func target(c:Node,index:int)->Dictionary:
	# Rank in the reticle cone. A blocked shoulder must not disqualify a
	# different target visible from both the camera and the muzzle.
	var eye:Camera3D=c.h.eye
	var origin:=eye.global_position
	var aim:=-eye.global_basis.z
	var ground:=index==0
	var far:=length61() if ground else TURRET
	var outlet:Vector3=c.h.player.position+Vector3.UP*.47 if ground else muzzle(c)
	if not ground and c.cast_segment(origin,outlet,false).wall:return {}
	var best:Dictionary={}
	var score:=INF
	for e in c.h.enemies:
		if not vulnerable(c,e):continue
		var at:Vector3=c.arsenal.centre(e)
		var delta:=at-origin
		var dist:=delta.length()
		if dist>far:continue
		var alignment:=aim.dot(delta.normalized())
		if alignment<(.39 if ground else .56):continue
		var rank:=1.-alignment+dist*.00058
		if ground:
			if e.node.position.distance_squared_to(c.h.player.position)>far*far:continue
			if not c.cast_segment(e.node.position+Vector3.UP*.19,e.node.position-Vector3.UP*.61,false).wall:continue
			if e.generation==source:rank-=.4
		if rank>=score or c.cast_segment(origin,at,false).wall or c.cast_segment(outlet,at,false).wall:continue
		best=c.arsenal.make_target(e)
		score=rank
	return best

func swarm_targets(c:Node,p:Vector3)->Array[Dictionary]:
	var list:Array[Dictionary]=[]
	for e in c.h.enemies:
		if not vulnerable(c,e):continue
		var at:Vector3=c.arsenal.centre(e)
		if at.distance_squared_to(p)>SWARM*SWARM or c.cast_segment(p,at,false).wall:continue
		if e.generation==source:list.push_front(e)
		else:list.append(e)
	return list

func acquire(c:Node)->void:
	var eye:Camera3D=c.h.eye
	var p:=eye.global_position
	match pending:
		0:
			var lock:=target(c,0)
			if lock.is_empty():return
			var foot:Vector3=c.h.player.position
			var floor_hit:Dictionary=c.cast_segment(foot+Vector3.UP*.4,foot-Vector3.UP*.7,false)
			if not floor_hit.wall:return
			var dir:Vector3=(lock.unit.node.position-foot)*Vector3(1.,0.,1.)
			if dir.length_squared()<.0001:return
			front={"p":floor_hit.point+Vector3.UP*.13,"f":dir.normalized(),"dist":0.,"seen":{},"next":0.}
		1:
			var targets:=swarm_targets(c,p)
			if targets.is_empty():return
			var count:=mini(BLADES[grade],c.splatter53.impact.DAGGER_LIMIT)
			for j in count:
				var lane:=float(j)/(count-1)*2.-1.
				var v:=eye.global_basis*Vector3(lane*.98,.24+.35*(1.-absf(lane))+.18*(j%2),-.72)
				var lock:Dictionary=c.arsenal.make_target(targets[j%targets.size()])
				darts.append({"p":p,"v":v.normalized()*14.,"lock":lock,"age":-.077*floori(j/3.),"lane":j,"wait":0.,"next":0.})
		2:
			if target(c,2).is_empty():return
			rounds=ROUNDS[grade]
			cadence=0.
		_:return
	activate(c,pending)

func hit(c:Node,e:Dictionary,n:int,stun:float)->void:
	if not vulnerable(c,e):return
	var p:Vector3=c.arsenal.centre(e)
	var prev:int=e.hp
	var plate:int=e.plate
	c.damage(e.id,n,"rune50",p)
	if e.hp>=prev and e.plate>=plate:return
	if prev>e.hp and e.alive and not e.elite and e.kind!=4 and not e.plate and e.frozen<=0.:
		c.falter53.apply(e,stun)
	hits+=1
	match recent:
		0:
			if grade>=2:
				if e.alive and e.frozen<=0.:e.fire=maxf(e.fire,1.65)
				c.loot58.reward(c,e,1,6)
				c.h.flash_world.pulse(p,Vector3.UP,SUN,4.7,.11)
		2:
			if grade>=2 and extracted.size()<EXTRACTIONS and not extracted.has(e.generation):
				extracted[e.generation]=true
				c.loot58.reward(c,e,0,6)
				c.splatter53.impact.wave(p,c.h.eye.global_position-p,Color("65bcff"),.61)
		3:
			if grade==3 and e.alive:e.volt61=VOLT_SECONDS

func lightning(c:Node,p:Vector3)->void:
	thunder={}
	var high:=p+Vector3.UP*5.7
	var roof:Dictionary=c.cast_segment(p,high,false)
	if roof.wall:high=roof.point
	var old:=p
	for j in range(1,8):
		var q:=p.lerp(high,j/7.)+Vector3(.28*sin(4.7*j),0.,.21*cos(3.2*j))
		c.trace(old,q,ELECTRIC,.061)
		old=q
	c.h.flash_world.pulse(p,Vector3.UP,ELECTRIC,radius61(),.18)
	c.splatter53.impact.wave(p,Vector3.UP,ELECTRIC,radius61()*.52,true)
	c.beep("fx50_arc")
	for e in c.h.enemies:
		if not e.alive:continue
		var q:Vector3=c.arsenal.centre(e)
		if q.distance_squared_to(p)>radius61()*radius61() or c.cast_segment(p,q,false).wall:continue
		if q.distance_squared_to(p)>.05:c.trace(p,q,ELECTRIC,.034)
		hit(c,e,55,1.65 if grade>=1 else 1.05)
	no_contact()

func quake(c:Node,dt:float)->void:
	# Bounded steps preserve floor and wall checks at low frame rates.
	var remaining:=minf(dt*28.,length61()-front.dist)
	var width:=3.4 if grade>=3 else 2.25
	while remaining>.00001:
		var step:=minf(.65,remaining)
		remaining-=step
		var p:Vector3=front.p
		var f:Vector3=front.f
		var q:=p+f*step
		var down:Dictionary=c.cast_segment(q+Vector3.UP*.57,q-Vector3.UP*.98,false)
		if not down.wall or c.cast_segment(p+Vector3.UP*.34,q+Vector3.UP*.34,false).wall:
			front={}
			no_contact()
			return
		q=down.point+Vector3.UP*.13
		if absf(q.y-p.y)>.52:
			front={}
			no_contact()
			return
		front.dist+=step
		if front.dist>=front.next:
			front.next+=.76
			var side:=Vector3(-f.z,0.,f.x)*sin(front.next*4.)
			c.trace(q-f*.78,q+side*.4,SUN,.084)
			c.trace(q+side*.4,q+Vector3.UP*.58-side*.76,SUN,.038)
			if grade>=3:
				c.trace(q-side*2.35-f*.4,q,SUN,.076)
				c.trace(q+side*2.35-f*.4,q,SUN,.076)
			if int(front.next*1.3)%5==0:
				c.splatter53.impact.wave(q,Vector3.UP,SUN,width*.77)
				c.h.flash_world.pulse(q,Vector3.UP,SUN,5.,.13)
		for e in c.h.enemies:
			if not e.alive or front.seen.has(e.generation) or not vulnerable(c,e):continue
			var at:Vector3=e.node.position
			if at.distance_squared_to(p)>(width+.66)*(width+.66):continue
			var near:=Geometry3D.get_closest_point_to_segment(at,p,q)
			if absf(at.y-near.y)>.84 or at.distance_squared_to(near)>width*width:continue
			if c.cast_segment(near,c.arsenal.centre(e),false).wall:continue
			front.seen[e.generation]=true
			hit(c,e,92 if grade>=3 else 55,.81)
		front.p=q
	if front.dist>=length61()-.001:
		front={}
		no_contact()

func swarm(c:Node,dt:float)->void:
	for i in range(darts.size()-1,-1,-1):
		var d:=darts[i]
		d.age+=dt
		if d.age<0.:continue
		if d.age>3.5:
			darts.remove_at(i)
			continue
		var p:Vector3=d.p
		if not c.arsenal.active(d.lock) or not vulnerable(c,d.lock.unit):
			d.wait+=dt
			d.next-=dt
			if d.wait>SEEK:darts.remove_at(i);continue
			if d.next>0.:continue
			var targets:=swarm_targets(c,p)
			d.next=CHECK
			if targets.is_empty():continue
			d.lock=c.arsenal.make_target(targets[d.lane%targets.size()])
			d.v=p.direction_to(c.arsenal.centre(d.lock.unit))*37.
		var at:Vector3=c.arsenal.centre(d.lock.unit)
		d.v=d.v.lerp(p.direction_to(at)*37.,clampf(dt*(7. if d.age<.14 else 26.),0.,1.))
		var q:Vector3=p+d.v*dt
		if c.cast_segment(p,q,false).wall:
			# Narrow apertures may block the initial fan, but allow a direct line.
			if c.cast_segment(p,at,false).wall:
				d.lock={}
				continue
			d.v=p.direction_to(at)*37.
			q=p.move_toward(at,37.*dt)
		var tip:=Geometry3D.get_closest_point_to_segment(at,p,q)
		if tip.distance_squared_to(at)<.32 and not c.cast_segment(p,at,false).wall:
			hit(c,d.lock.unit,EDGE[grade],0.)
			c.shot_fx.anim("PLSE","ABCDE",at,.016,.105)
			darts.remove_at(i)
		else:
			d.p=q
	if darts.is_empty():no_contact()

func turret(c:Node,dt:float)->void:
	if lost>0.:lost+=dt
	cadence-=dt
	if cadence>0.:return
	var aim:=target(c,2)
	if aim.is_empty():
		# Missed acquisition is not a shot. Pause briefly, without banking
		# cadence for a burst or carrying ammunition to another encounter.
		if lost<=0.:lost=dt
		cadence=CHECK
		if lost>=SEEK:
			rounds=0
			no_contact()
		return
	lost=0.
	cadence+=PERIOD[grade]
	rounds-=1
	fired+=1
	var at:Vector3=c.arsenal.centre(aim.unit)
	var src:=muzzle(c)
	c.trace(src,at,Color("ffbf64"),.014)
	c.shot_fx.impact(at,(src-at).normalized())
	c.beep("cannon")
	hit(c,aim.unit,SHOT[grade],0.)
	if grade>=3 and rounds%3==0:c.h.flash_world.pulse(src,src-at,SUN,3.8,.064)

func tick(c:Node,dt:float)->void:
	left=maxf(0.,left-dt)
	flash=maxf(0.,flash-dt)
	empty=maxf(0.,empty-dt)
	if pending>=0:
		wait-=dt
		check_in-=dt
		if not c.saw.active or c.kit50.rune!=pending:pending=-1
		elif wait<=0.:
			pending=-1
			empty=.52
		elif check_in<=0.:
			check_in=CHECK
			acquire(c)
	if not thunder.is_empty():
		var echo:Node=thunder.echo61.get_ref() if thunder.has("echo61") else null
		var expired:bool=thunder.has("echo61") and (not is_instance_valid(echo) or echo.is_queued_for_deletion())
		if expired or left<=0. or not c.arsenal.active(thunder):
			thunder={}
			no_contact()
	if not darts.is_empty():swarm(c,dt)
	if not front.is_empty():quake(c,dt)
	if rounds>0:
		if left<=.55:
			rounds=0
			no_contact()
		else:turret(c,dt)
