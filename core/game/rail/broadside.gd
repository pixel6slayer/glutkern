extends RefCounted
## A hostile locomotive. The exposed drum is a normal destructible barrel.
## Time to impact, ring radius and the actual blast all use the same clock.
const Lex=preload("res://i18n/lex.gd")
const RADIUS=3.45
const ARM=2.25
var hull:=Node3D.new()
var drum:=Sprite3D.new()
var reticle:=Node3D.new()
var gun:=Node3D.new()
var ring:=Node3D.new()
var aim:=Vector3.ZERO
var shot:=0.
var delay:=5.
var wreck:=false
var gone:=0.
var time:=0.
var wheels:Array[Node3D]=[]
var direction:=1.
var hits:=0
var a:Node3D

func attach(arena:Node3D)->void:
	a=arena
	actual_build()
	a.add_child(reticle)
	reticle.hide()
	reticle.add_child(ring)
	for j in 24:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24.)
		var b:MeshInstance3D=a.box(v*RADIUS,Vector3(.14,.08,.77),"red",false,TAU*j/24.,reticle)
		b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if j%2==0:a.box(v*RADIUS,Vector3(.12,.12,.43),"hot",false,TAU*j/24.,ring)
	for j in 4:
		a.box(Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)*.57,Vector3(.61,.12,.12),"red",false,j*PI*.5,reticle)
	a.drums.append(drum)
	drum.texture=Doom.gfx("BAR1A0")
	drum.pixel_size=.035
	drum.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	drum.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	drum.shaded=false
	drum.modulate=Color(1.38,.93,.68)
	hull.add_child(drum)
	drum.position=Vector3(-1.85,4.52,0)
	# Keep the explosive physically between the muzzle fairings.
	direction=1. if a.sector==2 else -1.
	hull.rotation.y=0. if direction>0. else PI
	hull.position=Vector3(direction*14.75,0,-13.)
	gun.position=Vector3(-1.82,3.35,0.)
	delay=4.8 if a.sector==4 else 6.2

func actual_build()->void:
	a.add_child(hull)
	hull.add_child(gun)
	a.box(Vector3(0,-.28,0),Vector3(3.35,2.4,16.),"rust",false,0,hull)
	a.box(Vector3(0,1.52,0),Vector3(3.05,1.42,14.),"dark",false,0,hull)
	a.box(Vector3(0,3.2,0),Vector3(3.26,2.21,5.5),"casing",false,0,hull)
	for sign46:float in [-1.,1.]:
		a.box(Vector3(0,2.88,sign46*5.7),Vector3(2.4,8.,1.66),"rust",false,0,hull)
		a.box(Vector3(0,6.91,sign46*5.7),Vector3(2.33,.16,1.53),"lava",false,0,hull)
		for j in 4:
			a.box(Vector3(-1.22,4.+j*.55,sign46*5.7),Vector3(.13,.21,1.1),"red" if j%2 else "ink",false,0,hull)
		a.box(Vector3(-1.59,1.55,sign46*4.48),Vector3(.16,.18,4.2),"hot",false,0,hull)
		a.box(Vector3(-1.78,4.42,sign46*1.1),Vector3(.6,1.54,.46),"trim",false,0,hull)
		a.box(Vector3(-2.1,4.52,sign46*1.1),Vector3(.15,1.12,.13),"red",false,0,hull)
		var rotor:=Node3D.new()
		hull.add_child(rotor)
		rotor.position=Vector3(-1.71,-.81,sign46*4.96)
		wheels.append(rotor)
		for j in 4:
			var blade:MeshInstance3D=a.box(Vector3.ZERO,Vector3(.22,.23,3.),"ink",false,0,rotor)
			blade.rotation.x=PI*j/4.
	for j in 3:
		a.box(Vector3(0,0,-.49-j*.48),Vector3(1.02-.14*j,1.02-.14*j,.51),"dark" if j%2==0 else "brass",false,0,gun)
	a.box(Vector3(0,0,-1.77),Vector3(.45,.45,.16),"lava",false,0,gun)

func update(dt:float,c:Node)->void:
	time+=dt
	if not drum.visible and not wreck:
		wreck=true
		shot=0.
		reticle.hide()
		for s in [-1,0,1]:
			c.shot_fx.anim("BEXP","ABCDE",hull.position+Vector3(-direction*1.72,3.8,s*2.6),.105,.52+s*.08)
		c.say(Lex.t("rail.down"),2.1)
	if wreck:
		gone+=dt
		hull.position.z+=dt*(2.+gone*6.)
		hull.rotation.z=direction*minf(gone*.08,.32)
		if gone>5.:hull.hide()
		return
	hull.position.z=sin(time*.38-1.11)*14.
	for w in wheels:w.rotation.x=time*12.*direction
	if c.ended!=0:
		shot=0.
		reticle.hide()
		return
	var p:Vector3=c.h.player.position
	gun.look_at(aim if shot>0. else p+Vector3.UP*.8,Vector3.UP)
	if shot<=0.:
		delay-=dt
		if delay>0.:return
		var floor:Dictionary=c.cast_segment(p+Vector3.UP*.14,p-Vector3.UP*11.,false)
		if not floor.wall:return
		aim=floor.point+Vector3.UP*.11
		reticle.position=aim
		reticle.show()
		shot=ARM
		c.beep("rocket")
		return
	shot=maxf(0.,shot-dt)
	ring.scale=Vector3.ONE*maxf(.04,shot/ARM)
	if shot>0.:return
	hits+=1
	reticle.hide()
	var muzzle:Vector3=gun.to_global(Vector3.FORWARD*1.72)
	c.trace(muzzle,aim,Color("ff6633"),.125)
	c.shot_fx.explosion(aim)
	c.beep("boom")
	if p.distance_to(aim)<=RADIUS:c.injury(24,hull.position)
	# A well-timed dodge can lure the barrage into a pack. Solid cover matters.
	for e in c.h.enemies:
		if e.alive:
			var q:Vector3=e.node.position+Vector3.UP*e.size
			if aim.distance_to(q)<RADIUS+.5 and not c.cast_segment(aim,q,false).wall:
				c.damage(e.id,125,"barrel",q)
	delay=3.2 if a.sector==4 else 5.2
