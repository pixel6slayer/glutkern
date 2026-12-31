extends RefCounted
# A combat interruption is separate from vulnerability, a pain frame,
# a frozen actor and the health gate for a Glory Kill.
const Recovery=preload("res://flow53/recovery4.gd")
const Batch=preload("res://flow53/batch.gd")
const Pursuit=preload("res://combat50/pursuit.gd")
const SPARK=[
	"....o....",
	"...oYo...",
	"...oWo...",
	"oooYWYooo",
	"oYYWWWYYo",
	".oYWWWYo.",
	"..oYYYo..",
	".oYYoYYo.",
	".ooo.ooo."]
var stars:MultiMesh
var anchors:=PackedVector3Array()
var first:Dictionary={}
var drawn:=0

static func texture()->Image:
	var im:=Image.create_empty(9,9,false,Image.FORMAT_RGBA8)
	var ramp:={"Y":Color("ffba36"),"W":Color("fff3af"),"o":Color("542418")}
	for y in 9:
		for x in 9:
			var key:String=SPARK[y][x]
			if key!=".":im.set_pixel(x,y,ramp[key])
	return im

func setup(room:Node)->void:
	stars=Batch.create(room,"Falter53",maxi(192,room.enemies.size()*3),texture())
	anchors.resize(stars.instance_count)

func clear()->void:
	if stars:stars.visible_instance_count=0
	drawn=0
	first.clear()

static func spawn(e:Dictionary)->void:
	e.guard53=0.
	e.hop56=0.
	e.end_pose56=""
	e.press53=false
	e.veil53=0.
	e.lane53=0.
	e.lock48=false
	e.lit51=false
	e.shown51=false

static func interrupt(e:Dictionary)->void:
	# Cancel the cast, not the remaining vulnerability of an open veil.
	if e.key=="CANT" and e.wind>0. and e.spell in ["hymn","spear"]:
		e.veil53=e.wind
	if e.get("press53",false):e.lane53=0.
	Recovery.finish(e)
	Pursuit.interrupt(e)
	e.wind=0.
	e.dive=0.
	e.firing=0.
	e.jet=0.
	e.volley=0
	e.burst=0
	e.close48=false
	e.lock48=false
	e.claim51=null
	e.lit51=false
	e.warn50=0.
	e.hop56=0.
	e.end_pose56=""
	e.press53=false
	e.queue53=false
	e.attack_delay=maxf(e.attack_delay,.18)

static func apply(e:Dictionary,duration:float,parry:=false)->bool:
	if e.key=="WARD" and not parry:return false
	if duration<=0. or not e.alive or e.frozen>0. or e.pinned50:return false
	# Parrying a fresh, committed attack always pays out. Other hits still
	# wound and animate but cannot indefinitely reset the recovery clock.
	if not parry and e.stun48>0.:
		# A second interrupt cannot extend this stun. Invalidate an action
		# queued by another source during it (multi-hit or area damage).
		interrupt(e)
		return false
	if not parry and (e.guard53>0. or e.gulp>0.):return false
	var parried_drive:bool=parry and e.get("armed4",false)
	interrupt(e)
	e.stun48=maxf(e.stun48,duration)
	if parried_drive:Recovery.finish(e,true)
	return true

static func tick(c:Node,e:Dictionary,dt:float)->bool:
	if e.stun48>0.:
		if e.get("recoil51",0.)>0.:c.saw.recoil(c,e,dt)
		e.stun48=maxf(0.,e.stun48-dt)
		if e.stun48<.000001:
			e.stun48=0.
			Recovery.released(e)
			e.guard53=.54 if e.elite or e.kind==4 else .40
			e.attack_delay=maxf(.12,minf(e.attack_delay,.38))
		return true
	e.guard53=maxf(e.guard53-dt,0.)
	return false

static func active(e:Dictionary)->bool:
	return e.get("alive",false) and (e.get("stun48",0.)>0. or e.get("pinned50",false)) and e.get("frozen",0.)<=0. and e.get("gulp",0.)<=0.

func sync(c:Node)->void:
	var h:Node=c.h
	first.clear()
	drawn=0
	if not stars:return
	if c.ended<0 or c.moves.active() or c.field.freeze>0. or h.lab.active or h.transit.active:
		stars.visible_instance_count=0
		return
	var cam:Camera3D=h.eye
	var axes:=cam.global_basis
	# Camera uses KEEP_HEIGHT. If the crest of a very tall actor is outside
	# the top edge, follow the highest visible part of that same actor.
	# This is a world-space plane. Depth testing and occlusion still apply.
	var upper:=axes.y+axes.z*(tan(deg_to_rad(cam.fov*.5))*.79)
	for e in h.enemies:
		if not active(e) or not e.node.visible:continue
		var spr:Sprite3D=e.sprite
		if not spr.texture or not spr.visible:continue
		var height:float=(spr.position.y+spr.texture.get_height()*.5*spr.pixel_size)*e.size
		var centre:Vector3=e.node.global_position+Vector3.UP*(height+.16)
		if cam.is_position_behind(centre):continue
		var span:=clampf(e.size*.32,.23,.63)
		var offset:=centre-cam.global_position
		var excess:=upper.dot(offset)
		if excess>0. and upper.y>.1:
			var top:=centre.y-excess/upper.y
			if top<e.node.global_position.y:continue
			centre.y=top
			var depth:float=-axes.z.dot(centre-cam.global_position)
			span=minf(span,maxf(.13,depth*.125))
		var dist:=cam.global_position.distance_to(centre)
		if dist>cam.far:continue
		var phase:float=h.clock*8.6+e.generation*1.713
		var size:=clampf(.119*sqrt(e.size)+dist*.006,.117,.274)
		var n:=2 if dist>22. else 3
		if drawn+n>stars.instance_count:break
		first[e.id]=drawn
		for j in n:
			var a:=phase+TAU*j/n
			var z:=sin(a)
			var pos:=centre+Vector3(cos(a)*span,.074*z+.018*sin(a*2.),z*span*.66)
			var s:=size*(1.+z*.15)
			var rot:=Basis(Vector3.BACK,cos(a)*.37)
			anchors[drawn]=pos
			stars.set_instance_transform(drawn,Transform3D(axes*rot*Basis.from_scale(Vector3(s,s,1.)),anchors[drawn]))
			stars.set_instance_color(drawn,Color.WHITE.lerp(Color("ffb050"),.29-.29*z))
			drawn+=1
	stars.visible_instance_count=drawn
