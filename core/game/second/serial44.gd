extends Node3D
## Short takes attached to the imported level. The player, live roster and
## movers are never replaced. Timed effects and performers belong to this node.
const TL=preload("res://film/timeline.gd")
const Performer=preload("res://film/performer.gd")
const Script44=preload("res://second/script44.gd")
const Map=preload("res://second/map.gd")
const UP=Vector3.UP
var h:Node
var w:Node3D
var rail:=Camera3D.new()
var layer:=CanvasLayer.new()
var board:=preload("res://film/overlay.gd").new()
var playback:=TL.new()
var guest:Node
var warm_light:Node3D
var accent:Color
var rim:Color
var trim:=false
var names:Dictionary={}
var cast:Array=[]
var wardrobe:Dictionary={}
var films:Array=[]
var voices:Array=[]
var blooms:Array=[]
var episode:=0
var selection:=0
var mode:="show"
var paused:=false
var automatic:=true
var elapsed:=0.
var finger:=false
var pad:=false
var screen_white:=0.
var next:=-1
var id:=0
var d:Dictionary
var before:Dictionary
var site:Dictionary
var last_light:=-1.
var hidden:Array=[]
var age:=0.
var active:=false
var ignore_mouse:=0.
var flare:=OmniLight3D.new()
var beam:=OmniLight3D.new()

func choices()->Array:return ["pause","replay"]
func open(host:Node,code:int,dest:int)->bool:
	h=host
	id=code
	next=dest
	w=h.arch
	guest=self
	pad=h.pad
	finger=h.touch_active()
	trim=h.hardware.trim()
	warm_light=beam
	accent=w.dressing.fire
	rim=w.dressing.ice
	site=w.dressing.sites[0] if not w.dressing.sites.is_empty() else {"frame":Transform3D(Basis(Vector3.UP,w.yaw),w.entry-h.player.basis.z*1.25),"depth":1.5,"h":2.5,"b":.8}
	rail.near=.042
	rail.far=h.eye.far
	rail.cull_mask=h.eye.cull_mask
	add_child(rail)
	for l in [beam,flare]:
		add_child(l)
		l.light_energy=0.
		l.omni_range=7.
		l.light_color=Color("ff833c")
	beam.light_color=accent
	beam.shadow_enabled=h.shadow_on and not trim and not w.is_compat
	names.lamp=beam
	d=Script44.data(id)
	compose()
	d.cues.sort_custom(func(a,b):return a.at<b.at)
	var error:=playback.bind(d,names,rail,h.eye)
	if not error.is_empty():
		push_error("II %s %s"%[id,error])
		return false
	films=[d]
	for j in 3:
		var s:=AudioStreamPlayer.new()
		add_child(s)
		voices.append(s)
	# Overlay and exact same portrait mapper as the standalone laboratory.
	layer.layer=110
	add_child(layer)
	board.lab=self
	layer.add_child(board)
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	before={"hud":h.hud.visible,"ui":h.fight.ui.visible,"hot":h.fight.score.hot,"mouse":Input.mouse_mode}
	h.hud.hide()
	h.fight.ui.hide()
	if is_instance_valid(h.touch_ui):
		var t=h.touch_ui
		before.touch=[t.is_processing(),t.is_processing_input(),t.visible]
		t.set_process_input(false)
		t.set_process(false)
		t.hide()
	# Only hide actors for the two shots of the destroyed Icon / empty apron.
	if id in [-30,-11]:
		for a in h.enemies:
			if a.node.visible:
				hidden.append(a.node)
				a.node.hide()
	h.stage_switching=true
	h.fight.score.hot=false
	scrub()
	if h.can_fps:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	playback.cue.connect(event)
	active=true
	reset_take()
	return true

func scrub():
	h.clear_pad_gesture()
	h.pad_look_filtered=Vector2.ZERO
	h.deck_gyro.suspend()
	if h.web_gyro!=null:h.web_gyro.reset()
	if is_instance_valid(h.touch_ui):h.touch_ui.clear()
	h.wheel=false
	var c=h.fight
	c.fired=false
	c.alt=false
	c.requests.clear()
	c.glory_requested=false
	c.pad_melee_requested=false
	c.last_primary=true
	c.last_mod=true

func close():
	if not active:return
	active=false
	for s in voices:
		s.stop()
		s.stream=null
	layer.hide()
	hide()
	h.eye.make_current()
	for n in hidden:
		if is_instance_valid(n):n.show()
	h.hud.visible=before.hud
	h.fight.ui.visible=before.ui
	h.fight.score.hot=before.hot
	scrub()
	if before.has("touch") and is_instance_valid(h.touch_ui):
		h.touch_ui.set_process(before.touch[0])
		h.touch_ui.set_process_input(before.touch[1])
		h.touch_ui.visible=before.touch[2]
	# A held RB, RT or mouse press used during a take cannot fire a shot.
	h.fight.arsenal.trigger_required=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or h.pad_axis(JOY_AXIS_TRIGGER_RIGHT)>.31
	h.fight.arsenal.release_required=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or h.pad_axis(JOY_AXIS_TRIGGER_LEFT)>.31
	if h.can_fps:Input.mouse_mode=before.mouse
	w.refresh_lights(h.player.position)
	h.stage_switching=false
	guest=null

func reset_take():
	for v in voices:v.stop()
	for b in blooms:b[0].queue_free()
	blooms.clear()
	screen_white=0.
	flare.light_energy=0.
	elapsed=0.
	age=0.
	paused=false
	last_light=-1.
	for a in cast:a.act(a.who.pose,0.)
	playback.begin(automatic)
	show_frame(0.)

func control(action:String):
	if not active or playback.done:return
	if action=="accept" and paused:action=choices()[selection]
	match action:
		"pause":
			paused=not paused
			selection=0
		"up","down":
			if paused:selection=1-selection
		"skip":
			if paused:paused=false
			else:playback.finish()
		"auto":
			automatic=not automatic
			playback.auto_read=automatic
		"replay":reset_take()
		"accept":playback.advance()
	board.queue_redraw()

func input(e:InputEvent):
	if not active or playback.done:return
	var action:=""
	if e is InputEventKey and e.pressed and not e.echo:
		pad=false
		finger=false
		action={KEY_ESCAPE:"skip",KEY_P:"pause",KEY_ENTER:"accept",KEY_SPACE:"accept",KEY_R:"replay",KEY_T:"auto",KEY_UP:"up",KEY_DOWN:"down"}.get(e.keycode,"")
	elif e is InputEventJoypadButton and e.pressed:
		finger=false
		pad=true
		action={JOY_BUTTON_A:"accept",JOY_BUTTON_B:"skip",JOY_BUTTON_X:"replay",JOY_BUTTON_Y:"auto",JOY_BUTTON_START:"pause",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down"}.get(e.button_index,"")
	elif e is InputEventScreenTouch and e.pressed and not e.canceled:
		pad=false
		finger=true
		ignore_mouse=.35
		action=board.hit(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and ignore_mouse<=0. and e.device!=InputEvent.DEVICE_ID_EMULATION:
		action=board.hit(e.position)
	if action!="":control(action)

func tick(dt:float):
	if not active:return
	ignore_mouse-=dt
	if not paused:
		elapsed+=dt
		playback.step(dt)
		h.fight.score.step(dt)
		if playback.done:
			h.second.release(self,next)
			return
		show_frame(dt)
	board.queue_redraw()

func show_frame(dt:float):
	var now:=playback.clock
	var eye:Camera3D=h.eye if playback.use_eye else rail
	if elapsed-last_light>.12:
		w.refresh_lights(eye.global_position)
		last_light=elapsed
	if not playback.use_eye and not playback.line.is_empty():
		# Breath drift with an absolute baseline. Reading time never advances a cue.
		playback.sample()
		rail.translate_object_local(Vector3(.021*sin(elapsed*.87),.012*sin(elapsed*1.51),0.))
	for a in cast:a.sample(eye,now,minf(screen_white*3.,1.))
	screen_white=maxf(0.,screen_white-1.6*dt)
	flare.light_energy=maxf(0.,flare.light_energy-47.*dt)
	age+=dt
	for j in range(blooms.size()-1,-1,-1):
		var b:Array=blooms[j]
		var f:=int((age-b[1])*10.)
		if f>=5:
			b[0].queue_free()
			blooms.remove_at(j)
		else:b[0].texture=Doom.gfx("BEXP"+"ABCDE"[f]+"0")

func event(e:Dictionary):
	match e.op:
		"sound":
			if not h.fight.audible:return
			var stream:AudioStreamWAV=Doom.lib.sound(e.id)
			if not stream:return
			var v:AudioStreamPlayer=voices.pop_front()
			voices.append(v)
			v.stream=stream
			v.volume_db=-13.
			v.play()
		"pose":names[e.actor].act(e.mode,e.at)
		"flash":screen_white=e.value
		"burst":
			var p:=TL.vector(e.p)
			flare.position=p
			flare.light_energy=11.5
			flare.omni_range=e.get("scale",.065)*100.
			if Doom.lib.directory.has("BEXPA0"):
				var flame:=Doom.billboard(self,p,"BEXPA0",e.get("scale",.065))
				flame.billboard=BaseMaterial3D.BILLBOARD_ENABLED
				blooms.append([flame,age])

func a(p:Vector3)->Array:return [p.x,p.y,p.z]
func at(x:float,y:float,z:float)->Vector3:return site.frame*Vector3(x,y,minf(z,site.depth*.94))
func cam(t:float,span:float,p:Vector3,q:Vector3,end:Vector3,aim:Vector3,wide:=65.,tight:=49.):
	d.shots.append({"at":t,"curve":"ease","keys":[[0.,a(p),a(q),wide],[span,a(end),a(aim),tight]]})
func bind_actor(key:String,kind:String,p:Vector3,front:Vector3,size:float,pose:String,suit:="jade"):
	var actor:=Performer.new()
	add_child(actor)
	actor.setup({"p":a(p),"type":kind,"id":key,"suit":suit,"height":size,"yaw":rad_to_deg(atan2(front.x,front.z)),"pose":pose},wardrobe,self)
	cast.append(actor)
	names[key]=actor
func act(t:float,key:String,pose:String):
	d.cues.append({"at":t,"op":"pose","actor":key,"mode":pose})
func burst(t:float,p:Vector3,scale:=.065):
	d.cues.append({"at":t,"op":"burst","p":a(p),"scale":scale})
	d.cues.append({"at":t,"op":"flash","value":.13})
func dim(keys:Array):
	d.tracks.append(["lamp","light",keys])


func piece(parent:Node3D,p:Vector3,v:Vector3,tile:String,rot:=0.)->MeshInstance3D:
	if tile in ["arc_core","lava","ink","rust","dark"]:return w.box(p,v,tile,false,rot,parent)
	var box:MeshInstance3D=w.slab(p,v,tile,false,rot,.029,0.,parent)
	if parent!=self:
		var surf:StandardMaterial3D=box.material_override.duplicate()
		surf.uv1_world_triplanar=false
		box.material_override=surf
	return box

func court(index:int,expected:int)->Vector3:
	# Blockmap rebuilds can renumber subsectors. Fall back inside the expected sector.
	var m=w.m
	if index<m.leaves.size() and m.leaves[index].s==expected:return m.ground(m.leaves[index].p)
	var best:=0.
	var chosen:Vector3=w.entry
	for leaf in m.leaves:
		if leaf.s!=expected or leaf.poly.size()<3:continue
		var distance:=99.
		for j in leaf.poly.size():distance=minf(distance,leaf.p.distance_to(Geometry2D.get_closest_point_to_segment(leaf.p,leaf.poly[j-1],leaf.poly[j])))
		if distance>best:
			best=distance
			chosen=m.ground(leaf.p)
	return chosen

func ferry(p:Vector3,lift:bool):
	# A lifeboat with twin nacelles, undercarriage, radiator fins and lit portholes.
	var ship:=Node3D.new()
	add_child(ship)
	ship.position=p
	names.boat=ship
	piece(ship,Vector3(0,1.43,0),Vector3(5.2,1.59,2.52),"METAL2")
	piece(ship,Vector3(0,2.23,-.09),Vector3(4.66,.47,1.95),"SHAWN2")
	piece(ship,Vector3(0,1.64,1.276),Vector3(5.,.53,.1),"ink")
	for i in 12:piece(ship,Vector3(i*.375-2.06,1.64,1.35),Vector3(.235,.24,.062),"arc_core" if i!=10 else "dark")
	for s in [-1,1]:
		piece(ship,Vector3(s*2.83,1.45,-.08),Vector3(.93,1.05,2.24),"METAL1",s*.17)
		piece(ship,Vector3(s*3.35,1.14,-.27),Vector3(3.64,.22,1.87),"SHAWN2",s*.34)
		piece(ship,Vector3(s*2.94,.83,.07),Vector3(.85,.96,2.83),"SUPPORT3")
		piece(ship,Vector3(s*2.94,.82,1.5),Vector3(.64,.64,.04),"lava")
		piece(ship,Vector3(s*1.83,.42,.71),Vector3(.2,.8,.25),"METAL1")
		piece(ship,Vector3(s*1.83,.109,.71),Vector3(.86,.206,.65),"dark")
		piece(ship,Vector3(s*2.62,2.12,-.75),Vector3(.25,1.8,1.15),"SUPPORT3").rotation.z=-s*.32
		for i in 5:piece(ship,Vector3(s*(2.47+i*.22),.55,1.57),Vector3(.085,.65,.14),"ink")
		piece(ship,Vector3(s*5,1.23,-.9),Vector3(.12,.13,.14),"lava")
	if lift:
		d.tracks.append(["boat","show",[[0.,true],[5.91,false]]])
		d.tracks.append(["boat","p",[[0.,a(p)],[1.2,a(p),"drop"],[3.6,a(p+UP*3.1),"drop"],[5.95,a(p+UP*49.)]]])
		d.tracks.append(["boat","r",[[0.,[0,0,0]],[2.65,[0,0,0]],[5.3,[-17,18,6]]]])
		burst(1.34,p+Vector3(-2.87,.55,.41),.041)
		burst(1.58,p+Vector3(2.87,.55,.41),.041)
	else:
		# The barrier runs behind the grounded ship, not over the dialogue.
		for j in 17:
			var post:=Vector3(-8.+j,0.,-3.2)
			piece(self,p+post+UP*4.,Vector3(.059,8.,.08),"lava")
			if j%2==0:
				var fx:=Doom.billboard(self,p+post+UP*2.78,"FIREA0" if Doom.lib.directory.has("FIREA0") else "BEXPA0",.078)
				fx.modulate=Color(1.8,.72,.24)
		burst(.11,p+Vector3(3.3,3.,-2.4))
		burst(1.61,p+Vector3(-3.3,3.8,-1.7))

func opening():
	var field:=court(41,17)
	ferry(field,false)
	cam(0.,2.16,field+Vector3(-4.3,.52,8.52),field+UP*1.94,field+Vector3(2.64,1.28,7.27),field+UP*1.85,50.,44.)
	var f:Vector3=site.frame.basis.z
	bind_actor("voss","PLAY",at(-.68,.016,1.27),f,1.79,"walk","ochre")
	bind_actor("station","PLAY",at(.65,.016,.93),f,1.76,"idle","cobalt")
	d.tracks.append(["voss","p",[[0.,a(at(-1.,.017,2.72))],[2.17,a(at(-1.,.017,2.72))],[2.91,a(at(-.68,.017,1.27))]]])
	for key in ["voss","station"]:d.tracks.append([key,"show",[[0.,false],[2.17,true],[8.93,false]]])
	act(2.94,"voss","radio")
	act(3.72,"voss","idle")
	act(4.23,"station","point")
	act(5.67,"station","nod")
	act(6.34,"voss","point")
	act(8.27,"station","radio")
	dim([[0.,.51],[2.41,2.8],[5.,.7],[8.59,1.5],[8.87,0.]])
	cam(2.17,1.98,at(.2,1.4,5.63),at(-.1,1.28,1.),at(-.67,1.54,3.06),at(-.68,1.42,1.27),57.,42.)
	cam(4.15,1.96,at(.49,1.28,2.8),at(.65,1.44,.93),at(.83,1.56,2.52),at(.66,1.52,.93),45.,39.)
	cam(6.11,2.8,at(-.66,1.42,3.98),at(-.43,1.22,1.21),at(.14,1.22,4.55),at(.0,1.23,1.1),46.,51.)
	burst(8.66,at(.87,1.53,.69),.04)
	cam(8.94,1.59,at(.14,1.22,4.55),at(.0,1.23,1.1),at(.14,1.16,3.9),at(.0,1.33,.4),51.,47.)

func departure():
	var court_p:=court(18,0)
	ferry(court_p,true)
	beam.position=court_p+Vector3(.36,1.23,2.9)
	dim([[0.,.25],[1.38,4.],[1.71,1.5],[3.6,4.],[4.32,.1]])
	cam(0.,2.55,court_p+Vector3(-3.8,.32,7.),court_p+UP*1.51,court_p+Vector3(.7,.47,6.76),court_p+UP*2.69,58.,50.)
	cam(2.55,3.2,court_p+Vector3(2.64,.68,5.28),court_p+UP*2.86,court_p+Vector3(.4,.8,4.1),court_p+UP*27.,64.,59.)
	cam(5.78,3.4,court_p+Vector3(.4,.8,4.1),court_p+UP*8.,court_p+Vector3(.31,.56,4.2),court_p+UP*.44,59.,53.)
	cam(9.18,3.4,at(-.66,.55,4.63),at(.0,1.2,.1),at(.34,1.59,5.6),at(.1,minf(site.h-.4,2.67),.4),56.,64.)

func reveal(k:String,t:float,span:float,side:float):
	var candidate:Dictionary={}
	for e in w.roster.mob:
		if e.k==k:
			candidate=e
			break
	if candidate.is_empty():
		# On easier skills a sentry can be absent. Show its place instead.
		cam(t,span,at(-.78,.53,5.),at(-.35,1.,.5),at(.85,1.62,3.95),at(.1,1.8,.1))
		return
	var m=w.m
	var p:Vector3=m.ground(candidate.p)
	var high:=minf((m.sectors[candidate.s].c-m.sectors[candidate.s].f)*Map.Y-.12,4.15 if k=="CYBR" else (3.4 if k=="SPID" else 2.82))
	var face:=Vector3.FORWARD
	var dist:=0.
	# Pick a continuous sightline for this map revision, respecting closed sectors.
	var ids:Dictionary=m.around(candidate.p,165.)
	for i in 24:
		var dir:=Vector3.BACK.rotated(UP,TAU*i/24.)
		var edge:Vector2=Map.xy(p+dir*9.3)
		var room:=9.3
		for line in ids:
			var l=m.lines[line]
			var cut=Geometry2D.segment_intersects_segment(candidate.p,edge,l.a,l.b)
			if cut==null:continue
			if l.q>=0:
				var one=m.sectors[l.q]
				var two=m.sectors[l.s]
				if maxf(one.f,two.f)*Map.Y<p.y+.24 and minf(one.c,two.c)*Map.Y>p.y+high*.78:continue
			room=minf(room,candidate.p.distance_to(cut)*Map.X-.35)
		if room>dist:
			dist=room
			face=dir
	var key:="echo"+k
	bind_actor(key,k,p+UP*.012,face,high,"float" if k=="FATT" else "idle")
	var span_d:=maxf(1.3,minf(dist,high*2.3))
	beam.position=p+face*span_d*.38+UP*high*.77
	act(t+.08,key,"aim")
	act(t+span*.43,key,"fire")
	act(t+span*.7,key,"idle")
	var offset:=face.cross(UP)*side*.16
	cam(t,span,p+face*span_d+UP*.29,p+UP*high*.39,p+face*span_d*.69+UP*high*.59+offset,p+UP*high*.68,63.,43.)

func skyline(t:float):
	# A closed return set above play space, in the same world and renderer.
	var p:Vector3=w.entry+UP*180.
	piece(self,p+Vector3(0,-.4,-5),Vector3(47,.76,36),"FLAT5_4")
	w.slab(p+Vector3(0,7.5,-21.),Vector3(46,27,.3),"SKY2",false,0.,0.,.31,self)
	for side in [-1,1]:
		for i in 6:
			var block:Vector3=p+Vector3(side*(4.+i%3*3.),0.,-i*3.)
			var ht:=3.5+float((i*3+side+6)%7)
			piece(self,block+UP*ht*.5,Vector3(4.6,ht,2.54),"BRICK7" if i%2 else "STONE2")
			piece(self,block+UP*ht,Vector3(4.84,.18,2.78),"METAL2")
			for j in 3:
				for y in range(int(ht/1.94)):
					var panel:Vector3=block+Vector3(-1.24+j*1.24,1.52+y*1.83,1.29)
					piece(self,panel,Vector3(.89,1.13,.098),"ink")
					if side==-1 and i==0 and j==2 and y==1:
						names.window=piece(self,panel+Vector3.BACK*.06,Vector3(.61,.91,.025),"arc_core")
						d.tracks.append(["window","show",[[0.,false],[t+3.,true]]])
		for j in 6:piece(self,p+Vector3(side*1.12,.02,6.-j*3.),Vector3(.11,.028,1.8),"rust")
	beam.light_color=Color("ffb977")
	var light:=OmniLight3D.new()
	add_child(light)
	light.position=p+Vector3(-2.71,3.37,2.4)
	light.light_color=Color("ffb577")
	light.omni_range=10.
	names.home=light
	d.tracks.append(["home","light",[[0.,.0],[t+2.9,.04],[t+3.3,4.21],[t+5.,2.8]]])
	cam(t,d.duration-t,p+Vector3(.71,.34,9.37),p+Vector3(.14,2.,-7.),p+Vector3(-.25,1.74,5.99),p+Vector3(-2.5,2.92,.1),64.,51.)


func compose():
	beam.position=at(-.63,minf(site.h-.4,2.14),2.15)
	var high:=minf(site.h-.42,3.8)
	var end:float=d.duration-.26
	var focus:=at(.03,high*.59,.28)
	match id:
		1:opening()
		4:
			cam(0.,2.15,at(-.87,high*.66,2.04),at(-.84,high*.66,.12),at(.68,high*.66,2.39),at(.75,high*.65,.22),43.,58.)
			cam(2.16,1.42,at(.32,.43,4.27),focus,at(-.4,.36,5.81),focus,58.,64.)
			dim([[0.,.08],[.39,2.],[.47,.05],[1.16,.2],[2.46,3.1],[2.68,.7]])
		-6:
			cam(0.,3.82,at(-.84,high,6.27),focus,at(.62,.83,3.56),at(.32,1.22,.11),67.,49.)
			cam(3.83,2.55,at(.88,1.44,2.35),at(.65,1.39,.22),at(-.19,1.35,1.93),at(-.26,1.52,.23),48.,36.)
			dim([[0.,1.],[2.4,.03],[3.91,.1],[4.,2.9],[6.3,.7]])
		7:
			reveal("FATT",0.,3.53,1.)
			dim([[0.,.4],[.59,2.5],[1.1,.64],[2.13,3.33],[2.46,.27]])
		10:
			cam(0.,end,at(.8,high,1.58),at(-.16,.8,.42),at(-.77,.57,6.3),at(.14,1.82,.4),53.,71.)
			dim([[0.,2.3],[2.55,1.21],[2.61,.12]])
		-11:departure()
		13:
			cam(0.,end,at(-.71,.78,6.43),at(-.12,1.07,.2),at(.41,high-.37,5.82),at(.11,minf(7.5,site.h-.37),.18),69.,52.)
			dim([[0.,.09],[1.48,1.3],[1.73,.19]])
		16:
			cam(0.,end,at(.62,high*.66,1.83),at(.53,high*.66,.41),at(-.82,1.,6.2),focus,36.,63.)
			dim([[0.,1.6],[.51,.1]])
		20:
			reveal("CYBR",0.,2.28,-1.)
			var first:=beam.position
			reveal("SPID",2.3,2.,1.)
			d.tracks.append(["lamp","p",[[0.,a(first),"hold"],[2.3,a(beam.position)]]])
			dim([[0.,1.16],[2.38,1.21],[2.76,3.14],[3.45,.34]])
		-20:
			cam(0.,3.22,at(-.62,.39,3.64),focus,at(.28,1.75,6.),focus,58.,68.)
			burst(.43,at(.07,.87,.61),.051)
			cam(3.25,2.8,at(.31,1.72,6.19),focus,at(.04,1.37,.59),at(.04,1.37,.1),59.,76.)
			dim([[0.,.43],[3.13,.14],[4.83,1.],[6.07,6.4]])
			d.cues.append({"op":"flash","value":.55,"at":6.04})
		22:
			cam(0.,end,at(-.88,.43,2.24),focus,at(.85,1.68,4.59),focus,62.,41.)
			dim([[0.,.01],[.32,.15],[.4,2.34],[.51,.07],[.68,1.3],[3.22,2.3],[3.29,.0]])
		23:
			var start:Vector3=w.entry+UP*.83
			var dir:Vector3=-h.player.basis.z
			cam(0.,end,start,start+dir*6.-UP*.63,start+UP*.39,start+dir*7.+UP*.18,80.,35.)
			beam.position=start+dir*1.14
			dim([[0.,.43],[2.1,2.44]])
		24:
			var pit:=court(675,42)
			cam(0.,end,pit+Vector3(16.,28.4,-5.),pit+Vector3(29.,16.,-12.),pit+Vector3(5.,2.6,-14.),pit+Vector3(21.,20.,-13.),64.,79.)
			beam.position=pit+UP*2.
			beam.light_color=rim
			dim([[0.,.6],[3.77,3.37],[4.41,1.13]])
		28:
			reveal("SPID",0.,end,-1.)
			dim([[0.,.43],[.37,.7],[.49,2.6],[.83,.21],[1.41,2.3],[1.92,.1],[2.83,3.8]])
		30,-30:
			var face:Vector3=w.roster.center+Vector3.BACK*1.15
			beam.position=face+Vector3.BACK*2.35
			beam.omni_range=13.
			if id==30:
				cam(0.,3.95,face+Vector3(-5.,-7.,22.),face-UP*5.,face+Vector3(1.33,-.77,17.),face-UP*1.22,75.,54.)
				cam(3.98,1.91,face+Vector3(.6,.12,7.),face,face+Vector3(.23,.18,4.21),face,54.,39.)
				dim([[0.,.3],[.99,4.41],[2.78,1.1],[4.96,4.]])
			else:
				cam(0.,3.38,face+Vector3(.57,-.62,8.),face,face+Vector3(-1.6,-2.,19.46),face-UP,43.,64.)
				cam(3.41,3.54,face+Vector3(-5.3,-7.11,21.),face-UP*3.,face+Vector3(-3.,-7.5,22.),face-UP*5.,61.,68.)
				dim([[0.,5.13],[2.98,8.33],[4.53,0.]])
				for j in 9:burst(.09+j*.411,face+Vector3(sin(j*2.27)*3.2,-j*.57,.76),.113+.014*j)
				skyline(7.)
		31:
			cam(0.,end,at(-.75,1.55,1.8),at(.38,1.24,.23),at(.76,1.4,4.57),at(.12,1.27,.14),41.,56.)
			beam.light_color=rim
			dim([[0.,.2],[1.,2.21],[3.3,.08]])
		32:
			cam(0.,end,at(-.2,.35,5.91),at(.02,.31,.26),at(.3,high,3.32),at(.04,high-.31,.13),61.,45.)
			dim([[0.,1.7],[.55,.07],[1.,1.]])
	if id>0:d.shots.append({"at":d.duration-.18,"ego":true})

