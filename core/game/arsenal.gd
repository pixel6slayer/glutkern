extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Weapon actions use physics time, not wall-clock timers or delayed callbacks.
## Persistent stores survive a weapon change, transient locks and casts do not.
const AIM_TIME=.48
const BLADE_TIME=1.28
const BOLT_TIME=.86
const FILL=1.53
const GRAPPLE_CD=3.45
const FLIGHT=2.06
const HEAT_UNIT=7
var h:Node
var c:Node
var magazine:=3
var reload:=0.
var bolt:=0.
var heat:=0
var vent:=0.
var seeker:Dictionary={}
var tracking:=0.
var guidance:=0.
var burst:=0
var burst_time:=0.
var salvo:Dictionary={}
var hook:Dictionary={}
var reel:=0.
var chain_time:=0.
var speed:=0.
var impulse:=0.
var latch:=0.
var cut:=0.
var cutting:=false
var blade_cd:=0.
var sheets:Array[Dictionary]=[]
var flare:=0.
var heat_fx:=0.
var release_required:=false
var trigger_required:=false
var legacy:=[false,false]
var counts:=[0,0,0,0,0,0]
var detonations:=0
var published:=0
var attached_count:=0
var shots_sent:=0
var slices:=0
var cancels:=0
var paired_shots:=0
func _init(fight:Node)->void:
	c=fight
	h=c.h
func reset()->void:
	interrupt()
	for b in sheets:
		if is_instance_valid(b.obj):b.obj.queue_free()
	sheets.clear()
	magazine=3
	reload=0.
	bolt=0.
	heat=0
	vent=0.
	guidance=0.
	burst=0
	burst_time=0.
	salvo={}
	reel=0.
	impulse=0.
	blade_cd=0.
	flare=0.
	heat_fx=0.
	trigger_required=false
	release_required=false
func interrupt(suppress:bool=false)->void:
	if is_instance_valid(c):c.modules9.cancel()
	if tracking>0. or cut>0.:cancels+=1
	tracking=0.
	seeker={}
	cut=0.
	cutting=false
	chain_time=0.
	hook={}
	if suppress:
		release_required=true
		trigger_required=true
func swapped()->void:
	interrupt()
	c.alt=false
	c.fired=false
	c.last_primary=true
	c.last_mod=true
func toggle()->void:
	if c.saw.active:return
	var slot:int=c.current_slot()
	if c.modules9.cycle(slot):return
	if h.story.on() and (not slot in [2,3] or not h.story.mod(slot) or not h.story.mod(slot+4)):
		c.say(Lex.t("arsenal.00"),.82)
		return
	if slot==5:return
	if slot not in [2,3]:
		c.say(Lex.t("arsenal.01")+name_for(slot),.9)
		return
	interrupt(true)
	legacy[slot-2]=not legacy[slot-2]
	c.say(name_for(slot),.76)
	c.beep("WPNUP")
func name_for(i:int)->String:
	if is_instance_valid(c) and c.modules9.key(i)!="":return c.modules9.label(i)
	if i==7:return Lex.t("hud.27")
	if i==2 and legacy[0]:return Lex.t("mod.6")
	if i==3 and legacy[1]:return Lex.t("mod.7")
	return [Lex.t("mod.0"),Lex.t("mod.1"),Lex.t("mod.2"),Lex.t("mod.3"),Lex.t("gear.hook") if h.story.mastery(4)>0 else Lex.t("mod.4"),Lex.t("gear.bfg"),Lex.t("mod.5")][i]
func active(e:Dictionary)->bool:
	return not e.is_empty() and e.get("alive",false) and e.get("generation",-1)==e.get("unit",{}).get("generation",-2) and e.unit.alive and is_instance_valid(e.unit.node)
func make_target(e:Dictionary)->Dictionary:return {"alive":true,"unit":e,"generation":e.generation}
func centre(e:Dictionary)->Vector3:return e.node.position+Vector3.UP*e.size*1.04
func target(far:float,cone:float,minimum:float=0.)->Dictionary:
	var origin:Vector3=h.eye.global_position
	var front:Vector3=-h.eye.global_basis.z
	var best:Dictionary={}
	var score:=INF
	for e in h.enemies:
		if not e.alive:continue
		var offset:Vector3=centre(e)-origin
		var dist:=offset.length()
		if dist>far or dist<minimum:continue
		var align:=front.dot(offset.normalized())
		var rank:=1.-align+dist*.00058
		if rank>=score or align<cone:continue
		if c.cast_segment(origin,centre(e),false).wall:continue
		best=make_target(e)
		score=rank
	return best
func can_see(t:Dictionary,cone:float,max_range:float)->bool:
	if not active(t):return false
	var p:=centre(t.unit)
	var v:Vector3=p-h.eye.global_position
	return v.length()<max_range and -h.eye.global_basis.z.dot(v.normalized())>cone and not c.cast_segment(h.eye.global_position,p,false).wall
func warning(s:String)->bool:
	if c.toast_time<.18:c.say(s,.57)
	return false
func tick(dt:float)->void:
	if h.get("field3")==null:c.modules9.tick(dt)
	if magazine<3:
		reload-=dt*(1.45 if h.story.mastery(0)>0 else 1.)
		if reload<=0.:
			magazine+=1
			if magazine<3:reload+=FILL
			if c.current_slot()==0:c.beep("SGCOCK")
	if bolt>0.:
		bolt=maxf(0.,bolt-dt)
		if bolt==0. and c.current_slot()==1:c.beep("WPNUP")
	guidance=maxf(0.,guidance-dt)
	vent=maxf(0.,vent-dt)
	heat_fx=maxf(0.,heat_fx-dt)
	reel=maxf(0.,reel-dt)
	flare=maxf(0.,flare-dt)
	blade_cd=maxf(0.,blade_cd-dt)
	if burst>0:
		burst_time-=dt
		if burst_time<=0.:next_rocket()
	if not sheets.is_empty():tick_blades(dt)
func input_step(dt:float,primary:bool,mod:bool,click:bool,press:bool)->void:
	if c.moves.active() or c.bfg_time>=0. or c.ended!=0:return
	if not c.mod_ready():
		if press and not c.bfg_selected:c.say(Lex.t("arsenal.02"),.78)
		mod=false
		press=false
	if not primary:trigger_required=false
	if not mod:release_required=false
	var shot:bool=(click or (primary and not c.last_primary)) and not trigger_required
	var tap:bool=(press or (mod and not c.last_mod)) and not release_required
	var held:bool=(mod or tap) and not release_required
	var firing:bool=(primary or click) and not trigger_required
	var slot:int=c.current_slot()
	if c.modules9.attack(dt,held,firing):return
	if slot==7:
		if firing:c.fire(false)
		return
	if slot<2:
		if firing and (not held or shot):c.fire(held)
	elif slot==2:
		if tap:c.fire(true)
		elif firing:c.fire(false)
	elif slot==3:
		if legacy[1]:
			if tap:c.fire(true)
			elif firing:c.fire(false)
		elif held:
			track(dt)
			if firing and tracking>=AIM_TIME and burst==0:c.fire(true)
		else:
			tracking=0.
			seeker={}
			if firing and burst==0:c.fire(false)
	elif slot==4:
		if tap:c.fire(true)
		if firing:c.fire(false)
	elif slot==5:
		if held and h.get("field3")!=null and h.field3.relics.unlocked:h.field3.relics.burst()
		elif shot:c.begin_bfg()
	elif slot==6:
		if held:
			if blade_cd>0.:return
			if c.ammo[2]<blade_cost():
				if tap:warning(Lex.t("arsenal.03")%blade_cost())
				return
			if not cutting:c.beep("blade_charge")
			cutting=true
			var prev:=cut
			cut=minf(BLADE_TIME,cut+dt*(1.38 if h.story.mastery(5)>0 else 1.))
			if prev<BLADE_TIME and cut>=BLADE_TIME:c.beep("WPNUP")
			if firing and cut>=BLADE_TIME:blade()
		elif cutting:
			cut=0.
			cutting=false
		elif firing:lance()
func use_sticky()->void:
	if magazine==3:reload=FILL
	magazine-=1
	counts[0]+=1
func plasma()->void:
	if h.story.on() and not h.story.mod(2):return
	if heat>=3*HEAT_UNIT:return
	heat+=1
	if heat%HEAT_UNIT==0:c.beep("ITEMUP")
func blast()->bool:
	var tier:=floori(heat/float(HEAT_UNIT))
	if vent>0.:return false
	if tier<1:return warning(Lex.t("arsenal.04"))
	counts[2]+=1
	heat=3 if h.story.mastery(2)>0 else 0
	vent=.82
	heat_fx=.31
	c.wait_fire=.32
	c.muzzle57.begin(c,2,true)
	c.kick=1.3
	c.beep("RXPLOD")
	var origin:Vector3=h.eye.global_position
	var basis:Basis=h.eye.global_basis
	var forward:Vector3=-basis.z
	c.splatter53.burst(c.splatter53.EMBER,c.muzzle57.at,forward,18,1.38)
	h.flash_world.pulse(c.muzzle57.at,forward,Color("ff7e24"),42.+tier*24.,.29)
	for i in 23:
		var t:=TAU*i/23.
		var dir:=forward+(basis.x*cos(t)+basis.y*sin(t))*(.62+.08*tier)
		var p:Vector3=c.muzzle57.at
		c.shot_fx.transient(c.shot_fx.sprite("ember",p,.014,Color("ffb448")), .26,dir*22.,1.21,true)
	for e in h.enemies:
		if not e.alive:continue
		var dst:=centre(e)
		var off:=dst-origin
		if off.length()>5.7+tier*1.48 or off.normalized().dot(forward)<.67:continue
		if c.cast_segment(origin,dst,false).wall:continue
		# Respect each actor's guard before altering its telegraph. Repeated
		# low-level vents still deal full damage but can't lock a heavy down.
		c.shot_fx.anim("PLSE","ABCDE",dst,.042,.28)
		var shielded:bool=(e.key=="CANT" and not c.encounters.band.open_veil(e)) or (e.key=="HUNT" and e.plate>0) or c.duel56.blocked(e)
		if shielded and (e.key=="WARD" or e.stagger07<=0.):
			c.damage(e.id,[0,48,93,155][tier],"heat",c.exposure(e,origin))
			continue
		if h.story.mastery(2)==2:
			e.fire=maxf(e.fire,2.1)
			if Doom.active:e.wounds.ignite(e,h.eye.global_position,c.exposure(e,origin))
		c.damage(e.id,[0,48,93,155][tier],"heat",c.exposure(e,origin))
		if e.alive and e.get("heat_lock",0.)<=0. and e.key!="CANT":
			c.falter53.apply(e,.18)
			e.attack_delay=maxf(e.attack_delay,.56)
			if e.kind>=3 or e.elite:e.heat_lock=2.8
	for i in range(c.orbs.size()-1,-1,-1):
		var g:Dictionary=c.orbs[i]
		if g.get("rebound",false):continue
		var off:Vector3=g.mesh.position-origin
		if off.length()<4.+tier and off.normalized().dot(forward)>.63 and not c.cast_segment(origin,g.mesh.position,false).wall:
			g.mesh.queue_free()
			c.orbs.remove_at(i)
	return true
func track(dt:float)->void:
	if guidance>0. or c.ammo[3]<3:
		seeker={}
		tracking=0.
		return
	if not can_see(seeker,.917,38.):
		seeker=target(36.,.973)
		tracking=0.
	if not active(seeker):return
	var prev:=tracking
	tracking=minf(AIM_TIME,tracking+dt*(1.5 if h.story.mastery(3)>0 else 1.))
	if prev<AIM_TIME and tracking>=AIM_TIME:c.beep("WPNUP")
func fire_salvo()->bool:
	if guidance>0. or c.wait_fire>0. or tracking<AIM_TIME or not can_see(seeker,.917,38.):return false
	if c.ammo[3]<3:return warning(Lex.t("arsenal.05"))
	c.ammo[3]-=3
	burst=3
	salvo=seeker
	seeker={}
	tracking=0.
	guidance=1.25 if h.story.mastery(3)==2 else 1.85
	c.wait_fire=1.03
	counts[3]+=1
	next_rocket()
	return true
func next_rocket()->void:
	var origin:Vector3=h.eye.global_position
	var dir:Vector3=(centre(salvo.unit)-origin).normalized() if active(salvo) else -h.eye.global_basis.z
	var p:Vector3=origin+dir*.001
	dir=dir.rotated(Vector3.UP,(burst-2)*.098)
	c.sticky.append({"pos":p,"v":dir*26.,"fuse":1.93,"mesh":c.shot_fx.sprite("MISLA1",p,.023),"attached":-1,"offset":Vector3.ZERO,"rocket":true,"seek":salvo})
	burst-=1
	burst_time=.117
	shots_sent+=1
	c.kick=.83
	c.beep("rocket")
	if c.current_slot()==3:
		c.muzzle57.begin(c,3,true)
		c.muzzle57.attach(c,c.sticky.back())
		h.pulse_muzzle(3,true,c.muzzle57.at)
func home(g:Dictionary,dt:float)->void:
	if not active(g.seek):return
	var v:Vector3=centre(g.seek.unit)-g.pos
	# Keep the world sweep active. A lock doesn't let a missile turn through cover.
	g.v=g.v.normalized().lerp(v.normalized(),1.-exp(-dt*11.)).normalized()*26.
func grapple()->bool:
	if reel>0. or not hook.is_empty() or c.moves.dash_time>0.:return false
	hook=target(26.,.968,2.1)
	if hook.is_empty() and h.get("field3")!=null and h.field3.start_hook():
		counts[4]+=1
		reel=GRAPPLE_CD
		return true
	if hook.is_empty():return warning(Lex.t("arsenal.06"))
	counts[4]+=1
	speed=6.2
	reel=2.35 if h.story.mastery(4)>=2 else GRAPPLE_CD
	if h.story.mastery(4)>=1 and not c.duel56.blocked(hook.unit):
		hook.unit.fire=maxf(hook.unit.fire,2.6)
		if Doom.active:hook.unit.wounds.ignite(hook.unit,h.eye.global_position,centre(hook.unit))
		c.loot58.reward(c,hook.unit,1,6)
	chain_time=0.
	latch=h.player.position.distance_to(hook.unit.node.position)
	c.beep("SAWUP")
	if hook.unit.kind<2:
		c.falter53.apply(hook.unit,.14)
		hook.unit.attack_delay=maxf(.6,hook.unit.attack_delay)
	return true
func detach(jump:bool=false)->void:
	if hook.is_empty():return
	hook={}
	impulse=.50
	if jump:
		h.player.velocity.y=maxf(7.5,h.player.velocity.y+3.1)
		h.floor_grace=0.
		h.air_jump=false
	else:h.player.velocity.y=clampf(h.player.velocity.y,-3.8,5.8)
# A pending edge belongs to one grapple dictionary. Detach, generation reuse,
# interruption and weapon switches all discard that dictionary atomically.
const INPUT_WINDOW=.56
func capture_close()->void:
	if hook.is_empty():return
	var action:=""
	if c.glory_requested:action="glory"
	elif c.pad_melee_requested:action="context"
	elif c.requests.has("punch2"):action="punch2"
	elif c.requests.has("punch"):action="punch"
	if action.is_empty():return
	c.glory_requested=false
	c.pad_melee_requested=false
	while c.requests.has("punch"):c.requests.erase("punch")
	while c.requests.has("punch2"):c.requests.erase("punch2")
	if not active(hook):return
	hook.pending=action
	hook.left=INPUT_WINDOW

func contact()->bool:
	var tether:=hook
	var action:String=tether.get("pending","")
	detach()
	if action=="" or not active(tether) or c.ended!=0 or c.moves.active() or c.melee.active():return false
	var id:int=tether.unit.id
	if action=="glory":return c.melee.execute54(c,id)
	if action in ["punch","punch2","context"] and can_see(tether,.70,c.melee.REACH+.001):
		if c.rules6!=null:return c.rules6.press(c,int(action=="punch2"),tether)
		c.request_slot10(int(action=="punch2"),tether)
		return c.melee.active() or c.moves.active()
	return false

func pull(dt:float,wish:Vector3)->bool:
	if hook.is_empty():
		impulse=maxf(0.,impulse-dt)
		return false
	capture_close()
	if hook.has("pending"):
		hook.left-=dt
		if hook.left<=0.:hook.erase("pending")
	if not active(hook) or c.current_slot()!=4 or c.moves.active() or c.moves.dash_time>0.:
		detach()
		return false
	var p:CharacterBody3D=h.player
	var origin:Vector3=h.eye.global_position
	var endpoint:=centre(hook.unit)
	var delta:=endpoint-origin
	chain_time+=dt
	var gap:=delta.length()
	if c.cast_segment(origin,endpoint,false).wall or chain_time>FLIGHT:
		detach()
		return false
	# Brake only along the line on contact. Keep tangential steering, jump
	# releases and the weapon's normal cadence independent of reel cooldown.
	if Input.is_action_just_pressed("jump_small"):
		detach(true)
		h.footing.slide53()
		return true
	var radius:=1.78
	if hook.has("pending"):radius=c.melee.REACH+.001
	if gap<radius or (c.melee.active() and gap<=c.melee.REACH):
		var axis:=delta.normalized()
		p.velocity-=axis*maxf(0.,p.velocity.dot(axis)-2.4)
		return contact()
	var dir:=delta.normalized()
	var lateral:=wish-dir*wish.dot(dir)
	speed=move_toward(speed,19.5,dt*38.)
	var approach:=smoothstep(1.75,5.75,gap)
	# Follow a lifted arc, with steering perpendicular to the pull and a
	# conserved tangent for the release. All travel uses character collision.
	var lift:=clampf((hook.unit.node.position.y-p.position.y)*1.6+3.32,1.,10.)
	var goal:=dir*minf(speed,6.+13.5*approach)+lateral*12.+Vector3.UP*lift*approach
	p.velocity=p.velocity.lerp(goal,1.-exp(-dt*14.)).limit_length(28.)
	var prev:=p.position
	h.footing.slide53()
	if p.is_on_wall() and (p.position-prev).length()<dt*1.8:detach()
	return true
func blade_cost()->int:return 36 if h.story.mastery(5)==2 else 50
func lance()->bool:
	if not c.ballista_selected or cutting or c.wait_fire>0. or c.bfg_time>=0. or c.moves.active() or c.ended!=0:return false
	var tier:int=h.story.tune(6)
	var cost:=12 if tier>0 else 16
	if c.ammo[2]<cost:return warning(Lex.t("arsenal.07")%cost)
	c.ammo[2]-=cost
	c.wait_fire=.94
	c.muzzle57.begin(c,6,false)
	c.kick=1.29
	c.flash_time=.085
	c.beep("lance")
	var start:Vector3=h.eye.global_position
	var dir:Vector3=-h.eye.global_basis.z
	var touch:Dictionary=c.cast_segment(start,start+dir*94.)
	if h.second.active:h.arch.shot(start,touch.point,150)
	var end:Vector3=touch.point-dir*.08
	h.flash_world.pulse(c.muzzle57.at,dir,Color("ff923a"),68.,.17)
	c.detonate(touch.barrel)
	c.muzzle57.tracer(c,end,Color("ff5321"),.043)
	c.muzzle57.tracer(c,end,Color("ffea92"),.019)
	for i in 9:
		var chip:Sprite3D=c.shot_fx.sprite("ember",end,.012,Color("ffb64f"))
		c.shot_fx.transient(chip,.23,Vector3(randf_range(-3.,3.),randf_range(-2.,4.),randf_range(-3.,3.))-dir*2.,.66)
	if touch.who>=0:
		var e:Dictionary=h.enemies[touch.who]
		var flying:bool=e.key=="HEAD" or e.get("flying",false)
		c.direct_hit(touch,288 if flying else 176,"ballista")
		if flying and tier==2:c.ammo[2]=mini(h.story.cap(2),c.ammo[2]+6)
	return true
var blade_skin:ShaderMaterial
func blade()->bool:
	if not c.ballista_selected or not c.mod_ready():return false
	if cut<BLADE_TIME or c.ammo[2]<blade_cost() or blade_cd>0. or c.wait_fire>0.:return false
	var basis:Basis=h.eye.global_basis
	var start:Vector3=h.eye.global_position-basis.z*.26
	c.ammo[2]-=blade_cost()
	cut=0.
	cutting=false
	release_required=true
	trigger_required=true
	blade_cd=1.6
	c.wait_fire=1.02
	counts[5]+=1
	c.beep("blade_fire")
	c.kick=1.52
	c.muzzle57.begin(c,6,true)
	h.flash_world.pulse(c.muzzle57.at,-basis.z,Color("ff7c37"),75.,.36)
	var root:=Node3D.new()
	c.shot_fx.add_child(root)
	root.position=c.muzzle57.at
	root.basis=basis
	var rays:Array=[]
	if not blade_skin:
		blade_skin=ShaderMaterial.new()
		blade_skin.shader=preload("res://arc40.gdshader")
	for i in range(-10,11):
		var strip:=MeshInstance3D.new()
		var box:=QuadMesh.new()
		box.size=Vector2(.442,.64-.031*abs(i))
		strip.mesh=box
		strip.position=Vector3(i*.427,0,abs(i)*.089)
		strip.material_override=blade_skin
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(strip)
		rays.append(strip)
	sheets.append({"obj":root,"vel":-basis.z*30.,"hit":{},"rays":rays,"life":1.75,"start":start,"centre57":start,"exit57":c.muzzle57.at})
	return true
func tick_blades(dt:float)->void:
	for index in range(sheets.size()-1,-1,-1):
		var b:Dictionary=sheets[index]
		b.life-=dt
		var next:Vector3=b.centre57+b.vel*dt
		var alive:=false
		for strip in b.rays:
			if not strip.visible:continue
			var p:Vector3=strip.global_position-b.obj.position+b.centre57
			var q:Vector3=p+b.vel*dt
			var wall:Dictionary=c.cast_segment(p,q,false)
			if wall.wall or (b.life>1.7 and c.cast_segment(b.start,p,false).wall):
				strip.hide()
				continue
			alive=true
			for e in h.enemies:
				if not e.alive or b.hit.has(e.generation):continue
				var close:=Geometry3D.get_closest_point_to_segment(centre(e),p,q)-centre(e)
				if absf(close.y)>.96*e.size or Vector2(close.x,close.z).length()>.58*e.size:continue
				b.hit[e.generation]=true
				slices+=1
				c.shot_fx.anim("PLSE","ABCDE",centre(e),.049,.23)
				c.damage(e.id,305,"blade",centre(e)+close)
		b.centre57=next
		b.obj.position=next+(b.exit57-b.start)*(1.-smoothstep(0.,3.65,b.start.distance_to(next)))
		if b.life<=0. or not alive:
			b.obj.queue_free()
			sheets.remove_at(index)
