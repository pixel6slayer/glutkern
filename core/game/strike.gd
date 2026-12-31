extends RefCounted
## Screen-space melee rig. The fist and shotgun are IWAD frames, the segmented
## wrist guard and blade are drawn once on their own integer pixel grids.
var steel49:Material
var a:TextureRect
var b:TextureRect
var knife:TextureRect
var echo:TextureRect
var edge:TextureRect
var grip_cuff:TextureRect
var cuff_tex:Texture2D
var forearm:Texture2D
var grip:Texture2D
var steel:Texture2D
var px:=1.
var centre:=Vector2.ZERO
var focal:=Vector2.ZERO
var tint:=Color.WHITE
var out:=0.
var pulse:=0.
var blood:Dictionary={}
var pad:=76
var shot_age:=0.
var rig:Node
const BOOK=preload("res://finish_book.gd")
const ALLOY=["0d0e13","1c1e24","282c34","353942","474e55","5b6266","747b7c","909796","b7c2be","f1efdf"]
func setup(moves:Node)->void:
	rig=moves
	a=rig.gloves
	b=rig.other
	var root:=a.get_parent()
	grip_cuff=a.duplicate()
	root.add_child(grip_cuff)
	knife=a.duplicate()
	root.add_child(knife)
	knife.hide()
	echo=knife.duplicate()
	root.add_child(echo)
	root.move_child(echo,a.get_index())
	edge=knife.duplicate()
	root.add_child(edge)
	for s:TextureRect in [a,b,knife,echo,edge,grip_cuff]:
		s.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		s.stretch_mode=TextureRect.STRETCH_SCALE
		s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		if s==a or s==b or s==knife or s==grip_cuff:
			s.material=ShaderMaterial.new()
			s.material.shader=preload("res://bluedsteel.gdshader")
	steel49=a.material
	forearm=sleeve()
	grip=gripping_hand()
	steel=forge()
	cuff_tex=cuff()
	for group:String in BOOK.BLOOD:blood[group]=specks(BOOK.BLOOD[group])
	clear()

func clear()->void:
	if steel49:a.material=steel49
	for s:TextureRect in [a,b,knife,echo,edge,grip_cuff]:
		s.visible=false
		s.rotation=0.
		s.modulate=Color.WHITE
		s.pivot_offset=Vector2.ZERO
		s.flip_h=false

func sleeve()->Texture2D:
	var im:Image=Doom.lib.patch("PUNGD0")
	var w:=im.get_width()
	var height:=im.get_height()
	var dest:=Image.create_empty(w+pad,height+68,false,Image.FORMAT_RGBA8)
	dest.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(pad,0))
	# Continue the vanishing line of the photographed arm below its old crop.
	for y in range(height-39,height+68):
		var mid:=int(pad+w*.258-(y-height)*1.12)
		for x in range(maxi(0,mid-57),mini(dest.get_width(),mid+58)):
			var dx:float=x-mid
			var z:=float(y-height)-.45*dx
			var radial:float=absf(dx)/clampf(42.+.1*z,38.,56.)
			if radial>1. or z< -21.:continue
			var dot:=posmod(y*x+x*7+y*153,37)
			var rim:=minf(1.,radial)
			var tier:=clampi(int(1.7+(1.-rim)*3.5+1.6*sin(dx*.11)+(.55 if dot<10 else 0.)),1,7)
			if z< -17. or (z> -13. and z< -9.) or radial>.945:tier=0
			if (z> -17. and z< -16.) or (z> -9. and z< -8.) or (z>17. and z<19.):tier=8 if radial<.72 else 4
			if (z>6. and z<11.) or (z>21. and z<23.):tier=1
			if absf(dx)<20. and z> -8. and z<17.:
				if absf(dx)>18. or absf(dx)<3.:tier=1
				else:tier=clampi(tier-1,2,6)
			var col:=Color(ALLOY[tier])
			if dx> -14. and dx< -5. and z> -4. and z<14.:
				col=Color("421612")
				if posmod(floori(z+4),6)<3:col=Color("ffba61") if dx< -10. else Color("ea4819")
			if absf(absf(dx)-29.)<2. and absf(z+3.)<1.6:col=Color("b8ad89") if z< -3. else Color("221f1c")
			dest.set_pixel(x,y,col)
	return ImageTexture.create_from_image(dest)

func gripping_hand()->Texture2D:
	# SHT2E0 is the curled hand loading a shell. Cut at the glove seam, remove
	# the red cartridge and join the existing fist arm behind the wrist.
	var glove:Image=Doom.lib.patch("SHT2E0").duplicate()
	glove.resize(201,63,Image.INTERPOLATE_NEAREST)
	var base:=forearm.get_image()
	var hand:=Image.create_empty(base.get_width(),base.get_height(),false,Image.FORMAT_RGBA8)
	for y in range(0,base.get_height()):
		for x in range(0,base.get_width()):
			if x<168 and y>=33 and (y>60 or x<144+.55*(y-33)):
				hand.set_pixel(x,y,base.get_pixel(x,y))
	for y in 63:
		for x in 96:
			var col:=glove.get_pixel(x,y)
			if col.a<.5 or (x>=82 and col.r>.25 and col.g<.10 and col.b<.10):continue
			if x>91 and y>35:continue
			var gx:=x+118
			var gy:=y+4
			var midline:=int(pad+147*.258-(gy-76)*1.12)
			var radial:=float(gx-midline)
			if gy-76.-radial*.45< -21.:hand.set_pixel(gx,gy,col)
	return ImageTexture.create_from_image(hand)

func grasp(side:float,offset:Vector2,twist:float,extent:float)->Vector2:
	var target:=focal+offset*px
	target.y+=out*px*615.
	put(a,grip,Vector2(199,28),target,extent,side,side*twist)
	return target

func cuff()->Texture2D:
	var im:=Image.create_empty(46,45,false,Image.FORMAT_RGBA8)
	for y in 45:
		for x in 46:
			var u:=x-22
			if absf(u)>21.-.17*y or (y>37 and absf(u)>43-y*.74):continue
			var groove:=posmod(x,10)
			var tone:=clampi(5-int(absf(u)*.21)+int(sin(x*.35)*2.),1,7)
			if groove<2:tone=1
			if y<2 or y>42 or y in [10,33,35]:tone=0
			if y in [2,11,34]:tone=7
			if y>11 and y<33 and absf(u)<12.:tone=2 if absf(u)<10. else 6
			var col:=Color(ALLOY[tone])
			if y>=16 and y<=28 and absf(u)<7. and y%5<3:col=Color("f7651b") if u>0 else Color("ffaa54")
			im.set_pixel(x,y,col)
	return ImageTexture.create_from_image(im)

func forge()->Texture2D:
	var im:=Image.create_empty(139,28,false,Image.FORMAT_RGBA8)
	for x in 139:
		var y0:=5+maxi(0,roundi((x-98)*.19))
		var y1:=24-maxi(0,roundi((x-79)*.21))
		if x<12:y0=1;y1=27
		elif x<29:y0=3;y1=25
		elif x>43 and x<88:y0+=maxi(0,4-posmod(x-43,9))
		for y in range(y0,y1):
			var n:=posmod(x*17+y*5+x*y,43)
			var ridge:=14+roundi((x-60)*-.018)
			var tone:=4+int(n<12)
			if y<ridge:tone=2+int(n<8)
			if y==ridge:tone=8
			if y>=y1-4:tone=6+int(n<19)
			if y==y1-1:tone=9
			if y==y0:tone=7
			if x<29:
				tone=3+int(n<12)
				if x<12:tone=1+int(n<29)
				if x in [3,9,13,16,24,27]:tone=7
				if y in [6,21]:tone=0
			var color:=Color(ALLOY[tone])
			if y==y1-2 and x>=29:color=Color("9eeafa")
			if y>ridge-5 and y<ridge-2 and x>29 and x<98 and posmod(x,16)!=2:color=Color("ff7026") if y==ridge-4 else Color("a6230e")
			if x>29 and (x+y)%34==0:color=color.lightened(.13)
			im.set_pixel(x,y,color)
	return ImageTexture.create_from_image(im)

func specks(colors:Array)->Texture2D:
	var im:=Image.create_empty(320,200,false,Image.FORMAT_RGBA8)
	var gen:=RandomNumberGenerator.new()
	gen.seed=551
	for i in 235:
		var x:=int(78.*pow(gen.randf(),1.72))
		if i%2==0:x=319-x
		var y:=gen.randi_range(0,199)
		var radius:=gen.randf_range(.43,1.42) if i%10 else gen.randf_range(1.4,4.4)
		for xx in range(maxi(0,x-6),mini(320,x+7)):
			for yy in range(maxi(0,y-6),mini(200,y+9)):
				var r:=Vector2(xx-x,(yy-y)*.84).length()/radius
				if r<.99+gen.randf_range(-.24,.15):im.set_pixel(xx,yy,Color(colors[3 if r<.64 and xx<x else (0 if r>.81 else 1)]))
	return ImageTexture.create_from_image(im)

func put(s:TextureRect,t:Texture2D,pivot:Vector2,at:Vector2,scale:float,dir:float,angle:float)->void:
	s.texture=t
	s.visible=true
	s.flip_h=dir<0.
	var anchor:=Vector2(t.get_width()-pivot.x,pivot.y) if dir<0. else pivot
	s.size=(t.get_size()*scale*px).round()
	s.pivot_offset=(anchor*scale*px).round()
	s.position=(at-s.pivot_offset).round()
	s.rotation=angle
	if s.material:
		s.material.set_shader_parameter("hot",Color(preload("res://exposure.gd").WARM[Doom.zone]))
		s.material.set_shader_parameter("cold",Color(preload("res://exposure.gd").COLD[Doom.zone]))
		s.material.set_shader_parameter("pulse",pulse)

func fist(s:TextureRect,side:float,d:Vector2,wrist:float=0.,scale:float=5.1)->Vector2:
	var target:=focal+d*px
	target.y+=out*px*615.
	put(s,forearm,Vector2(pad+125,19),target,scale,side,wrist*side)
	return target

func blade(side:float,theta:float,reach:float,swing:float,where:Vector2,wrist:float)->void:
	var at:=fist(a,side,where,wrist,5.25)
	var axis:=Vector2(side,0.).rotated(theta)
	var mount:=at+Vector2(-side*134.,-36.).rotated(wrist*side)*px
	put(grip_cuff,cuff_tex,Vector2(24,19),mount+Vector2(-side*55.,104.).rotated(wrist*side)*px,4.52,side,side*(wrist+.47))
	var unit:=4.3*reach
	var p:=mount-axis*26.*px
	if reach<.05:return
	put(knife,steel,Vector2(7,14),p,unit,side,theta)
	if pulse>.04:
		knife.modulate=Color(1.+pulse*.36,1.+pulse*.22,1.+pulse*.06)
	if absf(swing)>.12:
		put(echo,steel,Vector2(7,14),p+Vector2(-side,1.)*px*18.,unit,side,theta+swing*.19)
		echo.modulate=Color(.5,1.3,1.6,.24*absf(swing))
	if shot_age>0.:
		knife.modulate=Color.WHITE.lerp(tint,.21)

func muzzle(dir:float,advance:float,drop:float)->void:
	var k:="SHT2A0"
	var flash:="SHT2J0"
	var kick:=sin(clampf(shot_age/.17,0.,1.)*PI)
	var at:=focal+Vector2((1.-advance)*dir*221.,28.+drop+kick*108.+out*597.)*px
	var rot:=dir*((1.-advance)*.38+kick*.15-.043)
	var unit:=6.3+advance*.95+kick*.76
	put(a,Doom.gfx(k),Vector2(29,0),at,unit,1.,rot)
	if shot_age>=0. and shot_age<.084:
		var offset:Vector2=Doom.lib.offsets[k]-Doom.lib.offsets[flash]
		put(b,Doom.gfx(flash),Vector2(29,0)-offset,at,unit,1.,rot)

func paint(plan:Dictionary,t:float,hit_at:Vector2)->void:
	var viewport:=a.get_viewport_rect().size
	px=viewport.y/800.
	centre=viewport*.5
	focal=hit_at.clamp(viewport*Vector2(.23,.18),viewport*Vector2(.77,.74))
	var side:float=plan.sign
	var m:float=plan.hit
	shot_age=t-m
	var u:=clampf(t/m,0.,1.)
	var enter:=1.-smoothstep(.0,.155,t)
	var strike:=smoothstep(.52,1.,u)
	var backswing:=smoothstep(.04,.51,u)
	var after:=smoothstep(.0,.16,shot_age)
	var drive:=strike*(1.-after)
	var snap:=1.-smoothstep(.0,.095,absf(shot_age))
	var prep:=smoothstep(.0,.16,t)
	out=smoothstep(.106,float(plan.end)-m-.008,shot_age)
	tint=Color(BOOK.BLOOD[plan.blood][3])
	pulse=(1.-smoothstep(.0,.117,shot_age)) if shot_age>=0. else 0.
	for s:TextureRect in [a,b,echo,edge,knife,grip_cuff]:
		s.hide()
		s.modulate=Color.WHITE
	if shot_age>0. and not plan.get("ice49",false):
		edge.texture=blood[plan.blood]
		edge.position=Vector2(0,px*(shot_age*21.-6.))
		edge.size=viewport
		edge.flip_h=side<0.
		edge.modulate=Color(1.,1.,1.,.89*(1.-out))
		edge.show()
	var guard:=Vector2(side*(238.+enter*135.),233.+enter*359.)
	var grab:=smoothstep(.05,.46,u)
	var recoil:float=1.-smoothstep(.0,.133,absf(t-m*.49))
	var push:=enter*402.
	match plan.act:
		"ash":
			clear()
		"cut","sweep":
			var low:bool=plan.act=="sweep"
			var phase:=smoothstep(-.142,.129,shot_age)
			var dx:=lerpf(-616.,28.,phase)
			var y:=lerpf(245.,61.,backswing)+push+(phase-.5)*(-182. if low else 91.)+after*123.
			var theta:=lerpf(-.49 if low else -.23,.18 if low else .14,phase)
			fist(b,-side,guard.lerp(Vector2(side*175.,180.),grab*(1.-after)),.05,4.55)
			blade(side,theta*side,prep,snap,Vector2(side*dx,y),.22-.38*phase)
		"drop":
			var q:=smoothstep(-.17,.145,shot_age)
			var arc:=sin(PI*q)
			fist(b,-side,Vector2(side*(345.-167.*strike),342.+push-147.*strike+after*105.),.26,4.45)
			blade(side,side*lerpf(-1.28,-.43,q),prep,snap,Vector2(-side*(170.+99.*arc),lerpf(-35.,581.,q)+enter*720.),-.32+.62*q)
		"cross":
			var q:=smoothstep(-.13,.14,shot_age)
			var alt:=smoothstep(.27,.65,u)
			var turn:=smoothstep(.56,.78,u)
			var x:=lerpf(592.,38.,alt)-turn*34.+q*502.
			var y:=lerpf(262.,148.,alt)+push+181.*q-142.*turn
			fist(b,side,Vector2(-side*(262.-136.*recoil),235.+push-175.*recoil+125.*after),-.16,4.4)
			blade(-side,side*lerpf(.43,-.49,turn),prep,snap-recoil,Vector2(side*x,y),.14-.21*q)
		"stab":
			var shove:=smoothstep(.38,1.,u)*(1.-smoothstep(.044,.239,shot_age))
			fist(b,-side,guard.lerp(Vector2(side*156.,27.),grab*(1.-after)),.22,4.8)
			blade(side,side*(-.91-.17*shove),prep*(1.-.56*shove),snap,Vector2(-side*(355.-211.*shove),431.+push-218.*shove),-.27)
		"hook":
			var q:=smoothstep(-.115,.133,shot_age)
			fist(b,-side,guard.lerp(Vector2(side*152.,103.),grab*(1.-strike)),.12,4.15)
			fist(a,side,Vector2(side*lerpf(-219.,72.,q),414.+push-522.*q+after*85.),-.42+.45*q,5.45)
		"combo":
			var jab:=smoothstep(.15,.5,u)*(1.-smoothstep(.5,.91,u))
			fist(b,-side,Vector2(side*(353.-342.*jab),283.+push-261.*jab),-.23+.29*jab,5.)
			fist(a,side,Vector2(-side*(365.-339.*strike-99.*after),221.+push-198.*strike+132.*after),-.01+.28*drive,5.56)
		"crush":
			var clutch:=smoothstep(.35,.91,u)
			var x:=368.-294.*clutch+156.*after
			var y:=281.+push-272.*clutch+after*182.
			fist(b,-side,Vector2(side*x,y+8.),.34*clutch,4.78)
			fist(a,side,Vector2(-side*x,y),.29*clutch,4.96)
		"rip","pluck":
			var pull:=smoothstep(-.018,.228,shot_age)
			var x:=lerpf(320.,45.,grab)+pull*279.
			var y:=lerpf(340.,23.,grab)+push-25.*strike+132.*pull
			var pinch:bool=plan.act=="pluck"
			fist(b,side,Vector2(-side*(303.-143.*grab),256.+push-134.*grab+after*187.),.24,4.59)
			var palm:=grasp(-side,Vector2(side*x,y+(38. if pinch else 11.)),.24-.48*strike+.36*pull,4.6+pull*1.35)
			if shot_age>=0. and shot_age<.21:
				var catch_at:=palm+Vector2(-side*(56.+pull*43.),-22.-pull*51.)*px
				rig.pieces.hold(catch_at,shot_age,pinch,side)
		"shot","slam":
			var dive:bool=plan.act=="slam"
			var q:=smoothstep(.08,.89,u)
			muzzle(side,q,(1.-q)*(-86. if dive else 151.)+push+(-42. if dive else 12.))
			if dive and shot_age<0.:fist(b,side,Vector2(-side*(305.-167.*recoil),192.+push-156.*recoil),.18,4.95)
		"return":
			var thrust:=smoothstep(.48,1.,u)
			fist(b,-side,Vector2(side*(315.-240.*grab+199.*after),289.+push-237.*grab+after*131.),-.2+.39*grab,4.51)
			blade(side,side*(-.24+.32*thrust),prep*(1.-.52*thrust),snap,Vector2(-side*(478.-272.*thrust+196.*after),279.+push-192.*thrust+55.*after),.09-.19*thrust)
		"charge":
			var q:=smoothstep(.12,1.,u)
			var x:=268.-153.*q+after*266.
			fist(b,-side,Vector2(side*x,251.+push-211.*q+after*176.),-.14+.38*q,4.68)
			fist(a,side,Vector2(-side*x,302.+push-253.*q+after*211.),-.18+.32*q,4.94)
			var hot:=Color(.32,1.08,1.58) if plan.id=="HEAD" else Color(1.59,.66,.28)
			for s:TextureRect in [a,b]:s.modulate=Color.WHITE.lerp(hot,q*(1.-after)*.89)

# The contact pivot is measured at the teeth of the animated saw, not the
# centre of the frame. The rig stays attached to the masked pose while closing.
func paint_saw(plan:Dictionary,t:float,hit_at:Vector2)->void:
	# Keep all three source paths and their spark timings in authored phase.
	t*=.29/plan.hit
	var viewport:=a.get_viewport_rect().size
	px=viewport.y/800.
	var at:=hit_at.clamp(viewport*Vector2(.33,.31),viewport*Vector2(.67,.62))
	var active:=t>.105 and t<.469
	var index:=posmod(int(t*38.),2)+(2 if active else 0)
	var texture:=Doom.gfx("SAWG"+"ABCD"[index]+"0")
	var entry:=1.-smoothstep(.0,.175,t)
	var pass_t:=smoothstep(.15,.395,t)
	var out:=smoothstep(.34,.568,t)
	var spin:=Vector2(sin(t*194.),cos(t*163.))*(3.5+3.*float(active))
	var stroke:=Vector2.ZERO
	var twist:=.0
	match plan.slot:
		0:
			stroke=Vector2(274.,-229.)*(pass_t-.59)
			twist=lerpf(-.72,.31,pass_t)
		1:
			stroke=Vector2(-388.,42.)*(pass_t-.59)
			twist=lerpf(.72,-.63,pass_t)
		2:
			stroke=Vector2(-38.,298.)*(pass_t-.59)
			twist=-.24+pass_t*.05
	var pos:=at+(spin+stroke+Vector2(-76.,487.)*entry+Vector2(56.,491.)*out)*px
	pulse=1.-smoothstep(.0,.126,absf(t-.29))
	var scale_factor:=lerpf(6.7,7.8,pulse)
	var pivot:=Vector2(105.,7.) if active else Vector2(107.,5.)
	put(a,texture,pivot,pos,scale_factor,1.,twist+sin(t*122.)*.019)
	if active and t>.164 and t<.40:
		var spark:=blood[plan.blood] as Texture2D
		put(edge,spark,spark.get_size()*.5,pos+Vector2(7.,23.)*px,1.33+pulse*1.65,plan.sign,twist+pass_t)
		edge.modulate.a=.79
	else:edge.hide()
