extends RefCounted
## Pixel plates for the isolation bay. One texture per purpose, not per prop.
## No global RNG consumption (the encounter seed must survive room creation).
static func face(im:Image,energy:float,shine:=.28)->StandardMaterial3D:
	im.generate_mipmaps()
	var m:=StandardMaterial3D.new()
	m.albedo_texture=ImageTexture.create_from_image(im)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale=Vector3(3,2,1)
	m.roughness=shine
	m.metallic_specular=.22
	m.emission_enabled=true
	m.emission_texture=m.albedo_texture
	# Modulate the pixel art. Adding white fills the dark glass and erases the horizon.
	m.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission=Color.WHITE
	m.emission_energy_multiplier=energy
	return m

static func specimen(reverse:bool)->StandardMaterial3D:
	var im:=Image.create_empty(80,112,false,Image.FORMAT_RGBA8)
	var cold:=[Color("101c30"),Color("142f42"),Color("15505d"),Color("246775"),
			Color("348c99"),Color("59bfc1"),Color("a7e6db"),Color("e2fff0")]
	var tissue:=[Color("643741"),Color("a5533c"),Color("e67939"),Color("ffbb57"),Color("fff09e")]
	# Bevels, graduated depth and frost on the inside of a double jacket.
	for y in 112:
		for x in 80:
			var speck:=(x*17+y*43+x*y*9)%47
			var edge:=mini(x,79-x)
			var rim:=mini(y,111-y)
			var n:=mini(mini(edge,rim),edge+rim-8)
			var tint:=2+int(edge>10)+int(edge>23)-int(y>67)-int(y>92)
			if speck==3 or (x+y)%48 in [1,2]:tint+=1
			if (x*7+y*13)%109==0:tint=6
			if n<5:tint=[0,0,1,6,3][maxi(0,n)]
			elif n<9:tint=2
			elif rim<12+(x*43%19)%8:tint=5+int(speck<15)
			if y%6==0 and edge>=7 and edge<10+(4 if y%24==0 else 0):tint=7
			if x in [16,17,62]:tint=5 if y<97 else 4
			im.set_pixel(x,y,cold[tint])
	# Back and front coils cross with alternating self-occlusion. Copper rungs.
	for y in range(13,100):
		var theta:=(y-16)*(.127 if reverse else .104)
		var half:=roundi(cos(theta)*(16. if not reverse else 13.))
		if y%5==1:
			for i in range(-absi(half),absi(half)+1):
				im.set_pixel(40+i,y,tissue[1+int(i%4==0)])
				im.set_pixel(40+i,y-1,tissue[3])
		var near:=1 if sin(theta)>0. else -1
		if reverse:near=-near
		for i in [-near,near]:
			var x:int=40+half*i
			for dx in range(-3,4):
				var t:=clampi(3-absi(dx+1)+int(dx==-1)-2*int(i!=near),0,4)
				im.set_pixel(x+dx,y,tissue[t])
	# The east jacket is losing vacuum. A tilted ice front and frost
	# dendrites break up the reflection while the top sight stays readable.
	if reverse:
		for x in range(10,70):
			var line:=99-int((x-10)*.40)+roundi(3.*sin(x*.46))
			for y in range(line,103):
				var t:=(x*17+y*43+x*y*9)%47
				var shade:=clampi(5-int((y-line)*.11)+int(t<13),2,6)
				if y==line:shade=7
				im.set_pixel(x,y,cold[shade])
		for i in 27:
			var x:=53+roundi(sin(i*.66)*2.)-int(i*.58)
			var y:=84-i
			im.fill_rect(Rect2i(x,y,2,2),cold[6])
			if i in [3,11,17]:
				for j in range(1,10):
					im.set_pixel(x+j,y-j,cold[5])
					im.set_pixel(x-j,y-int(.6*j),cold[6])
	for x in [14,65]:
		for y in range(22,87,19):
			im.fill_rect(Rect2i(x-2,y,4,2),cold[6])
	return face(im,.42)

static func limb()->StandardMaterial3D:
	# Pixel crescent of an ice world across the observation slit. The nearer
	# ribs, docking arm and exterior arrays are geometry at separate depths.
	var im:=Image.create_empty(480,76,false,Image.FORMAT_RGBA8)
	var ice:=[Color("0c1226"),Color("221e44"),Color("343269"),Color("51639c"),
		Color("759bc1"),Color("a2d0e7"),Color("f4d8c6"),Color("ffae7a")]
	for x in 480:
		var dx:=float(x-317)
		var horizon:=int(10.+dx*dx*.00159)
		for y in 76:
			var d:=y-horizon
			var dot:=(x*179+y*31+x*y*13)%773
			var k:=0
			if d< -12:
				if dot<4:k=3+dot
			elif d< -5:k=1
			elif d< -2:k=2
			elif d<=2:k=5 if d<0 else 6
			else:
				var wind:=int(5.*sin(x*.073+d*.1)+4.*sin(x*.029))
				var polar:=int((d*5+wind+x%3)/3.)%14
				k=clampi(4-int(d/19.)+int(polar<4)-int(polar>10)-int(dot<18),1,5)
				if d<6 and x>330:k=7
			im.set_pixel(x,y,ice[k])
	return face(im,.68,.86)
