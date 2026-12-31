extends Node3D
## Animated WAD art and transient combat lighting.
var pixels53:RefCounted
var tiles: Dictionary = {}
var entries: Array[Dictionary] = []
var rnd:=RandomNumberGenerator.new()
var clock:=0.0

func _ready() -> void:
	rnd.seed=4167
	for pair:Array in [["ember","PUFFA0"],["dust","PUFFC0"],["burst0","MISLB0"],["burst1","MISLC0"],["burst2","MISLD0"],["sticky","BAL2A0"],["fireball","MISLA5"]]:
		tiles[pair[0]]=Doom.gfx(pair[1])

func clear() -> void:
	for e in entries:
		if is_instance_valid(e.node): e.node.queue_free()
	entries.clear()

func sprite(kind: String, at: Vector3, pixels: float, tint: Color=Color.WHITE) -> Sprite3D:
	var s:=Sprite3D.new()
	s.texture=tiles[kind] if tiles.has(kind) else Doom.gfx(kind)
	s.pixel_size=pixels
	s.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
	s.shaded=false
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.modulate=tint
	add_child(s)
	s.global_position=at
	if kind in ["BAL1A0","BAL2A0","BAL7A1A5","APLSA0","MISLA1","FATBA1","BFS1A0","fireball","sticky"]:
		var col:Color=Color("69ef4b") if kind in ["BAL7A1A5","BFS1A0"] else (Color("61cbff") if kind=="APLSA0" else Color("ff661e"))
		if kind=="BAL2A0":col=Color("fb397d")
		local_light(s,col,12. if kind=="BFS1A0" else 3.8,5.25 if kind=="BFS1A0" else 2.67)
	return s

func local_light(owner3:Node3D,col:Color,power:float,radius:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.light_color=col
	l.light_energy=power
	l.omni_range=radius
	l.omni_attenuation=1.38
	l.light_volumetric_fog_energy=.83
	l.light_cull_mask=1
	l.shadow_caster_mask=5
	owner3.add_child(l)
	return l

func impact(at: Vector3, incoming: Vector3, metal: bool=true, hot: bool=false) -> void:
	var p:=at-incoming.normalized()*.07
	if metal and pixels53:
		pixels53.burst(pixels53.SPARK,at,-incoming,6 if hot else 4,.83)
		if hot:pixels53.burst(pixels53.METAL,at,-incoming,3,.69)
	if Doom.active:
		anim("PUFF" if metal else "BLUD","ABCD" if metal else "CBA",p,.019 if metal else .026,.21)
		if not metal:
			for z in range(3 if hot else 1):
				var fleck:=sprite("BLUDC0",p,.011)
				transient(fleck,.36,Vector3(rnd.randf_range(-1.7,1.7),rnd.randf_range(.8,2.),rnd.randf_range(-1.4,1.4)),-.6)
				entries.back().gravity=12.
		return
	var count:=5 if metal else 3
	var tone:=Color("#fde6bf") if not hot else Color("#efbb86")
	for j in range(count):
		var s:=sprite("ember",p,rnd.randf_range(.011,.019),tone)
		var reverse: Vector3=-incoming.normalized()*.8
		var v:=reverse+Vector3(rnd.randf_range(-1.6,1.6),rnd.randf_range(.3,1.8),rnd.randf_range(-1.6,1.6))
		transient(s,rnd.randf_range(.11,.24),v,1.6)
	var dust:=sprite("dust",p,.024,Color(.70,.62,.48,.76) if metal else Color(.77,.37,.31,.74))
	transient(dust,.26,-incoming.normalized()*.12+Vector3.UP*.4,.65)

func explosion(at: Vector3) -> void:
	if Doom.active:
		anim("MISL","BCD",at,.033,.29)
		return
	var c:=sprite("burst0",at+Vector3.UP*.15,.057,Color("#ffe3c2"))
	transient(c,.35,Vector3.UP*.7,1.6,true)
	for j in range(9):
		var s:=sprite("ember",at+Vector3.UP*.11,rnd.randf_range(.013,.025),Color("#fff0ce"))
		var a:=rnd.randf_range(0,TAU)
		transient(s,rnd.randf_range(.19,.42),Vector3(cos(a)*2.1,rnd.randf_range(.8,2.4),sin(a)*2.1),1.2)
	for j in range(3):
		var s:=sprite("dust",at+Vector3.UP*.28,.035,Color(.62,.44,.28,.66))
		transient(s,.42,Vector3((j-1)*.86,.75,rnd.randf_range(-.7,.7)),2.0)

func transient(node: Sprite3D, life: float, velocity: Vector3, spread: float, burst: bool=false) -> void:
	if entries.size()>=105:
		var old: Dictionary=entries.pop_front()
		if is_instance_valid(old.node): old.node.queue_free()
	entries.append({"node":node,"life":life,"age":0.0,"velocity":velocity,"spread":spread,
		"burst":burst,"alpha":node.modulate.a,"unit":node.pixel_size})

func update_fx(dt: float) -> void:
	clock+=dt
	for i in range(entries.size()-1,-1,-1):
		var e:=entries[i]
		var s: Sprite3D=e.node
		e.age+=dt
		if e.age>=e.life or not is_instance_valid(s):
			if is_instance_valid(s): s.queue_free()
			entries.remove_at(i)
			continue
		var q: float=e.age/e.life
		if e.has("light"):e.light.light_energy=e.flux*pow(1.-q,1.7)
		if e.has("gravity"):
			e.velocity.y-=dt*e.gravity
			if s.global_position.y<.12:e.velocity=Vector3.ZERO
		s.global_position+=e.velocity*dt
		s.pixel_size=e.unit*(1.0+q*e.spread)
		var tone:=s.modulate
		tone.a=e.alpha*(1.0-smoothstep(.35,1.0,q))
		s.modulate=tone
		if e.has("frames"):s.texture=e.frames[mini(e.frames.size()-1,int(q*e.frames.size()))]
		if e.has("seq"):
			s.texture=Doom.gfx(e.prefix+e.seq[mini(e.seq.length()-1,int(q*e.seq.length()))]+"0")
		if e.burst:
			s.texture=tiles["burst%d" % mini(2,int(q*3.0))]

# Slice each sprite into regions in its own pixel grid, then let the fragments
# travel in world space with the original palette and shot direction.
func scatter(e:Dictionary,dir:Vector3,right:Vector3,style:int) -> void:
	var src:Sprite3D=e.sprite
	if src.texture==null:return
	var w:int=src.texture.get_width()
	var height:int=src.texture.get_height()
	var px:float=src.pixel_size*e.size
	var across:=2 if style in [1,5] else 3
	var rows:=2 if style in [0,2] else 3
	for j in range(rows):
		for i in range(across):
			var x:=floori(w*float(i)/across)
			var y:=floori(height*float(j)/rows)
			var dx:=floori(w*float(i+1)/across)-x
			var dy:=floori(height*float(j+1)/rows)-y
			var u:float=(x+dx*.5-w*.5)*px
			var v:float=(height-y-dy*.5)*px
			var at:Vector3=e.node.global_position+right*u+Vector3.UP*v
			var chunk:=sprite("dust",at,px)
			chunk.texture=src.texture
			chunk.flip_h=src.flip_h
			chunk.region_enabled=true
			chunk.region_rect=Rect2(w-x-dx if src.flip_h else x,y,dx,dy)
			var lateral:float=signf(u)*randf_range(1.1,2.7)
			var upwards:float=randf_range(1.4,3.8)
			if style==1 or style==5:lateral*=1.6
			if style==2:upwards=-2.
			if style==0 and j==0:upwards=4.8
			var push:=right*lateral+Vector3.UP*upwards+dir*randf_range(1.2,3.1)
			transient(chunk,.52,push,-.44)
			entries.back().gravity=15.

func anim(prefix:String,seq:String,p:Vector3,px:float,duration:float)->void:
	var node:=sprite(prefix+seq[0]+"0",p,px)
	transient(node,duration,Vector3.ZERO,0.)
	if prefix in ["MISL","BFE1","PLSE","TFOG","BAL1","BAL2","BAL7","APBX"]:
		var col:Color={"BFE1":Color("74ff54"),"PLSE":Color("39baff"),"TFOG":Color("66fc69"),"BAL7":Color("52ff32"),"APBX":Color("5fd9ff")}.get(prefix,Color("ff7824"))
		var pwr:float=22. if prefix=="MISL" or prefix=="BFE1" else 5.2
		var l:=local_light(node,col,pwr,6.12 if pwr>10. else 3.9)
		l.shadow_enabled=pwr>10.
		entries.back().light=l
		entries.back().flux=pwr
	entries.back().seq=seq
	entries.back().prefix=prefix
