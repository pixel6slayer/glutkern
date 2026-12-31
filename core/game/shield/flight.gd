extends RefCounted
## Simulated entirely on the combat clock. No Tween/Timer survives a room.
## One consecutive sweep per throw. A recall is harmless.
enum { HAND, WIND, OUT, BITE, BACK }
const DRAW=.138
const RANGE=19.5
const SPEED=40.
const RETURN_SPEED=52.
const Roles=preload("res://glory49/book.gd")
const EDGE=Color(.19,1.36,1.52)
const LIGHT=Color(.43,1.87,1.94)
const SOFT=["POSS","SPOS","TROO","CPOS","GRGL","SKUL","MEZB","DRON"]
const FRONT=preload("res://shield/shield_front.png")
var phase:=HAND
var timer:=0.
var delay:=0.
var catch_time:=0.
var disc:Sprite3D
var direction:=Vector3.ZERO
var offset:=Vector3.ZERO
var spun:=0.
var traveled:=0.
var victims:Array[int]=[]
var pin:Dictionary={}
var socket:=Vector3.ZERO
var shots:=0
var catches:=0
var trail_time:=0.

func unpin(mark:bool)->void:
	if pin.is_empty():return
	var e:Dictionary=pin.actor
	if e.get("generation",-1)==pin.life:
		e.pinned50=false
		if mark and e.alive and e.has("wounds"):e.wounds.carve(pin.site)
		e.attack_delay=maxf(e.attack_delay,.28)
	pin={}

func clear()->void:
	unpin(false)
	if is_instance_valid(disc):disc.queue_free()
	disc=null
	pin={}
	victims.clear()
	phase=HAND
	timer=0.
	catch_time=0.
	delay=0.
	shots=0
	catches=0

func cast(c:Node)->bool:
	if phase==BITE and c.saw.active and c.ended==0:
		recall(c)
		return true
	if phase!=HAND or not c.saw.ready() or c.ended!=0:return false
	if c.moves.active() or c.melee.active() or c.bfg_time>=0. or c.h.ledge.active or c.h.transit.active:return false
	c.saw.lower()
	c.saw.away=true
	timer=DRAW
	phase=WIND
	shots+=1
	traveled=0.
	spun=0.
	trail_time=0.
	delay=0.
	catch_time=0.
	victims.clear()
	c.beep("sh48_wind")
	return true

func hand(c:Node)->Vector3:
	var eye:Camera3D=c.h.eye
	return eye.global_position+eye.global_basis*Vector3(-.43,-.26,-.53)

func loose(c:Node)->void:
	var eye:Camera3D=c.h.eye
	var origin:=eye.global_position
	var sight:=-eye.global_basis.z
	var end:Dictionary=c.cast_segment(origin,origin+sight*RANGE)
	var from:=hand(c)
	if c.cast_segment(origin,from,false).wall:from=origin
	var target:Vector3=end.point
	# Don't skip a point-blank target or reach behind a thin wall.
	if origin.distance_to(target)<1.35:from=origin
	direction=sight
	offset=from-origin
	disc=Sprite3D.new()
	disc.texture=FRONT
	disc.name="ShieldSaw48"
	disc.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	disc.pixel_size=1.16/512.
	disc.shaded=false
	disc.double_sided=true
	disc.modulate=Color(.98,1.52,1.62)
	disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.h.add_child(disc)
	disc.global_position=from
	c.shot_fx.local_light(disc,EDGE,3.8,2.4)
	c.h.flash_world.pulse(origin,direction,EDGE,3.6,.063)
	c.beep("sh48_release")
	phase=OUT

func recall(c:Node)->void:
	c.beep("sh48_recall")
	if not pin.is_empty() and is_instance_valid(disc) and pin.actor.generation==pin.life:
		c.splatter53.burst(c.splatter53.BLOOD,disc.global_position,-direction,10,.89,c.splatter53.blood(pin.actor))
	unpin(true)
	if is_instance_valid(disc):disc.show()
	phase=BACK
	timer=0.

func armored(c:Node,e:Dictionary)->bool:
	if e.kind==4 or e.key=="VIGI" or e.plate>0:return true
	if e.key in Roles.DUAL and not Roles.compact(c.h,e.key):return true
	if e.key=="CANT":return not c.encounters.band.open_veil(e)
	return c.duel56.blocked(e)

func hit(c:Node,touch:Dictionary)->void:
	var e:Dictionary=c.h.enemies[touch.who]
	victims.append(e.generation)
	var p:Vector3=touch.point
	if armored(c,e):
		c.beep("fx50_bounce")
		c.shot_fx.impact(p,-direction,true,true)
		c.h.flash_world.pulse(p,-direction,Color("ffb55e"),3.2,.056)
		recall(c)
		return
	if e.key in SOFT:
		c.damage(e.id,maxi(1,e.hp),"disc50",p)
		c.beep("fx50_split")
		return
	var before:int=e.hp
	var mark:Dictionary=e.wounds.anchor(e,c.h.eye.global_position,p,touch.get("module",0))
	if mark.is_empty():
		mark=e.wounds.anchor(e,c.h.eye.global_position,c.arsenal.centre(e),0)
	c.damage(e.id,68,"pin50",p)
	if e.key=="WARD" or not e.alive or e.hp>=before:
		c.beep("sh48_cut" if not e.alive else "fx50_bounce")
		recall(c)
		return
	# Independent from timed stun, freeze, fire and glory vulnerability.
	# Breaking off a module, changing a phase or recycling the slot releases it.
	c.falter53.interrupt(e)
	e.stun48=0.
	e.pinned50=true
	e.wind=0.
	e.dive=0.
	e.jet=0.
	e.volley=0
	preload("res://combat50/pursuit.gd").interrupt(e)
	e.firing=0.
	e.pain=.2
	pin={"actor":e,"id":e.id,"life":e.generation,"site":mark,"act":e.act40,"loss":e.loss,"key":e.key}
	socket=p-e.node.position
	phase=BITE
	timer=0.
	c.beep("fx50_pin")
	c.shot_fx.anim("PLSE","ABCDE",p,.024,.15)

func sweep(c:Node,dt:float)->void:
	var p:=disc.global_position
	var remaining:=minf(SPEED*dt,RANGE-traveled)
	if remaining<=.00001:return
	var q:=p+direction*remaining-offset*(smoothstep(0.,2.15,traveled+remaining)-smoothstep(0.,2.15,traveled))
	# Test the whole swept blade, in order of time of impact. The centre
	# ray alone misses short actors and two targets abreast at the same depth.
	var solid:Dictionary=c.cast_segment(p,q,false)
	var end:Vector3=solid.point
	var heading:=p.direction_to(q)
	var span:=p.distance_to(end)
	var hits:Array[Dictionary]=[]
	var barrel:Sprite3D
	if Doom.active:
		for drum:Sprite3D in c.h.arch.drums:
			if not drum.visible:continue
			var t:=heading.dot(drum.global_position-p)
			if t>=0. and t<=span and (p+heading*t).distance_to(drum.global_position)<.63:
				span=t
				barrel=drum
	for e in c.h.enemies:
		if not e.alive or e.generation in victims:continue
		var mid:Vector3=c.arsenal.centre(e)
		var t:=heading.dot(mid-p)
		var r:float=c.h.crowd.radius(e)+.45
		if t< -r or t>span+r:continue
		var at:=p+heading*clampf(t,0.,span)
		var flat:=Vector2(at.x-mid.x,at.z-mid.z)
		if flat.length_squared()>r*r or absf(at.y-mid.y)>e.size*.97+.21:continue
		var point:=mid+Vector3.UP*clampf(at.y-mid.y,-.73*e.size,.68*e.size)
		if c.cast_segment(p,point,false).wall:continue
		var side:=Vector3(at.x-mid.x,0.,at.z-mid.z).slide(direction)
		point+=side.limit_length(.24*e.size)
		if c.cast_segment(p,point,false).wall:continue
		hits.append({"who":e.id,"point":point,"travel":t,"module":c.h.parts.hit(e,point)})
	hits.sort_custom(func(a,b):return a.travel<b.travel)
	for contact in hits:
		disc.global_position=contact.point
		hit(c,contact)
		if phase!=OUT:return
	if solid.wall or barrel:
		disc.global_position=p+heading*span
		c.shot_fx.impact(disc.global_position,-direction,true,true)
		if barrel:c.detonate(barrel)
		recall(c)
		return
	disc.global_position=q
	traveled+=remaining
	if traveled>=RANGE-.0001:recall(c)

func pose(c:Node,dt:float,old:Vector3)->void:
	spun+=dt*(22. if phase==BITE else 17.)
	var eye:Camera3D=c.h.eye
	var p:=disc.global_position
	var right:=eye.global_basis.x
	var surface:=eye.global_basis.rotated(right,-1.23+.085*sin(spun*1.41))
	disc.global_basis=surface*Basis(Vector3.BACK,spun)
	var factor:=clampf(eye.global_position.distance_to(p)*.39,.38,1.)
	disc.pixel_size=1.16/512.*factor
	trail_time-=dt
	if trail_time<=0.:
		trail_time=.078 if phase==BITE else .023
		var side:=right*.47*factor
		for s:float in [-1.,1.]:
			c.trace(old+side*s,p+side*s,EDGE,.023)
		c.trace(p-side,p+side,LIGHT,.028)
		if phase==BITE:
			var dir:=right.rotated(surface.z,spun)
			c.trace(p+dir*.36,p+dir*.63,Color("ffb762"),.041)

func tick(c:Node,dt:float)->void:
	delay=maxf(0.,delay-dt)
	catch_time=maxf(0.,catch_time-dt)
	if phase==HAND:return
	if phase==WIND:
		timer-=dt
		if timer>0.:return
		loose(c)
		dt=-timer
		timer=0.
	var old:=disc.global_position
	if phase==OUT:sweep(c,dt)
	elif phase==BITE:
		var e:Dictionary=pin.actor
		if pin.id>=c.h.enemies.size() or not is_same(c.h.enemies[pin.id],e) or not e.alive or not is_instance_valid(e.node) or not e.node.is_visible_in_tree() or e.generation!=pin.life or e.key!=pin.key or pin.act!=e.act40 or pin.loss!=e.loss or e.plate>0 or c.ended!=0:
			recall(c)
		else:
			var seat:Vector3=e.wounds.seat(e,pin.site,c.h.eye.global_position,e.node.position+socket)
			disc.visible=seat.is_finite()
			if not disc.visible:return
			disc.global_position=seat
	elif phase==BACK:
		disc.show()
		var dest:=hand(c)
		timer+=dt
		disc.global_position=old.move_toward(dest,dt*RETURN_SPEED)
		if disc.global_position.distance_squared_to(dest)<.125 or timer>=1.05:
			catches+=1
			disc.queue_free()
			disc=null
			c.saw.away=false
			phase=HAND
			if c.saw.active:
				catch_time=.37
				c.beep("sh48_catch")
				c.h.flash_world.pulse(c.h.eye.global_position,-c.h.eye.global_basis.z,EDGE,2.7,.066)
			return
	pose(c,dt,old)
