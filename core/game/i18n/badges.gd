extends RefCounted
## Pixel art is composed at runtime from the mounted game data and original glyphs.
## Reuse the same texture on the pickup and on the draft card.
const Loot=preload("res://i18n/rewards.gd")
const INK=Color("050d16")
const PAPER=Color("fff3d4")
const ORANGE=Color("ff8c43")
const AQUA=Color("70e8ff")
const JADE=Color("76f4bf")
var cache:Dictionary={}

func ink(id:String)->Color:
	if id[0]=="z":return Color(["ffb64f","ffe495","ff834d","79dcff"][int(id[1])])
	if id[0]=="b":return ORANGE
	if id[0] in ["i","x","m"]:return AQUA
	if id[0] in ["p","f","g"]:return ORANGE
	if id[0] in ["h","r","a","u","+"]:return JADE
	return Color("ffbf64")

func base(c:Node,id:String)->Texture2D:
	if id[0] in ["w","m","t","x"]:return c.slot_art(c.h.story.owner(id))
	match id[0]:
		"s","z":return preload("res://shield/shield_pickup_angle.png")
		"i":return c.gear_fx.icons.i1
		"g":return c.gear_fx.icons.frag
		"f":return c.gear_fx.icons[id]
		"p","b":return haft52(id[1]=="3") if id.begins_with("b2") or id.begins_with("b3") else gauntlet()
		"h":return Doom.gfx("MEDIA0")
		"r":return Doom.gfx("ARM1A0")
	match id:
		"+bfg":return Doom.gfx("CELPA0")
		"+aid","+hp","+medpack":return Doom.gfx("MEDIA0")
		"+armor","+armory":return Doom.gfx("ARM1A0")
	return Doom.gfx("BPAKA0")

func get_icon(c:Node,id:String)->Texture2D:
	if cache.has(id):return cache[id]
	var shape:Array=Loot.DATA[id]
	var tint:=ink(id)
	var icon:=Image.create_empty(112,56,false,Image.FORMAT_RGBA8)
	var src:Image=base(c,id).get_image()
	if src.is_compressed():src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var crop:=src.get_used_rect()
	if crop.has_area():src=src.get_region(crop)
	var scale:=minf(72./src.get_width(),40./src.get_height())
	var d:=Vector2i(maxi(1,roundi(src.get_width()*scale)),maxi(1,roundi(src.get_height()*scale)))
	src.resize(d.x,d.y,Image.INTERPOLATE_NEAREST)
	var p:=Vector2i(39,24)-d/2
	for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(0,2)]:
		for y in d.y:
			for x in d.x:
				if src.get_pixel(x,y).a>.35:icon.set_pixelv(p+Vector2i(x,y)+delta,INK)
	icon.blend_rect(src,Rect2i(Vector2i.ZERO,d),p)
	var mark:=glyph(shape[5],tint)
	mark.resize(42,42,Image.INTERPOLATE_NEAREST)
	icon.blend_rect(mark,Rect2i(0,0,42,42),Vector2i(69,3))
	if id[0]=="x":
		var sub:=glyph(Loot.DATA["m"+id.substr(1,id.length()-2)][5],PAPER)
		icon.blend_rect(sub,Rect2i(0,0,21,21),Vector2i(1,30))
	var max_rank:int=shape[4]
	for j in max_rank:
		var x:=91-max_rank*6+j*12
		icon.fill_rect(Rect2i(x-1,46,12,8),INK)
		icon.fill_rect(Rect2i(x,47,10,6),tint if j<shape[3] else Color("374655"))
		if j<shape[3]:icon.fill_rect(Rect2i(x+1,48,8,2),PAPER)
	cache[id]=ImageTexture.create_from_image(icon)
	return cache[id]

# Integer geometry, shared palette, one verb per badge. Distinct silhouettes survive grayscale.
func stroke(im:Image,points:Array,col:Color,thick:=2)->void:
	for j in range(2,points.size(),2):
		var a:=Vector2(points[j-2],points[j-1])
		var b:=Vector2(points[j],points[j+1])
		var n:=maxi(1,absi(int(b.x-a.x)))
		n=maxi(n,int(absf(b.y-a.y)))
		for i in n+1:
			var p:=Vector2i(a.lerp(b,float(i)/n).round())
			im.fill_rect(Rect2i(p,Vector2i(thick,thick)),col)
func circle(im:Image,x:int,y:int,r:int,col:Color,w:=2)->void:
	for dy in range(-r,r+1):
		for dx in range(-r,r+1):
			var d:=Vector2(dx,dy).length()
			if d<=float(r)+.35 and d>float(r-w)+.35:im.set_pixel(x+dx,y+dy,col)
func flame(im:Image)->void:
	for j in 13:
		var span:=mini(6,mini(j/2+1,14-j))
		var x:=10+(1 if j<4 else 0)
		im.fill_rect(Rect2i(x-span,j+4,2*span,1),ORANGE)
	stroke(im,[5,13,5,8,8,11,11,4,13,11,15,8,15,14],ORANGE)
	stroke(im,[8,15,10,10,12,15,9,15],PAPER)
func glyph(kind:String,col:Color)->Image:
	var im:=Image.create_empty(21,21,false,Image.FORMAT_RGBA8)
	for y in 21:
		var bevel:=maxi(0,absi(10-y)-6)
		im.fill_rect(Rect2i(bevel,y,21-bevel*2,1),INK)
		if y in [1,19]:im.fill_rect(Rect2i(4,y,13,1),col)
		elif y>1 and y<19:
			for x in [bevel+1,19-bevel]:im.set_pixel(x,y,col)
	var hot:=PAPER
	match kind:
		"crack61","rift61","brand61":
			stroke(im,[4,13,7,13,10,9,13,13,16,13],col)
			if kind=="brand61":flame(im)
			elif kind=="crack61":stroke(im,[8,16,12,11,8,9,13,4],hot)
			else:
				stroke(im,[5,9,5,5,9,5],hot)
				stroke(im,[15,9,15,5,11,5],hot)
		"pair61","trio61","fan61":
			stroke(im,[8,15,4,7,8,10],col)
			stroke(im,[12,15,16,7,12,10],col)
			if kind!="pair61":stroke(im,[10,15,10,4],hot)
			if kind=="fan61":
				for x in [6,14]:stroke(im,[x,4,x,6],hot)
		"clip61":
			for x in [5,9,13]:
				im.fill_rect(Rect2i(x,7,3,9),col)
				im.fill_rect(Rect2i(x+1,5,1,6),hot)
		"care61":
			circle(im,10,10,6,col,1)
			im.fill_rect(Rect2i(9,6,3,9),hot)
			im.fill_rect(Rect2i(6,9,9,3),hot)
		"burst61":
			for y in [6,10,14]:stroke(im,[4,y,12,y,15,y-2],hot if y==10 else col)
		"coil61","nova61","bolt61":
			if kind=="coil61":circle(im,10,10,6,col,1)
			elif kind=="nova61":
				for x in [-1,1]:
					for y in [-1,1]:stroke(im,[10+4*x,10+3*y,10+6*x,10+5*y],col)
			else:stroke(im,[4,10,8,10,10,6,13,10,16,10],col)
			stroke(im,[12,4,8,10,12,10,8,16],hot)
		"teeth":
			stroke(im,[4,13,12,5,16,5,16,9,8,17,4,13],col)
			stroke(im,[7,13,14,6,14,8,8,14],hot)
			for i in 4:im.set_pixel(5+2*i,10-2*i,col)
		"saw":
			circle(im,10,10,6,col,2)
			stroke(im,[7,9,10,6,13,9,10,14,7,9],hot)
		"open":
			stroke(im,[7,10,7,6,9,4,12,4,14,6,14,7],col)
			im.fill_rect(Rect2i(5,10,10,6),hot)
			im.fill_rect(Rect2i(9,11,2,4),INK)
		"area","lifearea":
			circle(im,10,10,7,col,1)
			circle(im,10,10,4,hot,1)
			stroke(im,[10,10,16,4,12,4,16,4,16,8],hot)
			if kind=="lifearea":
				im.fill_rect(Rect2i(3,10,8,8),INK)
				im.fill_rect(Rect2i(6,11,2,6),JADE)
				im.fill_rect(Rect2i(4,13,6,2),JADE)
		"damage","firehit","icehit":
			stroke(im,[4,13,11,6,13,9,16,4,15,11,12,10,9,15,8,12,4,13],hot)
			stroke(im,[5,5,7,7,5,8,7,9],AQUA if kind=="icehit" else ORANGE if kind=="firehit" else col)
			if kind=="icehit":stroke(im,[4,6,8,6,6,6,6,4,6,9],AQUA)
			if kind=="firehit":stroke(im,[4,8,6,3,8,8,4,8],ORANGE)
		"clock","cool","burntime":
			circle(im,10,10,6,hot)
			stroke(im,[9,6,9,10,12,12],col)
			if kind=="cool":stroke(im,[3,7,3,3,7,3,3,3,6,6],col)
			if kind=="burntime":stroke(im,[11,16,13,10,16,16,11,16],ORANGE)
		"speed","cone","choke":
			for x in [4,10]:
				if kind=="speed":stroke(im,[x,5,x+5,10,x,15],hot if x==10 else col)
			if kind!="speed":
				for y in [4,10,16]:
					var yt:=int(10+(y-10)*.33)
					stroke(im,[4,y,14,yt] if kind=="choke" else [4,yt,14,y],hot,1)
					im.fill_rect(Rect2i(14,(yt if kind=="choke" else y)-1,3,3),col)
		"health":
			im.fill_rect(Rect2i(8,4,5,13),hot)
			im.fill_rect(Rect2i(4,8,13,5),hot)
		"armor","firearmor":
			stroke(im,[4,5,10,4,15,5,14,12,10,16,5,12,4,5],hot)
			if kind=="firearmor":stroke(im,[8,11,10,6,12,11,8,11],ORANGE)
		"ammo","saving","refund":
			for x in [5,9,13]:
				im.fill_rect(Rect2i(x,8,3,7),hot)
				im.set_pixel(x+1,7,col)
				im.fill_rect(Rect2i(x,16,3,1),col)
			if kind=="saving":stroke(im,[5,4,14,4],col)
			if kind=="refund":stroke(im,[4,6,7,3,4,6,14,6,16,9],col)
		"retain":
			flame(im)
			im.fill_rect(Rect2i(4,12,13,5),INK)
			for x in [5,9,13]:im.fill_rect(Rect2i(x,13,3,3),hot)
		"magnet":
			stroke(im,[4,6,4,12,7,15,12,15,15,12,15,6],hot,3)
			for x in [4,15]:im.fill_rect(Rect2i(x,4,3,3),col)
			stroke(im,[10,5,10,11,8,9,10,11,12,9],col,1)
		"core","blast","freeze":
			if kind=="core":circle(im,10,10,7,col)
			for a in 8:
				var v:=Vector2.RIGHT.rotated(a*PI/4.)
				var end:=v*(5 if kind=="core" else 7)
				stroke(im,[10,10,10+roundi(end.x),10+roundi(end.y)],hot if a%2 else col,1 if kind=="freeze" else 2)
			if kind=="freeze":
				for p in [[6,4,10,7,14,4],[6,16,10,13,14,16],[4,6,7,10,4,14],[16,6,13,10,16,14]]:stroke(im,p,AQUA,1)
			if kind=="blast":circle(im,10,10,4,ORANGE)
		"scope","lock":
			circle(im,10,10,5,hot,1)
			for p in [[10,3,10,7],[10,13,10,16],[3,10,7,10],[13,10,16,10]]:stroke(im,p,col,1)
			if kind=="lock":
				for x in [6,10,14]:im.fill_rect(Rect2i(x,9,2,3),hot)
			else:im.fill_rect(Rect2i(9,9,3,3),hot)
		"sticky":
			circle(im,9,12,5,hot)
			stroke(im,[10,6,12,4,15,5],col)
			im.fill_rect(Rect2i(8,11,3,3),ORANGE)
		"hook":stroke(im,[12,4,12,12,10,15,6,15,4,12,4,9,7,11],hot)
		"blade":stroke(im,[4,16,10,7,16,4,13,10,4,16,10,11],hot)
		"chain":
			for p in [[6,14],[14,6]]:circle(im,p[0],p[1],3,hot)
			stroke(im,[7,13,12,8],col)
		"remote":
			im.fill_rect(Rect2i(5,9,6,8),hot)
			im.fill_rect(Rect2i(7,11,2,2),ORANGE)
			for p in [[8,8,8,4],[11,7,13,9],[12,4,16,8]]:stroke(im,p,col)
		"punch":
			for x in [4,7,10,13]:im.fill_rect(Rect2i(x,5+int(x==4),2,7),hot)
			im.fill_rect(Rect2i(5,10,10,5),hot)
			im.fill_rect(Rect2i(4,11,5,2),col)
		"wing":stroke(im,[4,4,16,7,11,8,14,10,8,11,10,13,5,16,4,4],hot)
		"break":
			circle(im,10,10,6,col)
			stroke(im,[12,3,8,9,12,10,7,16],hot)
		"flame":flame(im)
		"stop":
			for x in [5,12]:im.fill_rect(Rect2i(x,5,4,11),hot)
		_:push_error("Unknown glyph "+kind)
	return im

# A cropped first-person punch sprite reads as a forearm at icon size.
# Draw a closed gauntlet from the front so its four knuckles survive downscaling.
func gauntlet()->Texture2D:
	var rows=[
		"      ooAllAoo       ",
		"  oAllABAllABAllAo   ",
		" oAlhhABlhhABlhhABAAo",
		" oAhhhABhhhABhhhABlho",
		" oABBBABBBBABBBBABhho",
		" oAoAAoooAAooAAooBBBo",
		"ooBoffffooooBBBoBBBAo",
		"oAofhllfffggooooAAAo ",
		"oAofhhhhhffgofffooo  ",
		"oBAoggggfffofhhgoAo  ",
		" oBAooooooogffggoAo  ",
		" oBBBAffgggggggoAo   ",
		"  oBBBAAfooooooAo    ",
		"   oBBllAAAAAABBo    ",
		"   oAAooAAAAooAAo    ",
		"   ollffgllgffhho    ",
		"   oBBgggBBgggABo    ",
		"   oAAAAAAAAAAAAo    ",
		"    oooooooooooo     "
	]
	var inks={"o":INK,"A":Color("65503f"),"B":Color("332b2c"),"l":Color("d4ae7a"),"h":Color("a9805d"),"f":Color("ff6931"),"g":Color("aa3221")}
	var im:=Image.create_empty(21,19,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key:String=rows[y][x]
			if key!=" ":im.set_pixel(x,y,inks[key])
	return ImageTexture.create_from_image(im)

func haft52(mace:bool)->Texture2D:
	var im:=Image.create_empty(46,27,false,Image.FORMAT_RGBA8)
	var accent:=Color("d59aff") if mace else ORANGE
	stroke(im,[3,22,22,10],Color("563932"),5)
	stroke(im,[3,22,22,10],Color("e2ad65"),2)
	for j in 4:stroke(im,[5+j*4,20-j*2,8+j*4,24-j*2],INK,1)
	if mace:
		stroke(im,[21,5,39,14,33,22,19,15,21,5],Color("635665"),4)
		for j in 3:
			stroke(im,[21+j*5,5+j*2,24+j*5,1+j*2,26+j*5,7+j*2,21+j*5,15+j*2],PAPER)
			stroke(im,[23+j*5,8+j*2,21+j*5,12+j*2],accent)
	else:
		for j in 4:circle(im,23+j*3,11+(j%2),2,PAPER,1)
		circle(im,36,13,6,Color("925534"),6)
		for j in 8:
			var p:=Vector2.from_angle(j*PI/4.)
			stroke(im,[36+p.x*4,13+p.y*4,36+p.x*8,13+p.y*8],PAPER)
		circle(im,36,13,3,accent,2)
	return ImageTexture.create_from_image(im)
