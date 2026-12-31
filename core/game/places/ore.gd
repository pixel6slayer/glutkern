extends RefCounted
## Local 96² breccia tile. Two overlapping fracture scales and a sparse
## sulphide seam. Integer lattice wraps in both directions. No gameplay RNG.
static func fissure(x:int,y:int,pitch:int)->Vector3i:
	var n:=96/pitch
	var first:=8192
	var second:=8192
	var seam:=0
	var slope:=0
	for j in range(y/pitch-1,y/pitch+2):
		for i in range(x/pitch-1,x/pitch+2):
			var seed:=posmod(i,n)*8317+posmod(j,n)*1321+pitch*73
			seed=(seed^(seed>>4))*18971
			var dx:=x-i*pitch-(seed%pitch)
			var dy:=y-j*pitch-((seed>>9)%pitch)
			var d:=dx*dx+dy*dy
			if d<first:
				second=first
				first=d
				seam=(seed>>6)%9
				slope=(dx+2*dy)*3/pitch
			elif d<second:second=d
	return Vector3i((second-first)*2/pitch,seam,slope)

static func fracture()->StandardMaterial3D:
	var im:=Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
	var tones:=[Color("171627"),Color("26253a"),Color("393448"),Color("483f52"),
			Color("5a494e"),Color("735959"),Color("8a6960"),Color("aa836c"),
			Color("d2a27a"),Color("f0c992")]
	for y in 96:
		for x in 96:
			var speck:=(x*71+y*53+x*y*37)%109
			var grain:=fissure(x,y,6)
			var facet:=fissure(posmod(x+y/2+grain.z/2,96),posmod(y+grain.y/4,96),24)
			var k:=3+facet.y%4+grain.y/4-clampi(facet.z/2,-1,2)-int(grain.x<2)
			if facet.x<3:k=1+int(facet.z<0)
			elif facet.x<6 and facet.z<0:k+=2
			if facet.y==3 and facet.x<5:k=6+grain.y%4
			if speck<9:k+=1
			if speck>98:k-=2
			im.set_pixel(x,y,tones[clampi(k,0,9)])
	im.generate_mipmaps()
	var m:=StandardMaterial3D.new()
	m.albedo_texture=ImageTexture.create_from_image(im)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE/(96.*.042)
	m.roughness=.96
	m.metallic_specular=.13
	return m
