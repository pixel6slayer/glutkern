extends RefCounted
## Pixel coordinates always refer to the displayed patch (before the final
## conversion to source pixels). Left/right belong to the monster. Numbers in
## CY are measured on the supplied 8-view IWAD patches. Each row is a pose,
## columns are views; each entry records nose, belt, cannon elbow/muzzle,
## free elbow/fist. Zero pairs are obscured. F has a different flame margin.
const CY=[
[[42,9,40,52,68,39,75,69,7,37,12,56],[45,9,49,52,74,40,74,72,23,39,5,54],[30,9,45,54,57,46,46,77,0,0,0,0],[40,9,42,55,26,48,13,78,0,0,0,0],[41,9,43,53,10,43,7,72,70,37,64,55],[36,9,30,54,0,0,0,0,63,38,78,54],[42,9,34,53,0,0,0,0,26,38,76,58],[53,9,39,53,0,0,0,0,21,36,53,61]],
[[41,10,41,53,69,41,78,68,6,40,6,59],[36,10,45,53,64,43,49,70,14,39,5,53],[22,10,32,55,31,44,10,72,0,0,0,0],[44,10,40,54,29,44,7,73,0,0,0,0],[40,10,44,55,13,45,8,69,73,39,73,56],[38,10,33,54,0,0,0,0,60,37,71,61],[37,10,31,54,0,0,0,0,20,37,54,61],[43,10,36,54,62,47,79,67,13,37,34,60]],
[[44,9,44,51,71,38,73,64,7,36,4,58],[44,10,52,52,64,44,39,69,0,0,0,0],[39,9,50,53,39,47,9,68,0,0,0,0],[53,9,48,53,29,46,8,67,0,0,0,0],[40,9,43,53,0,0,0,0,74,38,75,62],[38,9,33,54,0,0,0,0,59,38,57,64],[43,9,34,54,53,47,64,62,23,38,40,63],[49,9,43,52,66,46,86,64,10,38,12,60]],
[[41,10,41,53,69,41,78,68,6,40,6,59],[36,10,45,53,64,43,49,70,14,39,5,53],[22,10,32,55,31,44,10,72,0,0,0,0],[44,10,40,54,29,44,7,73,0,0,0,0],[40,10,44,55,13,45,8,69,73,39,73,56],[38,10,33,54,0,0,0,0,60,37,71,61],[37,10,31,54,0,0,0,0,20,37,54,61],[43,10,36,54,62,47,79,67,13,37,34,60]],
[[50,10,49,54,75,36,72,52,10,41,5,58],[39,10,47,53,49,40,9,54,0,0,0,0],[57,10,76,53,49,40,7,52,0,0,0,0],[55,10,66,51,32,37,7,55,96,39,94,58],[38,9,41,53,0,0,0,0,69,39,74,58],[44,10,34,52,0,0,0,0,42,40,62,55],[40,10,33,52,59,43,91,51,11,38,23,58],[53,10,50,53,83,41,109,55,11,39,7,60]],
[[50,10,49,54,75,36,72,52,10,41,5,58],[50,10,58,53,60,40,20,54,0,0,0,0],[72,10,91,53,64,40,22,52,0,0,0,0],[68,10,79,51,45,37,20,55,109,39,107,58],[38,9,41,53,0,0,0,0,69,39,74,58],[44,10,34,52,0,0,0,0,42,40,62,55],[40,10,33,52,59,43,91,51,11,38,23,58],[53,10,50,53,83,41,109,55,11,39,7,60]],
[[51,10,50,53,82,30,114,42,10,38,5,53],[49,10,55,52,77,32,58,42,20,38,4,57],[43,10,59,53,47,33,7,40,0,0,0,0],[69,10,79,53,46,32,6,45,0,0,0,0],[53,9,54,52,19,32,5,43,93,37,96,54],[51,10,41,53,0,0,0,0,64,38,89,55],[40,10,30,54,0,0,0,0,28,33,62,52],[41,10,34,54,75,42,101,47,14,35,34,56]]]
const VOID=Vector2(-800,-800)
const GROUPS=["torso","head","left_upper","left_fore","right_upper","right_fore","left_leg","right_leg"]
static var skeletons:Dictionary={}
static func index(pose:String)->int:return maxi(0,int(pose.right(1))-1)
static func xy(t:Array,i:int)->Vector2:
	return VOID if not t[i] else Vector2(t[i],t[i+1])
static func bone(a:Vector2,b:Vector2,r:float)->Vector4:
	if a==VOID or b==VOID:return Vector4.ZERO
	return Vector4(a.x,a.y,b.x-a.x,b.y-a.y) if a.distance_to(b)>1. else Vector4(a.x,a.y,0,r)
static func sample_bounds(im:Image,mirror:bool,y:int,inner:=false)->Vector2:
	var w:=im.get_width()
	var x:=0
	var hi:=w-1
	var v:=clampi(y,0,im.get_height()-1)
	while x<hi and im.get_pixel(x,v).a<.45:x+=1
	while hi>x and im.get_pixel(hi,v).a<.45:hi-=1
	if hi==x:return Vector2(w*.33,w*.67)
	if inner:
		var mid:=int((x+hi)*.5)
		if im.get_pixel(mid,v).a>.5:
			x=mid
			hi=mid
			while x>0 and im.get_pixel(x-1,v).a>.45:x-=1
			while hi+1<w and im.get_pixel(hi+1,v).a>.45:hi+=1
	return Vector2(w-1-hi,w-1-x) if mirror else Vector2(x,hi)
static func mid(s:Vector2)->float:return (s.x+s.y)*.5
static func bones(pose:String,id:String,im:Image,flip:bool,loss:int)->Array:
	var key:=pose+str(flip)+"/"+str(im.get_size())+"/"+str(loss)
	if skeletons.has(key):return skeletons[key]
	# Actual silhouette landmarks account for different texture origins,
	# padded backports, deformation, raising a weapon and crouched frames.
	var v:=index(pose)
	var yaw:=v*PI*.25
	var bounds:=im.get_used_rect()
	var h:=float(maxi(bounds.size.y,5))
	var y:=float(bounds.position.y)
	if id=="BSPI" and y<16.:h-=16.-y;y=16.
	var crown:=sample_bounds(im,flip,roundi(y+.145*h),true)
	var shoulder:=sample_bounds(im,flip,roundi(y+.32*h))
	var gut:=sample_bounds(im,flip,roundi(y+.514*h),true)
	var knee:=sample_bounds(im,flip,roundi(y+.81*h))
	var foot:=sample_bounds(im,flip,roundi(y+.939*h))
	var hand:=sample_bounds(im,flip,roundi(y+.56*h))
	var nose:=Vector2(mid(crown),y+h*.159)
	var hip:=Vector2(mid(gut),y+h*.599)
	var manual:=id=="CYBR" and pose[4] in "ABCDEFG" and pose[-1]!="0"
	var points:Array=[]
	if manual:
		points=CY["ABCDEFG".find(pose[4])][v]
		nose=xy(points,0)
		hip=xy(points,2)
	var chest:=nose.lerp(hip,.37)
	var radii:=[.188*h,.146*h,.122*h,.115*h,.122*h,.115*h,.144*h,.144*h]
	var list:=[bone(chest,hip,1.),bone(nose-Vector2.DOWN*h*.091,nose+Vector2.DOWN*h*.064,1.)]
	var no_limbs:=id in ["SKUL","HEAD","PAIN"]
	for s in [1.,-1.]:
		var laterality:float=s*cos(yaw)
		var facing:float=s*sin(yaw)
		var hinge:=chest+Vector2((shoulder.y-shoulder.x)*.348*laterality,.02*h)
		var elbow:=Vector2(lerpf(shoulder.x,shoulder.y,.5+.392*laterality),y+.394*h)
		var wrist:=Vector2(lerpf(hand.x,hand.y,.5+.413*laterality),y+.566*h)
		if manual:
			elbow=xy(points,4 if s>0 else 8)
			wrist=xy(points,6 if s>0 else 10)
			hinge=chest+Vector2(23.*laterality,0.)
			if facing>.95:hinge.x=hip.x
			radii[2 if s>0 else 4]=9.
			radii[3 if s>0 else 5]=10. if s>0 else 7.
		elif facing<-.91 or no_limbs:elbow=VOID
		elif facing>.91:
			elbow.x=mid(shoulder)
			wrist.x=mid(hand)-sin(yaw)*h*.084
		list.append(bone(hinge,elbow,1.))
		list.append(bone(elbow,wrist,1.))
	for s in [1.,-1.]:
		var near:float=s*sin(yaw)
		var across:float=s*cos(yaw)
		var heel:=Vector2(lerpf(foot.x,foot.y,.5+across*.32),y+.95*h)
		var joint:=Vector2(lerpf(knee.x,knee.y,.5+across*.31),y+.71*h)
		if near<-.93 or no_limbs:joint=VOID
		list.append(bone(joint,heel,1.))
	if skeletons.size()>=256:skeletons.erase(skeletons.keys().front())
	skeletons[key]=[list,radii]
	return skeletons[key]
static func locate(s:Array,hit:Vector2)->Dictionary:
	var winner:={}
	var best:=INF
	for i in 8:
		var a:Vector4=s[0][i]
		if a==Vector4.ZERO:continue
		var rel:=hit-Vector2(a.x,a.y)
		var d:=Vector2(a.z,a.w)
		var r:float=s[1][i]
		var along:=rel.dot(d)/d.length_squared()
		var score:float=rel.distance_to(d*clampf(along,0.,1.))/r
		if i in [3,5]:score*=.74
		if score>=best:continue
		winner={"zone":i,"t":along,"side":rel.dot(d.orthogonal().normalized())/r}
		best=score
	return winner
static func map_to(s:Array,m:Dictionary)->Vector2:
	var a:Vector4=s[0][m.zone]
	if a==Vector4.ZERO:return VOID
	var d:=Vector2(a.z,a.w)
	return Vector2(a.x,a.y)+d*m.t+d.orthogonal().normalized()*s[1][m.zone]*m.side
static func pixel(e:Dictionary,observer:Vector3,point:Vector3)->Vector2:
	var spr:Sprite3D=e.sprite
	var center:Vector3=spr.global_position
	var n:Vector3=(observer-center)*Vector3(1,0,1)
	n=n.normalized()
	var ray:=point-observer
	var pos:=point
	if absf(ray.dot(n))>.04:
		pos=observer+ray*((center-observer).dot(n)/ray.dot(n))
	var f:=maxf(.0001,spr.pixel_size*float(e.size))
	var delta:Vector3=(pos-center)/f
	return spr.texture.get_size()*.5+Vector2(delta.dot(Vector3(n.z,0,-n.x)),-delta.y)-Vector2(spr.offset.x,-spr.offset.y)-Vector2(.5,.5)
