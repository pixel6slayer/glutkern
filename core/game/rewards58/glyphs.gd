extends RefCounted
# Opaque rims, two shadow steps, an enamel highlight and a white-hot edge.
# Each glyph occupies 13 physical texels on the same nearest-neighbour grid.
const TONE=[Color("3796ff"),Color("61f46b"),Color("ff752d")]
const PALETTE=[
	["081538","102d77","1454c4","208bf1","65ccff","8de4ff","c5f6ff","f2ffff"],
	["071f1b","0c4635","127446","2ebd52","75f470","8dff84","c0ff98","f6ffdf"],
	["310f12","6d1521","be2920","f64b19","ff8a26","ffae35","ffcc63","fff7ce"]]
const PIXEL=[
	["....00000....","...0555540...","...0577640...","...0577540...",
	 "0000577540000","0566677666540","0577777777540","0455577555430",
	 "0333577533320",".00045753000.","...0456530...","...0344430...","....00000...."],
	[".00000000000.","0566777776650","0655555555540","0642222222340",
	 "0646522256340","0645652565340","0644567654340",".05445654330.",
	 ".05434543230.","..054343230..","...0543230...","....05430....",".....030....."],
	["...00........","..0670...00..",".067750.0670.",".056640067750",
	 ".034430056640",".076650034430",".065430076650",".065430065430",
	 ".065430065430",".054330065430",".032220054330","0776655032220","0333322077650"]]

static func glyph(k:int)->Image:
	var im:=Image.create_empty(13,13,false,Image.FORMAT_RGBA8)
	for y in 13:
		var row:String=PIXEL[k][y]
		for x in 13:
			if row[x]!=".":im.set_pixel(x,y,Color(PALETTE[k][int(row[x])]))
	return im

static func halo()->Image:
	var im:=Image.create_empty(21,21,false,Image.FORMAT_RGBA8)
	for y in 21:
		for x in 21:
			var r:=Vector2(x-10,y-10).length()
			var w:=maxf(0.,1.-r/10.5)
			im.set_pixel(x,y,Color(1.,1.,1.,roundf(w*w*12.)/12.))
	return im

