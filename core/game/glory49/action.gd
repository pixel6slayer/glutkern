extends RefCounted
const I=preload("res://glory49/book.gd")
const Metal=preload("res://exposure.gd")
const PLATE=preload("res://shield/shield_fp_block.png")
const ROTOR=preload("res://glory49/rotor.gdshader")
var body:=preload("res://glory49/sever.gd").new()
var beats:=PackedFloat32Array()
var anchors:=PackedVector2Array()
var slopes:=PackedFloat32Array()
var rank:=0
var variant:=0
var index:=0
var landed:=0
var last_time:=-1.
var local:=0.
var pulse:=0.
var delta:=0.
var side:=1.
var style:=0
var frozen:=false
var tint:=Color.WHITE
var wind:=false
var weight:=1.
var rotor:ShaderMaterial
var history:=PackedStringArray()

func setup(p:Dictionary,e:Dictionary)->void:
	var row:Array=I.CAST[p.id]
	rank=p.rank49
	variant=p.variant
	side=row[13]
	frozen=e.frozen>0.
	var blade:=variant==I.BLADE
	var press:=variant==I.PRESS
	style=posmod(row[5]+row[7]+roundi(row[9][0]),4)
	var path:String=row[11 if press else 10]
	var time:=.278 if blade else (.322 if press else .266)
	var count:int=4 if p.quick49 else row[9].size()
	for i in count:
		var theta:float=row[9][i]
		var tag:String=path[i]
		if blade:
			tag=("hsclsh" if side<0. else "slchsl")[i]
			if i==count-1:tag="c"
		elif press:theta=side*(78.-float(i%3)*31.)+theta*.16
		else:theta=-theta*.74+side*(16. if i%2==0 else -8.)
		# The normal of a half plane chooses which side goes first.
		var at:=I.point(e.key,tag,e.loss)
		if Vector2(0.,1.).rotated(deg_to_rad(theta)).dot(at-Vector2(.5,.49))>0.:theta+=180.
		add(time,at,theta)
		time+=(.186 if blade else (.247 if press else .217))+.014*rank+.014*posmod(style+i,3)
	p.act="multi" if blade else ("grind" if press else "sickle")
	p.sign=side
	p.hit=beats[-1]
	p.end=p.hit+.266+.032*rank
	weight=.96 if blade else (1.3 if press else 1.15)
	tint=Color("f7b76b") if blade else Color("57f5ff")
	if frozen:tint=Color("8eeaff")

func add(time:float,pos:Vector2,angle:float)->void:
	beats.append(time)
	anchors.append(pos)
	slopes.append(angle)

func before(m:Node)->void:
	local=m.timer-m.lead_in
	if local<0.:return
	while index+1<beats.size() and local>.5*(beats[index]+beats[index+1]):index+=1
	delta=local-beats[index]
	var dt:=maxf(.0,local-last_time) if last_time>=0. else .0
	last_time=local
	pulse=1.-smoothstep(.0,.116,absf(delta))
	var goal:Vector2=anchors[index]*Vector2(m.pieces.REF[m.plan.id])
	m.plan.focus=m.plan.focus.lerp(goal,clampf(dt*21.,.0,1.)) if dt>0. else goal

func skin(e:Dictionary,tex:Texture2D,m:Node)->Texture2D:
	if not body.original:body.start(e,tex,m.surface49(tex))
	return body.visible

func camera(m:Node)->void:
	if local<0.:return
	var eye:Camera3D=m.h.eye
	var release:=1.-smoothstep(m.plan.hit,m.plan.end,local)
	var recoil:=sin(clampf(delta+.016,.0,.13)*24.)*pulse
	var sweep:=side*(-1. if index%2 else 1.)
	var angle:=deg_to_rad(slopes[index])
	eye.rotation.z+=sweep*(.029*recoil+.024*sin(angle)*pulse)*release
	eye.h_offset+=.043*sweep*weight*pulse*release
	eye.v_offset+=.035*sin(angle)*pulse*release
	eye.fov+=(3.1*recoil-1.6*pulse)*weight*release
	if variant==I.PRESS:eye.v_offset+=.008*sin(local*107.)*pulse

func sound(m:Node,key:String)->void:
	history.append(key)
	m.fight.beep(key)

func flecks(m:Node,at:Vector3,v:Vector3,n:int,ink:Color)->void:
	var fx=m.fight.shot_fx
	for i in n:
		var p:Sprite3D=fx.sprite("ember",at,.006+.002*(i%3),ink)
		var spray:=v*(.76+float(i%4)*.64)+Vector3.UP*(.33+sin(i*4.3)*2.1)
		fx.transient(p,.113+.011*i,spray,-.6)

func tick(m:Node,e:Dictionary)->void:
	if local<0. or m.inflicted:return
	var c=m.fight
	var cam:Camera3D=m.h.eye
	if not wind and local>=.055:
		wind=true
		sound(m,"DBOPN" if variant==I.BLADE else ("sh48_wind" if variant==I.RIM else "sh48_raise"))
	while landed<beats.size() and (local+.00001>=beats[landed] or m.timer>=m.impact):
		var direction:Vector2=Vector2.RIGHT.rotated(deg_to_rad(slopes[landed]))
		var across:Vector3=(cam.global_basis.x*direction.x-Vector3.UP*direction.y)
		var at:Vector3=m.contact+cam.global_basis.z*.08
		var second:bool=rank>0 and (rank>=3 or landed%2==0)
		if landed+1<beats.size():at=m.bruise55(anchors[landed],2,.44+.5*float(landed+1)/beats.size())
		body.cut(slopes[landed],anchors[landed],beats.size()-landed,rank,m.plan.blood,second)
		body.release(m,e,weight)
		if frozen:
			sound(m,"FIRXPL")
			c.gear_fx.scatter(at,true,5,2.1)
		else:
			m.pieces.blood(at,across,m.plan.blood,5 if landed+1<beats.size() else 14,.72)
			if variant==I.BLADE:
				sound(m,"DBCLS" if landed%2==0 else "strike")
				flecks(m,at,across,4,Color(1.37,1.25,.84))
			else:
				sound(m,"sh48_cut" if landed or variant==I.RIM else "sh48_guard")
				flecks(m,at,across,8,Color(1.62,.76,.14))
				c.shot_fx.impact(at,across,true,true)
		m.h.flash_world.pulse(cam.global_position,-cam.global_basis.z,tint,6.2,.063)
		landed+=1

func draw(m:Node,rig:RefCounted,hit:Vector2)->void:
	var pose_time:float=m.chain58.pose10(m)-m.lead_in
	var pose_delta:float=pose_time-beats[index]
	var force:float=1.-smoothstep(.0,.116,absf(pose_delta))
	rig.clear()
	var size:Vector2=rig.a.get_viewport_rect().size
	var px:=size.y/800.
	rig.px=px
	rig.focal=hit.clamp(size*Vector2(.28,.225),size*Vector2(.69,.66))
	rig.pulse=force
	rig.shot_age=pose_time-m.plan.hit
	rig.tint=Color(preload("res://finish_book.gd").BLOOD[m.plan.blood][3])
	var entry:=1.-smoothstep(.0,.19,pose_time)
	var exit:=smoothstep(m.plan.hit+.036,m.plan.end-.003,pose_time)
	rig.out=entry+exit
	var span_time:=minf(.116,.5*(beats[1]-beats[0]))
	var q:=smoothstep(-span_time,span_time,pose_delta)
	var arc:=sin(PI*q)
	if variant==I.BLADE:
		# Arm stays on the right, with a continuous return through the next backswing.
		var reverse:float=1. if index%2==0 else -1.
		var theta:=wrapf(deg_to_rad(slopes[index]),-PI*.5,PI*.5)
		# Ease the wrist through each change of direction. Keep the blade on the
		# same arm and meet the preceding pose exactly at the turn.
		var turn:=theta
		var neighbour:=index+(1 if pose_delta>0. else -1)
		if neighbour>=0 and neighbour<beats.size():
			var blend:=smoothstep(.028,.5*absf(beats[neighbour]-beats[index]),absf(pose_delta))
			var prev:=wrapf(deg_to_rad(slopes[neighbour]),-PI*.5,PI*.5)
			turn=lerpf(theta,prev,.5*blend)
		var a:=turn*.74+.15*reverse*(2.*q-1.)
		var swing:=reverse*(q-.5)
		var travel:=Vector2(470.*swing,sin(turn)*325.*swing)
		var mount:=Vector2(185.,54.).rotated(a)
		var wrist:=mount+Vector2(36.,43.)+travel
		wrist.y+=42.*(1.-arc)
		rig.blade(-1.,a,1.-.33*entry,.98*reverse*arc,wrist,-.14+.24*swing)
		return
	var press:=variant==I.PRESS
	var inward:=smoothstep(.0,.235,pose_time)
	var lane:float=side*(-1. if index%2 else 1.)
	var u:=lane*(q-.5)
	var bias:Vector2=m.plan.focus/Vector2(m.pieces.REF[m.plan.id])-Vector2(.5,.5)
	var angle:=.0
	var offset:=Vector2.ZERO
	if press:
		# Drive the upper rim in, ratchet down and wrench outward.
		var grind:=clampf(pose_time/m.plan.hit,0.,1.)
		offset=Vector2(-164.+91.*arc+15.*sin(pose_time*125.),-132.+grind*218.+u*96.)
		angle=-.15+.22*grind+.034*sin(115.*pose_time)
		if style in [0,2]:offset.y+=72.*lane*arc
		if style in [1,3]:offset.x+=63.*sin(4.6*grind)
	else:
		# Rising, descending and side-sweeps each reverse on the next bite.
		offset=Vector2(-189.+151.*arc,48.+334.*u)
		angle=-.23+.6*u
		if style in [1,2]:offset+=Vector2(72.*u,67.*arc)
		if style in [2,3]:offset.y-=164.*u
	offset+=Vector2(113.,153.)*bias
	var target:Vector2=rig.focal+offset*px
	target.x=minf(target.x,size.x*.565)
	var span:float=clampf(698.+rank*20.+force*32.,674.,815.)
	var pivot:=Vector2(609.,183.) if press else Vector2(632.,217.)
	var unit:=span/724.
	var grip:=target+((GRIP-pivot)*unit*px).rotated(angle)
	# Both sides of the splice meet at the same wrist position, scale and tilt.
	var weight_in:=inward*(1.-exit)
	grip=low(size,px).lerp(grip,weight_in)
	grip.y+=exit*68.*px
	plate49(rig,size,grip,lerpf(-.128,angle,weight_in),lerpf(.73,unit,weight_in),pose_time,force)

const GRIP=Vector2(241.,415.)
func low(size:Vector2,px:float)->Vector2:
	return Vector2(98.*px,size.y+108.*px)

func plate49(rig:RefCounted,size:Vector2,grip:Vector2,angle:float,unit:float,t:float,bite:float)->void:
	if not rotor:
		rotor=ShaderMaterial.new()
		rotor.shader=ROTOR
		rotor.set_shader_parameter("hot",Color(Metal.WARM[Doom.zone]))
		rotor.set_shader_parameter("cold",Color(Metal.COLD[Doom.zone]))
	grip.x=minf(size.x*.46,grip.x)
	var face:TextureRect=rig.a
	rig.put(face,PLATE,GRIP,grip,unit,1.,angle)
	face.material=rotor
	rotor.set_shader_parameter("phase",t*(14. if variant==I.PRESS else 9.)+bite*.14)
	rotor.set_shader_parameter("bite",bite)

func wind_shield(m:Node,rig:RefCounted,hit:Vector2)->void:
	# Leave the saw attached throughout the opener. The free hand can reach,
	# hook or punch. On armoured beats the rim takes the impact instead.
	rig.clear()
	var o=m.opening
	if o.index<0:return
	var size:Vector2=rig.a.get_viewport_rect().size
	var px:=size.y/800.
	rig.px=px
	var duration:float=m.lead_in
	var t:float=m.timer
	var i:int=o.index
	var points:Array=o.TIMES[o.kind]
	var move:String=o.ACTION[o.kind][i]
	var a:float=.0 if i==0 else .5*(points[i-1]+points[i])
	var b:float=duration if i+1==points.size() else .5*(points[i+1]+points[i])
	var toward:=smoothstep(a,points[i],t)
	var leave:=smoothstep(points[i],b,t)
	var push:=toward-leave
	var drive:bool=move in ["b","x"]
	var accent:float=push if drive else 0.
	var rise:=sin(PI*t/duration)
	var aim:Vector2=(o.screen_at if o.screen_at!=Vector2.ZERO else hit).clamp(size*Vector2(.31,.24),size*Vector2(.69,.64))
	rig.pulse=o.recoil
	rig.focal=aim
	rig.out=pow(1.-push,2.)
	var tilt:float=-.128+.13*rise+(.14 if move=="x" else -.18)*accent
	var zoom:=.73+.104*rise+.16*accent
	var travel:=low(size,px)+Vector2(61.*rise,-121.*rise-18.*push)*px
	var target:=aim+((GRIP-Vector2(604.,190.))*px*zoom).rotated(tilt)
	plate49(rig,size,travel.lerp(target,accent),tilt,zoom,t-duration,accent)
	if drive:return
	var offset:=Vector2(277.-212.*push,232.-184.*push)
	if move=="g":
		offset.x+=84.*leave
		rig.put(rig.b,rig.grip,Vector2(199,28),aim+(offset+Vector2(0,rig.out*610.))*px,4.76+.25*leave,-1.,.18-.32*toward+.52*leave)
	else:
		if move=="j":offset.y+=138.*(1.-push)-40.*push
		rig.fist(rig.b,-1.,offset,.25-.41*toward,4.99+.27*push)
