extends RefCounted
# Mouth centre is just below the midline (HEADA1, rows 37–55 of 66).
const DURATION:=.46
const POSES:="BCCBAAE"
var frames:Dictionary={}

func catch_bomb(a:Dictionary,g:Dictionary,point:Vector3,v:Vector3)->void:
	if a.key!="HEAD" or a.gulp>0. or a.frozen>0. or a.stagger07>0.:return
	if not (g.get("bomb",false) or g.get("frag",false)):return
	var look:=Vector3(sin(a.heading),0.,cos(a.heading))
	if -v.normalized().dot(look)<.52:return
	var local:Vector3=(point-a.node.position)/float(a.size)
	if Vector2(local.x,local.z).length()>.41 or absf(local.y-.64)>.31:return
	g.swallow=a.generation
	g.fuse=DURATION
	g.mesh.hide()
	a.gulp=DURATION
	a.wind=0.
	a.firing=0.
	a.pain=0.

func frame(a:Dictionary)->int:
	return clampi(int((1.-a.gulp/DURATION)*POSES.length()),0,POSES.length()-1)

func texture(i:int,base:Texture2D,bomb:Texture2D)->Texture2D:
	if frames.has(i):return frames[i]
	var src:=base.get_image()
	var im:=src.duplicate() as Image
	var mid:=Vector2i(im.get_width()/2,roundi(im.get_height()*.70))
	if i<4:
		# The fuse flashes between the teeth and disappears into the throat.
		var ball:=bomb.get_image()
		var width:int=[12,10,7,4][i]
		ball.resize(width,width,Image.INTERPOLATE_NEAREST)
		var at:=mid+Vector2i(-width/2,-width/2+i)
		im.blend_rect(ball,Rect2i(0,0,width,width),at)
		im.set_pixel(at.x+width/2,at.y,Color("fff3a2"))
	else:
		# Local cheek expansion, not a rescale of the whole billboard.
		var swell:float=[.10,.24,.055][i-4]
		for y in range(mid.y-15,mini(mid.y+21,im.get_height())):
			for x in im.get_width():
				var p:=Vector2(Vector2i(x,y)-mid)
				var w:=maxf(0.,1.-absf(p.y-2.)/17.)
				var q:=Vector2i(roundi(p.x/(1.+w*swell)),roundi(p.y/(1.+w*swell*.42)))+mid
				var ink:=src.get_pixel(q.x,q.y)
				if ink.a>.5:
					var light:=floorf(6.*w*maxf(0.,1.-absf(p.x)/23.))/6.
					ink=ink.lerp(Color("ffb342" if i==5 else "f05319"),light*.69)
				im.set_pixel(x,y,ink)
	frames[i]=ImageTexture.create_from_image(im)
	return frames[i]
