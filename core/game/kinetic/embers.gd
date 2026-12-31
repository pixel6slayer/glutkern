extends RefCounted
## Only the current victim gets a writable copy. Wind the combustion front
## across the actual damaged texture in buckets, leaving all prior holes intact.
const BINS=24
const PALETTE=[Color("fff5b0"),Color("ffb733"),Color("e84416"),Color("4a1f1b"),Color("2d2726"),Color("110e12"),Color.TRANSPARENT]
var buckets:Array=[]
var image:Image
var skin:ImageTexture
var phase:=-1
var next:=0.
var total:=0
var consumed:=0
var dust:=0
var jets_fired:=0
var socket:=Vector3.ZERO
var centre:=Vector2(.49,.43)

func light(pixels:Image)->void:
	image=pixels.duplicate()
	if image.get_format()!=Image.FORMAT_RGBA8:image.convert(Image.FORMAT_RGBA8)
	skin=ImageTexture.create_from_image(image)
	var size:=image.get_size()
	for j in BINS:buckets.append([])
	for y in size.y:
		var v:=float(y)/size.y
		var plume:=sin(v*14.)*.045
		for x in size.x:
			if image.get_pixel(x,y).a<.45:continue
			var u:=float(x)/size.x
			var grain:=float(posmod(x*x*43+y*241+17*x*y,191))/191.
			var ring:=Vector2((u-centre.x+plume)*.93,(v-centre.y)*.84).length()
			var n:=clampi(int((ring+grain*.14+u*.125+.038*sin(u*61.))*1.13*BINS),0,BINS-1)
			buckets[n].append(Vector2i(x,y))
			total+=1

func paint(tex:Texture2D,e:Dictionary,local:float,m:Node)->Texture2D:
	if local<.255:return tex
	if not skin:
		centre=m.plan.focus/Vector2(m.pieces.REF[e.key])-Vector2(.064,0)
		light(m.surface49(tex))
	var dest:=clampi(int((local-.255)/.694*(BINS+PALETTE.size())),0,BINS+PALETTE.size()-2)
	if dest<=phase:return skin
	for step in range(phase+1,dest+1):
		for color in PALETTE.size():
			var index:=step-color
			if index<0 or index>=BINS:continue
			var list:Array=buckets[index]
			for pixel:Vector2i in list:image.set_pixelv(pixel,PALETTE[color])
			if color==PALETTE.size()-1:
				consumed+=list.size()
				if not list.is_empty():scatter(list,e,m,step)
	phase=dest
	skin.update(image)
	return skin

func scatter(bin:Array,e:Dictionary,m:Node,step:int)->void:
	var size:=image.get_size()
	var fx=m.fight.shot_fx
	var scale46:float=e.size*1.89/m.h.bank[e.key+"A1"][0].get_height()
	var side:Vector3=m.h.player.global_basis.x
	var at:Vector3=e.node.global_position
	for j in mini(3,bin.size()):
		var p:Vector2i=bin[(step*31+17*j)%bin.size()]
		var offset:=Vector2(p)-Vector2(size)*.5
		var place:Vector3=at+side*(offset.x+e.sprite.offset.x)*scale46+Vector3.UP*(e.sprite.position.y*e.size-offset.y*scale46)
		var ash:Sprite3D=fx.sprite("dust",place,.011+float(j)*.005,Color("ff9938") if j==1 else Color("52494b"))
		var wind:Vector3=side*(.4+sin(float(step+j)*3.1)*.86)+Vector3.UP*(2.2 if j==1 else -.49)+m.h.player.global_basis.z*.46
		fx.transient(ash,.63 if j==1 else .48,wind,.31)
		dust+=1

func jets(m:Node,local:float)->void:
	if local<.136 or local>.776 or local<next:return
	var c=m.fight
	var h=m.h
	if next<=0.:c.beep("flame")
	next=local+.062
	# Shoulder mount follows yaw and pitch. The nozzle is above the arm line,
	# just outside the left edge of the frustum, even on a wide mobile display.
	var eye:Camera3D=h.eye
	var field:Vector2=eye.get_viewport().get_visible_rect().size
	var depth:=.34
	var half_width:=depth*tan(deg_to_rad(eye.fov)*.5)*field.aspect()
	var tip:Vector3=eye.global_position+eye.global_basis*Vector3(-maxf(.42,half_width*1.04),-.042,-depth)
	socket=eye.global_basis.inverse()*(tip-eye.global_position)
	jets_fired+=1
	var sweep:=smoothstep(.136,.71,local)
	var goal:Vector3=m.contact+eye.global_basis.x*(sweep-.5)*.81+Vector3.UP*(.20*sin(local*11.))
	if jets_fired in [1,5,9]:
		h.flash_world.pulse(tip,tip.direction_to(goal),Color("ff7824"),4.7,.117)
	var v:=goal-tip
	var reach:=clampf(v.length()/11.,.09,.24)
	for i in 2:
		var pixel:Sprite3D=c.shot_fx.sprite("ember",tip,.008+float(i)*.005,Color(1.16,.94,.71,.83))
		var flames:Array=c.gear_fx.tongues
		var slice:=posmod(int(local*31.)+i*3,flames.size())
		c.gear_fx.animate(pixel,flames.slice(slice)+flames.slice(0,slice),reach,(v+Vector3.UP*i*.17)/reach,2.1,Color("ff7625"),5. if i==0 else 0.,2.8)
