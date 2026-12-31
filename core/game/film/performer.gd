extends Node3D
## Runtime wardrobe. Nothing from the IWAD is persisted or placed in res://.
const INK=preload("res://figure.gdshader")
const SMALL_INK=preload("res://figure_mobile.gdshader")
const SUITS={"jade":112,"cobalt":192,"ochre":64,"ash":96,"red":176}
const GLOVE=["19191d","302d29","524539","846957","bc9677","efd0a0"]
var body:=Sprite3D.new()
var caster:=Sprite3D.new()
var ink:=ShaderMaterial.new()
var frames:Dictionary
var who:Dictionary
var pose:="idle"
var since:=0.
var previous:=""
var frame_name:=""
var mirrored:=false
var side:=1
var base_size:=.033
var height:=1.82
var phase:=0.
var lean:=0.
var stage:Node
var foot:=MeshInstance3D.new()
var clip_time:=0.

func setup(info:Dictionary,wardrobe:Dictionary,room:Node)->void:
	who=info
	stage=room
	frames=wardrobe
	phase=info.get("phase",0.)
	height=info.get("height",1.82)
	pose=info.get("pose","idle")
	position=preload("res://film/timeline.gd").vector(info.p)
	rotation.y=deg_to_rad(info.get("yaw",0.))
	for plane in [body,caster]:
		add_child(plane)
		plane.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		plane.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	body.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	body.layers=2
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader=SMALL_INK if stage.trim else INK
	body.material_override=ink
	caster.layers=4
	caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.double_sided=true
	add_child(foot)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.37,.85)*height/1.82
	foot.mesh=plane
	foot.position.y=.018
	foot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shoeshadow:=ShaderMaterial.new()
	shoeshadow.shader=preload("res://foot.gdshader")
	foot.material_override=shoeshadow

func act(what:String,t:float)->void:
	pose=what
	since=t

static func wardrobe_image(key:String,suit:String,gesture:String)->Texture2D:
	var im:Image=Doom.lib.patch(key).duplicate()
	var ramp:=int(SUITS.get(suit,112))
	var pal:PackedByteArray=Doom.lib.pal
	var lookup:Dictionary={}
	for i in 16:
		var j:=3*(i+112)
		var k:=3*(i+ramp)
		lookup[Color8(pal[j],pal[j+1],pal[j+2]).to_rgba32()]=Color8(pal[k],pal[k+1],pal[k+2])
	if ramp!=112:
		for y in im.get_height():
			for x in im.get_width():
				var c:=im.get_pixel(x,y).to_rgba32()
				if lookup.has(c):im.set_pixel(x,y,lookup[c])
	if gesture!="":
		# Five hand-inked clusters join the visible shoulder. One silhouette
		# per beat, in the same 1-pixel grid as the local standing pose.
		var lifted:=gesture.begins_with("radio")
		var index:=int(gesture.right(1))
		var wrist:Vector2i=Vector2i(12,21)
		var elbow:=Vector2i(5,22)
		if lifted:
			wrist=[Vector2i(10,18),Vector2i(9,12),Vector2i(9,8)][index]
		else:
			wrist=[Vector2i(12,19),Vector2i(18,16),Vector2i(24,14)][index]
			elbow=[Vector2i(6,21),Vector2i(8,19),Vector2i(10,17)][index]
		for hand in [false,true]:
			var a:=elbow if hand else Vector2i(5,16)
			var b:=wrist if hand else elbow
			for i in range(24):
				var center:=Vector2i(Vector2(a).lerp(Vector2(b),i/23.).round())
				brush(im,center,["..1221.",".244431","1344441","1233321",".11221."] if not hand else ["..111..",".33332.","1343431","1233321",".11221."])
		brush(im,wrist,[".01110.","1233430","1234330","1123321",".01110."] if lifted else [".011111110","1234444431","1233321110",".12321....","..010....."])
		if lifted:brush(im,wrist+Vector2i(0,-3),["..1..","..1..",".121.",".132.",".121.",".010."])
	return ImageTexture.create_from_image(im)

static func brush(im:Image,center:Vector2i,rows:Array)->void:
	for y in rows.size():
		for x in rows[y].length():
			var p:=center+Vector2i(x-3,y-2)
			if rows[y][x]!="." and Rect2i(Vector2i.ZERO,im.get_size()).has_point(p):
				im.set_pixelv(p,Color(GLOVE[int(rows[y][x])]))

static func portrait(suit:String)->Texture2D:
	var src:Image=wardrobe_image("PLAYA1",suit,"").get_image()
	var im:=Image.create_empty(22,22,false,Image.FORMAT_RGBA8)
	im.blit_rect_mask(src,src,Rect2i(4,0,22,20),Vector2i(0,2))
	return ImageTexture.create_from_image(im)

func choose_frame(actor:String,t:float,dir:int)->Array:
	var seq:String="ABCD"
	var anim:float=t-since+phase
	var letter:="A"
	var gesture:=""
	var marine:=actor=="PLAY"
	if not marine:seq=Doom.ROSTER[actor][0]
	match pose:
		"walk","run":letter=seq[int(anim*(10. if pose=="run" else 6.))%seq.length()]
		"fire","aim":
			var strike:String="EF" if marine else Doom.ROSTER[actor][1]
			letter=strike[0] if pose=="aim" else strike[mini(int((t-since)*8.),strike.length()-1)]
		"hurt":letter="G" if marine else Doom.ROSTER[actor][2]
		"down":
			var falls:String="HIJKLMN" if marine else Doom.ROSTER[actor][3]
			letter=falls[mini(int((t-since)*9.),falls.length()-1)]
			dir=0
		"radio","point":
			if dir==1:gesture=pose+str(clampi(int((t-since)*10.),0,2))
		"float":letter=seq[int(anim*3.)%seq.length()]
	if not marine:
		var key:=actor+letter+str(dir)
		if not Doom.lib.bank.has(key):key=actor+letter+"1"
		frame_name=key
		return Doom.lib.bank[key]
	var flip:=dir>=6
	var view:=10-dir if flip else dir
	var lump:="PLAY"+letter+str(view)
	if view in [2,3,4]:lump+=letter+str(10-view)
	if not Doom.lib.directory.has(lump):lump="PLAYA1"
	var suit:String=who.get("suit","jade")
	var key:=lump+suit+gesture
	frame_name=lump
	if not frames.has(key):frames[key]=wardrobe_image(lump,suit,gesture)
	var tex:Texture2D=frames[key]
	var ofs:Vector2=Doom.lib.offsets[lump]
	return [tex,flip,(tex.get_width()*.5-ofs.x)*(-1 if flip else 1),ofs.y-tex.get_height()]

func sample(cam:Camera3D,t:float,pulse:float)->void:
	if not visible:return
	var ray:=cam.global_position-global_position
	var now:=atan2(ray.x,ray.z)-global_rotation.y
	side=1+posmod(roundi(now/(PI*.25)),8)
	var actor:String=who.get("type","PLAY")
	var row:=choose_frame(actor,t,side)
	var unit:=height/(56. if actor=="PLAY" else float(Doom.lib.bank[actor+"A1"][0].get_height()))
	var wobble:=sin(t*2.7+phase)*.012
	if pose=="float":wobble=sin(t*1.63+phase)*.115
	if pose=="down":wobble=0.
	if pose=="nod":wobble=-.105*pow(sin(minf((t-since)*5.,PI)),2.)
	if pose=="fire":wobble+=.038*exp(-9.*(t-since))
	for s in [body,caster]:
		s.texture=row[0]
		s.flip_h=row[1]
		s.offset.x=row[2]
		s.pixel_size=unit
		s.position.y=(s.texture.get_height()*.5+row[3]+(4. if actor=="PLAY" else 2.))*unit+wobble
	mirrored=row[1]
	caster.look_at(stage.warm_light.global_position,Vector3.UP)
	caster.rotation.x=0.
	caster.rotation.z=0.
	foot.visible=pose!="float"
	ink.set_shader_parameter("frame",row[0])
	ink.set_shader_parameter("reverse",-1. if mirrored else 1.)
	ink.set_shader_parameter("main_edge",stage.accent)
	ink.set_shader_parameter("bounce",stage.rim)
	var col:=Color(who.get("tint","f1ecdf"))
	var brightness:float=.77+.28*clampf(1.-ray.length()/20.,0.,1.)
	if pose=="fire" and t-since<.18:brightness+=.65
	ink.set_shader_parameter("response",Vector3(col.r,col.g,col.b)*brightness+Vector3(1.,.51,.22)*pulse)
