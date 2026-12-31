extends RefCounted
## The geometry is cut once in the coordinate system of the actual IWAD pose.
## A cached region carries its own UV origin and centre of rotation in pixels.
const Book=preload("res://finish_book.gd")
var cache:Dictionary={}
var low_memory:=OS.has_feature("web")
var budget:=preload("res://budget_cache.gd").new()
var parts:Array[Dictionary]=[]
var decals:Array[Node3D]=[]
var rng:=RandomNumberGenerator.new()
var drops:Dictionary={}
var pools:Dictionary={}
var origin:Node
var shot:Node
var held:Dictionary={}
var emitted:=0
var signature:=0

func setup(world:Node,fx:Node)->void:
	origin=world
	shot=fx
	rng.seed=683701
	for shade:String in Book.BLOOD:
		var col:Array=Book.BLOOD[shade]
		var list:Array=[]
		for variant in 4:
			var canvas:=Image.create_empty(9,12,false,Image.FORMAT_RGBA8)
			for y in 12:
				for x in 9:
					var v:=Vector2(x-4.,y-7.)/Vector2(3.2-.48*variant,4.-.3*variant)
					if v.length()<.86+rng.randf_range(-.24,.24) or (x==4 and y<6):
						var n:=clampi(2+signi(4-x)-int(v.length()*1.5)+rng.randi_range(0,1),0,3)
						canvas.set_pixel(x,y,Color(col[n]))
			list.append(ImageTexture.create_from_image(canvas))
		drops[shade]=list
		var stain:=Image.create_empty(48,38,false,Image.FORMAT_RGBA8)
		for y in 38:
			for x in 48:
				var pos:=Vector2(x-24,y-19)/Vector2(19.,14.)
				var edge:=.82+.14*sin(7.*pos.angle())+.13*sin(13.*pos.angle())
				var d:=pos.length()-edge
				if d<rng.randf_range(-.06,.08) or rng.randf()<.047:
					var n:=0 if d>=-.12 else (2 if rng.randf()<.06 else 1)
					stain.set_pixel(x,y,Color(col[n]).darkened(.26))
		pools[shade]=ImageTexture.create_from_image(stain)

func cache_id(plan:Dictionary)->String:
	if plan.get("personal",false):return "@individual"
	return plan.pose+str(plan.get("plated",false))+plan.cut+str(plan.get("loss",0))+("_saw" if plan.act=="saw" else "")

# The old masks have two strictly ordered passes. During a glory kill distribute
# those same scanlines across the approach. Ordinary deaths request both at once.
class Stencil:
	var poly:=PackedVector2Array()
	var masks:=PackedInt32Array()
	var layers:Array[Image]=[]
	var focus:=Vector2.ZERO
	var cursor:=0
	var result:Array=[]
	var original:Image
const CARDINALS=[Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]

func template(plan:Dictionary,src:Image,batch:Stencil=null,until:float=1.)->Array:
	var uid:String=cache_id(plan)
	if cache.has(uid):
		if low_memory:budget.touch(uid)
		return cache[uid]
	if batch==null:batch=Stencil.new()
	if not batch.result.is_empty():return batch.result
	var id:String=plan.id
	var cut:String=plan.cut
	var polarity:float=plan.sign
	if batch.original==null:
		batch.original=src
		var sz:=src.get_size()
		var b:Array=Book.BOOK[id]
		var raw:Array=b[4 if cut=="arm" else 3]
		for i in range(0,raw.size(),2):
			batch.poly.append(Vector2(raw[i],raw[i+1]+(16 if id=="BSPI" else 0))*Vector2(sz)/Vector2(REF[id]))
		var count:int={"shock_chest":4,"shock_hull":5,"shock_spine":3,"shock_orb":6,"cross":4,"burst":7,"skull":4,"core":3}.get(cut,2)
		for j in count:batch.layers.append(Image.create_empty(sz.x,sz.y,false,Image.FORMAT_RGBA8))
		batch.masks.resize(sz.x*sz.y)
		batch.masks.fill(-1)
		batch.focus=plan.focus*Vector2(sz)/Vector2(REF[id])
	src=batch.original
	var dims:=src.get_size()
	var poly:=batch.poly
	var masks:=batch.masks
	var focus:=batch.focus
	var stop:=clampi(ceili(until*2*dims.y),batch.cursor,2*dims.y)
	for y in range(batch.cursor,mini(stop,dims.y)):
		for x in dims.x:
			if src.get_pixel(x,y).a<.5:continue
			var at:=Vector2(x+.5,y+.5)
			var r:=at-focus
			var u:=r.x+.46*sin(y*1.7)
			var v:=r.y+.47*sin(x*2.)
			var idx:=0
			match cut:
				"shock_chest":
					if Geometry2D.is_point_in_polygon(at,poly):idx=3
					elif v<.095*dims.y+.18*absf(u):idx=1+int(u>0.)
				"shock_hull":
					if absf(u)>.215*dims.x and v<.17*dims.y:idx=1+int(u>0.)
					elif v<.09*dims.y:idx=3+int(u+.35*v>0.)
				"shock_spine":
					if v<.1*dims.y:idx=1+int(u-.46*v>0.)
				"shock_orb":idx=posmod(floori((atan2(v,u)+.12*sin(r.length()))*6./TAU),6)
				"neck","arm":idx=int(Geometry2D.is_point_in_polygon(at,poly) or (id=="BSPI" and cut=="neck" and y<=16))
				"skull":
					if Geometry2D.is_point_in_polygon(at,poly):idx=1+int(u>-.07*dims.y)+int(u>.055*dims.y)
				"split":idx=int(u+.06*v>0.)
				"waist":idx=int(v+.12*u<0.)
				"diag":idx=int(u+v*polarity*.56>0.)
				"cross":idx=int(u+.86*v>0.)+2*int(u-.86*v>0.)
				"core":
					var e:=Vector2(u/(dims.y*.115),v/(dims.y*.135))
					if e.length()<1.+.12*sin(5.*e.angle()):idx=1+int(u>0.)
				"burst":idx=posmod(floori((atan2(v,u)+.125*sin(r.length()))*7./TAU),7)
			masks[y*dims.x+x]=idx
	var palette:Array=Book.BLOOD[plan.blood]
	for y in range(maxi(0,batch.cursor-dims.y),stop-dims.y):
		for x in dims.x:
			var i:=masks[y*dims.x+x]
			if i<0:continue
			var region:Image=batch.layers[i]
			var shade:=src.get_pixel(x,y)
			var edge:=9
			for d:Vector2i in CARDINALS:
				for dist in range(1,3):
					var w:=Vector2i(x,y)+d*dist
					if w.x<0 or w.y<0 or w.x>=dims.x or w.y>=dims.y:break
					var k:=masks[w.y*dims.x+w.x]
					if k<0:break
					if k!=i:edge=mini(edge,dist)
			var grain:=posmod(x*31+y*211+x*y,19)
			if edge==1:
				shade=Color(palette[4 if grain==4 else (grain%4)])
			elif edge==2 and grain<10:
				shade=shade.lerp(Color(palette[grain%3]),.77)
			region.set_pixel(x,y,shade)
	batch.cursor=stop
	if stop<2*dims.y:return []
	var out:Array=[]
	var bytes:=0
	for i in batch.layers.size():
		var region:Image=batch.layers[i]
		var bounds:=region.get_used_rect()
		if not bounds.has_area():continue
		var centre:=Vector2(bounds.position)+Vector2(bounds.size)*.5
		bytes+=bounds.size.x*bounds.size.y*4
		out.append({"tex":ImageTexture.create_from_image(region.get_region(bounds)),"mid":centre,"part":i,"dims":Vector2(dims),"focus":focus})
	batch.result=out
	batch.layers.clear()
	batch.masks=PackedInt32Array()
	batch.original=null
	if plan.get("personal",false):return out
	cache[uid]=out
	if low_memory:
		for old:String in budget.add(uid,bytes,32,4*1024*1024):cache.erase(old)
	return out

const REF={"MEZB":Vector2i(44,65),"GRGL":Vector2i(44,59),"WHIP":Vector2i(53,80),"PROW":Vector2i(68,69),"DRON":Vector2i(80,100),"CANT":Vector2i(80,100),"VIGI":Vector2i(101,73),"REGN":Vector2i(98,74),"PAIN":Vector2i(77,57),"SKUL":Vector2i(44,47),"WARD":Vector2i(42,70),"HUNT":Vector2i(84,100),"IRON":Vector2i(101,73),"CYMA":Vector2i(87,65),"VILE":Vector2i(38,74),"SPID":Vector2i(194,106),"TROO":Vector2i(41,57),"POSS":Vector2i(41,55),"SPOS":Vector2i(36,55),"SARG":Vector2i(44,55),"HEAD":Vector2i(63,66),"BOSS":Vector2i(41,73),"BOS2":Vector2i(41,73),"CYBR":Vector2i(82,108),"FATT":Vector2i(87,65),"CPOS":Vector2i(42,59),"SKEL":Vector2i(49,79),"BSPI":Vector2i(98,71)}

func clear()->void:
	held={}
	for item in parts:
		if is_instance_valid(item.obj):item.obj.queue_free()
	for puddle in decals:
		if is_instance_valid(puddle):puddle.queue_free()
	parts.clear()
	decals.clear()

func sprite(tex:Texture2D,at:Vector3,px:float)->Sprite3D:
	var s:=Sprite3D.new()
	s.texture=tex
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	s.pixel_size=px
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shot.add_child(s)
	s.global_position=at
	return s

func blood(at:Vector3,along:Vector3,shade:String,number:int,force:float)->void:
	for j in number:
		var s:=sprite(drops[shade][j%4],at,rng.randf_range(.005,.016)*force)
		s.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		s.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
		var v:=Vector3(rng.randf_range(-3.4,3.4),rng.randf_range(-2.2,3.7),rng.randf_range(-1.5,1.5))
		v+=along*rng.randf_range(.55,3.6)
		shot.transient(s,rng.randf_range(.25,.62),v*force,-.6)
		shot.entries.back().gravity=12.8

func pool(p:Vector3,shade:String,unit:float)->void:
	var stain:=sprite(pools[shade],p+Vector3.UP*(.023+.001*(decals.size()%7)),unit)
	stain.rotation=Vector3(-PI*.5,rng.randf_range(-PI,PI),0)
	decals.append(stain)
	if decals.size()>26:decals.pop_front().queue_free()

func frost_piece(n:Sprite3D,cell:Dictionary,source:Sprite3D)->void:
	# Keep the living sprite's actual material and lighting. Never change a
	# cached texture or the material of a respawning enemy.
	var ink:=source.material_override.duplicate() as ShaderMaterial
	ink.set_shader_parameter("frame",cell.tex)
	ink.set_shader_parameter("ice_piece",true)
	ink.set_shader_parameter("ice_origin",cell.mid-cell.tex.get_size()*.5)
	ink.set_shader_parameter("frost",1.)
	ink.set_shader_parameter("burning",0.)
	ink.set_shader_parameter("signal_value",0.)
	n.material_override=ink

func release(e:Dictionary,plan:Dictionary,contact:Vector3,prepared:Array=[])->void:
	var src:Sprite3D=e.sprite
	var pose:Image
	if prepared.is_empty() and not cache.has(cache_id(plan)):
		pose=e.wounds.pixels(src.texture) if e.has("wounds") else src.texture.get_image()
	var basis:Basis=origin.player.global_basis.orthonormalized()
	var right:=basis.x
	var toward:=basis.z
	var px:float=src.pixel_size*e.size
	var sgn:float=plan.sign
	var tint:String=plan.blood
	var ground:Vector3=e.node.global_position
	var down:Dictionary=origin.fight.cast_segment(ground+Vector3.UP*.32,ground+Vector3.DOWN*7.,false)
	if down.wall:ground=down.point
	elif plan.id=="HEAD":ground.y=.01
	held={}
	var total:=0
	var sizes:=PackedInt32Array()
	var segments:=prepared if not prepared.is_empty() else template(plan,pose)
	for cell:Dictionary in segments:
		var idx:int=cell.part
		var local:Vector2=(cell.mid-cell.focus)*px
		var pos:=contact+right*local.x-Vector3.UP*local.y
		var n:=sprite(cell.tex,pos,px)
		n.global_basis=basis
		n.modulate=Color(1.11,.96,.96)
		if e.get("frozen",0.)>0.:frost_piece(n,cell,src)
		n.layers=src.layers
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		var v:=Vector3(-sgn*.28,.14,-1.7)
		var rot:=Vector3(-1.92,.38,sgn*.67)
		var lifespan:=.56
		var big:bool=idx==0 and plan.cut in ["arm","neck","skull","core","waist"]
		if not big:
			var dir:=Vector2(local.x,-local.y).normalized()
			if dir.length_squared()<.1:dir=Vector2(sgn,1.)
			v=Vector3(dir.x*3.1,dir.y*2.6+.7,rng.randf_range(-1.7,.3))
			rot=Vector3(-1.25,1.33,-signf(dir.x)*4.65)
			lifespan=.96
			match plan.cut:
				"neck","arm":
					v=Vector3(sgn*2.74,2.1,.24)
					match plan.act:
						"hook":v=Vector3(sgn*1.52,4.27,-1.12)
						"rip","pluck":v=Vector3(sgn*2.26,1.08,2.48)
						"return":v=Vector3(sgn*4.18,2.15,-1.81)
						"combo":v=Vector3(sgn*2.62,2.8,-1.2)
					rot=Vector3(1.23,-.8,-sgn*6.4)
				"core","skull":
					v=Vector3(dir.x*2.9,maxf(.7,dir.y*3.),1.2)
				"burst","cross":
					v*=1.34 if plan.act=="charge" else 1.04
				"split","diag":
					v=Vector3(2.5*signf(dir.x),dir.y*.8,-1.)
					rot=Vector3(-1.8,.51,-signf(dir.x)*2.1)
				"waist":v=Vector3(2.4*sgn,1.5,-1.3)
		elif plan.act in ["combo","hook","shot","stab"]:
			v=Vector3(.34*sgn,.68,-3.85)
			rot.x=-3.48
		var radius:=minf(cell.tex.get_height()*px*.43,.24 if not big else .64)
		parts.append({"obj":n,"age":0.,"life":lifespan,"vel":basis*v,"spin":rot,"base":basis,"floor":ground.y+radius,"radius":radius,"contact":contact-pos,"ink":tint,"fall":false,"large":big,"pixel":px,"quiet":e.get("frozen",0.)>0.})
		if idx==1 and plan.act in ["pluck","rip"]:
			held=parts.back()
			held.depth=origin.eye.global_position.distance_to(pos)
			held.orig=pos
		sizes.append(cell.tex.get_width()*cell.tex.get_height())
		total+=1
	emitted=total
	signature=hash([sizes,plan.act,plan.sign,plan.focus])
	if e.get("frozen",0.)>0.:return
	pool(ground,tint,.033*e.size)
	var jet:=right*sgn*.88
	match plan.act:
		"hook":jet=Vector3.UP
		"drop","slam":jet=Vector3.DOWN
		"crush","combo","charge","shot":jet=toward*.38
		"pluck","rip":jet=right*sgn*.6+toward*.35
	blood(contact+toward*.08,jet,tint,27 if total<4 else 42,1.1)
	if tint=="red":shot.anim("BLUD","CBA",contact+toward*.24,.03,.175)

func hold(centre:Vector2,t:float,pinch:bool,side:float)->void:
	if held.is_empty() or not is_instance_valid(held.obj):return
	var n:Sprite3D=held.obj
	var f:=smoothstep(.0,.175,t)
	var z:float=held.depth*lerpf(1.,.51 if pinch else .7,f)
	n.global_position=held.orig.lerp(origin.eye.project_position(centre,z),smoothstep(.0,.068,t))
	n.global_basis=held.base*Basis(Vector3.BACK,-side*f*.73)
	held.spin=Vector3(1.7,-1.34,-side*7.7)
	held.vel=held.base*Vector3(2.84*side,2.4,-1.81)
	held.fall=false

func tick(dt:float)->void:
	for i in range(parts.size()-1,-1,-1):
		var p:Dictionary=parts[i]
		var n:Sprite3D=p.obj
		var prev:float=p.age
		p.age+=dt
		if p.age>=p.life:
			if not held.is_empty() and held.obj==n:held={}
			n.queue_free()
			parts.remove_at(i)
			continue
		var elapsed:float=p.age
		var time:=dt*lerpf(.43,1.,smoothstep(.0,.09,elapsed))
		p.vel.y-=time*14.1
		# Sweep fragments against the same walls and floors that stop shots.
		var step:Vector3=p.vel*time
		if step.length_squared()>.000001:
			var query:=PhysicsRayQueryParameters3D.create(n.global_position,n.global_position+step,1,[origin.player.get_rid()])
			var surface:Dictionary=origin.get_world_3d().direct_space_state.intersect_ray(query)
			if not surface.is_empty():
				var normal:Vector3=surface.normal
				n.global_position=surface.position+normal*.026
				if normal.y>.62:
					p.floor=n.global_position.y+p.radius
				else:
					p.vel=p.vel.bounce(normal)*.52
					p.spin*=.72
			else:n.global_position+=step
		if n.global_position.y<=p.floor+.045 and not p.fall:
			var ray:Dictionary=origin.fight.cast_segment(n.global_position+Vector3.UP*.125,n.global_position+Vector3.DOWN*(p.radius+4.),false)
			if ray.wall:p.floor=ray.point.y+p.radius
			else:p.floor=n.global_position.y-3.
		if n.global_position.y<=p.floor and p.vel.y<0.:
			n.global_position.y=p.floor
			if not p.fall:
				p.vel*=Vector3(.5,-.26,.5)
				p.spin*=.48
				p.fall=true
				if not p.large and n.material_override==null:
					var contact:Vector3=n.global_position
					contact.y=p.floor-p.radius
					pool(contact,p.ink,.009)
			else:p.vel=Vector3.ZERO
		n.basis=n.basis*Basis.from_euler(p.spin*time)
		if not p.get("quiet",false) and elapsed<.29 and floori(elapsed*24.)>floori(prev*24.):
			blood(n.global_position+n.basis*(p.base.inverse()*p.contact),p.vel*.16,p.ink,2 if p.large else 1,.56)
		var fade:=smoothstep(p.life-.21,p.life,elapsed)
		n.transparency=fade
		n.modulate=Color(1.19,.96,.95).lerp(Color(.67,.61,.67),smoothstep(.03,.49,elapsed))
