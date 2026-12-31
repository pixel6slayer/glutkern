extends RefCounted
## Sockets are on walkable steel, one per assault. Hold the pad briefly.
## The station closes when the next wave *starts*. Lasts through the gap.
const Lex=preload("res://i18n/lex.gd")
const NODES=[
	[[5,0,8],[-6,2.4,12],[0,0,-10]],
	[[0,3.2,3],[-6,3.2,-4],[6,3.2,9]],
	[[0,2.6,9],[7,0,-13],[-6,0,7]],
	[[5,2.6,0],[-5,3.1,-10],[0,0,12]],
	[[7,2.65,7],[-7,2.65,-9],[0,0,0]]]
const HOLD=.78
const REACH=2.15
var saved:=0
var active:=false
var charge:=0.
var wave:=0
var points:Array[Vector3]=[]
var icon:=Node3D.new()
var glow:=Node3D.new()
var light:=OmniLight3D.new()
var t:=0.
var pos:=Vector3.ZERO
var guards:Array=[]
var gun:RefCounted
var arm:Node3D
var a:Node3D

func attach(stage:Node3D)->void:
	a=stage
	for n in NODES[a.sector]:
		var place:=Vector3(n[0],float(n[1])+.058,n[2])
		points.append(place)
		var deck:=Node3D.new()
		a.add_child(deck)
		deck.position=place
		var plates:=[]
		for j in 8:
			var angle:=j*TAU/8.
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,angle)
			var rail:MeshInstance3D=a.box(dir*1.86,Vector3(.17,.067,1.38),"trim",false,angle,deck)
			plates.append(rail)
			rail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.box(dir*1.48,Vector3(.39,.061,.14),"brass",false,angle,deck)
		guards.append(plates)
	a.add_child(icon)
	icon.add_child(glow)
	icon.add_child(light)
	light.position.y=1.62
	light.light_color=Color("2adfc7")
	light.light_energy=3.
	light.omni_range=3.8
	light.light_volumetric_fog_energy=.22
	# A pixel-cut germ inside a broken, rotating seed capsule.
	arm=Node3D.new()
	icon.add_child(arm)
	for j in 12:
		if j%3==1:continue
		var b:=TAU*j/12.
		var part:MeshInstance3D=a.box(Vector3(cos(b),sin(b),0)*.81,Vector3(.084,.37,.09),"sea",false,0,glow)
		part.rotation.z=b
	for p in [[0,-3],[0,-2],[0,-1],[0,0],[-1,0],[-2,1],[-1,1],[1,1],[1,2],[2,2],[2,3]]:
		a.box(Vector3(p[0],p[1],0)*.136,Vector3(.141,.141,.15),"white" if p[1]<0 else "sea",false,0,arm)
	if a.sector>=2:
		gun=preload("res://rail/broadside.gd").new()
		gun.attach(a)
	arm.position.y=1.7
	glow.position.y=1.7
	select(1)

func select(index:int)->void:
	if wave>0 and active:
		for b in guards[wave-1]:b.material_override=a.mats.ink
	wave=index
	pos=points[wave-1]
	icon.position=pos
	icon.show()
	charge=0.
	active=true
	for b in guards[wave-1]:b.material_override=a.mats.sea

func update(c:Node,dt:float)->void:
	if c.ended<0 or c.moves.active():return
	if gun:gun.update(dt,c)
	if c.wave!=wave:select(c.wave)
	if not active:return
	t+=dt
	glow.position.y=1.66+.16*sin(t*3.)
	arm.position.y=glow.position.y
	var p:Vector3=c.h.player.position
	arm.rotation.y=atan2(p.x-pos.x,p.z-pos.z)
	glow.rotation.y=arm.rotation.y
	glow.rotation.z=t*.86
	if p.distance_to(pos)>REACH or absf(p.y-pos.y)>1.25:
		charge=maxf(0.,charge-dt*.72)
	else:charge=minf(HOLD,charge+dt)
	for j in 8:guards[wave-1][j].material_override=a.mats.arc_core if j<8.*charge/HOLD else a.mats.sea
	if charge>=HOLD:
		icon.hide()
		active=false
		saved+=1
		c.armor=mini(c.h.story.shield(),c.armor+20)
		c.beep("refill")
		c.say(Lex.t("rail.seed")%[a.route.seeds+saved],2.2)
		for j in 12:
			var v:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.)
			var chip:Sprite3D=c.shot_fx.sprite("dust",pos+v*1.82,.017,Color("80ffba"))
			c.shot_fx.transient(chip,.49,v*.67+Vector3.UP*3.1,.42)
