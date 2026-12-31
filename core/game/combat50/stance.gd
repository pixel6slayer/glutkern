extends RefCounted
const Layout=preload("res://visual55/hands.gd")
var blend:=0.
var transform:=Transform2D.IDENTITY
const Tip=preload("res://combat56/muzzle57.gd")
# Centrelines are on the actual plates. Pump and breech-open frames
# are hand actions, not aiming pictures. Keep their authored rotations.
static func aimed(pic:TextureRect,slot:int)->bool:
	var w:=pic.texture.get_width()
	match slot:
		0:return w==79
		2:return w==83
		4:return w==59
		_:return true

# Cropped HUD art ends exactly at the original screen edge. Rotating it
# exposes that cut. Continue only the cropped metal in shadow, in memory.
const GROOVE=[.34,.52,.9,.77,.71,.64,.59,.56,.52,.5,.48,.41]
var backs:={}
func extend(pic:TextureRect)->void:
	var src:=pic.texture
	if not backs.has(src):
		var raw:=src.get_image()
		if raw==null:return
		if raw.is_compressed():raw.decompress()
		var h:=raw.get_height()
		var w:=raw.get_width()
		var tail:=w
		var copy:=Image.create_empty(w,h+tail,false,Image.FORMAT_RGBA8)
		copy.blit_rect(raw,Rect2i(0,0,w,h),Vector2i.ZERO)
		var fade:=PackedFloat32Array()
		for i in tail:
			fade.append(lerpf(1.,GROOVE[i%GROOVE.size()]*.62,clampf(float(i+1)/7.,0.,1.)))
		for x in w:
			var rim:=raw.get_pixel(x,h-1)
			if rim.a<.5:continue
			for i in tail:
				var shade:=fade[i]
				copy.set_pixel(x,h+i,Color(rim.r*shade,rim.g*shade,rim.b*shade,rim.a))
		# Optional painted continuation of a cropped grip. Preserve A6's
		# size, front registration and fallback for every other plate.
		if src.has_meta(&"grip_pixels"):
			var grip:Image=src.get_meta(&"grip_pixels")
			copy.blit_rect(grip,Rect2i(Vector2i.ZERO,grip.get_size()),Vector2i(0,h))
		var tex:=ImageTexture.create_from_image(copy)
		tex.set_meta(&"front_height",h)
		if backs.size()>36:backs.clear()
		backs[src]=tex
	pic.texture=backs[src]
	pic.size.y*=float(pic.texture.get_height())/src.get_height()

# Bottom intersection of the sight axis, in 1280x800 reference pixels.
# Calibrated against the opaque centroid of the opposite shield (layout55).
const FOOT=[300.,272.,319.,342.,320.,270.,297.,320.]
const WIDE=[1.04,1.04,1.04,1.04,1.05,1.02,1.42,1.04]
func pose(r:Control,slot:int,k:float,ratio:float,rise:float,cycle:float)->void:
	var u:=Layout.unit(r.size)
	var home:=Layout.axis(r.size)
	var center:Vector2=r.size*.5
	var tip:=Tip.pixel(r,slot)
	var upper:Vector2=tip-home
	var panorama:=Layout.span(r.size)-288.
	var narrow:=maxf(0.,r.size.y/u-800.)
	var dx:float=(FOOT[slot]+(.044 if slot==1 else -.016)*narrow+panorama*WIDE[slot])*u
	var cross:Vector2=Vector2(dx*k,center.y)
	extend(r.main)
	# Move the complete weapon along the optical axis. Keep the two plates
	# rigid, including bob, sighted fire, swap and the recoil cycle.
	var drift:float=upper.x*ratio
	var recoil:float=rise*Layout.KICK[slot]+cycle*3.
	var target:Vector2=center+cross.normalized()*(cross.length()+upper.y*ratio+k*(recoil+27.-(89. if slot==6 else 0.))*u)
	target+=Vector2.RIGHT*drift*(1.-k)
	cross=target-center
	var yaw:float=Vector2.DOWN.angle_to(cross)
	transform=Transform2D(yaw,Vector2.ONE*ratio,0.,target-tip.rotated(yaw)*ratio)
	var left:=-Layout.edge(r.main,transform*r.main.get_transform(),-1.)
	if r.spark.visible:left=minf(left,-Layout.edge(r.spark,transform*r.spark.get_transform(),-1.))
	# Keep the entire firing axis collinear when making room for the disc.
	transform.origin+=cross.normalized()*k*maxf(0.,center.x+12.*u-left)/maxf(.54,cross.normalized().x)
	for plate in [r.main,r.spark]:
		if not plate.visible:continue
		plate.position=transform*plate.position
		plate.size=plate.size*ratio
		plate.rotation=yaw

func apply(r:Control,dt:float,gear:int,enabled:bool)->void:
	blend=move_toward(blend,1. if enabled else 0.,dt*6.4)
	if blend==0.:
		transform=Transform2D.IDENTITY
		return
	var slot:=5 if r.bfg_time>=0. else (4 if gear==0 and r.double_barrel else gear)
	var age:float=r.bfg_time-.53 if slot==5 and r.bfg_time>=0. else r.shot_age
	var rise:=smoothstep(.0,.043,age)*(1.-smoothstep(.043,.235,age))
	var cycle:=smoothstep(.098,.23,age)*(1.-smoothstep(.235,.46,age))
	if slot==4:cycle=smoothstep(.132,.34,age)*(1.-smoothstep(.52,.81,age))
	var k:=smoothstep(.0,1.,blend)
	var u:=Layout.unit(r.size)
	var src:=clampf(r.size.y/193.,3.6,5.5)/4.15
	# Tilt around the visible mass. Muzzle, arms and flash share the
	# transform. The shield and the baseline keep their original anchors.
	var aim:float=[.132,.142,.135,.15,.14,.121,.10,.142][slot]
	var yaw:float=(Layout.CANT[slot]-aim+cycle*Layout.ROLL[slot]-.028*rise)*k
	var home:=Layout.axis(r.size)
	var ratio:=lerpf(1.,Layout.SCALE[slot]*u/src*(.854 if slot==6 else 1.),k)
	if aimed(r.main,slot):
		pose(r,slot,k,ratio,rise,cycle)
		return
	var dx:float=-Layout.CENTRE[slot]+rise*Layout.KICK[slot]-cycle*12.+[4.,10.,9.,12.,8.,10.,1.,10.][slot]
	if slot in [0,4]:
		var origin:float=(r.main.position.x-home.x)/src
		var pump:=smoothstep(230.,460.,-origin)
		dx+=pump*(270. if slot==0 else 228.)
		if slot==4 and origin< -590.:dx-=60.
	var target:=Layout.anchor(r.size,1.)+Vector2(dx,18.+4.*cycle+rise*Layout.KICK[slot]*.28)*u
	transform=Transform2D(yaw,Vector2.ONE*ratio,0.,home.lerp(target,k)-home.rotated(yaw)*ratio)
	# Project both plates with one transform, including muzzle flash frames.
	var left:=-Layout.edge(r.main,transform*r.main.get_transform(),-1.)
	if r.spark.visible:left=minf(left,-Layout.edge(r.spark,transform*r.spark.get_transform(),-1.))
	transform.origin.x+=k*maxf(0.,home.x+12.*u-left)
	for plate in [r.main,r.spark]:
		if not plate.visible:continue
		plate.position=(transform*plate.position).round()
		plate.size=(plate.size*ratio).round()
		plate.rotation=yaw
