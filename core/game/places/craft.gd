extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Set designer. Units are metres. Positive local Z faces the room.
## Only collision-bearing members stay independent. The rest are instance
## groups using world-mapped WAD flats or face-mapped cabinet fronts.
const Wing=preload("res://places/wings.gd")
const Relief=preload("res://places/relief.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const H=Vector3(1,0,1)
const SIDES=[-1.,1.]
const BOOKS=[preload("res://places/city.gd"),preload("res://places/steel.gd"),preload("res://places/space.gd"),preload("res://places/ash.gd"),preload("res://places/choir.gd")]
var a:Node
var z:int
var b:RefCounted
var timbers:="WOOD5"
var bridge:String
var edge:String
var exit_axis:Vector3
var wet:Array=[]
var lit:Array=[]
var dust:MultiMeshInstance3D
var mobile:=false
var motes:int
var moving:Array=[]
var ceiling_fx:Array=[]
var hazes:Array=[]
var cache:Dictionary={}
var loc:=Vector3.ZERO
var rot:=Basis.IDENTITY
var heading:=0.
var flags:Dictionary={}
var signs:Dictionary={}
func setup():
	z=a.zone_id
	b=BOOKS[z].new()
	bridge=["CEMENT5","FLOOR4_6","CEIL5_2","RROCK13","FLAT5_4"][z]
	edge=["METAL1","SUPPORT3","SHAWN2","STONE6","BRONZE1"][z]
	mobile=a.get_parent().web_mobile_render_trim or a.get_parent().hardware.trim()
func skin(key:String)->PackedStringArray:return b.SKINS[key].split(" ")
func frame(where:Vector3,into:Vector3)->void:
	loc=where
	heading=atan2(into.x,into.z)
	rot=Basis(U,heading)
func pos(x:float,y:float,d:float)->Vector3:return loc+rot*Vector3(x,y,d)
func brick(p:Vector3,d:Vector3,tile:String,axis:Basis=Basis.IDENTITY,solid:=false,flat:=false,glow:=0.)->MeshInstance3D:
	var m:MeshInstance3D
	if a.mats.has(tile):m=a.box(p,d,tile,solid)
	else:m=a.block(p,d,tile,solid,0.,0. if flat else .041,glow)
	m.basis=axis
	if not solid:
		m.set_meta("detail",1)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
func part(x:float,y:float,d:float,w:float,h:float,depth:float,t:String,roll:=0.,yaw:=0.)->MeshInstance3D:
	return brick(pos(x,y,d),Vector3(w,h,depth),t,rot*Basis(U,yaw)*Basis(Z,roll))
func panel(x:float,y:float,d:float,w:float,h:float,t:String,g:=.07)->void:
	brick(pos(x,y,d),Vector3(w,h,.07),t,rot,false,true,g)
func strut(p:Vector3,q:Vector3,r:float,k:String)->void:
	var v:=q-p
	if v.length()<.001:return
	brick((p+q)*.5,Vector3(r,v.length(),r),k,Basis(Quaternion(U,v.normalized())))
func hoop(p:Vector3,r:float,width:float,depth:float,k:String,angle:Basis,steps:=14,arc:=TAU)->void:
	for j in steps:
		var theta:float=(j+.5)*arc/steps
		var m:=angle*Basis(Z,theta)
		brick(p+m.x*r,Vector3(width,2.*(r+width*.5)*tan(arc*.5/steps)+.008,depth),k,m)
func tube(x:float,y:float,d:float,r:float,h:float,k:String,n:=8)->void:
	hoop(pos(x,y,d),r,.21,h,k,rot*Basis(X,PI/2),n)
func stand(x:float,y:float,d:float,code:String,seq:="A",px:=.036)->Sprite3D:
	if not Doom.active:return null
	if code in ["SKEL","BOSS","BOS2"]:
		var actor:=Sprite3D.new()
		var texture:Texture2D=Doom.lib.bank[code+"A1"][0]
		actor.texture=texture
		actor.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
		actor.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		actor.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		actor.position=pos(x,y+texture.get_height()*px*.5,d)
		actor.pixel_size=px
		actor.modulate=Color(.49,.86,1.26)
		a.add_child(actor)
		a.specimens.append([actor,code,seq,a.specimens.size()])
		return actor
	if not Doom.lib.pic(code+seq[0]+"0"):return null
	return a.prop(pos(x,y,d),code,seq,px)
func stand_at(at:Vector3,code:String,px:float)->void:
	if Doom.active:a.prop(at,code,"ABCD",px)
func water(p:Vector3,w:float,d:float,k:String,amount:float)->void:
	var mat:String="flow42"+k
	if not a.mats.has(mat) and Doom.active:
		a.mats[mat]=a.material(k,.071,amount)
		a.flowing(a.mats[mat],k.left(-1),4 if k=="LAVA1" else 3)
	brick(p,Vector3(w,.07,d),mat if a.mats.has(mat) else "lava")
func light(p:Vector3,col:Color,power:float,r:float)->void:
	if lit.size()>=10:return
	a.bulb(p,col,power,r)
	lit.append([p,col])
func corner(p:Vector3,size:Vector3,k:String,yaw:=.0)->void:
	brick(p+U*size.y*.5,size,k,Basis(U,yaw),true)
	# Account for broadside coaches and fuselages facing a lateral road.
	var along:=absf(cos(yaw))
	var across:=absf(sin(yaw))
	var size_xz:=Vector2(along*size.x+across*size.z,across*size.x+along*size.z)
	a.avoid.append(Rect2(Vector2(p.x,p.z)-size_xz*.5,size_xz))
func space(r:Dictionary)->void:
	var s:PackedStringArray=r.skin
	var h:Vector3=r.half
	var p:Vector3=r.p
	var outside:bool=not r.lid
	var width:float=h.x*2
	var length:float=h.z*2
	var base:=.85
	brick(p-U*(base*.5),Vector3(width,base,length),s[0],Basis.IDENTITY,true)
	if z!=2:
		var ht:float=11.+p.y
		brick(p-U*(ht*.5+.8),Vector3(width-.18,ht,length-.18),s[1])
	else:
		brick(p-U*1.1,Vector3(width-1.,.72,length-1.),"METAL6")
		brick(p-U*2.,Vector3(width*.78,1.52,length*.81),s[1])
	if not outside:
		brick(p+U*(r.ceil+.34),Vector3(width+1.1,.68,length+1.1),s[2],Basis.IDENTITY,true)
		var bays:=maxi(2,int(length/7.))
		for j in bays:
			var q:Vector3=p+U*(r.ceil-.37)+Z*(length*(float(j)+.5)/bays-h.z)
			brick(q,Vector3(width,.58,.48),edge)
			if z==3 or z==4:
				hoop(q-U*(h.x*.35),h.x*.37,.59,.63,s[1],Basis.IDENTITY,14,PI)
			else:
				for side in SIDES:
					brick(q+X*(h.x*.5*side)-U*.34,Vector3(width*.21,.13,.36),"rim")
			for side in SIDES:
				strut(q+X*(h.x-.45)*side-U*3.1,q+X*(h.x-4.1)*side,.42,edge)
		hazes.append(p+U*(r.ceil-.9))
	elif z in [0,4]:wet.append([p,width-.4,length-.4])
	var walls:Array[Vector3]=[]
	var wing:=Wing.choose(self,r)
	for out:Vector3 in [X,-X,-Z,Z]:
		if out==wing:continue
		var mouth:Vector3=p+h*out
		var span:float=length if out.x else width
		var tangent:=out.cross(U)
		var open:bool=out in r.ports
		var w:float=(span-13.2)*.5 if open else span
		if not open:walls.append(out)
		for j in (2 if open else 1):
			var q:Vector3=mouth+tangent*((w+13.2)*.5*(1 if j else -1) if open else 0.)
			frame(q,-out)
			var high:float=r.ceil if r.lid else (7.+((a.index+j+r.id*3+int(out.x*2))%6)*3.2)
			var exposed:bool=outside and (z in [2,3,4] or (z==1 and r.key in ["d","v","x"]) or (z==0 and r.key in ["b","f","o"]))
			if not exposed:
				brick(q+out*.4+U*(high*.5),Vector3(w+.03,high,.8),s[1],rot,true)
				front(s,w,high,not outside,r,j)
			else:
				part(0,-.14,0,w,.34,.43,edge)
				if z==3 or (z==2 and r.key=="b"):
					for k in maxi(1,int(w/5)):
						var x:float=-w*.5+(k+.5)*w/maxi(1,int(w/5))
						var height:float=(1.4+posmod(k*7+r.id+a.index,5)*1.3)*(1. if z==3 else .56)
						if k%3==0:height*=.45
						var tip:Vector3=pos(x,0,-.22)
						corner(tip,Vector3(3.43,height,2.1),s[1],heading+.14*(k%3-1))
						part(x,height*.83,-.35,2.83,height*.62,1.89,s[1],.21*(k%3-1))
				else:
					for k in maxi(1,int(w/4)):
						var x:float=w*((k+.5)/maxi(1,int(w/4))-.5)
						part(x,.19,0,.32,.36,.33,edge)
						part(x,.41,0,.18,.1,.18,"district")
						if z==4:
							part(x,-2.14,-.12,.28,4.27,.45,"BRONZE2")
			if not open and not exposed:
				var count:=mini(3,maxi(1,int(w/11.)))
				for k in count:
					var root:=pos(w*((k+.5)/count-.5),0,0)
					frame(root,-out)
					b.wall(self,r,k)
					frame(q,-out)
		if open and r.lid:
			frame(mouth,-out)
			var clear:=7.45
			brick(mouth+out*.4+U*((r.ceil+clear)*.5),Vector3(13.23,r.ceil-clear,.86),s[1],rot,true)
			part(0,clear-.08,.12,13.43,.2,.26,edge)
			part(0,clear-.08,.27,4.93,.08,.063,"signal")
	# Place the actual room's apparatus to the sides of crossing sightlines.
	# Keep the approach clear even on a short entry floor.
	var left:int=1 if (r.id+a.index)%2 else -1
	var machine_axis:Vector3=walls[0] if not walls.is_empty() else X
	if machine_axis==Z and not r.id and -X in walls:machine_axis=-X
	if h.x>=15 and X*left in walls:machine_axis=X*left
	var along:Vector3=machine_axis.cross(U)
	var longside:float=h.z if machine_axis.x else h.x
	var at:Vector3=p+machine_axis*(h*machine_axis).length()*.69
	var large:bool=r.size in [4,5,6,7,8]
	if r.id==0 and machine_axis==Z:at.x+=8.
	frame(at,-machine_axis)
	r.fixture=at
	if z==0 and a.local_id==18 and r.id==0:
		a.mill=preload("res://places/rolling.gd").new()
		a.mill.build(self,r)
	elif z==2 and a.local_id==1 and r.id==0:
		a.cryo=preload("res://places/cryo.gd").new()
		a.cryo.build(self,r)
	else:
		b.landmark(self,r)
		Wing.weave(self,r)
		preload("res://places/crown.gd").build(self,r)
		if not (z==2 and a.local_id==16 and r.id==1):Relief.attach(self,r)
		if longside>=14. and not (z==3 and r.key=="t"):
			mezzanine(r,-machine_axis if -machine_axis in walls else machine_axis,large)
		if large:
			for side in SIDES:
				var column:Vector3=p+Vector3(side*h.x*.47,0,-h.z*.51)
				if not a.clear_of_props(column,2.6):continue
				frame(column,Z)
				b.cover(self,r,side)
	if r.id<a.links.size():
		var e:Dictionary=a.links[r.id]
		var post:Vector3=e.a-e.axis*.75+e.axis.cross(U)*5.97
		frame(post,-e.axis)
		part(0,1.62,0,.47,3.27,.71,edge)
		part(0,2.18,.38,.28,1.71,.045,"signal")
		for i in 3:
			part(.4+i*.44,2.88,.41,.33,.15,.06,"signal",-.62)
		light(post+U*2.-e.axis*.5,a.trim_color,3.3,6.6)
	var fixture:Vector3=p+r.axis*2+U*5.61+along*4.4
	light(fixture,a.focus,5.7,10.)
func front(s:PackedStringArray,w:float,height:float,lid:bool,r:Dictionary,j:int)->void:
	var bays:=maxi(1,int(w/5.6))
	var step:=w/bays
	part(0,.27,.11,w,.57,.23,edge)
	for k in bays:
		var x:float=(float(k)+.5)*step-.5*w
		if z in [3,4]:
			var span:=minf(step*.39,2.45)
			var stone:String="BRONZE2" if z==4 else "GSTONE2"
			for side in SIDES:
				part(x+side*span,3.28,.34,.54,6.55,.73,stone)
				part(x+side*span,.55,.49,.79,1.1,1.02,s[2])
				part(x+side*span,6.28,.45,.77,.45,.98,edge)
				part(x+side*span*.51,7.36,.33,.58,span*1.42,.77,stone,-side*.82)
			if k%2==0:panel(x,4.85,.29,span*1.26,2.29,s[3],.22)
		else:
			part(x-step*.48,height*.5,.17,.34,height,.41,edge)
			if z==0 and not lid:
				var rows:=int((height-2.)/3.2)
				for m in rows:
					var y:=3.64+float(m)*3.15
					part(x,y+1.28,.27,step,.27,.69,"CEMENT4")
					for side in SIDES:
						part(x+side*step*.22,y,.095,step*.32,1.94,.18,"ink")
						if (m+3*k+int(side)+j+a.index)%4!=0:
							panel(x+side*step*.22,y,.23,step*.29,1.71,s[3],.56 if m%3 else .16)
						part(x+side*step*.22,y,.29,.085,1.82,.06,edge)
			else:
				part(x,5.72,.29,step,.37,.62,edge)
				panel(x,4.14,.11,step*.72,1.72,s[3],.14 if k%3 else .41)
				part(x,5.42,.39,step*.48,.085,.12,"rim" if k%3 else "district")
				if not lid:part(x,height-.6,.13,step,.78,.62,s[2])
func mezzanine(r:Dictionary,dir:Vector3,large:bool)->void:
	var roll:Vector3=dir.cross(U)
	var center:Vector3=r.p+dir*((r.half*dir).length()-3.19)
	var len:float=(r.half*roll).length()*2.
	if dir in r.ports or len<28 or (dir==Z and not r.id):return
	if not a.clear_of_props(center,4.3):return
	var rise:float=3.12 if large else 2.42
	var w:=4.42
	var length:float=len-19.4
	var mat:String=r.skin[2]
	var axes:=Basis(dir, U, roll)
	brick(center+U*(rise-.28),Vector3(w,.56,length),mat,axes,true)
	for j in SIDES:
		var top:Vector3=center+roll*length*.5*j+U*rise
		var q:Vector3=top+roll*7.45*j-U*rise
		var slope:Vector3=top-q
		var basis:=Basis(Quaternion(roll*j,-slope.normalized()))*axes
		var up:Vector3=basis.y
		brick((q+top)*.5-up*.2,Vector3(w,.4,slope.length()+.045),bridge,basis,true)
		brick(top-U*rise*.5+dir*1.56,Vector3(.58,rise,.81),edge,axes)
		brick(top+U*.05,Vector3(w,.07,.19),"signal",axes)
	a.upper.append(center+U*rise)
	brick(center-dir*2.22+U*(rise-.13),Vector3(.09,.16,length),"district",axes)
func breaks(e:Dictionary,normal:Vector3,yaw:float)->void:
	for side in SIDES:
		var lip:Vector3=e.a if side<0 else e.b
		for i in 5:
			var offset:float=(i-2)*1.51
			var p:Vector3=lip+offset*normal-e.axis*side*.53
			brick(p-U*(.44+i*.18),Vector3(.31,.28,2.91-i*.29),edge,Basis(U,yaw)*Basis(X,side*.18*i))
			strut(p-U,p-U*(3.+i*.65)+normal*.31,.071,"rust")
		if e.k=="h":
			for j in [-1,1]:brick(lip+normal*j*4.11-U*.81,Vector3(1.63,1.44,2.9),bridge,Basis(U,yaw),true)
func crossbeam(p:Vector3,normal:Vector3,yaw:float)->void:
	var high:=p+U*2.96
	brick(high,Vector3(14.1,.51,.64),edge,Basis(U,yaw))
	for side in SIDES:
		var anchor:Vector3=high+side*normal*6.66
		strut(anchor,anchor-U*(12.+p.y),.46,edge)
		strut(anchor-U*2.4,anchor-side*normal*2.4,.29,bridge)
func hoist(e:Dictionary,low:Vector3,n:Vector3,len:float,yaw:float)->void:
	var top:=low+U*(11.7 if e.k=="l" else 5.57)
	if e.k=="m" and z==2:
		for j in 3:
			var obj:MeshInstance3D=a.box(Vector3(j-1,-1.03,-.52),Vector3(2.34,1.42,5.8),"slate",false,j*.3,e.carrier.body)
			obj.rotation.z=.33*(j-1)
		return
	if e.k=="l":
		for side in SIDES:
			strut(low+n*4.2*side-U*4,top+n*4.2*side,.49,edge)
			strut(low+n*4.22*side,top+n*4.22*side,.16,"district")
		brick(top,Vector3(9.43,.88,2.42),bridge,Basis(U,yaw))
	else:
		brick(top,Vector3(14.21,.56,7.74),edge,Basis(U,yaw))
		for side in SIDES:
			var anchor:Vector3=top+side*n*6.6
			strut(anchor,anchor-U*(12.+low.y),.82,edge)
			strut(anchor-U*2,anchor-side*n*2,.47,bridge)
			brick(top+U*.54+n*4.4*side,Vector3(1.7,.64,4.),"rust",Basis(U,yaw))
func passage(e:Dictionary,w:float,span:float,n:Vector3,axis:Basis,rise:Vector3)->void:
	var p:Vector3=(e.a+e.b)*.5
	if e.k=="f":
		for side in SIDES:
			brick(p+n*1.79*side-rise*.68,Vector3(1.39,1.33,span+.34),"WOOD4",axis)
			for i in 4:
				var tip:Vector3=p+side*n*2.02+axis.z*(i-2)*2.
				strut(tip-U*.61,tip+n*side*1.47+Z*1.62,.39,"WOOD3")
		return
	for side in SIDES:
		var edge_p:Vector3=p+n*side*(w*.5-.19)
		brick(edge_p+rise*.04,Vector3(.31,.08,span),"signal" if e.k=="s" else "district",axis)
		brick(edge_p-rise*.75,Vector3(.74,1.12,span+.17),edge,axis)
		if e.k=="p":
			brick(edge_p+n*side*.46+U*3.18,Vector3(.77,6.44,span+.12),bridge,axis,true)
			brick(edge_p+U*4.87,Vector3(.34,.35,span),"district",axis)
		elif e.k=="w":
			for v in SIDES:
				var leg:Vector3=edge_p+axis.z*v*span*.31
				strut(leg,leg-U*(10.+p.y),.46,edge)
				strut(leg-U*.23,leg+U*4.6,.38,edge)
			brick(edge_p+rise*4.58,Vector3(.61,.46,span),bridge,axis)
	if e.k=="p":brick(p+U*6.56,Vector3(w+1.2,.43,span),edge,axis,true)
	if e.k=="w":
		brick(p+U*1.31,Vector3(2.15,2.62,span*.7),bridge,axis,true)
		brick(p+U*2.58,Vector3(2.21,.13,span*.73),"district",axis)
func sign_at(text:String,x:float,y:float,d:float,w:float)->void:
	# Hand-built enamel plate with engraved characters from the player's
	# bitmap font. No OS font rendering or filtered labels on world objects.
	if not Doom.active:return
	var name:="plate_"+text
	if not a.mats.has(name):
		var tex:=plate_texture(text)
		var surface:=StandardMaterial3D.new()
		surface.albedo_texture=tex
		localized_plates[name]=text
		surface.uv1_scale=Vector3(3,2,1)
		surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		surface.emission_enabled=true
		surface.emission_texture=surface.albedo_texture
		surface.emission_energy_multiplier=.61
		a.mats[name]=surface
	part(x,y,d,w,w*.1875,.15,name)
func air()->void:
	var h:Node=a.get_parent()
	if not Doom.active:return
	motes=[360,190,66][h.hardware.index] if not mobile else 48
	dust=MultiMeshInstance3D.new()
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var shape:=BoxMesh.new()
	shape.size=[Vector3(.013,.32,.014),Vector3(.03,.055,.029),Vector3(.017,.017,.016),Vector3(.042,.036,.035),Vector3(.024,.087,.026)][z]
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://places/air.gdshader")
	mat.set_shader_parameter("tint",Color(["8ebacb","ff9427","c7dafe","ff5317","ffeda1"][z]))
	mat.set_shader_parameter("district",z)
	shape.material=mat
	m.mesh=shape
	m.instance_count=motes
	for i in motes:
		var at:=Vector3(fposmod(5.41*i,30.)-15.,fposmod(1.97*i,12.)-6.,fposmod(8.421*i,30.)-15.)
		m.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
	dust.multimesh=m
	dust.custom_aabb=AABB(Vector3(-20,-14,-20),Vector3(40,28,40))
	a.add_child(dust)
func motion(h:Node,dt:float)->void:
	if dust:
		dust.position=h.player.position+U*2.35
		dust.visible=not (z==0 and a.rooms[a.active_room].lid)
	for v in moving:
		if v[0].position.distance_squared_to(h.player.position)<3900.:v[0].rotate_object_local(v[1],v[2]*dt)
	for j in a.fires.size():a.fires[j].light_energy=5.1+sin(a.age*16.+j)*.6
func traces()->void:
	for room in a.rooms:
		var id:int=room.id
		for k in 3:
			var side:=1. if k%2 else -1.
			var root:Vector3=room.p+Vector3((room.half.x-1.6)*side,0,(room.half.z-2.7)*(1 if k!=0 else -1))
			var family:Array=b.DEBRIS
			var key:String=family[(id*3+k+a.index)%family.size()]
			frame(root,Z)
			stand(0,0,0,key,"ABC" if key=="FCAN" else ("ABCD" if key in ["TRED","TBLU","TGRN","TLP2"] else "A"))
func light_rig()->void:
	var env:Environment=a.room_env
	var pal:Array=a.PALETTE[z]
	env.ambient_light_color=Color(pal[3])
	env.ambient_light_energy=[.32,.29,.315,.26,.38][z]
	a.ambient_fill.light_color=a.trim_color.lerp(Color.WHITE,.54)
	a.ambient_fill.rotation_degrees=Vector3(-37,-28.+(a.index%3)*17.,0)
	a.ambient_fill.light_energy=[.43,.34,.51,.39,.89][z]
	a.opposite_light.light_color=a.trim_color
	a.pool.light_color=a.accent
	env.fog_light_color=Color(pal[4]).lerp(a.accent,.28)
	env.fog_density=[.008,.009,.0038,.0102,.0057][z]
	env.fog_light_energy=[.44,.36,.19,.54,.67][z]
	if not a.is_compat:
		var mood:Array=preload("res://visual55/atmosphere.gd").PROFILE[6+z]
		env.volumetric_fog_density=mood[1]
		env.glow_intensity=mood[0]
	if env.sky:
		var sky:ShaderMaterial=env.sky.sky_material
		if z==4:sky.shader=preload("res://worlds/dawn.gdshader")
		if z==2:sky.shader=preload("res://worlds/vacuum.gdshader")
		sky.set_shader_parameter("sun_axis",Vector3((a.index%3-1)*.52,.38,-1.))
		sky.set_shader_parameter("radius",[.145,.09,.26,.11,.21][z])
		sky.set_shader_parameter("ash",Color(pal[4]))
		sky.set_shader_parameter("ember",a.focus)
	for l:OmniLight3D in a.local_fills:
		l.distance_fade_enabled=true
		l.distance_fade_begin=27.
		l.distance_fade_length=12.
	for s:Sprite3D in a.find_children("*","Sprite3D",true,false):
		s.visibility_range_end=48.
		s.visibility_range_end_margin=4.
func shine(g:Node)->void:
	g.frost=a.trim_color
	g.warm=a.focus
	for item in wet:g.plane(item[0]+U*.042,item[1],item[2],.80,.34,.71 if z==0 else .19)
	for item in lit:
		g.gleam(item[0],1.28,item[1],.36,false,.27)
		if z in [1,3]:g.haze(item[0],item[0]-U*2.22,1.51,item[1],.17,.23)
	for tip in hazes:g.haze(tip,tip-U*7.1,3.8,a.accent,.21,.21)
func distance_scene(t:Node)->void:
	t.rng.seed=41701+a.zone_id*200+a.index
	var half:Vector2=a.extent.size*.5
	var steps:int=[58,32,28,58,40][z]
	for i in steps:
		var angle:=TAU*i/steps
		var n:=Vector3(sin(angle),0,cos(angle))
		var pos42:Vector3=a.center+n*Vector3(half.x+43,0,half.y+43)/maxf(absf(n.x),absf(n.z))
		var ht:float=t.rng.randf_range(24.,63.)
		var width:float=t.rng.randf_range(7.5,16.)
		var orientation:=Basis(U,angle)
		b.far_side(t,pos42,n,ht,width,orientation,i)
	if z==3:
		water(a.center-U*8.,a.extent.size.x+118.,a.extent.size.y+118.,"LAVA1",.75)
	if z in [0,1]:
		brick(a.center-U*8.,Vector3(a.extent.size.x+110.,.5,a.extent.size.y+110.),"FLAT5_4")
func bake()->void:
	if a.get_parent().has_meta("inspect_meshes42"):return
	# Batch noninteractive details per spatial cell. Never bake gates,
	# moving platforms, shadow-casting collision parents or breakable sprites.
	var groups:Dictionary={}
	for i in a.get_children():
		if not i is MeshInstance3D or not i.has_meta("detail") or i.has_meta("turning") or i.get_child_count()!=0:continue
		var mat:Material=i.material_override
		var cell:=Vector2i(floori(i.position.x/52.),floori(i.position.z/52.))
		var key:=Vector3i(cell.x,cell.y,mat.get_instance_id() & 2147483647)
		if not groups.has(key):groups[key]=[]
		groups[key].append(i)
	for pieces:Array in groups.values():
		if pieces.size()<3:continue
		var mesh:=BoxMesh.new()
		mesh.size=Vector3.ONE
		mesh.material=pieces[0].material_override
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=pieces.size()
		for i in pieces.size():
			var part42:MeshInstance3D=pieces[i]
			batch.set_instance_transform(i,part42.transform.scaled_local(part42.mesh.size))
			part42.free()
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=94. if not mobile else 64.
		a.add_child(node)
func spin(m:MeshInstance3D,axis:Vector3,speed:float):
	m.set_meta("turning",true)
	moving.append([m,axis,speed])

var localized_plates:Dictionary={}
func refresh_plates()->void:
	for key in localized_plates:
		if not a.mats.has(key):continue
		var m:StandardMaterial3D=a.mats[key]
		m.albedo_texture=plate_texture(localized_plates[key])
		m.emission_texture=m.albedo_texture

func plate_texture(text:String)->Texture2D:
	var word:=text.get_slice("/",0).get_slice("-",0)
	if text=="CHECK-IN":word=text
	if Lex.PAIRS.has("plate."+word):
		text=Lex.t("plate."+word)+text.substr(word.length())
	var output:=Image.create_empty(128,24,false,Image.FORMAT_RGBA8)
	var ink:=Color("191720")
	output.fill(ink)
	for j in 24:
		for i in 128:
			var p:int=((i*41+j*7+i*j*15)^77)%17
			var c:Color=a.trim_color if j==1 or j==21 else (a.accent if i<4 or i>123 else Color("31313d"))
			output.set_pixel(i,j,c.darkened(.24 if p<4 else .06*(p%3)))
	var run:Array[Image]=[]
	var wid:=0
	for ch in text:
		var glyph:Image=Doom.lib.patch("STCFN%03d"%ch.unicode_at(0))
		if glyph!=null:
			run.append(glyph)
			wid+=glyph.get_width()+1
	var ix:=int((128-wid)/2.)
	for ch in run:
		for j in ch.get_height():
			for i in ch.get_width():
				var pix:Color=ch.get_pixel(i,j)
				if pix.a<.5:continue
				output.set_pixel(ix+i,9+j,ink)
				output.set_pixel(ix+i,7+j,a.trim_color.lerp(Color.WHITE,pix.v*.79).darkened(.6*(1.-pix.v)))
		ix+=ch.get_width()+1
	return ImageTexture.create_from_image(output)
