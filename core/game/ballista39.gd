extends RefCounted
## Pixel cutwork for the two recurved limbs, iron sight and crucible.
## Dimensions and all material ramps live on the WAD's native pixel grid.
const W=215
const H=76
const CENTRE=107
const RAMP=[
 ["0d090a","191516","282426","393438","534f4d","777370","a09c98","cac4b9","ede7d6"],
 ["170c09","2b170e","4c2b17","714329","96633f","b88653","d7a464","ffdb90","fff4bb"],
 ["170605","320908","4c0c06","711409","921e0b","bf3114","ea5021","ff902d","ffd761"],
 ["4c0700","930900","cf1a00","ff3600","ff6100","ff8d0b","ffc73b","fff294","fffedd"]]
var frames:Dictionary={}
var colors:Array=[]
var steel:Image
var source:Image
var energy:=0
var sparks:Array[Texture2D]=[]
func init()->void:
	if steel:return
	steel=Doom.lib.patch("MISGA0")
	var palette:PackedByteArray=Doom.lib.pal
	for ramp:Array in RAMP:
		var row:Array=[]
		for code:String in ramp:
			var rgb:=Color(code)
			var best:=INF
			var selected:=rgb
			for i in 256:
				var p:=Color8(palette[i*3],palette[i*3+1],palette[i*3+2])
				var dist:float=Vector3(p.r-rgb.r,p.g-rgb.g,p.b-rgb.b).length_squared()
				if dist<best:
					best=dist
					selected=p
			row.append(selected)
		colors.append(row)
	# Charred pinpoints and hot spokes on a transparent raster, never a black quad.
	for phase in 3:
		var flame:=Image.create(131,67,false,Image.FORMAT_RGBA8)
		for y in range(-33,34):
			for x in range(-65,66):
				var r:=Vector2(x,y).length()
				var d:=minf(r, minf(absf(y)*4.+absf(x)*.28,absf(x)*4.+absf(y)*.46))
				var n:=sin(atan2(y,x)*19.+phase)*.24+sin(atan2(y,x)*11.-phase)*.23
				var light:=1.-d/(14.+phase*2.)+n*.6
				if light<.14:continue
				var col:Color=colors[3][clampi(int(light*11.),0,8)]
				col.a=clampf(light*2.7-phase*.24,0.,1.)
				flame.set_pixel(x+65,y+33,col)
		sparks.append(ImageTexture.create_from_image(flame))

func dot(x:int,y:int,m:int,v:int)->void:
	if x<0 or x>CENTRE or y<0 or y>=H:return
	var color:Color=colors[m][clampi(v+int(m==3)*energy,0,8)]
	source.set_pixel(CENTRE+x,y,color)
	source.set_pixel(CENTRE-x,y,color)
func line(a:Vector2i,b:Vector2i,m:int,v:int,width:int=1)->void:
	var n:=maxi(1,maxi(absi(a.x-b.x),absi(a.y-b.y)))
	for i in n+1:
		var p:=Vector2(a).lerp(b,float(i)/n).round()
		for j in width:dot(p.x,p.y+j,m,v)
# WAD-aligned part fitting. Samples are taken from the local IWAD only.
func hardware(patch:String,x:int,y:int,w:int,h:int,dx:int,dy:int,run:float,tone:int=-1)->void:
	var art:Image=Doom.lib.patch(patch)
	for j in h:
		for i in w:
			var u:=x+i
			var v:=y+j
			if u>=art.get_width() or v>=art.get_height():continue
			var c:=art.get_pixel(u,v)
			if c.a<.5:continue
			var px:=dx+i+roundi(run*j)
			var py:=dy+j
			if px<0 or px>CENTRE or py>=H:continue
			if tone!=-1:dot(px,py,tone,roundi(c.v*8.))
			else:
				source.set_pixel(CENTRE+px,py,c)
				source.set_pixel(CENTRE-px,py,c)
func bolt(x:int,y:int,r:int,m:int,v:int)->void:
	for j in range(-r,r+1):
		for i in range(-r,r+1):
			var dist:=Vector2(i,j).length()
			if dist>r+.27:continue
			dot(x+i,y+j,m,0 if dist>r-.54 else (v+2 if i+j<0 else v-2))
	dot(x,y,m,1)
# Width-wise sections model the draw cams, curved armour and return springs.
# Control points give x, upper contour and thickness at the same pixel scale
# as the muzzle sprites. Bands are shade indices from top edge to underside.
func rib(nodes:Array,mat:int,bands:String,off:Vector2i,notch:int=0)->void:
	for n in range(3,nodes.size(),3):
		for x in range(nodes[n-3],nodes[n]):
			var t:=float(x-nodes[n-3])/float(nodes[n]-nodes[n-3])
			var y:=roundi(lerpf(nodes[n-2],nodes[n+1],t))
			var height:=maxi(1,roundi(lerpf(nodes[n-1],nodes[n+2],t)))
			for j in height:
				var light:=bands.unicode_at(mini(bands.length()-1,int(float(j)*bands.length()/height)))-48
				var sample:=steel.get_pixel(17+posmod(x+2*j,51),12+posmod(y+2*j,58))
				var grain:=int(sample.r*3.35)-1
				if height>3 and j==height-1:light=0
				if notch>0 and (x+int(j*.68))%notch==0:light-=3
				if notch>0 and (x+int(j*.68))%notch==1:light+=1
				dot(x+off.x,y+j+off.y,mat,light+grain)
func icon()->Texture2D:return frame(0)
func frame(pose:int)->Texture2D:
	if frames.has(pose):return frames[pose]
	init()
	energy=[0,1,2,3,4,4,2,1,4,3][pose]
	var draw:int=[0,2,4,6,9,2,0,0,7,3][pose]
	var kick:int=[0,1,2,3,4,9,6,3,11,7][pose]
	var arm:=Vector2i(draw,5-draw/2)
	var rail:=Vector2i(0,kick)
	source=Image.create(W,H,false,Image.FORMAT_RGBA8)
	# Behind the limbs: two braided strings and an incandescent tension line.
	for j in [0,4]:
		var a:=Vector2i(2,31+j+kick)
		var b:=Vector2i(89,9+j)+arm
		line(a,b,0,0,3)
		line(a+Vector2i.DOWN,b+Vector2i.DOWN,3 if j==0 else 0,1 if j==0 else 4)
	# Rear limbs and dark iron tangs which fold underneath the copper bow.
	rib([8,37,11,43,33,23,56,40,19,68,34,11,88,15,2],0,"0675432123210",arm)
	rib([26,38,12,53,35,18,70,29,17,88,17,13,98,6,1],0,"047652114310",arm,7)
	rib([26,45,6,58,39,9,79,29,6,93,15,1],1,"064310",arm)
	# Tempered, recurved forks. Two sharp tips frame the sight line.
	rib([17,32,14,34,30,17,49,26,19,64,21,16,76,15,15,84,7,15,89,0,12,91,0,1],0,"057765431121210",arm)
	rib([23,33,6,42,29,12,60,24,14,74,18,14,85,8,11,90,1,2],1,"0876423342010",arm,13)
	rib([30,37,3,49,32,7,67,25,7,80,17,5,89,4,1],2,"0753210",arm)
	rib([41,40,2,61,33,3,79,22,3,86,13,1],3,"332",arm)
	for j in range(4):
		var p:=arm+Vector2i(49+j*6,27-j*2)
		line(p,p+Vector2i(5,8),0,1,2)
		line(p+Vector2i.RIGHT,p+Vector2i(6,8),1,7)
	# Gun carriage, machined couplers and sliding cylinders.
	rib([1,41,37,21,33,48,38,29,50,53,39,43,62,54,24,70,75,1],0,"032457653221020",Vector2i.ZERO)
	hardware("BFGGA0",91,31,43,50,16,36,.37)
	hardware("BFGGA0",106,11,16,51,21,25,.32,1)
	hardware("MISGA0",50,8,13,49,14,31,.32)
	for j in 3:
		var b:=Vector2i(51+j*3,45+j*4)
		line(b,b+Vector2i(12,21),0,0,6)
		line(b+Vector2i.DOWN,b+Vector2i(12,22),0,5,2)
		for i in 6:line(b+Vector2i(i*2,4*i),b+Vector2i(i*2-3,i*4+3),0,1)
	# Eccentric rather than flat discs. Heat travels up the slide in stages.
	for j in 11:
		for i in range(-10,11):
			var dist:=Vector2(i*.94,j).length()
			if dist>10.2:continue
			for axis in [-1,1]:
				var ring:=roundi(dist)
				var v:float=[6,4,1,1,5,4,1,2,6,4,0][ring]
				var spec:=int(-(i+j*axis)*.22)
				dot(43+i,43+j*axis,3 if ring<=1 else (1 if ring in [4,5,8] else 0),int(v)+spec)
	for j in 3:bolt(39+4*j,34-abs(j-1),1,0,6)
	# The breech sits below the limbs, leaving the central sight open.
	hardware("PLSGA0",41,3,26,35,0,22+kick,.17,0)
	hardware("BFGGA0",85,15,19,59,0,28+kick,.08)
	rib([0,24,41,6,25,40,12,40,24,17,61,2],0,"06521110344210",rail)
	for j in 8:
		var p:=rail+Vector2i(0,27+j*4)
		line(p,p+Vector2i(3+j,1),0,1,3)
		line(p+Vector2i.DOWN,p+Vector2i(2+j,2),3,5 if j<2+energy else 0)
		dot(0,p.y,3,6)
	for i in 20:
		var x:=9+i
		var y:=maxi(10,16+abs(i-3)*2)
		var gap:=int(i*.2)
		for j in range(y,H):
			var u:=i-int((j-20)*.27)
			if u<0 or u>9:continue
			dot(x+gap+draw/3,j,1 if u in [2,3,7,8] else 0,[1,5,7,5,2,1,3,5,3,1][u]-int((j-y)/29.))
	for j in 2:
		var p:=Vector2i(14+draw/3+j*2,20+j)
		line(p,p+Vector2i(9,32),3 if j==0 else 0,2 if j==0 else 1)
	hardware("BFGGA0",85,55,43,26,0,55+kick/2,.27)
	# Blackened clamps and an engraved central copper inlay.
	rib([0,55,6,6,56,8,14,60,10,20,68,11,24,76,5],1,"07532110",rail)
	rib([0,61,18,6,62,13,12,67,10,15,75,3],0,"0421010",rail)
	for i in 6:
		line(Vector2i(i,64+i)+rail,Vector2i(i,74-i)+rail,3,6-i)
	if pose>0 and pose<=4:
		for x in range(3,10+energy*16):
			var y:=26+kick-int((x-3)*.19)+roundi(1.3*sin(x*.6+pose*1.7))
			dot(x,y,3,3 if x%4 else 0)
			if energy>2:dot(x,y-1,3,1)
	frames[pose]=ImageTexture.create_from_image(source)
	source=null
	return frames[pose]
