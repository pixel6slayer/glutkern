extends RefCounted
## Cut in the coordinates of the wound-painted frontal pose at each contact.
## Pixels are partitioned by a half plane, with no interpolation or opaque fill.
## Each successive cut works only on the part still attached to the actor.
const Ink=preload("res://finish_book.gd")
var original:Texture2D
var visible:ImageTexture
var remaining:Image
var cells:Array=[]
var centre:=Vector2.ZERO
var dim:=Vector2.ZERO
var launched:=0
var cuts:=0
var source_bytes:=0
var frozen:=false
var staged:=false
var keep_masks:=false
var audit:Array=[]
var removed55:=PackedInt32Array()
var max_us:=0

func start(e:Dictionary,tex:Texture2D,pixels:Image)->void:
	original=tex
	frozen=e.frozen>0.
	remaining=pixels.duplicate()
	if remaining.get_format()!=Image.FORMAT_RGBA8:remaining.convert(Image.FORMAT_RGBA8)
	dim=Vector2(remaining.get_size())
	source_bytes=remaining.get_data_size()
	visible=ImageTexture.create_from_image(remaining)
	if keep_masks:audit.append(remaining.duplicate())

# Place the cut through an anatomical landmark, constrained to a populated
# projection interval. A missing cannon or a pre-existing hole cannot generate
# an empty chip. A sparse histogram is sufficient to guide the exact scanlines.
func split(im:Image,deg:float,bias:Vector2,ratio:float,blood:String)->Array:
	var rect:=im.get_used_rect()
	if rect.size.x<2 or rect.size.y<2:return []
	var axis:=Vector2.RIGHT.rotated(deg_to_rad(deg))
	var n:=Vector2(-axis.y,axis.x)
	var bins:=PackedInt32Array()
	var offset:=int(dim.x+dim.y)+2
	bins.resize(2*offset+3)
	var count:=0
	var step:=clampi(int(sqrt(rect.get_area()/390.)),1,6)
	var y0:=rect.position.y
	var y1:=rect.end.y
	var x0:=rect.position.x
	var x1:=rect.end.x
	for y in range(y0,y1,step):
		for x in range(x0,x1,step):
			if im.get_pixel(x,y).a<.45:continue
			bins[offset+roundi(n.x*x+n.y*y)]+=1
			count+=1
	if count<2:return []
	var low:=0
	var high:=0
	var sum:=0
	for k in bins.size():
		sum+=bins[k]
		if sum<maxf(1.,count*(ratio-.066)):low=k+1
		if sum>=count*(ratio+.066):
			high=k
			break
	var line:=clampf(n.dot(bias),low-offset,high-offset)+.01
	var chunk:=Image.create_empty(int(dim.x),int(dim.y),false,Image.FORMAT_RGBA8)
	var ramp:Array=Ink.BLOOD[blood]
	var width:=absf(n.x)>.00001
	for y in range(y0,y1):
		var xcut:=clampi(ceili((line-y*n.y)/n.x),x0,x1) if width else (x1 if y*n.y<line else x0)
		var left:bool=n.x>=0.
		var begin:=x0 if left else xcut
		var end:=xcut if left else x1
		if end>begin:
			var row:=Rect2i(begin,y,end-begin,1)
			chunk.blit_rect(im,row,row.position)
			im.fill_rect(row,Color.TRANSPARENT)
		# A one-pixel ridge on both sides, only where the source was opaque.
		var span:=clampi(ceili(absf(n.y)/maxf(.001,absf(n.x))),1,8)
		if xcut in [x0,x1] and minf(absf(n.dot(Vector2(x0,y))-line),absf(n.dot(Vector2(x1,y))-line))>1.3:continue
		for x in range(maxi(xcut-span,x0),mini(xcut+span,x1)):
			if absf(n.x*x+n.y*y-line)>1.21:continue
			var target:=chunk if x>=begin and x<end else im
			if target.get_pixel(x,y).a<.45:continue
			var k:=posmod(x*31+y*7+x*y,19)
			var col:=Color("c2faff") if frozen else Color(ramp[4 if k==1 else k%4])
			target.set_pixel(x,y,col)
	var box:=chunk.get_used_rect()
	if not box.has_area():return []
	if not im.get_used_rect().has_area():
		im.blit_rect(chunk,box,box.position)
		return []
	var mid:=Vector2(rect.get_center())
	centre=mid+n*(line-mid.dot(n))
	return [chunk,-n]

func add(im:Image,outward:Vector2,final:bool)->void:
	var rect:=im.get_used_rect()
	if not rect.has_area():return
	var tex:=ImageTexture.create_from_image(im.get_region(rect))
	var mid:=Vector2(rect.position)+Vector2(rect.size)*.5
	cells.append({"tex":tex,"mid":mid,"dir":outward,"last":final})
	if keep_masks:audit.append(im.duplicate())

func cut(deg:float,landmark:Vector2,steps_left:int,rank:int,blood:String,secondary:bool)->void:
	var started:=Time.get_ticks_usec()
	var ratio:=clampf(.96/(steps_left+1),.138,.48)
	var part:=split(remaining,deg,landmark*dim,ratio,blood)
	if part.is_empty():part=split(remaining,deg+72.,landmark*dim,.46,blood)
	if not part.is_empty():
		var a:Image=part[0]
		var normal:Vector2=part[1]
		var target:=centre
		if secondary and rank>=1:
			var sub:=split(a,deg+82.,Vector2(a.get_used_rect().get_center()),.46,blood)
			if not sub.is_empty():add(sub[0],normal.rotated(-.63),false)
		add(a,normal.rotated(.57 if secondary else 0.),false)
		centre=target
		cuts+=1
	if steps_left==1:add(remaining,Vector2(.0,1.),true)
	elif not staged:visible.update(remaining)
	max_us=maxi(max_us,Time.get_ticks_usec()-started)

func release(m:Node,e:Dictionary,strength:float)->void:
	var r=m.pieces
	var s:Sprite3D=e.sprite
	var basis:Basis=m.h.player.global_basis.orthonormalized()
	var px:float=s.pixel_size*e.size
	var origin:Vector3=e.node.global_position+Vector3.UP*(s.position.y*float(e.size))+basis.x*s.offset.x*px
	var ground:Vector3=e.node.global_position
	var down:Dictionary=m.fight.cast_segment(ground+Vector3.UP*.34,ground+Vector3.DOWN*18.,false)
	if down.wall:ground=down.point
	else:ground.y-=18.
	for cell:Dictionary in cells:
		var delta:Vector2=(cell.mid-dim*.5)*px
		var pos:=origin+basis.x*delta.x-Vector3.UP*delta.y
		var obj:Sprite3D=r.sprite(cell.tex,pos,px)
		obj.global_basis=basis
		obj.layers=s.layers
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if frozen:r.frost_piece(obj,cell,s)
		var dir:Vector2=(cell.dir*.74+delta.normalized()*.58).normalized()
		var v:=Vector3(dir.x*3.1,-dir.y*2.15+.94,-.46-1.6*absf(dir.y))
		var spin:=Vector3(1.52*dir.y,.86*dir.x,-3.3*dir.x+(.84 if launched%2 else -.84))
		if cell.last:
			v=Vector3(.32*dir.x,.58,-1.7)
			spin=Vector3(-2.31,.38,.16)
		var radius:=minf(cell.tex.get_height()*px*.32,.24)
		r.parts.append({"obj":obj,"age":0.,"life":1.02+.025*m.plan.rank49,"vel":basis*(v*strength),"spin":spin,"base":basis,"floor":ground.y+radius,"radius":radius,"contact":m.contact-pos,"ink":m.plan.blood,"fall":false,"large":cell.last,"pixel":px,"quiet":frozen or launched%2==1})
		launched+=1
		if cell.last:
			r.emitted=launched
			r.signature=hash([m.plan.id,m.plan.variant,m.plan.loss,launched])
			if not frozen and down.wall:r.pool(ground,m.plan.blood,.03*e.size)
	cells.clear()

