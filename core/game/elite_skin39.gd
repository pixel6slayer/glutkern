extends RefCounted
# Project panel seams and barrel collars onto the actual moving patch. The
# harness inherits the shading and silhouette of the individual animation cel.
const GREEN=["090e09","132016","1b341e","2a4725","3b5f32","598244","86a35d","adbf7c","d6d6a5"]
const BRASS=["12100c","251d11","42351d","635333","896238","ae9046","f4be56","fce691","fff2c5"]
const IRON=["0a0c0e","191b1d","292c2d","353838","52514c","686b60","90978b","bec0b4","ededdb"]
const CYAN=["041822","0a2635","0b465a","03697f","1287a4","2baabf","5cdeed","a2f8ff","edffff"]
const SOCKET=["150608","2b0d06","470805","670a03","962017","ba461f","f58633","ffaf49","ffc559"]

static func mancubus(im:Image,pose:String,armoured:bool)->void:
	var dim:=im.get_size()
	var front:=pose.ends_with("1")
	var falling:=pose.ends_with("0")
	var yscale:=maxi(1,dim.y)
	var cx:=dim.x*.5
	var walk:=pose[4] in "ABCDEF"
	if front and walk:cx+=(-3. if pose[4] in "BC" else 3.)
	for y in dim.y:
		for x in dim.x:
			var col:=im.get_pixel(x,y)
			if col.a<.5:continue
			var u:float=absf(x-cx)*86./dim.x
			var v:float=y*66./yscale
			var grey:=absf(col.r-col.b)<.145 and col.v>.07
			var gore:=col.r>col.g*2.7 and col.b<.23
			var cannon:=grey and u>17. and v>22.
			var shell:=v<28. and (u>10. or not front)
			var neck:=u<10. and v<19. and front
			var belly:=v>33.-u*.13 and v<49.-.11*u
			if gore or neck:continue
			if not armoured and not cannon and not (v<25. and u>19.):continue
			if falling and not grey and v<36.:continue
			var l:=clampi(roundi(col.v*8.),0,8)
			if cannon:
				var band:=posmod(y+roundi(u*.46),9)
				if band<2:l=mini(8,l+1)
				im.set_pixel(x,y,Color((BRASS if band<=1 else GREEN)[l]))
			elif shell or (armoured and (belly or (u<18. and v>18. and v<38.))):
				var seam:=roundi(v-u*.31)
				var edge:=posmod(seam,10)
				var ink:Array=GREEN
				if u<13. and v>=18. and v<=34. and front:
					ink=IRON
					if absf(u+(v-25.)*.45)<4. and v>=21.:ink=BRASS
					if u<2. and v>=23. and v<30.:
						ink=GREEN
						l=8 if u<1. else 6
				if edge==0:l=maxi(l-3,0)
				elif edge==1:l=mini(8,l+2)
				if u>18. and (edge==2 and posmod(x,7)==0):ink=BRASS
				if belly and v>43. and u<15.:ink=IRON
				im.set_pixel(x,y,Color(ink[l]))
			elif armoured and v>49. and u>8. and grey:
				im.set_pixel(x,y,Color(IRON[l]))

# The two coolant relays sit on the sloped sides of the gun cradle, between
# the brain and the leg pivots. A destroyed relay exposes a burnt socket.
static func spider(im:Image,pose:String,loss:int)->void:
	var entry:Array=Doom.lib.bank[pose]
	var side:=int(pose.right(1))
	var angle:=maxi(0,side-1)*PI*.25
	var mirror:float=-1. if entry[1] else 1.
	var h:=im.get_height()
	var w:=im.get_width()
	for bit in [1,2]:
		var sign_x:float=-1. if bit==1 else 1.
		if cos(angle-sign_x*.77)<-.10:continue
		var centre:=Vector2i(roundi(w*.5+(sin(sign_x*.77-angle)*40.-entry[2])*mirror),roundi(h*.495))
		var lost:bool=(loss&bit)!=0
		for j in range(-10,11):
			for i in range(-9,10):
				var q:=centre+Vector2i(i,j)
				if q.x<0 or q.y<0 or q.x>=w or q.y>=h or im.get_pixelv(q).a<.45:continue
				var d:=Vector2(i*1.11,j).length()
				if d>10.:continue
				var grain:=posmod(i*43+j*7+i*j,5)
				var l:=clampi(5+grain/2-int((i+j)*.22),1,8)
				var pal:Array=IRON
				if d>9.:l=0
				elif d>7.5:pal=BRASS
				elif d>6.:l=1
				elif lost:
					pal=SOCKET
					l=grain if d>4. else 0
					if d<3. and grain!=1:
						im.set_pixelv(q,Color.TRANSPARENT)
						continue
				else:
					pal=CYAN
					l=clampi(9-int(d)+int(pose[4]=="H"),2,8)
					if j in [-3,3] and abs(i)>1:l=1
				im.set_pixelv(q,Color(pal[l]))
