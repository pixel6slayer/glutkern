extends RefCounted
## Contact choreography. Every beat has its own action, target and instant.
## No attack is sent to combat. Only Motion's terminal strike commits a kill.
const I=preload("res://glory49/book.gd")
# p punch, j rising hook, g catch and wrench, x tear a charge apart, b metal blow.
# boss families are distinct, including their rhythm and hand order.
const TYPES={"IRON":2,"CYMA":3,"HUNT":4,"WARD":5,"VILE":6,"VIGI":7,"BOSS":8,"CYBR":9,"SPID":10,"REGN":11}
const TIMES=[[],[.194],[.19,.47],[.202,.488,.83],[.209,.556,.90],[.17,.392,.659,.94],[.238,.57,.97],[.199,.483,.744,1.04],[.196,.465,.705,.99,1.301],[.205,.564,.823,1.15,1.442],[.24,.518,.812,1.08,1.413],[.213,.502,.832,1.157,1.504],[.16,.437],[.18,.426],[.198,.466],[.158,.382],[.187,.435]]
const ACTION=["","p","bg","gbj","gbg","ppgj","xpg","bgxp","gpjpj","gbpbj","bgbgx","xpgjx","gj","bg","bj","pg","xp"]
const TARGET=["","c","sh","ssc","lcs","schh","chc","schc","shclh","slcsh","lshsc","schlc","sh","lc","sc","ch","hc"]
const LENGTH=[0.,.36,.68,1.025,1.081,1.125,1.167,1.24,1.50,1.632,1.62,1.72,.617,.594,.643,.554,.611]
var kind:=0
var length:=0.
var landed:=0
var recoil:=0.
var sign46:=1.
var shift:=0.
var screen_at:=Vector2.ZERO
var index:=-1
var frozen:=false
var key:=""
var loss:=0

func setup(e:Dictionary,side:float,quick:=false)->void:
	key=e.key
	loss=e.loss
	frozen=e.frozen>0.
	kind=TYPES.get(key,1 if I.CAST[key][0]>0 else 0)
	if quick:kind=12+I.DUAL.find(key)
	length=LENGTH[kind]
	sign46=side*I.CAST[key][13]

func tick(m:Node)->void:
	if not kind:return
	if m.timer>length+.08 and landed==TIMES[kind].size():
		shift=0.
		recoil=0.
		return
	var beats:Array=TIMES[kind]
	var t:float=m.timer
	var e:Dictionary=m.h.enemies[m.target]
	var cam:Camera3D=m.h.eye
	var right:Vector3=m.h.player.global_basis.x
	index=0
	while index+1<beats.size() and t>(beats[index]+beats[index+1])*.5:index+=1
	var tag:String=TARGET[kind][index]
	var anchor:=I.point(key,tag,loss)
	var aim:Vector3=m.point+Vector3.UP*e.size*(1.9-1.74*anchor.y)+right*(anchor.x-.5)*e.size*1.35
	if not cam.is_position_behind(aim):screen_at=cam.unproject_position(aim)
	while landed<beats.size() and t>=beats[landed]:
		var move:String=ACTION[kind][landed]
		var side:=sign46*(1. if landed%2==0 else -1.)
		var dir:=right*side
		var c=m.fight
		aim=m.bruise55(I.point(key,TARGET[kind][landed],loss),2 if move in ["x","g"] else 1,.33+.5*float(landed+1)/beats.size())
		var tint:=Color("ff9856")
		if frozen:
			tint=Color("74dbff")
			c.beep("FIRXPL")
			c.gear_fx.scatter(aim,true,4,1.9)
		elif move=="x":
			tint=Color("76daff")
			c.beep("arc")
			c.shot_fx.anim("PLSE","ABCDE",aim,.019,.19)
		elif move in ["b","g"]:
			c.beep("DBCLS" if move=="b" else "strike")
			c.shot_fx.impact(aim,dir,true,true)
			for i in 6:
				var p:Sprite3D=c.shot_fx.sprite("ember",aim,.011,Color(1.3,.91,.4))
				c.shot_fx.transient(p,.23,dir*(i*.38+.5)+Vector3.UP*(1.9*sin(i*2.7)),.72)
		else:
			c.beep("strike")
			m.pieces.blood(aim,Vector3.UP if move=="j" else dir,m.plan.blood,7,.82)
		m.h.flash_world.pulse(cam.global_position,-cam.global_basis.z,tint,6.,.067)
		landed+=1
	recoil=0.
	if landed>0:
		var delta:float=t-beats[landed-1]
		recoil=(1.-smoothstep(.0,.163,delta))*sin(minf(delta*29.,PI))
		shift=sign46*recoil*(-1. if landed%2==0 else 1.)
	if t<length:
		var f:=sin(t/length*PI)
		cam.rotation.z+=.039*shift
		cam.v_offset-=.041*recoil
		cam.fov+=4.4*recoil-5.8*f
		cam.h_offset+=sign46*f*(.085 if kind%2 else -.09)
		cam.rotation.x+=f*(.36-anchor.y)*.094

func hands(rig:RefCounted,t:float,hit:Vector2)->void:
	rig.clear()
	if index<0:return
	var size:Vector2=rig.a.get_viewport_rect().size
	rig.px=size.y/800.
	rig.focal=(screen_at if screen_at!=Vector2.ZERO else hit).clamp(size*Vector2(.23,.18),size*Vector2(.77,.74))
	rig.pulse=recoil
	var beats:Array=TIMES[kind]
	
	var side:=sign46*(1. if index%2==0 else -1.)
	var action:String=ACTION[kind][index]
	var start:float=0. if index==0 else .5*(beats[index-1]+beats[index])
	var end:float=length if index+1==beats.size() else .5*(beats[index+1]+beats[index])
	var enter:=smoothstep(start,beats[index],t)
	var leave:=smoothstep(beats[index],end,t)
	var strike:=enter-leave
	rig.out=pow(1.-strike,2.1)*.86
	match action:
		"g":
			rig.grasp(side,Vector2(-side*(222.-195.*enter+264.*leave),221.-192.*enter+148.*leave),-.18+.32*enter-.52*leave,4.76+.31*leave)
			rig.fist(rig.b,-side,Vector2(side*(270.-137.*strike),262.-122.*strike),.1,4.48)
		"x":
			for j in 2:
				var s:=side if j==0 else -side
				var obj:TextureRect=rig.a if j==0 else rig.b
				rig.fist(obj,s,Vector2(-s*(293.-199.*strike),227.-184.*strike),-.26+.51*strike,4.62)
				obj.modulate=Color.WHITE.lerp(Color(.38,1.31,1.55),strike)
		"j":
			rig.fist(rig.a,side,Vector2(-side*(231.-210.*strike),389.-383.*enter-98.*leave),-.47+.43*enter,5.25)
		"b":
			rig.fist(rig.a,side,Vector2(-side*(320.-287.*enter),-111.+154.*enter+244.*leave),.48-.58*enter,5.19)
		_:
			rig.fist(rig.a,side,Vector2(-side*(311.-295.*strike),213.-187.*strike),.28-.37*strike,4.99+.29*strike)

