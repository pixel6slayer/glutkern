extends RefCounted
## Weapon mods on the combat clock, also usable by A3 level markers.
const SLOT={"auto":0,"micro":1,"turret":7,"screen":7,"beam":2,"arbalest":6}
const Lex3=preload("res://i18n/lex.gd")
var c:Node
var options:Dictionary={}
var selected:Dictionary={}
var spin:=0.
var heat:=0.
var lock:=0.
var barrier:=0.
var recover:=0.
var firing:=false
var link:Dictionary={}
var charges:Array=[]
var shots:=0
var blocks:=0

# All modes share this one controller, including A3 marker-driven rooms.
# Only the stable progression ids differ. A blank choice means stock fire.
const INDEX9={"micro":8,"turret":9,"screen":10}
const FAMILY9={1:["","micro"],7:["turret","screen"]}
var rack:=6
var reload9:=0.
var flights:Array=[]
var chain:Dictionary={}
var consecutive:=0
var window:=0.
var dash_hit:=false
var barrier_used:=false
var charge9:=0
var wave:Dictionary={}
const LAUNCH=120

func register9(e:Dictionary,before:int,weak:bool,precision:bool)->void:
	var lost:=maxi(0,before-maxi(0,e.hp))
	if lost<=0:return
	if c.chaingun_selected:
		pressure(e)
		if barrier>0. and c.rules6!=null and "shield_launch" in c.rules6.unlocked:
			charge9=mini(LAUNCH,charge9+lost)
	elif not precision and not e.alive and c.rules6!=null and "primary_charger" in c.rules6.unlocked:
		charged9=5.
	elif precision and weak and c.rules6!=null and "headshot_blast" in c.rules6.unlocked:
		var at:Vector3=c.arsenal.centre(e)
		c.shot_fx.explosion(at)
		for other in c.h.enemies:
			if not other.alive or is_same(other,e):continue
			var to:Vector3=c.arsenal.centre(other)
			if at.distance_to(to)<2.6 and not c.cast_segment(at,to,false).wall:c.damage(other.id,32,"plasma",to)

func launch9()->void:
	var eye:Camera3D=c.h.eye
	wave={"at":eye.global_position,"dir":-eye.global_basis.z,"left":18.,"struck":[]}

func advance_wave(dt:float)->void:
	if wave.is_empty():return
	var p:Vector3=wave.at
	var step:=minf(dt*31.,wave.left)
	var clip:Dictionary=c.cast_segment(p,p+step*wave.dir,false)
	wave.left-=step
	wave.at=clip.point
	c.splatter53.impact.wave(clip.point,wave.dir,Color("65d9ff"),1.52)
	for e in c.h.enemies:
		if not susceptible(e) or e.generation in wave.struck:continue
		var point:Vector3=c.arsenal.centre(e)
		var near:=Geometry3D.get_closest_point_to_segment(point,p,clip.point)
		if point.distance_to(near)>1.3 or c.cast_segment(near,point,false).wall:continue
		wave.struck.append(e.generation)
		c.falter53.apply(e,.31)
	if clip.wall or wave.left<=0.:wave={}

var scoped9:=false
var charged9:=0.
func mobile9()->bool:
	return scoped9 and c.rules6!=null and c.current_slot()==1 and key(1)=="" and "mobility" in c.rules6.unlocked and not c.melee.active() and c.h.player.is_on_floor()

var in_course:=false

func choices()->Array:return [key(1),key(7)]

func mod_index(slot:int)->int:
	return INDEX9.get(key(slot),1 if slot==1 else -1)

func can_cycle(slot:int)->bool:
	return options.has(slot) and options[slot].size()>1

func configure(saved:Variant=[],course:=false)->void:
	in_course=course
	refresh()
	if saved is Array and saved.size()==2:
		for i in 2:
			var slot:int=[1,7][i]
			if saved[i] is String and saved[i] in options.get(slot,[]):selected[slot]=saved[i]

func refresh()->void:
	if in_course:return
	for slot in FAMILY9:
		var list:=[]
		var current:=key(slot)
		if c.slot_unlocked(slot):
			for id in FAMILY9[slot]:
				if not c.h.story.on() or c.h.story.mod(INDEX9.get(id,1)):list.append(id)
		if list.is_empty():
			options.erase(slot)
			selected.erase(slot)
			continue
		options[slot]=list
		selected[slot]=current if current in list else list[0]

func cooldown()->float:return 1.82 if c.h.story.mastery(10)>0 else 2.9
func busy9(slot:int)->bool:
	match key(slot):
		"turret":return lock>0.
		"screen":return recover>0.
		"micro":return reload9>0.
	return false

func deployed()->bool:
	return c.current_slot()==7 and key(7)=="turret" and spin>0. and ("fast_gunner" not in c.rules6.unlocked if c.rules6!=null else c.h.story.mastery(9)<1) and c.h.player.is_on_floor()

func susceptible(e:Dictionary)->bool:
	# Nobody gets to erase an A4 counter-window or re-stun a locked actor.
	return e.alive and not e.elite and e.kind!=4 and e.key!="WARD" and e.stun48<=0. and not e.get("armed4",false) and e.wind<=0. and e.rush<=0. and e.dive<=0. and e.stagger07<=0.

func pressure(e:Dictionary)->void:
	if not susceptible(e):return
	if window<=0. or not c.arsenal.active(chain) or not is_same(chain.unit,e):
		chain=c.arsenal.make_target(e)
		consecutive=0
	window=.19
	consecutive+=1
	if consecutive>=7:
		c.falter53.apply(e,.135)
		consecutive=0

func unshield()->void:
	charge9=0
	if barrier>0.:
		barrier=0.
		recover=cooldown()

func defend_dash()->void:
	if c.moves.dash_time<=0.:
		dash_hit=false
		return
	if dash_hit or c.h.story.mastery(10)<2:return
	var target:Dictionary=c.arsenal.target(2.45,.65)
	if target.is_empty() or not susceptible(target.unit):return
	dash_hit=c.falter53.apply(target.unit,.24)

func micro(at:Vector3,aim:Vector3)->void:
	# The visible departure is offset from the sight ray like the rocket.
	# Every flight segment still uses the real collision and actor query.
	var follow:Dictionary=c.arsenal.target(38.,.995)
	var shot:={"powered":charged9>0.,"pos":at,"v":aim,"follow":follow,"left":48.,"attached":-1,
		"mesh":c.shot_fx.sprite("fireball",at,.007,Color("ffc45a"))}
	c.muzzle57.attach(c,shot)
	flights.append(shot)
	if c.h.story.mastery(8)<2:
		rack-=1
		if rack==0:reload9=.92 if c.h.story.mastery(8)>0 else 1.42
	c.wait_fire=pace9(8,.108)
	c.beep("sticky")

func fly(dt:float)->void:
	for i in range(flights.size()-1,-1,-1):
		var shot:Dictionary=flights[i]
		var at:Vector3=shot.pos
		var aim:Vector3=shot.v
		if c.arsenal.active(shot.follow):
			var to:Vector3=c.arsenal.centre(shot.follow.unit)
			var dir:=at.direction_to(to)
			if aim.dot(dir)>.91 and not c.cast_segment(at,to,false).wall:
				aim=aim.slerp(dir,minf(dt*12.,1.)).normalized()
		var step:=minf(dt*52.,shot.left)
		shot.left-=step
		var hit:Dictionary=c.cast_segment(at,at+aim*step)
		if hit.wall or hit.who>=0 or shot.left<=0.:
			var follow:Dictionary={}
			if hit.who>=0:
				follow=c.arsenal.make_target(c.h.enemies[hit.who])
				c.direct_hit(hit,10 if shot.powered else 8,"lead")
			if hit.barrel!=null:c.detonate(hit.barrel)
			if hit.wall or hit.who>=0:
				charges.append({"at":hit.point-aim*.06,"follow":follow,"strength":28 if shot.powered else 21,"radius":1.8,"fuse":.18})
			shot.mesh.queue_free()
			flights.remove_at(i)
		else:
			shot.pos=hit.point
			shot.v=aim
			shot.mesh.position=c.muzzle57.visible_pos(c,shot,hit.point)


func reset(fight:Node)->void:
	scoped9=false
	charged9=0.
	cadence9=-1
	late9=0.
	for shot in flights:
		if is_instance_valid(shot.mesh):shot.mesh.queue_free()
	flights.clear()
	charge9=0
	wave={}
	chain={}
	window=0.
	consecutive=0
	rack=6
	reload9=0.
	in_course=false
	dash_hit=false
	barrier_used=false
	c=fight
	options.clear()
	selected.clear()
	charges.clear()
	link={}
	spin=0.
	heat=0.
	lock=0.
	barrier=0.
	recover=0.
	firing=false
	shots=0
	blocks=0

func unlock(key:String)->void:
	var slot:int=SLOT[key]
	if c.rules6!=null and (key not in c.rules6.unlocked or not c.slot_unlocked(slot)):return
	if not options.has(slot):
		var stock:bool=in_course or not c.h.story.on() or (slot!=7 and c.h.story.mod(5 if slot==6 else slot))
		options[slot]=[""] if stock else []
	if key not in options[slot]:options[slot].append(key)
	selected[slot]=key
	if c.current_slot()==slot:
		c.arsenal.interrupt(true)
		c.say(label(slot),1.2)

func key(slot:int)->String:return selected.get(slot,"")
func label(slot:int)->String:return Lex3.t("a3."+key(slot))

func cancel()->void:
	scoped9=false
	cadence9=-1
	late9=0.
	spin=0.
	firing=false
	link={}
	unshield()
	barrier_used=false
	chain={}
	window=0.

func cycle(slot:int)->bool:
	if not can_cycle(slot):return false
	# Keep both stock plasma modalities in the cycle.
	var a:RefCounted=c.arsenal
	if slot==2 and key(slot)=="" and not a.legacy[0] and (not c.h.story.on() or c.h.story.mod(6)):return false
	var list:Array=options[slot]
	selected[slot]=list[(list.find(key(slot))+1)%list.size()]
	if slot==2:a.legacy[0]=false
	a.interrupt(true)
	c.say(a.name_for(slot),.9)
	c.beep("WPNUP")
	return true

func tick(dt:float)->void:
	charged9=maxf(0.,charged9-dt)
	if c.h.wheel or c.moves.active() or c.melee.active() or c.saw.active:cancel()
	lock=maxf(0.,lock-dt)
	recover=maxf(0.,recover-dt)
	if not firing and spin==0.:heat=maxf(0.,heat-dt*.72)
	firing=false
	if barrier>0.:
		barrier=maxf(0.,barrier-dt)
		if barrier<=0.:
			charge9=0
			recover=cooldown()
		else:defend_dash()
	window=maxf(0.,window-dt)
	if reload9>0.:
		reload9=maxf(0.,reload9-dt)
		if reload9==0.:rack=6
	for i in range(charges.size()-1,-1,-1):
		var shot:Dictionary=charges[i]
		if c.arsenal.active(shot.follow):shot.at=c.arsenal.centre(shot.follow.unit)
		shot.fuse-=dt
		if shot.fuse>0.:continue
		explode(shot.at,shot.strength,shot.radius)
		charges.remove_at(i)
	if not flights.is_empty():fly(dt)
	advance_wave(dt)

func explode(at:Vector3,strength:int,radius:float)->void:
	c.shot_fx.explosion(at)
	for e in c.h.enemies:
		if not e.alive:continue
		var point:Vector3=c.arsenal.centre(e)
		var d:=at.distance_to(point)
		if d>radius or (d>.02 and c.cast_segment(at,point,false).wall):continue
		c.damage(e.id,roundi(strength*(1.-.6*d/radius)),"plasma",point)

func blocks_round(origin:Vector3)->bool:
	if barrier<=0. or key(c.current_slot())!="screen" or c.saw.active or c.ended!=0:return false
	var gap:Vector3=c.h.crowd.flat(origin-c.h.player.position)
	if gap.length_squared()>.003 and gap.normalized().dot(c.h.crowd.flat(-c.h.eye.global_basis.z).normalized())<.21:return false
	blocks+=1
	c.beep("fx50_steel")
	return true

func attack(dt:float,held:bool,trigger:bool)->bool:
	var slot:int=c.current_slot()
	var which:=key(slot)
	if not held and which=="screen" and barrier>0. and charge9==LAUNCH and not c.saw.active and not c.arsenal.release_required:launch9()
	if which=="" or not held or c.saw.active or not c.slot_unlocked(slot):
		if spin>0. or barrier_used or firing or not link.is_empty():cancel()
		return false
	if which=="screen":
		if not barrier_used and barrier<=0. and recover<=0.:
			barrier=1.65
			barrier_used=true
		if trigger:c.fire(false)
		return true
	var seconds:=.5
	if which=="turret":seconds=.14 if c.h.story.mastery(9)>0 else .21
	if which=="micro":seconds=.03125 if c.rules6!=null and "instant_loader" in c.rules6.unlocked else .125
	spin=minf(1.,spin+dt/seconds)
	if not trigger:
		link={}
		return true
	if c.wait_fire>0. or (which=="turret" and lock>0.):return true
	if which in ["arbalest","turret","micro"] and spin<1.:return true
	if which=="micro" and reload9>0.:return true
	var pool:int=c.POOL9[slot]
	var cost:=int({"auto":1,"turret":3,"micro":2,"beam":2,"arbalest":20}[which])
	if c.ammo[pool]<cost:
		link={}
		c.arsenal.warning(Lex3.t("combat.11"))
		return true
	var eye:Camera3D=c.h.eye
	var at:=eye.global_position
	if which=="beam":
		if not c.arsenal.can_see(link,.885,21.):link=c.arsenal.target(20.,.972)
		if link.is_empty():return true
	if c.h.get("field3")!=null and c.h.field3.climbing:c.h.field3.drop()
	c.ammo[pool]-=cost
	shots+=1
	firing=true
	c.muzzle57.begin(c,slot,true)
	if slot in [1,7]:
		c.h.pulse_muzzle(1,which=="micro",c.muzzle57.at)
		if c.h.get("field3")!=null:c.h.field3.use_surface(48.,"shot")
	c.kick=.48
	c.flash_time=.04
	if which=="micro":
		micro(at,-eye.global_basis.z)
	elif which=="auto":
		c.wait_fire=.154
		for lane in c.SPREAD:
			var dir:=eye.global_basis*Vector3(lane.x,lane.y,-1).normalized()
			var touch:Dictionary=c.cast_segment(at,at+dir*21.)
			if touch.who>=0:c.direct_hit(touch,7,"lead")
			c.muzzle57.tracer(c,touch.point,Color("ffe2aa"),.012)
		c.beep("shot")
	elif which=="beam":
		c.wait_fire=.094
		var victim:Dictionary=link.unit
		var center:Vector3=c.arsenal.centre(victim)
		c.muzzle57.tracer(c,center,Color("62e5ff"),.083)
		c.falter53.apply(victim,.32)
		c.damage(victim.id,17,"plasma",center)
		if not victim.alive:
			link={}
			explode(center,60,3.2)
		c.beep("arc")
	else:
		var aim:Vector3=-eye.global_basis.z
		var hit:Dictionary=c.cast_segment(at,at+aim*48.)
		var target:Dictionary=c.arsenal.make_target(c.h.enemies[hit.who]) if hit.who>=0 else {}
		if which=="turret":
			c.wait_fire=pace9(9,.069)
			heat=minf(1.,heat+.07) if c.h.story.mastery(9)<2 else 0.
			if heat>=1.:
				lock=1.48
				heat=0.
			c.detonate(hit.barrel)
			if hit.who>=0:
				c.direct_hit(hit,36,"lead")
				pressure(target.unit)
			if c.h.second.active:c.h.arch.shot(at,hit.point,36)
			elif c.h.bench.active:
				for dummy in c.h.bench.targets:dummy.shot(at,hit.point,36)
			c.beep("cannon")
		else:
			c.wait_fire=.68
			spin=0.
			if hit.who>=0:c.direct_hit(hit,105,"ballista")
			if hit.wall or hit.who>=0:
				charges.append({"at":hit.point-aim*.06,"follow":target,"strength":86,
					"radius":3.,"fuse":.30})
			c.beep("lance")
		c.muzzle57.tracer(c,hit.point,Color("f88837"),.033)
	return true

# A held trigger must not pay an extra fraction of a tick on every shot.
# Never bank an idle tick, catch up several rounds, or credit another gun.
var cadence9:=-1
var late9:=0.
func pace9(lane:int,period:float)->float:
	var delay:=period-late9 if cadence9==lane else period
	cadence9=lane
	late9=0.
	return delay
