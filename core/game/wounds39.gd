extends RefCounted
## A unit owns at most six ballistic wounds in body space. Never write into shared IWAD
## textures. Re-project only on a changed pose, not on every draw or pellet.
const MAX_MARKS=6
const TONES=[
 ["210807","58080b","90120e","d5351c","ff9863"],
 ["130909","391509","651b0a","bf4114","ff9942"],
 ["140606","530611","9e1115","d04023","ffd1a0"],
 ["090a0d","331213","62271a","cf6927","ffd79b"],
 ["0a1304","202d07","41590b","77a611","d2ed65"],
 ["040528","091157","193882","295bc2","89c6ff"]]
var marks:Array[Dictionary]=[]
var slits:Array[Dictionary]=[]
var cache:Dictionary={}
var trauma:=0
var scorch:=0
var salt:=0
var stamps:Dictionary={}
# Track injury by actual vitality, independent of projectile energy and HP pool.
# Quantisation keeps a shotgun blast from churning several identical textures.
func trauma_band(e:Dictionary,amount:int)->int:
	var fraction:=1.-maxf(0.,float(e.hp)-amount)/maxf(1.,float(e.total))
	return int(fraction>=.20)+int(fraction>=.43)+int(fraction>=.66)+int(fraction>=.82)

var previous_pose:=""
var previous_base:=0
var previous_flip:=false
var previous_result:Texture2D
# Keep the already composed CPU image with its texture. A lethal hit
# can then fracture the pose without a synchronous GPU readback.
func pixels(tex:Texture2D)->Image:
	if tex.has_meta("wound_pixels"):return tex.get_meta("wound_pixels")
	return tex.get_image()

const Rig=preload("res://anatomy42.gd")
var serial:=0
# Fire ticks continue at the original contact, even if the actor turns.
# Ignition alone cannot add wounds to an armoured or shielded actor.
var ignition:Dictionary={}
func ignite(e:Dictionary,observer:Vector3,point:Vector3)->void:
	ignition=contact(e,observer,point,true)
	if ignition.is_empty():ignition={"hidden":true}
func contact(e:Dictionary,observer:Vector3,point:Vector3,blast:bool)->Dictionary:
	var pose:String=e.get("frame_id","")
	var ready:=pose!="" and Doom.lib.bank.has(pose) and e.sprite.texture!=null
	if not ready:pose=e.key+"A1"
	if not Doom.lib.bank.has(pose):return {}
	var slot:Array=Doom.lib.bank[pose]
	var flip:bool=slot[1]
	var image:Image
	var tex:Texture2D=e.sprite.texture if ready else slot[0]
	if tex.has_meta("wound_pixels"):image=tex.get_meta("wound_pixels")
	elif tex==slot[0] and Doom.lib.names.has(pose):image=Doom.lib.patch(Doom.lib.names[pose])
	else:image=pixels(tex)
	var pos:Vector2
	var target:Vector3=point if point.is_finite() else e.node.position+Vector3.UP*.96*float(e.size)
	if ready:
		pos=Rig.pixel(e,observer,target)
	else:
		var ray:Vector3=(observer-e.node.position).normalized()
		var rel:Vector3=(target-e.node.position)/float(e.size)
		pos=Vector2(image.get_width()*.5+rel.dot(Vector3(ray.z,0,-ray.x))*image.get_height()/1.89,image.get_height()*(1.-rel.y/1.89))
	# Rounded hit volumes can include a narrow border of empty pixels. Only
	# bind to the closest flesh inside a local disc, never traverse a void.
	var pt:=pos.round()
	var radius:=clampi(roundi(image.get_height()*(.168 if blast else .088)),3,16)
	var pixel:=Vector2i(pt)
	if flip:pixel.x=image.get_width()-1-pixel.x
	if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(pixel) or image.get_pixelv(pixel).a<.45:
		var near:=float(radius*radius)+.01
		var candidate:=Rig.VOID
		for i in range(-radius,radius+1):
			for j in range(-radius,radius+1):
				var d:=i*i+j*j
				if d>=near:continue
				var at:=pixel+Vector2i(i,j)
				if at.x<0 or at.y<0 or at.x>=image.get_width() or at.y>=image.get_height():continue
				if image.get_pixelv(at).a<.45:continue
				candidate=pt+Vector2(-i if flip else i,j)
				near=d
		if candidate==Rig.VOID:return {}
		pt=candidate
	var frame:=Rig.bones(pose,e.key,image,flip,e.loss)
	var bind:=Rig.locate(frame,pt)
	return {"frame":frame,"bind":bind,"pixel":pt,"pose":pose,"height":image.get_height()}

# Project on the billboard seen by the shooter, including Doom offsets. For
# an offscreen spawn that has not been posed yet use its upright reference.
func strike(e:Dictionary,observer:Vector3,point:Vector3,source:String,amount:int,module:=0)->void:
	var blast:=source in ["rocket","bomb","barrel","bfg","heat","punch"]
	if amount<=0 or (module & e.loss):return
	# Tissue loss is owed to the whole damage event, even when the centre
	# of the splash lands over an empty patch between outstretched limbs.
	var prior:=trauma
	trauma=maxi(trauma,trauma_band(e,amount))
	if prior!=trauma:
		cache.clear()
		previous_result=null
	if source=="punch" and e.has("hit52"):
		record52(e,observer,point,false)
		return
	var site:Dictionary
	if source=="burn":
		if ignition.is_empty():ignite(e,observer,point)
		site=ignition
	else:site=contact(e,observer,point,blast)
	if site.is_empty() or site.has("hidden"):return
	var frame:Array=site.frame
	var pose:String=site.pose
	var pt:Vector2=site.pixel
	var bind:Dictionary=site.bind
	if blast:scorch=mini(3,scorch+1)
	var profile:=0
	match source:
		"plasma","heat","ballista","bfg","burn":profile=1
		"buck","double","punch","rocket","bomb","barrel","melee":profile=2
		"bolt","blade","crown":profile=3
	var yaw:=Rig.index(pose)*PI*.25
	var current:Dictionary={}
	for mark in marks:
		if mark.zone!=bind.zone or mark.module!=module or cos(mark.angle-yaw)<.6:continue
		if Rig.map_to(frame,mark).distance_to(pt)<maxf(1.7,site.height*.028):
			current=mark
			break
	if current.is_empty():
		# Preserve strong injuries. A new point never deepens an unrelated
		# region, even after the six independent anchors have been used.
		if marks.size()>=MAX_MARKS:
			var weak:=0
			for i in range(1,marks.size()):
				if marks[i].force<marks[weak].force:weak=i
			if marks[weak].force>amount*4 and amount<10:
				if prior!=trauma:cache.clear();previous_result=null
				return
			marks.remove_at(weak)
		serial+=1
		current=bind.duplicate()
		current.merge({"pose":pose,"pixel":pt,"angle":yaw,"module":module,"force":0,"style":profile,"seed":(e.generation*13+serial*71)%211})
		marks.append(current)
	var old:=int(current.force)/32
	var before:int=current.style
	if amount>10 or current.force==0:current.style=profile
	current.force=mini(224,int(current.force)+amount)
	if blast:current.blast=true
	if prior!=trauma or old!=int(current.force)/32 or before!=current.style or current.force==amount or blast:
		cache.clear()
		previous_result=null

func paint(e:Dictionary,pose:String,mirrored:bool,base:Texture2D,parts:RefCounted)->Texture2D:
	if not damaged():return base
	var id:=base.get_instance_id()
	if previous_result!=null and previous_pose==pose and previous_base==id and previous_flip==mirrored:return previous_result
	previous_pose=pose
	previous_base=id
	previous_flip=mirrored
	var key:=pose+"/"+str(id)+str(mirrored)+str(e.loss)
	if cache.has(key):
		previous_result=cache[key]
		return previous_result
	var side:=Rig.index(pose)
	var angle:=float(side)*PI*.25
	var original:Image=parts.images.get(pose+str(e.loss))
	if id_for_skin(pose):original=parts.images.get(pose+str(e.loss)+str(e.get("plate",0)>0))
	if original==null and Doom.lib.names.has(pose) and base==Doom.lib.bank[pose][0]:
		original=Doom.lib.patch(Doom.lib.names[pose])
	if original==null:original=base.get_image()
	var result:Image
	var frame:=Rig.bones(pose,e.key,original,mirrored,e.loss)
	for mark in marks:
		if e.loss & mark.module:continue
		if e.key=="CYBR" and e.loss and mark.zone==3:continue
		var delta:float=wrapf(mark.angle-angle,-PI,PI)
		if cos(delta)<-.01 and pose[-1]!="0":continue
		var pt:Vector2=mark.pixel if mark.pose==pose else Rig.map_to(frame,mark)
		if pt==Rig.VOID:continue
		if mark.zone<2 and pose!=mark.pose:
			# Torso/head surface rotates into profile and disappears behind it.
			if absf(delta)>1.35:continue
			pt.x+=sin(delta)*frame[1][mark.zone]*.74
		if mirrored:pt.x=original.get_width()-1-pt.x
		var pixel:=Vector2i(pt.round())
		if not Rect2i(Vector2i.ZERO,original.get_size()).has_point(pixel) or original.get_pixelv(pixel).a<.45:continue
		if result==null:result=original.duplicate()
		draw_wound(result,mark,e.key,pixel)
	for m in blows52:
		if m.metal and e.get("plate",0)<=0:continue
		if e.key=="CYBR" and e.loss and m.zone==3:continue
		var at:=project_slit(m,pose,frame,e.loss)
		if at==Rig.VOID:continue
		if mirrored:at.x=original.get_width()-1-at.x
		if result==null:result=original.duplicate()
		bruise52(result,m,Vector2i(at.round()),e.key)
	# Apply the cut last. The existing alpha mask is immutable here.
	for slit in slits:
		var at:=project_slit(slit,pose,frame,e.loss)
		if at==Rig.VOID:continue
		if mirrored:at.x=original.get_width()-1-at.x
		if result==null:result=original.duplicate()
		draw_slit(result,e.key,Vector2i(at.round()),absf(cos(slit.angle-angle)))
	var tex:Texture2D=ImageTexture.create_from_image(result) if result!=null else base
	if result!=null:tex.set_meta("wound_pixels",result)
	if cache.size()>=(2 if OS.has_feature("web") else 5):cache.erase(cache.keys().front())
	cache[key]=tex
	previous_result=tex
	return tex

func id_for_skin(pose:String)->bool:return pose.left(4) in ["CYMA","SPID"] or pose.left(4) in preload("res://iron40.gd").SKINS

func draw_wound(img:Image,m:Dictionary,id:String,pixel:Vector2i)->void:
	var sz:=img.get_size()
	var ht:=sz.y-(16 if id=="BSPI" else 0)
	var x:=pixel.x
	var y:=pixel.y
	var level:=mini(8,int(m.force)/32+trauma/2)
	var crater:bool=m.get("blast",false)
	var r:=clampi(roundi((2.1+level*.64+trauma*.59+(1.35 if crater else 0.))*clampf(ht/62.,.83,1.47)),2,13)
	var secondary:bool=m.get("secondary",false)
	if secondary:r=clampi(roundi(r*(.61 if trauma>=3 else .51)),2,8)
	else:r=mini(r,maxi(4,roundi(ht*.13)))
	var style:int=m.style
	var palette:int=style
	if style in [0,2]:
		if id in ["BOSS","BOS2"]:palette=4
		if id in ["HEAD","BSPI"]:palette=5
	var stamp_id:=Vector4i(r,level,int(m.seed)%23,style+palette*8+64*int(crater)+128*int(secondary)+256*trauma)
	var edges:=Vector2i(x-r-1,y-r-1)
	var span:=Vector2i.ONE*(2*r+3)
	var valid:=Rect2i(edges,span).intersection(Rect2i(Vector2i.ZERO,sz))
	if not valid.has_area():return
	if not stamps.has(stamp_id):
		if stamps.size()>=20:stamps.erase(stamps.keys().front())
		stamps[stamp_id]=bake_mark(r,level,m.seed,style,palette,crater,secondary)
	var stamp:Array=stamps[stamp_id]
	# First lay paint and holes on a small copy. The sprite's *current*
	# alpha is the final stencil. It includes prior holes and severed sockets.
	var tissue:=img.get_region(valid)
	var result:=tissue.duplicate()
	result.blit_rect_mask(stamp[0],stamp[1],Rect2i(valid.position-edges,valid.size),Vector2i.ZERO)
	img.blit_rect_mask(result,tissue,Rect2i(Vector2i.ZERO,valid.size),valid.position)

func bake_mark(r:int,level:int,grain_seed:int,style:int,palette:int,crater:bool,secondary:bool)->Array:
	var ink:Array=TONES[palette]
	var img:=Image.create_empty(r*2+3,r*2+3,false,Image.FORMAT_RGBA8)
	var mask:=Image.create_empty(r*2+3,r*2+3,false,Image.FORMAT_RGBA8)
	# Choose a tear direction once per stamp. Nearby pixels share the same
	# bevel, creases and dark rim, even when a new animation frame is projected.
	var axis:=Vector2.from_angle(float(grain_seed%23)*.713)
	var split:=Vector2(-axis.y,axis.x)
	var torn:=crater or secondary or trauma>=2
	for j in range(-r-1,r+2):
		for i in range(-r-1,r+2):
			var p:=Vector2i(r+1+i,r+1+j)
			var grain:=posmod(i*17+j*31+i*j*5+grain_seed,23)
			var dist:=Vector2(i+j*(.48 if style==2 and not crater else .0),j*(1.55 if style==2 and not crater else 1.)).length()
			var crevice:=false
			if torn:
				var point:=Vector2(i,j)
				var across:=split.dot(point)
				var along:=axis.dot(point)
				var width:=across+.24*absf(along)+.19*along
				var tear:=absf(width+float((j+grain_seed)%3)*.35)
				crevice=tear<1.17 and along>0.
				var grain2:float=posmod(floori(i*.45)*11+floori(j*.39)*13+grain_seed,9)-4
				var bevel:=1.52 if secondary else 1.17
				dist=Vector2(width*bevel,along*.93).length()+.25*grain2
				if crevice:dist*=.61
			var f:float=(dist+float(grain-11)*(.055 if style==2 else .035))/r
			if f>1.08:continue
			mask.set_pixelv(p,Color.WHITE)
			var hole:=.1+.035*level+trauma*.032+(.065 if crater else .0)
			if secondary:hole*=.82
			if crevice and trauma>=3:hole+=.19
			if f+float(grain-10)*.012<hole and (level>=2 or style==3 or crater):
				img.set_pixelv(p,Color.TRANSPARENT)
			else:
				if crater and f>.78:
					img.set_pixelv(p,Color(["180f0c","271915","42302a","a62e12"][grain%4]))
					continue
				if trauma>=3 and f<.86 and (i+grain_seed)%5<3 and posmod(j+grain_seed,5)==1 and grain>3:
					img.set_pixelv(p,Color("d4ae84" if grain%2 else "934333"))
					continue
				var tone:=0 if f<.51 or crevice else (1 if f>.91 or grain<5 else (2+int(grain>13)+int(j>0 and grain>20)))
				img.set_pixelv(p,Color(ink[tone]))

	return [img,mask]

func damaged()->bool:return not marks.is_empty() or not slits.is_empty() or not blows52.is_empty()

# Both the spinning blade and its scar read the same anchor. A hidden
# limb vanishes rather than projecting the cut through to the other side.
func anchor(e:Dictionary,observer:Vector3,point:Vector3,module:int)->Dictionary:
	var site:=contact(e,observer,point,true)
	if site.is_empty():return {}
	var m:Dictionary=site.bind.duplicate()
	m.merge({"pose":site.pose,"pixel":site.pixel,"angle":Rig.index(site.pose)*PI*.25,"module":module})
	return m

func carve(m:Dictionary)->void:
	if m.is_empty():return
	for old in slits:
		if old.zone==m.zone and old.pose==m.pose and old.pixel.distance_to(m.pixel)<1.:return
	slits.append(m.duplicate())
	# Each distinct slit requires a damaging hit. The host HP pool bounds the list.
	cache.clear()
	previous_result=null

func project_slit(m:Dictionary,pose:String,frame:Array,loss:int)->Vector2:
	if loss & m.module:return Rig.VOID
	if m.pose==pose:return m.pixel
	var delta:=wrapf(m.angle-Rig.index(pose)*PI*.25,-PI,PI)
	if pose[-1]!="0" and absf(delta)>1.59:return Rig.VOID
	var p:=Rig.map_to(frame,m)
	if p==Rig.VOID:return p
	if m.zone<2:p.x+=sin(delta)*frame[1][m.zone]*.74
	return p

var seated_pose:=""
var seated_loss:=-1
var seated_frame:Array=[]
func seat(e:Dictionary,m:Dictionary,eye:Vector3,fallback:Vector3)->Vector3:
	var pose:String=e.frame_id
	var spr:Sprite3D=e.sprite
	if m.is_empty() or pose=="" or not Doom.lib.bank.has(pose) or not spr.texture:return fallback
	if pose!=seated_pose or seated_loss!=e.loss:
		seated_pose=pose
		seated_loss=e.loss
		seated_frame=Rig.bones(pose,e.key,pixels(spr.texture),spr.flip_h,e.loss)
	var pt:=project_slit(m,pose,seated_frame,e.loss)
	if pt==Rig.VOID:return Vector3.INF
	var n:=((eye-spr.global_position)*Vector3(1,0,1)).normalized()
	var p:Vector2=pt+Vector2(.5,.5)+Vector2(spr.offset.x,-spr.offset.y)-spr.texture.get_size()*.5
	return spr.global_position+(Vector3(n.z,0,-n.x)*p.x-Vector3.UP*p.y)*float(e.size)*spr.pixel_size+n*.045

static func draw_slit(im:Image,key:String,at:Vector2i,profile:float)->void:
	var radius:=clampi(roundi(im.get_height()*.157*maxf(.32,profile)),3,17)
	var ink:Array=TONES[4 if key in ["BOSS","BOS2"] else (5 if key in ["HEAD","BSPI"] else 0)]
	var bounds:=Rect2i(Vector2i.ZERO,im.get_size())
	for x in range(-radius,radius+1):
		var r:=0 if absi(x)>=radius-1 else (2 if absi(x)<radius*.63 else 1)
		for y in range(-r,r+1):
			var p:=at+Vector2i(x,y)
			if not bounds.has_point(p) or im.get_pixelv(p).a<.45:continue
			var idx:=0 if not y else (1 if y<0 else (3 if y==1 else 2))
			if r==2 and y==1 and x%4==0:idx=4
			im.set_pixelv(p,Color(ink[idx]))

# Melee entries are independent of the six ballistic craters. A mark is bound
# once in unmirrored bone space, then projected like a blade slit. No stored
# full-frame snapshots. A dent belongs to one generation of armour only.
var blows52:Array[Dictionary]=[]
func plate_lost52()->void:
	for i in range(blows52.size()-1,-1,-1):
		if blows52[i].metal:blows52.remove_at(i)
	cache.clear()
	previous_result=null

func record52(e:Dictionary,observer:Vector3,point:Vector3,metal:bool)->void:
	var hit:Dictionary=e.hit52
	var pose:String=e.get("frame_id","")
	if pose=="" or not Doom.lib.bank.has(pose) or not e.sprite.texture:pose=e.key+"A1"
	if not Doom.lib.bank.has(pose):return
	var slot:Array=Doom.lib.bank[pose]
	var current:bool=pose==e.get("frame_id","") and e.sprite.texture!=null
	var image:=pixels(e.sprite.texture if current else slot[0])
	var mirror:bool=slot[1]
	var dims:=image.get_size()
	var frame:=Rig.bones(pose,e.key,image,mirror,e.loss)
	var target:=Rig.pixel(e,observer,point) if current and point.is_finite() else Vector2(dims)*Vector2(.5,.42)
	var reach:=float(dims.y)*(.053 if hit.style==4 else .081)
	var sites:Array[Vector2]=[]
	var adjacent:Dictionary={}
	var shortest:=INF
	for old in blows52:
		var at:=project_slit(old,pose,frame,e.loss)
		if at==Rig.VOID:continue
		sites.append(at)
		if blows52.size()>=24 and old.metal==metal and at.distance_squared_to(target)<shortest:
			shortest=at.distance_squared_to(target)
			adjacent=old
	# On very durable targets deepen an existing mark. Discarding the oldest
	# record could close a hole on the next pose. Keep its axis and seed.
	if blows52.size()>=24 and not adjacent.is_empty() and (shortest<reach*reach*4. or blows52.size()>=32):
		adjacent.pattern.major=true
		adjacent.pattern.extra55=mini(6,int(adjacent.pattern.get("extra55",0))+1)
		cache.clear()
		previous_result=null
		return
	if blows52.size()>=32:return
	var pos:=Rig.VOID
	var best:=INF
	# A fresh, visible point with no competing injury is already optimal.
	var snap:=Vector2i(target.round())
	if Rect2i(Vector2i.ZERO,dims).has_point(snap) and image.get_pixel(dims.x-1-snap.x if mirror else snap.x,snap.y).a>=.65:
		pos=Vector2(snap)
		for at in sites:
			if at.distance_squared_to(pos)<reach*reach:
				pos=Rig.VOID
				break
	# Search locally first. If the aimed limb has been removed use surviving
	# material, even in a hollow, widely spread pose.
	for radius in [maxi(6,ceili(dims.y*.18)),maxi(dims.x,dims.y)]:
		if pos!=Rig.VOID:break
		var centre:=Vector2i(target.clamp(Vector2.ZERO,Vector2(dims)-Vector2.ONE))
		for y in range(maxi(0,centre.y-radius),mini(dims.y,centre.y+radius+1),2 if radius>48 else 1):
			for x in range(maxi(0,centre.x-radius),mini(dims.x,centre.x+radius+1),2 if radius>48 else 1):
				var pt:=Vector2(x,y)
				var cost:=pt.distance_squared_to(target)
				if cost>=best or image.get_pixel(dims.x-1-x if mirror else x,y).a<.65:continue
				for at in sites:cost+=maxf(0.,reach*reach-at.distance_squared_to(pt))*2.7
				if cost<best:
					best=cost
					pos=pt
	if pos==Rig.VOID:return
	var record:=Rig.locate(frame,pos)
	if record.is_empty():return
	serial+=1
	record.merge({"pose":pose,"pixel":pos,"angle":Rig.index(pose)*PI*.25,"module":0,"metal":metal,"pattern":hit.duplicate(),"seed":serial*13+e.generation*23})
	blows52.append(record)
	cache.clear()
	previous_result=null

static func bruise52(im:Image,m:Dictionary,at:Vector2i,id:String)->void:
	var spec:Dictionary=m.pattern
	var dims:=im.get_size()
	var r:=clampi(roundi(dims.y*(.089 if spec.major else .059)*(.72 if spec.splash else 1.)),3,12)
	if spec.has("depth"):r=clampi(roundi(float(dims.y)*(.054+.071*spec.depth)),4,18)
	r+=int(spec.get("extra55",0))
	if spec.style in [1,2] and not spec.has("depth") and not spec.splash:r+=1
	var wide:bool=spec.style in [2,4]
	var axis:=Vector2.from_angle((.84 if spec.has("depth") else 2.16) if spec.style==4 else [-.48,.45,1.31,-.87][spec.step])
	if spec.style==4 and not spec.has("depth"):axis=Vector2.from_angle(2.16)
	if spec.style==2 and not spec.has("depth"):axis=Vector2.from_angle([.28,-.38,1.34][spec.step%3])
	var reach:=r*2 if wide else r+2
	var ink:Array=TONES[4 if id in ["BOSS","BOS2"] else (5 if id in ["HEAD","BSPI"] else 0)]
	if m.metal:ink=["080b12","242332","514538","cf9563","fce299"]
	elif spec.kind==4:ink=["090609","250b09","70220c","ff6b16","ffe787"]
	elif spec.kind==5:ink=[ink[0],ink[1],ink[2],"48a7cd","d4fcff"]
	for y in range(maxi(0,at.y-reach),mini(dims.y,at.y+reach+1)):
		for x in range(maxi(0,at.x-reach),mini(dims.x,at.x+reach+1)):
			var v:=Vector2(x-at.x,y-at.y)
			var a:=v.dot(axis)
			var b:=v.dot(axis.orthogonal())
			var grain:=float((x*29+y*11+x*y*9+int(m.seed))%23)/23.
			var dist:=Vector2(a*.61,b*1.63).length() if wide else v.length()
			# Keep each contact in the source palette, with a torn edge, a short
			# gravity streak and a distinct kerf following the actual saw traverse.
			if spec.has("depth"):
				var ragged:=float(((x>>1)*17+(y>>1)*7+int(m.seed)*3)%13)/13.
				if spec.style==4:
					dist=absf(b)*2.12+maxf(0.,absf(a)-r*.83)*1.24
				elif not wide:
					dist=Vector2(a*1.14,b*.89).length()
					if v.y>0. and (x*5+int(m.seed))%7 in [1,4]:dist*=.79
				dist*=.81+ragged*.41
			var q:float=dist/r+grain*.32
			if q>1.17:continue
			var base:=im.get_pixel(x,y)
			if base.a<.45:continue
			if not m.metal and spec.major and q<.38:
				im.set_pixel(x,y,Color.TRANSPARENT)
			else:
				var level:=0 if q<.61 else (1 if q<.84 else (2 if grain>.13 else 3))
				if q>.84 and y>=at.y and grain<.28:level=4
				if spec.kind==5 and absf(b+roundf(a*.5)-1.)<.85 and q>.6:level=4
				im.set_pixel(x,y,Color(Color(ink[level]),base.a))

# Clamp an authored contact to the closest surviving opaque pixel. A repeated
# hit deepens an open wound at its edge instead of relocating it across the body.
static func contact55(im:Image,uv:Vector2,id:String,weapon:int,beat:int,power:float,frozen:bool)->Vector2:
	var dim:=im.get_size()
	var pt:=Vector2i((uv*Vector2(dim)).round()).clamp(Vector2i.ZERO,dim-Vector2i.ONE)
	var centre:=pt
	var cost:=INF
	for ring in range(maxi(dim.x,dim.y)):
		for y in range(maxi(0,pt.y-ring),mini(dim.y,pt.y+ring+1)):
			for x in range(maxi(0,pt.x-ring),mini(dim.x,pt.x+ring+1)):
				if maxi(absi(y-pt.y),absi(x-pt.x))!=ring or im.get_pixel(x,y).a<.55:continue
				var distance:=Vector2i(x,y).distance_squared_to(pt)
				if distance<cost:
					centre=Vector2i(x,y)
					cost=distance
		if cost<=(ring+1)*(ring+1):break
	if cost==INF:return uv
	var hit:={"step":beat%4,"style":weapon,"major":true,"kind":5 if frozen else weapon,"splash":false,"depth":power}
	bruise52(im,{"pattern":hit,"seed":beat*67,"metal":false},centre,id)
	return Vector2(centre)/Vector2(dim)
