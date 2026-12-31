extends "res://glory49/action.gd"
## IDs come from Combat.current_slot(). These are theatrical effects only.
## Neither fire(), direct_hit(), damage(), nor any inventory setter is used here.
const COLOR=[Color("ffb14f"),Color("ffdd92"),Color("53cbff"),Color("ff5f21"),Color("ffa864"),Color("80ff52"),Color("ff8546")]
const TOKEN=["pump","rake","conduit","fuse","breach","nova","bolt"]
const FLASH=["shot","cannon","arc","rocket","DSHTGN","pulse","lance"]
const OPEN=["SGCOCK","WPNUP","WPNUP","WPNUP","DBCLS","BFG","blade_charge"]
# Approach and track landmarks. The terminal target is specified independently
# for each of the 196 match-ups in CAST. The path steers the muzzle and camera.
#             pump      rotary     plasma     fuse   twin   tendrils   rail
const TRACK={
"TROO":["s","clh","sh","c","l","sch","h"],
"POSS":["c","lch","cs","l","c","sch","s"],
"SPOS":["h","sch","ls","c","s","clh","l"],
"CPOS":["s","hscs","sc","s","h","slc","s"],
"GRGL":["h","scl","hs","s","l","shl","c"],
"SKUL":["l","slh","ch","h","c","lcs","h"],
"DRON":["c","shs","lh","c","s","hsl","l"],
"MEZB":["l","lsh","sc","h","l","hcs","c"],
"SARG":["h","slcs","lc","l","h","clsh","l"],
"HEAD":["h","lshl","ch","c","l","shlc","h"],
"SKEL":["s","lchc","sh","s","c","hlsc","l"],
"FATT":["l","schs","lc","c","l","shcl","s"],
"BSPI":["s","lslc","ch","l","c","lshc","h"],
"BOS2":["l","cshs","ls","h","s","hcls","c"],
"PAIN":["s","slhl","hc","l","c","lchs","s"],
"PROW":["h","hslh","cs","s","h","scsl","l"],
"WHIP":["c","lhsl","lc","c","s","slhc","h"],
"CANT":["s","slhs","sh","l","c","shcs","s"],
"IRON":["sc","lscsh","csl","h","s","hlscl","l"],
"CYMA":["ls","lschs","sch","s","c","chslc","s"],
"HUNT":["ls","lschc","lsh","l","h","lshch","l"],
"WARD":["hs","shlch","hsc","h","s","shcls","c"],
"VILE":["ch","slchs","lch","s","h","hlcsh","s"],
"VIGI":["sc","chslh","scs","c","l","shlsc","h"],
"CYBR":["ls","lcsclsh","slch","s","l","lschscl","s"],
"SPID":["sh","slcsllh","hslc","l","h","hlscshc","c"],
"BOSS":["hc","hlshcsh","hcls","h","c","chslhcl","l"],
"REGN":["sh","shclhcs","shch","c","h","schslch","s"]
}
var gun:=-1
var rotary9:=false
var shot_age:=9.
var staged_count:=0
var shot_number:=0
var driving:=false
var pose_id:=""
var main_track:=""
var last_flash:=-2.
var aim_tag:=""
var release_count:=0

func setup(p:Dictionary,e:Dictionary)->void:
	body.staged=true
	variant=p.variant
	rotary9=p.gear49==7
	gun=1 if rotary9 else p.gear49
	rank=p.rank49
	var row:Array=I.CAST[p.id]
	side=row[13]
	frozen=e.frozen>0.
	style=posmod(row[2]+row[7]+gun+int(row[9][0]),4)
	main_track=TRACK[e.key][gun]
	aim_tag=row[12][gun]
	var path:=main_track+aim_tag
	# Impact beats for these weapons have different meanings. A rocket has
	# a separate launch and detonation. The ballista lodges before releasing.
	var beat:float=[.214,.224,.245,.31,.248,.322,.34][gun]+style*.013
	for j in path.length():
		var aim:=I.point(e.key,path[j],e.loss)
		if gun==1 or gun==5:
			aim.x+=.025*sin(2.4*j)*side
		var deg:float=row[9][j%row[9].size()]
		match gun:
			0:deg=22.*side if j==0 else -39.*side
			1:deg=side*(11.+deg*.48)+j*7.
			2:deg=deg*.45+side*j*27.
			3:deg=side*(46.+style*9.)
			4:deg=side*(35. if j==0 else -54.)
			5:deg=j*57.+deg*.43
			6:deg=(72.-style*8.)*side
		if Vector2(0.,1.).rotated(deg_to_rad(deg)).dot(aim-Vector2(.5,.49))>0.:deg+=180.
		add(beat,aim,deg)
		var cadence:float=.121 if gun==1 and not rotary9 else [.212,.076,.124,.224,.151,.078,.152][gun]
		beat+=cadence*(1.+.042*style+.06*rank)
	p.act=TOKEN[gun]
	p.sign=side
	p.hit=beats[-1]
	p.end=p.hit+[.365,.254,.306,.345,.328,.396,.311][gun]+.024*rank
	weight=[1.11,.86,.84,1.44,1.35,1.31,1.04][gun]
	tint=Color("89f9ff") if frozen else COLOR[gun]

# Prepare the fracture across the approach instead of allocating every section
# in the frame that also carries the flash and launches the debris.
func prepare_next(m:Node)->void:
	if not body.original:return
	var count:int=[2,2,2,3,3,3,2][gun]+rank
	if staged_count>=count:return
	var i:=staged_count
	var j:=posmod(beats.size()-1+i,beats.size())
	var deg:float=slopes[j]+i*[48.,21.,-33.,62.,-51.,74.,6.][gun]
	body.cut(deg,anchors[j],count-i,rank,m.plan.blood,rank>=3 or (rank>0 and i==0))
	staged_count+=1

func camera(m:Node)->void:
	super.camera(m)
	if local<0.:return
	var cam:Camera3D=m.h.eye
	var t:=clampf(local/m.plan.hit,0.,1.)
	var out:=1.-smoothstep(m.plan.hit,m.plan.end,local)
	var recoil:=sin(PI*clampf((local-last_flash)/.158,0.,1.))*out
	match gun:
		0:cam.rotation.x+=.048*recoil-.035*sin(t*PI)
		1:
			cam.rotation.z+=.013*sin(75.*local)*out
			cam.h_offset+=side*.074*sin(TAU*t)*out
		2:
			cam.fov-=7.*sin(t*PI)
			cam.v_offset+=.019*sin(local*28.)*out
		3:
			cam.fov+=out*8.*smoothstep(beats[0],beats[-1],local)
			cam.rotation.z-=.054*side*recoil
		4:cam.rotation.x+=.072*recoil-.062*sin(t*PI)
		5:cam.fov-=10.*sin(PI*t)*out
		6:
			cam.h_offset+=.09*side*sin(t*PI)
			cam.fov-=10.*sin(PI*t)*sin(PI*t)

func tick(m:Node,e:Dictionary)->void:
	if local<0. or m.inflicted:return
	var c=m.fight
	var cam:Camera3D=m.h.eye
	if not wind and local>.052:
		wind=true
		sound(m,OPEN[gun])
	var at:Vector3=m.contact+cam.global_basis.z*.135
	if gun in [2,5,6] and not driving and local>=beats[0]*.63:
		driving=true
		c.shot_fx.anim("PLSE" if gun==2 else ("BFE1" if gun==5 else "APBX"),"ABC",at,.009,.123)
		m.h.flash_world.pulse(cam.global_position,-cam.global_basis.z,tint,3.8,.092)
	while landed<beats.size() and (local+.00001>=beats[landed] or m.timer>=m.impact):
		var last:=landed==beats.size()-1
		if not last:at=m.bruise55(anchors[landed],3 if gun in [3,5] else 1,.44+.5*float(landed+1)/beats.size())
		var across:Vector3=cam.global_basis.x*side*(1. if landed%2==0 else -1.)
		var shot:bool=[last,true,true,not last,last,landed==0,not last][gun]
		if shot:
			sound(m,"PISTOL" if rotary9 else FLASH[gun])
			shot_number+=1
			last_flash=beats[landed]
		match gun:
			0:
				if not last:
					sound(m,"strike")
					c.shot_fx.impact(at,across,true,false)
				else:
					flecks(m,at,Vector3.UP,8,tint)
					c.shot_fx.impact(at,across,true,true)
			1:
				c.shot_fx.impact(at,across,false,false)
				flecks(m,at,across,3,tint)
			2:
				c.shot_fx.anim("PLSE","ABCDE",at,.026 if last else .014,.21)
				flecks(m,at,across,5,tint)
				if last:sound(m,"FIRXPL")
			3:
				if not last:
					var slug:Sprite3D=c.shot_fx.sprite("fireball",at+cam.global_basis.z*.67,.016)
					c.shot_fx.transient(slug,.087,-cam.global_basis.z*7.7,.03)
					flecks(m,at,across,6,tint)
				else:
					sound(m,"boom")
					c.shot_fx.anim("MISL","BCD",at,.031,.25)
			4:
				if not last:
					sound(m,"strike")
					c.shot_fx.impact(at,Vector3.UP,false,false)
				else:
					for side49 in [-1.,1.]:
						flecks(m,at+across*.146*side49,across*side49,7,tint)
			5:
				if last:
					sound(m,"RXPLOD")
					c.shot_fx.anim("BFE1","ABCDEF",at,.037,.39)
				else:
					var dot:Sprite3D=c.shot_fx.sprite("ember",at,.019,tint*1.52)
					c.shot_fx.transient(dot,.144,across*.21,.48)
					flecks(m,at,-across,4,tint)
			6:
				if not last:
					c.shot_fx.anim("APBX","ABCDE",at,.022,.21)
					flecks(m,at,cam.global_basis.z,6,tint)
				else:
					sound(m,"blade_fire")
					flecks(m,at,across,7,tint)
		# No world grenade, projectile, ammo or weakpoint consequence.
		if frozen:c.gear_fx.scatter(at,true,3,2.)
		else:m.pieces.blood(at,across,m.plan.blood,13 if last else 4,.82)
		m.h.flash_world.pulse(cam.global_position,-cam.global_basis.z,tint,9. if last else 4.7,.059)
		if last:
			# Shotguns spread, detonation blooms, energy and lance exit in
			# different planes. The remaining core is emitted exactly once.
			for pending in range(staged_count,[2,2,2,3,3,3,2][gun]+rank):
				prepare_next(m)
			body.release(m,e,weight)
			release_count+=1
		landed+=1
	shot_age=local-last_flash

# Doom frame offsets are relative to the same muzzle, including flash frames.
func plate(rig:RefCounted,gun_key:String,flash:String,pivot:Vector2,at:Vector2,scale_px:float,angle:float)->void:
	pose_id=gun_key
	rig.put(rig.a,Doom.gfx(gun_key),pivot,at,scale_px,1.,angle)
	if not flash.is_empty():
		var offset:Vector2=Doom.lib.offsets[gun_key]-Doom.lib.offsets[flash]
		rig.put(rig.b,Doom.gfx(flash),pivot-offset,at,scale_px,1.,angle)
		rig.b.modulate=Color(1.34,1.22,1.03)

func draw(m:Node,rig:RefCounted,hit:Vector2)->void:
	var pose_time:float=m.chain58.pose10(m)-m.lead_in
	rig.clear()
	var size:Vector2=rig.a.get_viewport_rect().size
	var px:=size.y/800.
	rig.px=px
	var centre:=size*.5
	var at:=hit.clamp(size*Vector2(.32,.33),size*Vector2(.68,.65))
	var t:=clampf(pose_time/m.plan.hit,0.,1.)
	var entry:=1.-smoothstep(.0,.215,pose_time)
	var exit:=smoothstep(m.plan.hit+.092,m.plan.end,pose_time)
	var drop:=entry+exit
	var age:=pose_time-last_flash
	var kick:=sin(clampf(age/.176,.0,1.)*PI)
	var glow:=1.-smoothstep(.0,.11,age)
	rig.shot_age=age
	rig.pulse=glow
	rig.out=drop
	rig.focal=at
	# Lower edge remains outside the viewport, including the first frame after recoil.
	at.y=maxf(at.y,size.y*.49)
	var p:=at+Vector2(0.,drop*588.)*px
	var lateral:=side*(1.-t)
	match gun:
		0:
			var butt:=1.-smoothstep(.0,.118,absf(pose_time-beats[0]))
			var tilt:=lateral*-.31+butt*.21*side
			var tip:=p+Vector2(185.*lateral-63.*side*butt,73.-74.*butt+108.*kick)*px
			plate(rig,"SHTGA0",("SHTFA0" if age<.045 else "SHTFB0") if age<.09 else "",Vector2(39.,1.),tip,7.53,tilt)
			if shot_number>0 and age>.14:
				var pull:=smoothstep(.14,.28,age)
				plate(rig,"SHTGB0","",Vector2(58.,2.),tip+Vector2(-87.*pull,126.-227.*pull)*px,5.7,-.093*pull)
		1:
			var flip:=shot_number%2
			var sweep:=side*sin(TAU*t+style*.47)*(.52 if not rotary9 else 1.)
			var tip:=p+Vector2(72.*sweep,63.+kick*(57. if rotary9 else 82.)+(5.*sin(pose_time*132.) if rotary9 else 0.))*px
			if not rotary9:
				var hc=m.fight.arms.cannon9
				pose_id="HC9"
				rig.put(rig.a,m.fight.arms.heavy_plate(1 if age<.058 else 0,0),hc.TIP,tip,6.45,1.,.12*sweep)
				if age<.061:rig.put(rig.b,hc.flash(int(age*30.),0),Vector2(27.5,34.5),tip,6.45,1.,.12*sweep)
				return
			plate(rig,"CHGGB0" if flip else "CHGGA0",("CHGFA0" if flip else "CHGFB0") if age<.057 else "",Vector2(56.,0.),tip,5.42,.133*sweep)
		2:
			var orbit:=Vector2(cos(t*TAU),sin(t*TAU))*(52.-28.*t)
			var tip:=p+(orbit+Vector2(lateral*116.,88.+kick*68.))*px
			plate(rig,"PLSGA0",("PLSFA0" if shot_number%2 else "PLSFB0") if age<.09 else "",Vector2(37.,0.),tip,6.42,.175*lateral)
			rig.a.modulate=Color(1.,1.+.39*t,1.+.53*t)
		3:
			var pull:=smoothstep(.0,.249,age) if shot_number>0 else 0.
			var tip:=p+Vector2(lateral*97.-side*pull*166.,37.+kick*66.+pull*127.)*px
			plate(rig,"MISGB0" if age<.24 else "MISGA0",("MISF"+"ABCD"[mini(3,int(age/.056))]+"0") if age<.22 else "",Vector2(48.,0.),tip,6.2-.81*pull,side*(.14-.41*pull))
		4:
			# Reuse the approved two-barrel sight and animation.
			var raise:=smoothstep(.0,beats[0],pose_time)
			rig.focal.y+=44.*px
			rig.muzzle(side,raise,159.*(1.-raise)+34.*sin(PI*t))
			pose_id="SHT2A0"
			if pose_time<beats[-1]-.02:
				var pinch:=1.-smoothstep(.0,.153,absf(pose_time-beats[0]))
				rig.fist(rig.b,side,Vector2(-side*(369.-227.*pinch),324.-290.*pinch),-.31+.46*pinch,4.52)
		5:
			var power:=smoothstep(.02,beats[0],pose_time)
			var tip:=p.lerp(centre+Vector2(0.,588.*drop)*px,.68)+Vector2(0.,84.+114.*kick)*px
			var frame:="BFGGA0" if power<.46 or age>.33 else "BFGGC0"
			if pose_time<beats[0] and power>=.46:frame="BFGGB0"
			plate(rig,frame,("BFGFA0" if age<.091 else "BFGFB0") if age<.238 else "",Vector2(82.,0.),tip,4.94+.28*power,.044*sin(TAU*t))
			rig.a.modulate=Color(1.,1.+power*.52,1.)
		6:
			var string:=smoothstep(.0,beats[0],pose_time)
			var bow=m.fight.arms.ballista
			var frame:=clampi(floori(4.*string),0,4)
			if shot_number>0:frame=5 if age<.06 else (6 if age<.156 else 7)
			pose_id="ballista"+str(frame)
			var tip:=p+Vector2(lateral*-99.,66.+kick*74.)*px
			var angle:float=side*(.24*(1.-string)-.053*kick)
			rig.put(rig.a,bow.frame(frame),Vector2(107.,3.),tip,5.22,1.,angle)
			if age<.119:rig.put(rig.b,bow.sparks[mini(2,int(age*25.))],Vector2(65.,25.),tip,4.7,1.,angle)

