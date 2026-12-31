extends RefCounted
# One outline per exposure, in glove space (across, forward).
# The bunched fingertips disappear behind the lip as the palm loads.
const PIVOT:=Vector2(154,91)
const SHAPES:=[
	[[-30,0],[-28,8],[-26,18],[-32,44],[-30,48],[-24,49],[-20,46],[-20,39],[-18,60],[-14,64],[-8,64],[-5,60],[-4,53],[-3,67],[1,70],[7,69],[10,65],[10,52],[14,60],[20,61],[24,57],[23,40],[21,29],[25,23],[33,29],[41,33],[46,31],[47,26],[40,16],[31,6],[31,0]],
	[[-30,0],[-28,8],[-26,20],[-25,36],[-21,40],[-16,40],[-14,38],[-12,46],[-7,48],[-2,47],[0,45],[3,49],[9,49],[13,46],[15,43],[19,45],[24,42],[25,31],[23,22],[29,23],[36,29],[40,28],[42,23],[39,17],[29,4],[31,0]],
	[[-30,0],[-28,8],[-25,18],[-22,31],[-16,34],[-12,33],[-9,38],[-3,39],[1,37],[5,40],[12,39],[15,36],[21,36],[25,32],[25,21],[32,23],[36,21],[36,14],[30,5],[31,0]],
	[[-30,0],[-28,8],[-27,19],[-26,39],[-23,42],[-16,42],[-14,39],[-13,51],[-10,55],[-3,55],[0,51],[1,47],[3,57],[7,60],[13,59],[16,54],[16,46],[20,51],[25,51],[28,47],[26,33],[24,24],[29,21],[37,25],[42,23],[42,18],[34,10],[31,0]]
]
var frames:Array[Texture2D]=[]

func make(base:Texture2D)->void:
	var src:=base.get_image()
	var stem:=Image.create_empty(248,src.get_height()+48,false,Image.FORMAT_RGBA8)
	for y in src.get_height():
		for x in mini(src.get_width(),y+111):
			var ink:=src.get_pixel(x,y)
			# Close the old shell-loading pose's diagonal cut above the cuff.
			if ink.a<.5 and y<34 and x+y>=155:
				ink=src.get_pixel(143+posmod(x+2*y,4),33+posmod(y,4))
			stem.set_pixel(x,y+48,ink)
	# Resample the actual melee glove. Keep its leather folds, palette and
	# wrist intact, concentrating foreshortening above the knuckles.
	for pose in SHAPES:
		var shape:=PackedVector2Array()
		for p in pose:shape.append(Vector2(p[0],p[1]))
		var im:=stem.duplicate() as Image
		for y in range(14,120):
			for x in range(y+63,244):
				var u:=(x+y-245)*.707107
				var v:=(x-y-63)*.707107
				var q:=Vector2(u,v)
				if v>.01 and not Geometry2D.is_point_in_polygon(q,shape):continue
				if v<=.01 and absf(u)>30.:continue
				var col:=src.get_pixel(164,31)
				var edge:=not Geometry2D.is_point_in_polygon(q+Vector2(1,1.3),shape)
				var rim:=not Geometry2D.is_point_in_polygon(q+Vector2(-1,2.8),shape)
				var tu:=clampf(u,-17.,17.)
				var tv:=minf(v,15.)+maxf(v-15.,0.)*.29
				if u>23. and (u>28. or v<29.):
					tu=clampf(24.+(u-23.)*.52,24.,34.)
					tv=minf(42.,v*1.13+9.)
				elif v>15.:
					tu=clampf(tu,-14.,4.)
					tv+=sin(u*.47)*1.6
				if v<10.:
					tu=lerpf(u,tu,v*.1)
					tv=lerpf(v,tv,v*.1)
				var pix:=src.get_pixel(154+roundi((tu+tv)*.7071),43+roundi((tu-tv)*.7071))
				if pix.a>.5:col=pix
				if u< -18. and v<19.:
					col=src.get_pixel(146+roundi((u+26.)*.36+v*.48),35-roundi(v*.39))
				elif v>17.:
					# Broad gradients from the glove back. Only the edge of the
					# exposed knuckles catches light, leaving the palm continuous.
					var hollow:=fposmod(u-.044*v+5.8,13.)
					var sheen:=1.-absf(hollow-8.)*.13
					var grain:=sin(v*.61+u*.36)+sin(u*.9-v*.7)
					if u<28. and v>22.+absf(u)*.32+grain:
						var ridge:=clampi(roundi(sheen*9.+grain*.51),0,9)
						col=src.get_pixel(170+ridge,16+roundi(2.*sin(v*.25))-ridge/3)
						if hollow<1.6 and v>29.+absf(u)*.36:col=src.get_pixel(151,31)
					if rim:col=src.get_pixel(189+roundi(sin(.43*u)),10)
				if edge and v>3.:col=src.get_pixel(169,56)
				if col.a<.5:col=src.get_pixel(153,32)
				im.set_pixel(x,y,col)
		frames.append(ImageTexture.create_from_image(im))
