extends RefCounted
## Colors and pixel glyphs shared by menus, overlays and HUD.
const FONT=preload("res://core52.tres")
const BG=Color("090e15")
const PLATE=Color("111e29")
const RAISED=Color("1a2c39")
const EDGE=Color("304552")
const WARM=Color("ffb55c")
const HOT=Color("ff6439")
const LIGHT=Color("fff1d9")
const COOL=Color("82e6df")
const DIM=Color("abc0c8")
const MUTED=Color("80959e")
const ICONS={
	"play":[0,128,192,240,252,255,252,240,192,128,0],
	"new":[0,0,48,48,48,510,510,48,48,48,0],
	"case":[0,120,204,258,1023,1023,48,1023,1023,510,0],
	"settings":[48,306,510,462,903,903,462,510,306,48],
	"map":[0,6,399,495,891,819,819,891,990,780,0],
	"target":[48,120,204,306,765,765,306,204,120,48],
	"save":[0,510,771,957,957,771,1023,903,903,510,0],
	"quit":[48,48,306,819,819,771,771,390,252,120],
	"folder":[0,448,480,1022,514,1023,771,774,780,1016,0],
	"disk":[120,252,510,903,831,831,903,510,252,120],
	"modes":[0,48,252,1023,252,48,903,252,903,252,48],
	"classic":[0,48,120,1023,903,819,771,510,216,120,0],
	"rail":[252,390,1023,819,819,1023,903,510,204,510,771],
	"film":[1023,693,1023,915,923,927,923,915,1023,693,1023],
	"core":[48,120,204,390,819,891,819,390,204,120,48],
	"back":[0,0,64,192,384,1023,384,192,64,0],
	"retry":[120,252,390,903,768,768,903,390,510,120],
	"loop":[0,0,396,990,819,819,990,396,0,0],
	"lock":[120,204,132,132,510,510,462,462,510,510],
	"ok":[0,0,3,6,12,408,240,96,0,0]
}
static func glyph(s:Object,id:String,x:float,y:float,unit:float,col:Color)->void:
	var rows:Array=ICONS.get(id,ICONS.core)
	for j in rows.size():
		var start:=-1
		for i in 11:
			if i<10 and rows[j]&(512>>i):
				if start<0:start=i
			elif start>=0:
				s.draw_rect(Rect2(x+unit*start,y+unit*j,unit*(i-start),unit),col)
				start=-1

## Low-resolution parallax skyline, generated once per backdrop. No global
## random stream, no access to the encounter RNG, no WAD content on disk.
static func skyline(kind:int)->Texture2D:
	var im:=Image.create_empty(160,94,false,Image.FORMAT_RGBA8)
	var ember:=Color(["fc5c30","eb8439","cc4439","c04732","318ead","337887"][kind])
	var mid:=Color("152337")
	var disk:=Color("ffbf64") if kind<4 else Color("8ed8ca")
	for y in 94:
		var t:=smoothstep(2.,68.,y)
		var sky:=BG.lerp(mid,minf(1.,t*4.)).lerp(ember,t*.86)
		for x in 160:
			var dist:=Vector2(x-88,y-45).length()
			var lit:=sky.lerp(ember,.38*clampf(1.-dist/58.,0.,1.))
			if dist<32.:lit=disk.lerp(ember,smoothstep(19.,76.,y))
			if dist<29. and kind!=1:lit=BG.lerp(ember,.18+maxf(0.,(y-42.)/32.))
			if y>39 and (y%6==0 or (y%6==1 and y>54)):lit=lit.lerp(ember,.38)
			if y%11==0 and sin(x*.041+y*.8)>.35:lit=lit.lerp(mid,.16)
			im.set_pixel(x,y,lit)
	for layer in 3:
		var base:=Color(["883e36","412830","131d28"][layer]).lerp(ember,.09) if kind<4 else Color(["275263","1b3341","111c25"][layer])
		for j in 35:
			var x:=posmod(j*23+layer*7,160)
			var high:=9+posmod(j*83+layer*3,17)+int(12.*absf(x-88)/88.)
			var y:=76-high+layer*5
			im.fill_rect(Rect2i(x,y,4+posmod(j,7),94-y),base)
			if j%4==0:
				im.fill_rect(Rect2i(x+2,y-9,1,10),base)
				im.set_pixel(x+2,y-9,disk)
			for k in range(y+2,83,4):
				if (x+k+layer)%3==0:im.fill_rect(Rect2i(x+1,k,2,1),base.lerp(disk,.64))
	for x in [9,20,133,145]:
		var y:int=10+posmod(x*9,26)
		im.fill_rect(Rect2i(x,y,5,92-y),BG)
		im.fill_rect(Rect2i(x+1,y-6,3,8),BG)
		for j in range(3):im.fill_rect(Rect2i(x,y+3*j,5,1),ember)
		im.fill_rect(Rect2i(x+2,y+12,1,42),mid)
	if kind==4:
		for i in 5:
			im.fill_rect(Rect2i(1+i*33,56,31,16),BG)
			for w in 5:im.fill_rect(Rect2i(i*33+3+5*w,59,3,4),disk)
	for y in range(75,94):
		var color:=BG.lerp(mid,.45 if y%4==0 else .19)
		im.fill_rect(Rect2i(0,y,160,1),color)
	for y in [74,76,80]:im.fill_rect(Rect2i(0,y,160,1),ember.lerp(BG,(y-72.)/9.))
	for j in 20:im.fill_rect(Rect2i(j*8,83,4,1),ember.lerp(BG,.46))
	for x in 160:
		for y in 94:
			var a:float=maxf(1.-smoothstep(0.,23.,x),smoothstep(140.,160.,x))
			a=maxf(a,maxf(1.-smoothstep(0.,12.,y),smoothstep(81.,94.,y)))
			if a>0.:im.set_pixel(x,y,im.get_pixel(x,y).lerp(BG,a))
	return ImageTexture.create_from_image(im)
