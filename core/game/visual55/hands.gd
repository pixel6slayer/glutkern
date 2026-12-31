extends RefCounted
## Both hands are measured from the crosshair along the same baseline.
## Calibration in reference pixels is the measured centre of mass relative to
## the WAD origin, after cant. Magnification includes the whole matching flash.
const CENTRE=[-15.,-10.,5.,-9.,1.,24.,-3.,-10.]
const SCALE=[1.,.876,.98,.91,1.,.71,.626,.86]
const CANT=[-.174,-.143,-.158,-.139,-.164,-.112,-.085,-.143]
const KICK=[13.,6.,7.,16.,22.,23.,12.,6.]
const ROLL=[-.060,-.012,.065,-.026,.108,-.041,.034,-.012]
static func unit(view:Vector2)->float:return minf(view.x/1280.,view.y/800.)
static func axis(view:Vector2)->Vector2:return Vector2(view.x*.5,view.y)
static func span(view:Vector2)->float:return 288.+clampf((view.x/unit(view)-1280.)*.04,0.,34.)
static func anchor(view:Vector2,side:float)->Vector2:return axis(view)+Vector2(side*span(view)*unit(view),0.)

# Cache a convex outline per texture. Solid pixels, never the transparent
# padding, constrain cross-axis travel in wide pump, plasma and catch poses.
static var outlines:Dictionary={}
static func edge(pic:TextureRect,t:Transform2D,sign_x:float)->float:
	var key:=pic.texture.get_instance_id()
	if not outlines.has(key):
		var raw:=pic.texture.get_image()
		if raw==null:return -INF
		if raw.is_compressed():raw.decompress()
		var points:=PackedVector2Array()
		var dim:=Vector2(raw.get_size())
		for y in raw.get_height():
			var l:=0
			var r:=raw.get_width()-1
			while l<=r and raw.get_pixel(l,y).a<.45:l+=1
			if l>r:continue
			while r>l and raw.get_pixel(r,y).a<.45:r-=1
			points.append(Vector2(l,y)/dim)
			points.append(Vector2(r+1,y)/dim)
		if outlines.size()>100:outlines.clear()
		outlines[key]=Geometry2D.convex_hull(points)
	var extreme:=-INF
	for pt:Vector2 in outlines[key]:
		extreme=maxf(extreme,sign_x*(t*(pt*pic.size)).x)
	return extreme
