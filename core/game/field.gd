extends Node3D
const Lex=preload("res://i18n/lex.gd")
var h:Node
var c:Node
var time:=0.
var pads:Array[Vector3]=[]
var vents:Array[Node3D]=[]
var timer:=-1.
var rings:Array[Dictionary]=[]
var bonus:=false
var relic:Node3D
var cool:=0.
var pulse:Node3D
var freeze:=0.
var launched:=false
var crown:Node3D
func setup(world:Node,combat:Node) -> void:
	h=world
	c=combat
	if h.bench.active:return
	var f:Vector3=h.Arena.factor(h.stage_id)
	if h.stage_id==3:
		for s:float in [-1.,1.]:
			var p:=Vector3(s*5.,.04,6.6 if s>0 else -9.8)*f
			pads.append(p)
			h.arch.box(p,Vector3(2.1,.06,2.1),"dark",false,PI*.25,self)
			for k in range(3):
				for v:float in [-1.,1.]:
					h.arch.box(p+Vector3(v*.33,.039,s*(k-1)*.49),Vector3(.78,.023,.11),"rim",false,-v*s*.53,self)
			# The WAD route uses the floor arrows. Do not initialize a
			# hidden Label3D or ask Web's fallback font for its arrow glyph.
			if not Doom.active:
				var signpost:=Label3D.new()
				signpost.text="↑"
				signpost.font_size=56
				signpost.pixel_size=.014
				signpost.position=p+Vector3.UP*.65
				signpost.rotation.y=0. if s>0. else PI
				signpost.modulate=Color("65efff")
				add_child(signpost)
	if h.stage_id==2:
		for i in range(4):
			var p:=Vector3(0,.034,-8.7+i*4.25)*f
			h.arch.box(p,Vector3(5.3,.03,1.08),"slate",false,0.,self)
			var vent:=Node3D.new()
			add_child(vent)
			vent.position=p
			for b in range(3):
				h.arch.box(Vector3(0,.024,(b-1)*.28),Vector3(5.,.032,.071),"lava",false,0.,vent)
			var l:OmniLight3D=c.shot_fx.local_light(vent,Color("ff4a0b"),10.,4.8)
			l.position=Vector3.UP*.54
			vents.append(vent)
	if h.stage_id==1:
		pulse=Node3D.new()
		add_child(pulse)
		pulse.position=Vector3(0,2.41,-2.68)*f
		h.arch.box(Vector3.ZERO,Vector3(2.,.09,1.78),"pump_race",false,0.,pulse)
		if Doom.active:
			Doom.billboard(pulse,Vector3.UP*.62,"SOULA0",.036)
		else:
			var signpost:=Label3D.new()
			signpost.text=Lex.t("field.00")
			signpost.set_meta("ui_key","field.00")
			signpost.font_size=56
			signpost.pixel_size=.0047
			signpost.position=Vector3.UP*1.
			signpost.modulate=Color("8effff")
			pulse.add_child(signpost)
	var pos:Vector3=[Vector3(6.54,2.55,-6.8),Vector3(-8.14,3.01,-9.6),Vector3(8.15,3.,.31),Vector3(0,3.1,-1.5),Vector3(-9.24,.81,-1.63),Vector3(0,.67,-12.1),Vector3(5.,3.85,-8.),Vector3(-4.,5.85,-7.),Vector3(-3.1,4.85,-6.),Vector3(4.,6.35,-1.)][h.stage_id]*f
	relic=Node3D.new()
	add_child(relic)
	relic.position=h.arch.relic_pos if h.stage_id==4 else pos
	if Doom.active:
		Doom.billboard(relic,Vector3.ZERO,"RSKUA0",.038)
		return
	for i in range(4):
		var angle:=i*PI*.5
		var b:MeshInstance3D=h.arch.box(Vector3(sin(angle)*.34,cos(angle)*.34,0),Vector3(.45,.088,.12),"hot",false,0.,relic)
		b.rotation.z=-angle
	h.arch.box(Vector3.ZERO,Vector3(.16,.27,.15),"white",false,0.,relic)

func shock(p:Vector3) -> void:
	var r:=MeshInstance3D.new()
	var mesh:=TorusMesh.new()
	mesh.inner_radius=.96
	mesh.outer_radius=1.05
	mesh.rings=60
	mesh.ring_segments=5
	r.mesh=mesh
	r.material_override=h.arch.mats["lava"]
	add_child(r)
	r.position=Vector3(p.x,.17,p.z)
	rings.append({"m":r,"age":0.,"hit":false})
	c.splatter53.burst(c.splatter53.SPARK,r.position,Vector3.UP,12,1.13)
	c.beep("pulse")

func step(dt:float) -> void:
	if h.bench.active:return
	time+=dt
	var p:Vector3=h.player.position
	var flat:=Vector3(p.x,0.,p.z)
	cool=maxf(cool-dt,0.)
	freeze=maxf(freeze-dt,0.)
	if Doom.active:relic.get_child(0).texture=Doom.gfx("RSKUA0" if int(time*4.)%2==0 else "RSKUB0")
	else:relic.rotation=Vector3(0,time*2.,PI*.25)
	if not bonus and (p+Vector3.UP*.87).distance_to(relic.position)<1.07:
		bonus=true
		relic.hide()
		c.kit50.reward57(c,1.,true)
		c.armor=mini(h.story.shield(),c.armor+30)
		c.beep("GETPOW" if Doom.active else "arrive")
		if h.fixed.active:
			c.say(Lex.t("field.01"),1.6)
		elif h.stage_id==4:
			h.arch.unlock_station()
			c.say(Lex.t("field.02"),1.6)
			if c.ended==1:c.open_exit()
		else:c.say(Lex.t("field.03"),1.7)
	if c.ended!=0:
		for g in rings: g.m.queue_free()
		rings.clear()
		return
	if h.stage_id==6:
		var vent_phase:=fposmod(time,4.2)
		if vent_phase>3.1 and int(time*22.)!=int((time-dt)*22.):
			for side:float in [-1.,1.]:
				var jet:Vector3=Vector3(side*3.54,.12,randf_range(-4.,4.))
				c.shot_fx.transient(c.shot_fx.sprite("burst0",jet,.025),.36,Vector3.UP*5.,.66,true)
				c.splatter53.burst(c.splatter53.FIRE,jet,Vector3.UP,3,.94)
		if vent_phase>3.43 and absf(absf(p.x)-3.54)<.53 and absf(p.z)<4.2 and p.y<.6 and cool<=0.:
			c.injury(8,p-Vector3.UP,false,true)
			cool=.68
	var local_p:Vector3=p/h.Arena.factor(h.stage_id)
	if h.stage_id==5 and absf(local_p.x)>6.14 and p.y<.14 and local_p.z> -13.9 and cool<=0.:
		var safe:=false
		for j in range(4):
			if absf(local_p.z-(9.85-j*7.77))<1.26:safe=true
		if not safe:
			c.injury(9,Vector3(p.x,-2.,p.z),false,true)
			cool=.68
	if is_instance_valid(pulse):
		pulse.visible=cool<=0.
		if pulse.visible and p.distance_to(pulse.position)<.97:
			freeze=3.
			for e in h.enemies:
				if e.alive:c.falter53.interrupt(e)
			cool=14.
			c.beep("pulse")
			c.say(Lex.t("field.04"),1.7)
			for orb in c.orbs:orb.mesh.queue_free()
			c.orbs.clear()
	for pad in pads:
		if cool<=0. and p.distance_to(pad)<1.08:
			h.player.velocity.y=10.
			h.air_jump=true
			h.floor_grace=0.
			cool=.68
			c.beep("dash")
			launched=true
	for i in range(vents.size()):
		var vent:=vents[i]
		var phase:=fposmod(time+i*2.7,6.4)
		vent.visible=phase>5.28 or (phase>4. and sin(phase*23.)>0.)
		if phase>5.28:
			if int(phase*30.)!=int((phase+dt)*30.):
				var s:Sprite3D=c.shot_fx.sprite("burst0",vent.position+Vector3(randf_range(-2.44,2.44),0.,0.),.015)
				c.shot_fx.transient(s,.31,Vector3.UP*4.7,.73,true)
				c.splatter53.burst(c.splatter53.FIRE,s.position,Vector3.UP,3,.94)
				c.splatter53.burst(c.splatter53.ASH,s.position,Vector3.UP,2)
			if absf(p.x)<2.57 and absf(p.z-vent.position.z)<.56 and p.y<.59 and cool<=0.:
				c.injury(9,vent.position,false,true)
				cool=.56
			for e in h.enemies:
				if e.alive and e.kind!=2 and absf(e.node.position.x)<2.57 and absf(e.node.position.z-vent.position.z)<.56 and int(phase*6.)!=int((phase+dt)*6.):
					c.damage(e.id,7,"lead",c.exposure(e,vent.position))
	if is_instance_valid(crown):crown.visible=h.enemies[0].alive
	if h.stage_id==5 and c.wave==3 and h.enemies[0].alive and (not h.endless.enabled or h.enemies[0].kind==4):
		if not is_instance_valid(crown):
			crown=Node3D.new()
			add_child(crown)
			for i in range(0 if Doom.active else 24):
				var a:=i*TAU/24.
				var bar:MeshInstance3D=h.arch.box(Vector3(sin(a)*1.9,cos(a)*1.9,0),Vector3(.32,.09 if i%3 else .76,.12),"rim" if i%3 else "lava",false,0.,crown)
				bar.rotation.z=-a
		crown.position=h.enemies[0].node.position+Vector3.UP*2.7
		crown.rotation.y=h.enemies[0].heading
		crown.position-=crown.basis.z*.45
		crown.rotation.z=time*(.45+c.boss_phase*.52)
		timer-=dt
		if timer<0. and not h.enemies[0].loss:
			timer=4.5-c.boss_phase*.62
			shock(h.enemies[0].node.position)
			c.say(Lex.t("field.05"),1.2)
	for j in range(rings.size()-1,-1,-1):
		var g:=rings[j]
		g.age+=dt
		var r:float=g.age*7.9+.3
		g.m.scale=Vector3(r,2.5,r)
		if not g.hit and absf(flat.distance_to(g.m.position)-r)<.49 and p.y<.56:
			c.hostile(16,g.m.position)
			g.hit=true
		if r>31.:
			g.m.queue_free()
			rings.remove_at(j)
