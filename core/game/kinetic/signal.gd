extends RefCounted
## Voluntary extra encounter, keyed by stable biome and leg. It must not
## mutate the normal roster, pool, random stream or boss order.
const Lex=preload("res://i18n/lex.gd")
const SQUADS=[
	["SKEL HEAD SARG SPOS TROO","WARD SKEL PROW SPOS POSS"],
	["HUNT BSPI MEZB TROO SPOS","CYMA SKEL WHIP POSS TROO"],
	["VILE PROW HEAD SPOS TROO","IRON BSPI SKEL POSS TROO"],
	["WARD WHIP BOS2 SPOS TROO","HUNT BOSS FATT TROO POSS"],
	["VIGI CANT DRON SPOS TROO","IRON DRON WHIP TROO POSS"]]
enum { OFF, READY, BATTLE, WON }
const LOCK=1.36
const SWEEP=2.48
var mode:=OFF
var marker:Node3D
var icon:Node3D
var ring:Node3D
var pulse:Node3D
var pos:=Vector3.ZERO
var t:=0.
var age:=0.
var last:=0.
var progress:=0.
var task:=0
var roster:Array=[]
var at_start:Dictionary
var payout:=0
var touched:=false
var wave_time:=-1.
var exited:=false
var perfect:=false
var took_hit:=false

func eligible(h:Node)->bool:
	return h.endless.enabled and not h.endless.dead and h.stage_id==4 and h.arch.has_method("room_for") and h.endless.tour.leg in [2,6]

func reset()->void:
	if is_instance_valid(marker):marker.queue_free()
	mode=OFF
	touched=false
	marker=null
	progress=0.
	age=0.
	t=0.
	last=0.
	roster.clear()
	payout=0
	exited=false
	took_hit=false
	perfect=false
	wave_time=-1.

func unlock(c:Node)->void:
	var h:Node=c.h
	if mode==BATTLE:
		mode=WON
		payout=2 if perfect else 1
		h.endless.coins+=payout
		marker.hide()
		c.beep("ITEMUP")
		c.say(Lex.t("signal.prize")%payout,3.8)
		last=4.
		return
	if mode!=OFF or not eligible(h):return
	var tour=h.endless.tour
	task=posmod(tour.zone*2+int(tour.leg==6)+tour.cycle-1,5)
	if task==1 and not c.saw.owned:task=0
	roster=Array(SQUADS[tour.zone][int(tour.leg==6)].split(" "))
	if tour.cycle>1:roster.append(["BOS2","WHIP","PROW","FATT","BSPI"][tour.zone])
	var a=h.arch
	var room:Dictionary=a.rooms[a.room_for(c.maxwaves)]
	# A validated ground site in the last combat room, away from the gate.
	var separation:=-1.
	for loc:Vector3 in room.sites:
		var head:Dictionary=c.cast_segment(loc+Vector3.UP*.13,loc+Vector3.UP*2.35,false)
		if head.wall:continue
		var distance:=minf(13.,loc.distance_to(a.destination.position))-.24*loc.distance_to(room.p)
		if distance>separation:
			separation=distance
			pos=loc+Vector3.UP*.068
	if separation<0.:return
	build(a)
	mode=READY

func build(a:Node3D)->void:
	marker=Node3D.new()
	a.add_child(marker)
	marker.position=pos
	icon=Node3D.new()
	marker.add_child(icon)
	ring=Node3D.new()
	marker.add_child(ring)
	pulse=Node3D.new()
	marker.add_child(pulse)
	pulse.hide()
	var tracer:=StandardMaterial3D.new()
	tracer.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer.albedo_color=Color(1.69,.33,.13)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.instance_count=48
	mm.mesh=BoxMesh.new()
	for j in 48:
		var basis:=Basis(Vector3.UP,TAU*j/48.)
		mm.set_instance_transform(j,Transform3D(basis.scaled_local(Vector3(.021,.196,.115)),basis.x+Vector3.UP*.065))
	var mesh:=MultiMeshInstance3D.new()
	mesh.multimesh=mm
	mesh.material_override=tracer
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.add_child(mesh)
	for j in 16:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/16.)
		a.box(v*1.76,Vector3(.22,.094,.59),"hot" if j%2==0 else "red",false,j*TAU/16.,ring)
	for side in [-1,1]:
		for i in 3:
			var b:MeshInstance3D=a.box(Vector3(side*(.33+.21*i),0,0),Vector3(.1,1.3-.24*i,.15),"hot" if i==0 else "red",false,0,icon)
			b.rotation.z=-side*.43
	a.box(Vector3.ZERO,Vector3(.25,.25,.25),"arc_core",false,0,icon).rotation.z=PI*.25

func arm(c:Node)->void:
	var h:Node=c.h
	mode=BATTLE
	took_hit=false
	at_start={"finish":c.finishes,"return":c.saw.count,"saw":c.melee.confirmed}
	c.wave=c.maxwaves
	c.gap=-1.
	c.ended=0
	h.door_open=false
	h.arch.previous_wave=-1
	h.arch.previous_gate=c.wave
	c.quiet=.91
	c.fired=false
	c.alt=false
	c.requests.clear()
	icon.hide()
	h.arch.spawn_order.clear()
	# Sort once, furthest first. Never spawn the first fighter inside the player.
	var sites:Array=h.arch.rooms[h.arch.room_for(c.wave)].sites.filter(func(q):return q.distance_to(pos)>2.7)
	sites.sort_custom(func(x:Vector3,y:Vector3):return x.distance_squared_to(pos)>y.distance_squared_to(pos))
	for i in mini(roster.size(),sites.size()):
		var point:Vector3=sites[i]+Vector3.UP*.014
		c.spawn(i,c.wave,roster[i],point)
		h.enemies[i].spawn=point
	c.beep("snarl")
	c.say(Lex.t("signal.jump"),3.5)

func objective(c:Node)->bool:
	match task:
		0:return c.finishes>at_start.finish
		1:return c.saw.count>at_start["return"]
		2:return age<=20.
		3:return not took_hit
		_:return c.melee.confirmed>at_start.saw and c.finishes>at_start.finish

func tick(c:Node,dt:float)->void:
	if mode==OFF or c.ended<0 or c.moves.active():return
	if mode==WON:
		last=maxf(0.,last-dt)
		return
	var h:Node=c.h
	var p:Vector3=h.player.position
	t+=dt
	ring.rotation.y=t*.66
	if mode==READY:
		icon.rotation.y=atan2(p.x-pos.x,p.z-pos.z)
		icon.position.y=1.68+.17*sin(t*3.)
		var inside:=p.distance_to(pos)<1.86
		if not inside:exited=true
		var moving:=Vector2(h.player.velocity.x,h.player.velocity.z).length()>.9
		if inside and exited and not moving and h.player.is_on_floor():progress+=dt
		else:progress=0.
		if progress>=LOCK:arm(c)
		return
	if c.quiet>0. or c.gap>=0. or not h.enemies.any(func(e):return e.alive):
		pulse.hide()
		perfect=objective(c)
		return
	age+=dt
	perfect=objective(c)
	# Expanding ground pulse. Roll the timer only during live combat.
	wave_time+=dt
	if wave_time>=SWEEP+2.:
		wave_time=0.
		touched=false
	pulse.visible=wave_time>=0. and wave_time<SWEEP
	if not pulse.visible:return
	var radius:=1.52+wave_time*7.7
	pulse.scale=Vector3(radius,1.,radius)
	var horizontal:=Vector2(pos.x-p.x,pos.z-p.z).length()
	if not touched and absf(horizontal-radius)<.53:
		touched=true
		if p.y<pos.y+.45 and p.y>=pos.y-.72 and not c.cast_segment(pos+Vector3.UP*.34,p+Vector3.UP*.34,false).wall:
			c.injury(14,pos)

func draw(s:Control,t0:float,l:float,w:float)->void:
	if mode==OFF or (mode==WON and last<=0.):return
	var h:Node=s.c.h
	var x:float=s.size.x*.5
	var ink:=Color("100c13eb")
	var warm:=Color("ffb961")
	var key:="signal.task"+str(task)
	var task_text:=Lex.t(key)
	var line:=Lex.t("signal.label")
	var y:=t0+117.
	if mode==READY:
		var aim:Vector3=pos+Vector3.UP*1.8
		var point:Vector2=h.eye.unproject_position(aim)
		var dist:float=h.player.position.distance_to(pos)
		if h.eye.is_position_behind(aim):point.x=w-146. if h.player.to_local(aim).x>0 else l+146.
		var at:=Vector2(clampf(point.x,l+162.,w-162.),clampf(point.y-13.,t0+207.,s.size.y-207.))
		if absf(at.x-x)<128. and absf(at.y-s.size.y*.5)<92.:at.y=s.size.y*.5-96.
		s.draw_rect(Rect2(at-Vector2(145,20),Vector2(290,29)),ink)
		s.txt(Lex.t("signal.distance")%ceili(dist) if dist>1.86 else Lex.t("signal.stay" if exited else "signal.reset"),at.x,at.y,17,warm,1)
		s.draw_rect(Rect2(at.x-145.,at.y+6.,290.*progress/LOCK,4.),warm)
		line+="   /   "+Lex.t("signal.invite")+"   ·   "+task_text
	elif mode==BATTLE:
		line+="   /   "+task_text+"   /   "+("%.1f s"%age).replace(".","," if Lex.language=="de" else ".")
		if perfect:warm=Color("89ffc9")
	else:
		line=Lex.t("signal.prize")%payout
		warm=Color("89ffc9")
	var width:=minf(864.,w-l-106.)
	s.draw_rect(Rect2(x-width*.5,y-23.,width,33.),ink)
	s.txt(line,x,y,s.fit(line,19,width-18.),warm,1)
