extends RefCounted
## Pixel anchors in the actual firing plates. Unlike a constant camera
## offset, the transform includes the WAD origin, bob, zoom, recoil and cant.
const UV=[
	Vector2(.519,.033),Vector2(.5,2.5/71.),Vector2(.51,.058),
	Vector2(.505,.02),Vector2(.505,.029),Vector2(.50,.033),Vector2(.5,.177),Vector2(58.5/114.,.038)]
var at:=Vector3.ZERO
var screen:=Vector2.ZERO
var ray:=Vector3.ZERO
var slot:=-1
var starts:=0
var after_kick:=false

static func pixel(r:Control,index:int,barrel:=0)->Vector2:
	var face:TextureRect=r.main
	if not face.texture or face.size.is_zero_approx():return r.size*.5
	if face.texture.has_meta(&"exit18"):
		var anchor:Vector2=face.texture.get_meta(&"exit18")
		return face.get_transform()*(face.size*anchor/face.texture.get_size())
	var uv:Vector2=UV[index]
	if index==4:uv.x+=barrel*.102
	if index==7 and face.texture.get_width()!=114:uv.x=.504
	if index==3 and face.texture.get_width()==102:uv.x=.496
	if index==5 and face.texture.get_width()==156:uv.y=.014
	if face.texture.has_meta(&"front_height"):
		uv.y*=float(face.texture.get_meta(&"front_height"))/face.texture.get_height()
	return face.get_transform()*(face.size*uv)

static func project(c:Node,px:Vector2,depth:=.49)->Vector3:
	var eye:Camera3D=c.h.eye
	var frame:Vector2=c.arms.size
	if frame.x<=1. or frame.y<=1.:return eye.global_position-eye.global_basis.z*.08
	var origin:Vector3=eye.get_camera_transform().origin
	var p:=eye.project_position(px*eye.get_viewport().get_visible_rect().size/frame,depth)
	var hit:Dictionary=c.cast_segment(origin,p,false)
	if hit.wall:return origin.lerp(hit.point,.72)
	return p

func begin(c:Node,index:int,mod:bool)->void:
	var h:Node=c.h
	var r:Control=c.arms
	slot=index
	if index!=5:r.shot(mod,0 if index==4 else index)
	else:r.bfg_time=c.bfg_time
	r.double_barrel=index==4
	r.right_hand=c.saw.active
	r.update_pose(0.,0 if index==4 else index,h.crowd.flat(h.player.velocity).length(),h.clock,index==1 and mod)
	screen=pixel(r,index)
	at=project(c,screen)
	ray=-h.eye.global_basis.z
	starts+=1
	c.splatter53.impact.muzzle(index,mod,at)

# The eye ray remains authoritative. Near cover shortens the visible portion,
# never the gameplay ray. A side wall cannot make a projectile skip a collision.
func tracer(c:Node,end:Vector3,color:Color,width:float,barrel:=0)->void:
	var p:=project(c,pixel(c.arms,slot,barrel)) if barrel!=0 else at
	if p.distance_squared_to(end)<.0001:return
	var stop:Dictionary=c.cast_segment(p,end,false)
	var count:int=c.fx.size()
	c.trace(p,stop.point,color,width)
	if (not c.arms.right_hand and slot not in [1,7]) or c.fx.size()==count:return
	var delta:Vector3=end-c.h.eye.global_position
	# Authored target beams and scatter keep their trajectories. The pair
	# of SSG tracers represents the two bores of the same sighted volley.
	if barrel==0 and delta.normalized().dot(ray)<.999999:return
	c.fx.back().pose6=Vector4(delta.dot(ray),width,barrel,starts)
	after_kick=true

func late_pose(c:Node)->void:
	# The weapon is a HUD layer. World-space tracers can drift away from it
	# during their 43 ms lifetime as recoil and the lens change after fire().
	# Only refit the visible segment, never recast an actor or apply damage.
	if not after_kick:return
	after_kick=false
	var eye:Camera3D=c.h.eye
	var frame:=eye.get_camera_transform()
	for effect in c.fx:
		if not effect.has("pose6"):continue
		var b:Vector4=effect.pose6
		if int(b.w)!=starts or not c.arms.visible or (not c.arms.right_hand and slot not in [1,7]) or c.current_slot()!=slot:continue
		after_kick=true
		var line:MeshInstance3D=effect.mesh
		var p:=project(c,pixel(c.arms,slot,int(b.z)))
		var dest:=frame.origin-frame.basis.z*b.x
		var segment:Vector3=c.cast_segment(p,dest,false).point-p
		var length:=segment.length()
		line.visible=length>=.05
		if not line.visible:continue
		var dir:=segment/length
		var face:=Basis.looking_at(dir,Vector3.UP if absf(dir.y)<.998 else Vector3.RIGHT)
		line.transform=Transform3D(face.scaled_local(Vector3(b.y,b.y,length)),p+segment*.5)

func attach(c:Node,shot:Dictionary)->void:
	shot.exit57=at
	shot.start57=shot.pos
	shot.mesh.position=at

static func visible_pos(c:Node,shot:Dictionary,p:Vector3)->Vector3:
	if not shot.has("exit57") or shot.attached!=-1:return p
	var length:float=shot.start57.distance_to(p)
	if length>=3.65:
		shot.erase("exit57")
		shot.erase("start57")
		return p
	var tip:Vector3=p+(shot.exit57-shot.start57)*(1.-smoothstep(.0,3.65,length))
	var hit:Dictionary=c.cast_segment(p,tip,false)
	return p.lerp(hit.point,.84) if hit.wall else tip
