extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Read-only IWAD view. Each instance owns one palette and its decoded resources.
const MAX_PIXELS:=512*512
const BudgetCache=preload("res://budget_cache.gd")
# Keep only the WAD file and a compact offset table on Web, not a second
# copy of every map/music/unused lump alongside the live game.
var low_memory:=OS.has_feature("web")
var backing:FileAccess
var wad52:Dictionary={} # presentation aliases only
var actors_pack:FileAccess
var actor_ranges:Dictionary={}
var actor_cache:=BudgetCache.new()
var image_budget:=BudgetCache.new()

var directory:Dictionary={}
var images:Dictionary={}
var offsets:Dictionary={}
var textures:Dictionary={}
var sounds:Dictionary={}
var defs:Dictionary={}
var patches:Array[String]=[]
var bank:Dictionary={}
var names:Dictionary={}
var pal:PackedByteArray
var sequel:=false
var count:=0
var source:=""
var tex_memory:=0

func open(path:String, roster:Dictionary) -> String:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:return Lex.t("wad.00")
	var size:=f.get_length()
	if size<12 or size>128*1024*1024 or f.get_buffer(4).get_string_from_ascii()!="IWAD":return Lex.t("wad.01")
	var n:=f.get_32()
	var start:=f.get_32()
	if n<1 or n>30000 or start<12 or start+n*16>size:return Lex.t("wad.02")
	f.seek(start)
	var info:=f.get_buffer(n*16)
	if low_memory:backing=f
	if info.size()!=n*16:return Lex.t("wad.03")
	var total:=0
	for i in range(0,n*16,16):
		var at:=info.decode_u32(i)
		var length:=info.decode_u32(i+4)
		var key:=info.slice(i+8,i+16).get_string_from_ascii().to_upper()
		if length+at>size or length>2097152:return Lex.t("wad.04")+key
		total+=length
		if total>192*1024*1024:return Lex.t("wad.05")
		if key.begins_with("D_"):continue
		if low_memory:
			directory[key]=Vector2i(at,length)
		else:
			f.seek(at)
			directory[key]=f.get_buffer(length) if length else PackedByteArray()
	sequel=directory.has_all(["MAP01","MAP30","MAP15","SHT2A0"])
	if not sequel:return Lex.t("wad.06")
	pal=data("PLAYPAL")
	if pal.size()<768 or not parse_textures():return Lex.t("wad.07")
	for k:String in directory:
		if k.length() not in [6,8]:continue
		var m:=k.left(4)
		if not roster.has(m) or k[5] not in "012345678":continue
		var tex:=pic(k)
		if tex==null:return Lex.t("wad.08")+k
		var o:Vector2=offsets[k]
		var dx:=tex.get_width()*.5-o.x
		var dy:=o.y-tex.get_height()
		bank[k.left(6)]=[tex,false,dx,dy]
		names[k.left(6)]=k
		if k.length()==8:names[m+k.right(2)]=k
		if k.length()==8:bank[m+k.right(2)]=[tex,true,-dx,dy]
		count+=1
	# CYMA resolves source material from the local FATT frames only.
	if roster.has("CYMA"):
		for pose:String in bank.keys():
			if pose.begins_with("FATT"):
				var dest:="CYMA"+pose.substr(4)
				bank[dest]=bank[pose]
				names[dest]=names[pose]
	# The new fighter skins share bone motion and original IWAD offsets.
	for dest:String in preload("res://iron40.gd").SKINS:
		if not roster.has(dest):continue
		var donor:String=preload("res://iron40.gd").SKINS[dest]
		for pose:String in bank.keys():
			if pose.left(4)!=donor:continue
			var key:=dest+pose.substr(4)
			bank[key]=bank[pose]
			names[key]=names[pose]
	if not preload("res://actors41.gd").mount(self):return Lex.t("wad.09")
	for m:String in roster:
		var r:Array=roster[m]
		for c:String in r[0]+r[1]+r[2]:
			if not bank.has(m+c+"1"):return Lex.t("wad.10")+m+c
		for c:String in r[3]+r[4]:
			if not bank.has(m+c+"0"):return Lex.t("wad.10")+m+c
	var weapons={"BFGG":"ABC","BFGF":"AB","BFS1":"AB","BFE1":"ABCDEF","BFE2":"ABCD","SHTG":"ABCD","SHTF":"AB","CHGG":"AB","CHGF":"AB","PLSG":"AB","PLSF":"AB","MISG":"AB","MISF":"ABCD","PUNG":"ABCD","SAWG":"ABCD"}
	if sequel:weapons["SHT2"]="ABCDEFGHIJ"
	for k:String in weapons:
		for c:String in weapons[k]:
			if pic(k+c+"0")==null:return Lex.t("wad.11")+k+c
	for k:String in ["STBAR","M_DOOM","TITLEPIC","STFST00","BPAKA0","ARM1A0","MEDIA0","BLUDA0","TFOGA0"]:
		if pic(k)==null:return Lex.t("wad.12")+k
	source=path
	return ""

func data(k:String)->PackedByteArray:
	if backing==null:return directory.get(k,PackedByteArray())
	var entry:Vector2i=directory.get(k,Vector2i.ZERO)
	if entry.y==0:return PackedByteArray()
	backing.seek(entry.x)
	return backing.get_buffer(entry.y)

func parse_textures()->bool:
	var p:=data("PNAMES")
	if p.size()<4 or p.decode_u32(0)>16384 or p.decode_u32(0)*8+4>p.size():return false
	for i in range(p.decode_u32(0)):patches.append(p.slice(4+8*i,12+8*i).get_string_from_ascii().to_upper())
	for k:String in ["TEXTURE1","TEXTURE2"]:
		var t:=data(k)
		if t.is_empty() and k=="TEXTURE2":continue
		if t.size()<4 or t.decode_u32(0)>10000 or t.decode_u32(0)*4+4>t.size():return false
		for i in range(t.decode_u32(0)):
			var at:=t.decode_u32(4+4*i)
			if at+22>t.size():return false
			var key:=t.slice(at,at+8).get_string_from_ascii().to_upper()
			var w:=t.decode_u16(at+12)
			var h:=t.decode_u16(at+14)
			var n:=t.decode_u16(at+20)
			if n>512 or w*h>MAX_PIXELS or w==0 or h==0 or at+22+n*10>t.size():return false
			var layers:Array=[]
			for j in range(at+22,at+22+n*10,10):
				var ix:=t.decode_u16(j+4)
				if ix>=patches.size():return false
				layers.append([patches[ix],Vector2i(t.decode_s16(j),t.decode_s16(j+2))])
			defs[key]=[w,h,layers]
	return true

func patch(k:String)->Image:
	if k.begins_with("@41") and low_memory:
		if images.has(k):
			actor_cache.touch(k)
			return images[k]
		# Never read sprite pixels back from the browser GPU for a wound.
		var block:Vector2i=actor_ranges[k]
		actors_pack.seek(block.x)
		var art:=Image.new()
		if art.load_png_from_buffer(actors_pack.get_buffer(block.y))!=OK:return null
		art.convert(Image.FORMAT_RGBA8)
		for old:String in actor_cache.add(k,art.get_width()*art.get_height()*4,96,3*1024*1024):images.erase(old)
		images[k]=art
		return art
	if images.has(k):
		if low_memory:image_budget.touch(k)
		return images[k]
	var b:=data(k)
	if b.size()<12 or b.size()>1048576 or (not low_memory and tex_memory>48000000):return null
	var r:=_decode_patch(b,pal)
	if r.is_empty():return null
	var pixels:int=r.image.get_width()*r.image.get_height()
	images[k]=r.image
	if low_memory:
		for old:String in image_budget.add(k,pixels*4,160,6*1024*1024):images.erase(old)
		tex_memory=image_budget.used/4
	else:tex_memory+=pixels
	offsets[k]=Vector2(r.offset[0],r.offset[1])
	return r.image

func pic(k:String)->Texture2D:
	if k.begins_with("WARP") and bank.has(k):return bank[k][0]
	if textures.has(k):return textures[k]
	var im:=patch(k)
	if not im:return null
	textures[k]=ImageTexture.create_from_image(im)
	return textures[k]

func wall(k:String)->Texture2D:
	var uid:="@"+k
	if textures.has(uid):return textures[uid]
	var im:Image
	if defs.has(k):
		var r:Array=defs[k]
		im=Image.create_empty(r[0],r[1],false,Image.FORMAT_RGBA8)
		for tile:Array in r[2]:
			var p:=patch(tile[0])
			if not p:
				push_error("Missing patch "+tile[0])
				return null
			var xy:Vector2i=tile[1]
			var dest:=Rect2i(xy,p.get_size()).intersection(Rect2i(Vector2i.ZERO,im.get_size()))
			if dest.has_area():im.blit_rect_mask(p,p,Rect2i(dest.position-xy,dest.size),dest.position)
	else:
		var flat:=data(k)
		if flat.size()!=4096:
			push_error("Unknown material "+k)
			return null
		var px:=PackedByteArray()
		px.resize(4096*4)
		for i in range(4096):
			var j:=int(flat[i])*3
			for c in range(3):px[4*i+c]=pal[j+c]
			px[4*i+3]=255
		im=Image.create_from_data(64,64,false,Image.FORMAT_RGBA8,px)
	if not k.begins_with("SKY"):im.generate_mipmaps()
	textures[uid]=ImageTexture.create_from_image(im)
	return textures[uid]

func sound(k:String)->AudioStreamWAV:
	if sounds.has(k):return sounds[k]
	var raw:=data("DS"+k)
	if raw.size()<9 or raw.decode_u16(0)!=3:return null
	var s:=AudioStreamWAV.new()
	s.mix_rate=clampi(raw.decode_u16(2),4000,48000)
	s.format=AudioStreamWAV.FORMAT_8_BITS
	var pcm:=raw.slice(8,8+mini(raw.decode_u32(4),raw.size()-8))
	for i in range(pcm.size()):pcm[i]=pcm[i]^128
	s.data=pcm
	sounds[k]=s
	return s

static func _decode_patch(src: PackedByteArray, palette: PackedByteArray) -> Dictionary:
	if src.size() < 12:
		return {}
	var w := src.decode_s16(0)
	var h := src.decode_s16(2)
	var left := src.decode_s16(4)
	var top := src.decode_s16(6)
	if w <= 0 or h <= 0 or w > 512 or h > 512 or w * h > MAX_PIXELS or 8 + w * 4 > src.size():
		return {}
	var pixels := PackedByteArray()
	pixels.resize(w * h * 4)
	for x in range(w):
		var p := src.decode_u32(8 + 4 * x)
		if p < 8 + w * 4 or p >= src.size():
			return {}
		var previous: int = -1
		var ended: bool = false
		while p < src.size():
			var y := int(src[p])
			p += 1
			if y == 255:
				ended = true
				break
			if p + 2 > src.size():
				return {}
			var n := int(src[p])
			p += 2
			if p + n + 1 > src.size():
				return {}
			if y <= previous:
				y += previous
			previous = y
			for i in range(n):
				if y + i >= h:
					continue
				var j := (y + i) * w * 4 + x * 4
				var c := int(src[p + i]) * 3
				pixels[j] = palette[c]
				pixels[j + 1] = palette[c + 1]
				pixels[j + 2] = palette[c + 2]
				pixels[j + 3] = 255
			p += n + 1
		if not ended:
			return {}
	var image := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, pixels)
	return {"image": image, "offset": [left, top]}

