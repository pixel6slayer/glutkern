extends RefCounted
## Dash ownership begins only on a successful input. One charge per dash,
## but every crossed green attack is spent, even in a simultaneous volley.
const Lex=preload("res://i18n/lex.gd")
const INNER=1.68
const RADIUS=3.45
const CORRIDOR=1.28
const SIDE=1.16
const OFFSET=Vector3.UP*1.04
const LIFE=.73
const MINT=Color("69ff99")
var from:=Vector3.ZERO
var live:=false
var paid:=false
var flash:=0.
var total:=0
var warned:=false
var loaded:=false

func reset()->void:
	live=false
	paid=false
	flash=0.
	total=0
	warned=false

func begin(c:Node)->void:
	live=c.ended==0 and not c.moves.active() and not c.h.transit.active
	from=c.h.player.position+OFFSET
	paid=false
	if live:contacts(c)

func contacts(c:Node)->void:
	if not live or c.field.freeze>0. or c.moves.active() or c.ended!=0:return
	for e in c.h.enemies:
		if not e.alive or e.get("spent56",false) or c.saw.Pattern.pulse(e)<=0.:continue
		if not c.saw.Pattern.threat(c,e) and not near_drive(c,e):continue
		e.spent56=true
		preload("res://flow53/recovery4.gd").finish(e)
		e.claim51=null
		e.lit51=false
		c.duel56.open_contact(c,e,false)
		reward(c)

# Retain a recently shown live swing at the edge of a strafe. Never
# create a second window or credit a swing still in preparation.
static func near_drive(c:Node,e:Dictionary)->bool:
	if not e.press53 or not e.get("was_live4",false) or e.blocked57 or e.wind<=0.:return false
	var d:Vector3=c.h.player.position-e.node.position
	if absf(d.y)>2.02:return false
	d.y=0.
	var along:=d.dot(e.dir56)
	if along<.05 or along>e.step56[0]+SIDE:return false
	var left:float=(.77-c.director53.Lunge.drive(e.phase56,e.step56))*(1.-e.step56[2])*e.cast_time*e.step56[1]
	if (d-e.dir56*minf(along,left)).length()>e.step56[5]+SIDE:return false
	return not c.cast_segment(c.arsenal.centre(e),c.h.eye.global_position,false).wall and preload("res://flow53/approach.gd").body_lane(c,e)

func end_step(c:Node)->void:
	from=c.h.player.position+OFFSET
	live=live and c.moves.dash_time>0. and not c.moves.active() and c.ended==0

func cross(c:Node,shot:Dictionary,a:Vector3,b:Vector3,fraction:=1.)->bool:
	if not live or not shot.get("green",false) or shot.get("rebound",false) or shot.get("lob",false) or shot.get("spent56",false) or c.moves.active() or c.ended!=0:return false
	# Closest simultaneous points in relative space, never merely two
	# intersecting paths. The caller clips the projectile against scenery.
	var to:Vector3=from.lerp(c.h.player.position+OFFSET,clampf(fraction,0.,1.))
	var d:=a-from
	var v:Vector3=b-to-d
	var t:=clampf(-d.dot(v)/maxf(v.length_squared(),.0000001),0.,1.)
	if (d+v*t).length_squared()>RADIUS*RADIUS:return false
	var body:=from.lerp(to,t)
	var p:=a.lerp(b,t)
	# Keep the old close sweep. At greater range the projectile must
	# actually be inbound, have lifetime left and intersect our lane.
	if body.distance_squared_to(p)>INNER*INNER:
		var ray:Vector3=shot.v
		if ray.dot(body-p)<=0.:return false
		var horizon:=minf(.42,shot.time)
		var aim:=Geometry3D.get_closest_point_to_segment(body,p,p+ray*horizon)
		if aim.distance_to(body)>CORRIDOR or c.cast_segment(p,aim,false).wall:return false
	if body.distance_squared_to(p)>.00001 and c.cast_segment(body,p,false).wall:return false
	shot.spent56=true
	c.splatter53.impact.wave(p,shot.v.normalized(),MINT,.64)
	reward(c)
	return true

func reward(c:Node)->void:
	if paid:return
	paid=true
	total+=1
	flash=LIFE
	var k:RefCounted=c.kit50
	loaded=k.counter57(c,false)>0
	c.tempo53.accent(c.tempo53.DODGE)
	c.beep("fx56_slip")
	var eye:Camera3D=c.h.eye
	var axis:Vector3=-eye.global_basis.z
	var p:=eye.global_position+axis*1.61-eye.global_basis.y*.13
	c.splatter53.wave54(p,axis,MINT,1.96)
	c.h.flash_world.pulse(p,-axis,MINT,10.,.094)
	if c.h.pad:
		for pad in Input.get_connected_joypads():Input.start_joy_vibration(pad,.26,.56,.056)

func draw(s:Control)->void:
	var mid:Vector2=s.size*.5
	if flash<=0.:
		if s.c.saw.cue and not s.c.saw.ready() and total==0 and s.c.moves.dash_stock>0:
			s.txt(Lex.t("slip56.tip"),mid.x,mid.y-92.,16,MINT,1)
		return
	var alpha:=smoothstep(0.,.20,flash)
	var tone:=Color(MINT,alpha)
	var u:=smoothstep(0.,.29,LIFE-flash)
	var y:=mid.y+78.-6.*u
	var text:=Lex.t("slip56.ok")+"   "+Lex.t("slip56.gain" if loaded else "slip56.full")
	var pt:int=s.fit(text,19,s.size.x*.72)
	var extent:float=s.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*.5
	s.draw_rect(Rect2(mid.x-extent-9.,y-pt-2.,extent*2.+18.,pt+8.),Color(.018,.07,.07,.76*alpha))
	for sign_x in [-1,1]:
		for i in 3:
			var dx:float=extent+14.+(2-i)*6.+u*11.
			s.strip(mid.x+dx*sign_x-1.6,y-pt+i*2.,3.2,pt-i*4.,tone)
	s.txt(text,mid.x,y,pt,tone,1)
