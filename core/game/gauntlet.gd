extends RefCounted
## Surveyed in world metres. Index 5 is Aschentor. A table row fixes every
## ramp, landing and cover location relative to the original architecture.
# x, ramp foot, crest, far seam, top, width, cover x/z, return landing z
const WEST=[
 [-3.61,12.,5.9,-4.8,2.52,3.15,4.2,-4.,-10.6],
 [-5.4,17.,9.,-3.1,2.36,3.75,6.6,6.,-10.1],
 [-6.6,18.,8.4,-5.7,2.7,4.2,6.,-8.,-10.39],
 [-4.6,15.,8.3,-4.3,2.4,3.6,6.,6.,-10.73],
 [-6.,19.5,9.,-5.,2.85,4.,5.8,4.6,-14.5],
 [-6.2,19.,10.,-6.,2.85,4.4,6.3,6.,-16.],
 [-4.8,19.5,7.,-5.8,3.,4.7,6.,7.,-14.],
 [-5.3,24.,7.,-9.52,5.,4.9,6.7,10.,-19.],
 [-3.5,22.,6.1,-8.59,4.,3.7,5.1,8.5,-18.],
 [-3.35,25.9,7.3,-9.07,5.5,3.8,5.2,8.,-22.]]
# west/east ends, crossing z, height, deck depth, north foot, pillar x/z
const CROSS=[
 [-3.65,4.3,4.,2.4,3.4,-4.5,-4.1,-6.8],
 [-5.5,5.,7.,2.62,4.,-1.94,-6.7,-8.],
 [-6.8,7.2,8.,3.,4.4,-3.6,-5.7,-4.5],
 [-4.8,5.6,6.,2.63,3.6,.68,-4.8,-6.3],
 [-6.2,6.7,9.,3.2,4.4,-3.8,-6.4,-9.6],
 [-6.5,7.,9.2,2.85,4.1,-3.5,-6.9,-5.],
 [-3.65,7.8,6.5,3.,4.6,-6.1,-5.,-6.8],
 [-6.8,7.,10.4,3.65,5.,-3.,-6.4,1.],
 [-3.42,11.,7.8,4.,4.4,-5.8,-4.5,-10.],
 [-3.5,10.,8.,5.5,5.2,-3.,-5.4,-12.]]
# twin descent: entry height, offset, start deck depth, left and right landing z, gap to guardrails
const FORK=[
 [2.4,3.4,3.6,2.,4.,4.6],[2.8,4.9,4.6,5.2,1.3,6.9],
 [3.1,6.,5.,1.,7.38,7.8],[2.65,4.5,4.,3.,.2,5.8],
 [3.25,5.4,5.2,.7,5.,7.5],[3.3,6.,5.,4.9,-.6,7.6],
 [3.,4.7,4.1,8.,2.,6.7],[4.4,3.36,5.,6.,8.,8.2],
 [3.75,3.5,4.8,9.,5.,8.7],[4.2,3.6,5.3,12.1,6.,8.9]]
var root:Node3D
var a:Node
var start:Vector3
var top:float
var walk:Array[Vector3]=[]
var alt:Array[Vector3]=[]
var stock:Vector3
var landing:Vector3
var ramps:Array[Dictionary]=[]
var blocks:Array[Rect2]=[]
var ledges:Array[Dictionary]=[]
var sign_ink:="cool"

func block(p:Vector3,d:Vector3,k:String,solid:bool=false)->MeshInstance3D:
	return a.box(p,d,k,solid,0.,root)
func deck(x:float,z:float,y:float,w:float,d:float)->void:
	block(Vector3(x,y-.15,z),Vector3(w,.30,d),"walk",true)
	ledges.append({"area":Rect2(x-w*.5,z-d*.5,w,d),"height":y})
	for signum:float in [-1.,1.]:
		block(Vector3(x+signum*(w*.5-.07),y+.008,z),Vector3(.1,.022,d),sign_ink)
		block(Vector3(x,y-.103,z+signum*d*.5),Vector3(w,.07,.07),"hot")
		for i in 4:
			block(Vector3(x+signum*(w*.5-.48),y+.023,z+(i-1.5)*.4),Vector3(.5,.025,.11),"white").rotation.y=signum*.44
	block(Vector3(x,y-.33,z),Vector3(w-.25,.07,d-.22),"ink")

func ramp(x:float,low:float,high:float,y:float,w:float)->void:
	var angle:=atan2(y,low-high)
	if high>low:angle-=PI
	var length:=Vector2(high-low,y).length()
	var mid:=Vector3(x,y*.5,(low+high)*.5)
	var tilt:=Basis(Vector3.RIGHT,angle)
	var surface:=block(mid+tilt*Vector3(0,-.116,0),Vector3(w,.23,length+.12),"walk",true)
	surface.rotation.x=angle
	ramps.append({"x":x,"w":w,"low":low,"high":high,"y":y})
	for s:float in [-1.,1.]:
		block(mid+tilt*Vector3(s*(w*.5-.11),.014,0),Vector3(.16,.05,length),sign_ink).rotation.x=angle
	for j in 9:
		var ratio:float=(j+.5)/9.
		var step:=block(Vector3(x,y*ratio+.02,lerpf(low,high,ratio)),Vector3(w-.56,.031,.071),"trim" if j%3 else "hot")
		step.rotation.x=angle

func cover(x:float,z:float,y:float,w:float=1.95)->void:
	block(Vector3(x,y*.5,z),Vector3(w,y,1.78),"rust",true)
	blocks.append(Rect2(x-w*.5,z-.89,w,1.78))
	for s:float in [-1.,1.]:
		block(Vector3(x+s*(w*.5-.14),y*.5,z),Vector3(.18,y,1.84),"trim")
		block(Vector3(x,y-.26,z+s*.91),Vector3(w*.64,.09,.04),sign_ink)
	block(Vector3(x,y+.04,z),Vector3(w+.08,.08,1.82),"hazard")
func build(world:Node,mode:int)->void:
	a=world.arch
	var map:int=world.stage_id
	root=Node3D.new()
	root.name="Endlos"
	a.add_child(root)
	root.top_level=true
	root.global_transform=Transform3D.IDENTITY
	start=world.Arena.start(map)
	walk.clear()
	alt.clear()
	ledges.clear()
	ramps.clear()
	blocks.clear()
	if map==4 and a.has_method("reached"):
		stock=a.banks[1]
		landing=a.banks[0]-Vector3.RIGHT*1.3
		top=a.route.back().y
		walk.assign(a.route)
		alt.assign(a.banks)
		return
	if map==4:
		var ramp:Array=a.access[0]
		top=a.banks[0].y
		var toward:Vector3=((ramp[1]-ramp[0])*Vector3(1,0,1)).normalized()
		walk=[Vector3(a.banks[0].x,0.,start.z),ramp[0]-toward*1.3,a.banks[0]]
		if toward.z>0:walk=[Vector3(-20.,0.,start.z),Vector3(-20.,0.,ramp[0].z-1.3),ramp[0]-toward*1.3,a.banks[0]]
		alt=[Vector3(20.,0.,start.z),Vector3(20.,0.,-9.)]
		stock=a.banks[1]
		landing=a.banks[0]+Vector3(1.65,0,1.5)
		return
	sign_ink="hot" if mode==2 else "cool"
	var p:float=start.z
	var row:Array=[WEST,CROSS,FORK][mode][map]
	if mode==0:
		# Long raised flank with two gradients and a drop toward the middle.
		var x:float=row[0]
		var f:float=row[1]
		var z:float=row[2]
		var b:float=row[3]
		top=row[4]
		var w:float=row[5]
		ramp(x,f,z,top,w)
		deck(x,(z+b)*.5,top,w,z-b+.04)
		# On the pump floor the fixed crossing is already a level join.
		# Stay clear of its underside and the separator at the north foot.
		if map==1:ramp(-7.36,-14.65,-7.08,top,2.8)
		else:ramp(x,row[8],b,top,w)
		cover(row[6],row[7],1.86)
		cover(x-w*.39,lerpf(z,b,.64),top-.36,.72)
		walk=[Vector3(x,0,p),Vector3(x,0,z-1.2),Vector3(x,0,b+1.12)]
		alt=[Vector3(1.7,0,p-1.),Vector3(1.7,0,1.6),Vector3(.2,0,-3.)]
		if map==7:alt=[Vector3(.1,0,9.),Vector3(.1,0,-3.)]
		stock=Vector3(x,top,z-1.5)
		landing=Vector3(x,top,b+1.48)
	elif mode==1:
		# A raised transverse crossing with a clear tunnel and staggered ends.
		var left:float=row[0]
		var right:float=row[1]
		var z:float=row[2]
		top=row[3]
		var d:float=row[4]
		var w:=3.05 if map<6 else 3.65
		ramp(left,p-1.,z+d*.5,top,w)
		deck((left+right)*.5,z,top,right-left+w,d)
		ramp(right,row[5],z-d*.5,top,w)
		cover(row[6],row[7],2.08)
		cover(right+w*.3,z,top-.36,1.)
		cover(left-w*.32,z,top-.36,.85)
		walk=[Vector3(left,0,p),Vector3(left,0,z),Vector3(right,0,z)]
		alt=[Vector3(.2,0,z-2.25),Vector3(-1.,0,-2.65)]
		stock=Vector3(left,top,z)
		landing=Vector3(right,top,z)
	else:
		# Start at the top. Two independent return ramps, angled sightlines,
		# a fast centre drop and a pair of tall cover stacks.
		top=row[0]
		start.y+=top
		var x:float=row[1]
		var d:float=row[2]
		var edge:=p-d*.53
		var w:=3.05 if map<6 else 3.64
		deck(0,p-d*.03,top,2.*x+w,d)
		for j in 2:
			var side:=1. if j>0 else -1.
			ramp(x*side,row[3+j],edge,top,w)
			cover(side*row[5],row[3+j]-3.2,1.72 if j==0 else 2.45)
			cover(side*(x+.95),p-d*.43,top-.36,.79)
		walk=[Vector3(-x,0,p),Vector3(-x,0,row[3]+1.),Vector3(-x*.43,0,row[3]-1.4)]
		alt=[Vector3(x,0,p),Vector3(x,0,row[4]+1.),Vector3(x*.42,0,row[4]-1.)]
		stock=Vector3(-x,top,p-.8)
		landing=Vector3(x,top,p-.8)

func spawn_safe(original:Vector3,i:int)->Vector3:
	var p:=original
	# Lift spawns on a slope to the tread, and avoid the new cover.
	for b in blocks:
		if b.grow(.59).has_point(Vector2(p.x,p.z)):p.x=b.end.x+.88 if p.x<0 else b.position.x-.88
	for r in ramps:
		var t:=inverse_lerp(float(r.low),float(r.high),p.z)
		if absf(p.x-r.x)<r.w*.5+.15 and t>=0. and t<=1. and p.y<t*r.y:
			p.y=t*r.y+.01
	for d in ledges:
		if d.area.has_point(Vector2(p.x,p.z)) and p.y<d.height and i%2==1:p.y=d.height+.01
	return p
