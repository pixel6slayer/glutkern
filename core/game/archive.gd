extends Node
const Lex=preload("res://i18n/lex.gd")
## One complete archive per game. Never mix sprite families or palettes.
const FileView:=preload("res://doom_wad.gd")
# walk, attack, pain, death, extreme death, alert, death sound, II only
const ROSTER={
"WHIP":["ABCD","IJKLMNOPQR","S","TUWXYZ","","DMSIT","DMPAIN",true],
"PROW":["ABCD","EFGHIJKL","M","NOPQRS","","BGSIT1","BGDTH1",true],
"MEZB":["ABCD","EFGHIJ","E","KLMNOP","","POSIT2","PODTH2",true],
"GRGL":["ABCD","EFGHIJKLMNO","F","PRSTU","QWX","BGSIT1","BGDTH1",true],
"DRON":["ABCD","EFGHI","J","KLMNO","","BGSIT1","BGDTH1",true],
"CANT":["ABCD","EFGHI","J","KLMNO","","VILSIT","VILDTH",true],
"VIGI":["ABCD","EFG","H","IJKLMNO","","KNTSIT","KNTDTH",true],
"REGN":["ABCDEF","GHIJKLMNOP","Q","RSTUVWXYZ","","VILSIT","VILDTH",true],
"PAIN":["ABC","DEF","G","HIJKLM","","PESIT","PEDTH",true],
"SKUL":["AB","CD","E","FGHIJK","","SKLATK","SKLDTH",false],
"WARD":["ABCD","HIJKLMNOPQR","S","SUVWXYZ","","BRSSIT","BRSDTH",true],
"HUNT":["ABCD","EFGHIJKL","M","NOPQR","","SKESIT","SKEDTH",true],
"IRON":["ABCD","EFG","H","IJKLMNO","","BRSSIT","BRSDTH",true],
"TROO":["ABCD","EFG","H","IJKLM","NOPQRSTU","BGSIT1","BGDTH1",false],
"POSS":["ABCD","EF","G","HIJKL","MNOPQRSTU","POSIT1","PODTH1",false],
"SPOS":["ABCD","EF","G","HIJKL","MNOPQRSTU","POSIT2","PODTH2",false],
"SARG":["ABCD","EFG","H","IJKLMN","","SGTSIT","SGTDTH",false],
"HEAD":["A","BCD","E","GHIJKL","","CACSIT","CACDTH",false],
"BOSS":["ABCD","EFG","H","IJKLMNO","","BRSSIT","BRSDTH",false],
"CYBR":["ABCD","EF","G","HIJKLMNOP","","CYBSIT","CYBDTH",false],
"CPOS":["ABCD","EF","G","HIJKL","MNOPQRST","POSIT3","PODTH3",true],
"BOS2":["ABCD","EFG","H","IJKLMNO","","KNTSIT","KNTDTH",true],
"FATT":["ABCDEF","GHI","J","KLMNOPQRST","","MANSIT","MANDTH",true],
"SKEL":["ABCDEF","JK","L","MNOPQ","","SKESIT","SKEDTH",true],
"SPID":["ABCDEF","GH","I","JKLMNOPQRS","","SPISIT","SPIDTH",true],
"VILE":["ABCDEF","GHIJKLMNOP","Q","RSTUVWXYZ","","VILSIT","VILDTH",true],
"CYMA":["ABCDEF","GHI","J","KLMNOPQRST","","MANSIT","MANDTH",true],
"BSPI":["ABCDEF","GH","I","JKLMNOP","","BSPSIT","BSPDTH",true]}
var lib:FileView
var active:bool:
	get:return lib!=null
var ii:bool:
	get:return active and lib.sequel
var version:String:
	get:return "DOOM II"
var error:=""
var booted:=false
var zone:=0

func mount(path:String)->bool:
	var candidate:=FileView.new()
	error=candidate.open(path,ROSTER)
	if not error.is_empty():return false
	lib=candidate
	print("WAD OK ",version," / ",lib.count," monster lumps / ",lib.bank.size()," poses / ",lib.defs.size()," wall definitions")
	return true

func gfx(k:String)->Texture2D:
	var t:=lib.pic(k)
	if t==null:push_error("Missing picture "+k)
	return t

func wall(k:String)->Texture2D:
	return lib.wall(k)

func billboard(root:Node3D,at:Vector3,k:String,px:float)->Sprite3D:
	var n:=Sprite3D.new()
	n.texture=gfx(k)
	n.pixel_size=px
	n.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	n.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	n.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	n.position=at
	return n


func localized_error()->String:
	if error.is_empty():return ""
	for id:String in Lex.PAIRS:
		if not id.begins_with("wad.") and id!="menu.wad_save":continue
		for prefix:String in Lex.PAIRS[id]:
			if error.begins_with(prefix):
				return Lex.t(id)+error.substr(prefix.length())
	return error

func error_pair()->Array:
	for id:String in Lex.PAIRS:
		if not id.begins_with("wad."):continue
		for prefix:String in Lex.PAIRS[id]:
			if error.begins_with(prefix):
				var detail:=error.substr(prefix.length())
				return [Lex.PAIRS[id][0]+detail,Lex.PAIRS[id][1]+detail]
	return Lex.PAIRS["web.fail"]
