extends RefCounted
## Local instrument and relief engravings on a 64-pixel grid. Only palette
## indices are retained. The patina, legend, vents and glyphs are original.
const NUM=["75557","26227","71747","71717","55711","74717","74757","71111","75757","75717"]
# Two staggered 7-bit halves of a 15-pixel tooling die per site.
const DIES=[
 [],
 [8,28,28,62,107,8,28],[8,8,28,62,119,99,62],[62,34,127,99,127,34,62],[73,73,127,28,127,73,73],
 [65,34,20,8,127,0,127],[127,28,28,127,127,0,62],[62,65,93,85,93,65,62],[28,50,73,93,73,38,28],
 [65,93,73,73,85,99,65],[62,35,34,61,37,37,119],[8,8,28,42,73,8,8],[42,127,85,119,0,127,85],
 [14,10,106,74,90,90,127],[28,34,65,93,85,85,85],[127,72,72,68,76,71,65],[8,28,62,127,34,42,42],
 [1,3,7,15,31,63,127],[127,65,93,85,85,127,85],[73,127,65,93,85,85,127],[2,14,28,127,28,56,32],
 [28,42,85,93,85,42,28],[62,99,85,99,62,42,62],[8,28,28,107,93,107,127],[65,99,85,73,65,34,8],
 [34,20,42,93,107,62,28],[62,28,8,8,8,20,34],[127,85,85,93,85,85,127],[73,42,28,107,28,42,73],
 [8,28,42,73,28,42,73],[65,99,119,93,119,42,28],[127,65,93,81,89,65,127],[85,85,127,8,127,85,85]]
static func metal(code:int,shade:Color)->Texture2D:
	var a:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var dye:PackedByteArray=Doom.lib.pal
	var ramp:=[]
	for i in [111,109,107,105,103,101,99,97,95,93,91,89,87,85,83,81]:
		ramp.append(Color8(dye[3*i],dye[3*i+1],dye[3*i+2]))
	var rand:=RandomNumberGenerator.new()
	rand.seed=407+code
	var wet:=[]
	for x in 64:wet.append(rand.randi_range(0,4))
	for y in 64:
		for x in 64:
			var ix:=x%32
			var iy:=y%32
			var v:int=3+rand.randi_range(0,2)+int(wet[x]*.48)
			if ix==0 or iy==0:v=0
			elif iy==1 or ix==1:v=10
			elif iy==31 or ix==31:v=2
			elif ix in [4,27] and iy in [4,27]:v=14
			if y>=32 and x<32 and ix in range(7,26) and iy in range(6,27):
				v=[0,1,1,12][iy%4]
			a.set_pixel(x,y,ramp[v])
	var gold:=shade.lerp(Color.WHITE,.28)
	a.fill_rect(Rect2i(4,4,24,24),ramp[1])
	for y in 7:
		for x in 7:
			if DIES[code][y]&(64>>x):
				a.fill_rect(Rect2i(6+x*3,7+y*3,3,3),shade.darkened(.5))
				a.fill_rect(Rect2i(6+x*3,6+y*3,3,3),gold)
	if code<=20 or code==23:
		a.fill_rect(Rect2i(35,5,26,22),ramp[0])
		for i in 2:
			var glyph:String=NUM[int(("%02d"%code)[i])]
			for row in 5:
				for x in 3:
					if int(glyph[row])&(4>>x):a.fill_rect(Rect2i(38+x*3+i*11,8+row*3,3,3),gold)
	else:
		for j in 3:
			for x in 24:
				a.set_pixel(36+x,6+j*8+absi(x-12)/3,gold if x%4!=3 else ramp[5])
	for y in 22:
		for x in 26:
			var col:Color=ramp[1]
			if code in [1,4,10,11,12,13,16,17]:
				if x%5<3 and y%4<2 and rand.randf()>.21:col=shade if y%8<3 else shade.darkened(.45)
			elif (x+y/2)%12<6:col=gold.darkened(rand.randf()*.37)
			a.set_pixel(35+x,37+y,col)
	a.generate_mipmaps()
	return ImageTexture.create_from_image(a)
