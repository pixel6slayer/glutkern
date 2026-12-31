extends RefCounted
## Presentation only. No image is stored outside the player's existing IWAD reader.
## Each tuple is destination cels, corresponding IWAD cels. Directions are preserved.
## The last pair on each line describes the non-rotating poses.
const ROLES = {
	"WARD": ["BOSS","ABCDEFHIJKLMNOPQR","ABCDEFEFFGEEFGFEG","GSTUVWXYZ","GHHIJKLMO"],
	"HUNT": ["BSPI","ABCDEFGHIJKLM","ABDEGHGGHGGHI","NOPQR","JKLNP"],
	"HSHD": ["BSPI","ABCDEFGHIJKL","ABDEGHGGHGGH","",""],
	"PILT": ["SKEL","ABCDEFGHIJ","ABDEGHIJKL","KLMNOPQ","MNNOPPQ"],
	"WHIP": ["SKEL","ABCDEFGHIJKLMNOPQRS","ABCDEFABGHIIJKKJKKL","TUWXYZ","MNNOPQ"],
	"PROW": ["TROO","ABCDEFGHIJKLM","ABCDEFGEEFGGH","NOPQRS","IIJKLM"],
	"MEZB": ["CPOS","ABCDEFGHIJ","ABCDEFEFEF","KLMNOP","HHIJKL"],
	"GRGL": ["SKUL","ABCDEFGHIJKLMNO","ABABCECDCDCABCD","PQRSTUWXYZ[]^","FFGHIJKHIJJKK"],
	"DRON": ["HEAD","ABCDEFGHIJ","AAAABCDCCE","KLMNO","GHIKL"],
	"CANT": ["PAIN","ABCDEFGHIJ","ABCADEFDFG","KLMNO","HIJKM"]
}
# WARD and HUNT are still their original logical actors. No reclassification.
const TINT = {
	"WARD":Color(1.16,.83,.62),"WHIP":Color(1.22,.69,.65),"MEZB":Color(1.18,.92,.72),
	"PROW":Color(.97,.68,1.43),"GRGL":Color(1.08,.88,.69),"HUNT":Color(1.14,.91,.68),
	"HSHD":Color(.62,1.02,1.52),"PILT":Color(1.24,.74,.58),"DRON":Color(.71,1.,1.44),
	"CANT":Color(1.25,.78,.85)
}
const LOCAL = "user://local/actors41.dat"
const SHA = "60ecbfd73cf7e043b7896b35db0d194418b3e1f03856eee63c4e03a56bade6be"

static func local_pack() -> FileAccess:
	if not FileAccess.file_exists(LOCAL):return null
	var f:=FileAccess.open(LOCAL,FileAccess.READ)
	if f==null or f.get_length()!=7711742:
		push_warning("ACTORS52 LOCAL_SIZE_OR_ACCESS -> IWAD")
		return null
	var hash52:=HashingContext.new()
	if hash52.start(HashingContext.HASH_SHA256)!=OK:
		push_warning("ACTORS52 LOCAL_HASH_INIT -> IWAD")
		return null
	while f.get_position()<f.get_length():
		var length:=mini(65536,f.get_length()-f.get_position())
		var b:=f.get_buffer(length)
		if b.size()!=length or hash52.update(b)!=OK:
			push_warning("ACTORS52 LOCAL_READ -> IWAD")
			return null
	if hash52.finish().hex_encode()!=SHA:
		push_warning("ACTORS52 LOCAL_SHA -> IWAD")
		return null
	f.seek(0)
	return f

static func mount(view:RefCounted,partial:=false)->bool:
	var aliases:Dictionary={}
	for id:String in ROLES:
		if partial and id not in ["DRON","CANT"]:continue
		var row:Array=ROLES[id]
		if row[1].length()!=row[2].length() or row[3].length()!=row[4].length():
			push_error("ACTORS52 Invalid mapping "+id)
			return false
		for i in row[1].length():
			for angle in range(1,9):
				aliases[id+row[1][i]+str(angle)]=row[0]+row[2][i]+str(angle)
		for i in row[3].length():
			# Stationary block and pain poses have a front image. Death uses angle 0.
			var src:String=row[0]+row[4][i]+("1" if id=="WARD" and i<3 else "0")
			for angle in (1 if id=="PILT" else 9):
				aliases[id+row[3][i]+str(angle)]=src
	# All seven warp cels are ordinary local effects, not enemies in the roster.
	var warp:Dictionary={}
	for ch:String in ("" if partial else "ABCDEFG"):
		var key:="TFOG"+ch+"0"
		var tex:Texture2D=view.pic(key)
		if tex==null:
			push_warning("ACTORS52 Missing IWAD effect "+key)
			return false
		var offset:Vector2=view.offsets[key]
		warp["WARP"+ch+"0"]=[tex,false,tex.get_width()*.5-offset.x,offset.y-tex.get_height()]
	for k:String in aliases:
		var src:String=aliases[k]
		if view.bank.has(k) or not view.bank.has(src) or not view.names.has(src):
			push_warning("ACTORS52 Invalid IWAD mapping "+k+" -> "+src)
			return false
	# Only commit a complete set. Never mix a partial optional pack with aliases.
	for k:String in aliases:
		view.bank[k]=view.bank[aliases[k]].duplicate()
		view.names[k]=view.names[aliases[k]]
	for k:String in warp:
		view.bank[k]=warp[k]
		view.names[k]="TFOG"+k.right(2)
	view.wad52=aliases
	if not partial:print("ACTORS52 IWAD 8 roles + HSHD/PILT + WARP, ",aliases.size()+warp.size()," references")
	return true

static func tone(frame:String)->Color:
	if frame.begins_with("WARDG"):return Color(.82,.85,1.26)
	return TINT.get(frame.left(4),Color.WHITE)
