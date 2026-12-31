extends RefCounted
## Pure view state, one owner per display. No action polling, story or run data.
const CLASSIC:=&"classic"
const ETERNAL:=&"eternal"
const Reach=preload("reach.png")
const PIVOT:=Vector2(64,85)
const CHANNELS={
	&"pull":&"reach33",&"climb":&"reach33",
	&"pump_front":&"support33",&"pump_side":&"support33",&"cannon_side":&"support33",
	&"pump_legacy":&"stock",&"double_reload":&"stock",&"blade":&"stock",
	&"glory":&"stock",&"finisher":&"stock",&"saw":&"stock",&"shield_return":&"stock",
	&"blood":&"stock",&"punch":&"stock",&"combo":&"stock",&"fixed_weapon":&"stock",
	&"bar":&"none",&"use":&"none",&"cannon_front":&"none",&"refill":&"none"
}
var _study:StringName=&""
var _cells:Array[Texture2D]=[]

# Local inspection only. Empty restores the mode default. The profile does
# not know about the study, and no preference is written by a fixture.
func preview(id:StringName)->bool:
	if id not in [&"",CLASSIC,ETERNAL]:return false
	_study=id
	return true

func skin(demake:bool)->StringName:
	if _study!=&"":return _study
	return ETERNAL if demake else CLASSIC

func family(demake:bool,channel:StringName)->StringName:
	var set_id:StringName=CHANNELS.get(channel,&"stock")
	if set_id==&"none":return set_id
	return set_id if skin(demake)==ETERNAL else &"stock"

func _pack()->bool:
	if _cells.size()==8:return true
	var a:=Reach.get_image()
	if a==null or a.get_size()!=Vector2i(512,512):return false
	if a.is_compressed() and a.decompress()!=OK:return false
	var temp:Array[Texture2D]=[]
	for i in 8:
		var frame:=a.get_region(Rect2i(128*(i%4),256*(i>>2),128,256))
		if frame.get_pixelv(Vector2i(PIVOT)).a!=1.:return false
		var cell:=ImageTexture.create_from_image(frame)
		cell.set_meta(&"cell33",i)
		temp.append(cell)
	_cells=temp
	return true

func movement(demake:bool,channel:StringName)->bool:
	return family(demake,channel)==&"reach33" and _pack()

func put(rig:RefCounted,arm:TextureRect,side:float,pose:int,at:Vector2,scale:float,angle:float)->void:
	var frame:=_cells[pose+(4 if side>0. else 0)]
	arm.self_modulate=Color.WHITE
	# I61's painted forearm is already diagonal inside its cell.
	rig.put(arm,frame,PIVOT,at,scale,1.,angle-side*.72)

func support_ready(demake:bool)->bool:
	return family(demake,&"pump_side")==&"support33" and family(demake,&"pump_front")==&"support33" and family(demake,&"cannon_side")==&"support33"

# Packed decals only cover opaque glove pixels. Never modify source textures.
static func support(slide:Image,front:Image,hc:Image)->bool:
	if slide.get_size()!=Vector2i(264,486) or front.get_size()!=Vector2i(161,448) or hc.get_size()!=Vector2i(264,342):return false
	var sheet:=preload("inlay.png").get_image()
	if sheet==null or sheet.get_size()!=Vector2i(176,152):return false
	if sheet.is_compressed() and sheet.decompress()!=OK:return false
	for image in [slide,front,hc]:image.convert(Image.FORMAT_RGBA8)
	slide.blit_rect_mask(sheet,sheet,Rect2i(0,0,109,70),Vector2i(0,416))
	front.blit_rect_mask(sheet,sheet,Rect2i(110,0,62,56),Vector2i(0,392))
	hc.blit_rect_mask(sheet,sheet,Rect2i(0,81,109,70),Vector2i(0,110))
	return true
