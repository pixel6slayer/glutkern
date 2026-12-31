extends Node3D
## Set dressing. Instances share a mesh per material. Kept off the collision
## and shadow layers so wires and distant skylines do not affect movement.
var batches:Dictionary={}
var surfaces:Dictionary={}
var rng:=RandomNumberGenerator.new()
var a:Node3D
var g:Node3D
func span(p:Vector3,d:Vector3,key:String,rot:Basis=Basis.IDENTITY)->void:
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(rot*Basis.from_scale(d),p))
func strut(p:Vector3,q:Vector3,w:float,k:String)->void:
	var v:Vector3=q-p
	var b:=Basis(Quaternion(Vector3.UP,v.normalized()))
	span((p+q)*.5,Vector3(w,v.length()+.01,w),k,b)
func catenary(p:Vector3,q:Vector3,sag:float,w:float,chain:=false)->void:
	var past:=p
	var steps:=maxi(17,int(p.distance_to(q)/.29)) if chain else 16
	for j in range(1,steps+1):
		var t:=float(j)/float(steps)
		var pos:=p.lerp(q,t)-Vector3.UP*(4.*sag*t*(1.-t))
		if chain:
			var dir:=(pos-past).normalized()
			var b:Vector3=dir.cross(Vector3.BACK).normalized()*w*(1. if j%2==0 else .44)
			for s:float in [-1.,1.]:strut(past+b*s,pos+b*s,.066,"metal")
			strut(past-b,past+b,.084,"metal")
		else:strut(past,pos,w,"ink")
		past=pos
func build(stage:Node3D,light:Node3D)->void:
	a=stage
	g=light
	rng.seed=12179+a.chapter
	surfaces={"ink":a.material("DOORTRAK",.033),"metal":a.material("METAL1",.034),"rock":a.material("GSTONE1",.042),"rust":a.material("SUPPORT3",.035),"gold":g.glass(g.warm,2.9),"neon":g.glass(g.frost,3.8),"blood":g.glass(Color("ff380c"),2.72),"brass":a.material("STEP1",.036)}
	surfaces.ink.albedo_color=Color("2d2b37")
	surfaces.metal.albedo_color=Color("afa0ab")
	match a.chapter:
		4:a.skyline(self)
		5:cathedral()
		3:relay()
		_:factory()
	# Keep the entire skyline in the camera frustum over every playable cell.
	# Compute once from the same world data as the instances, not per frame.
	if a.chapter==4 and a.get("zone_id") in [1,2,3]:
		var radius:=0.
		var vantage:float=a.extent.size.length()*.5
		for point:Vector3 in a.route:vantage=maxf(vantage,a.center.distance_to(point))
		for group:Array in batches.values():
			for xf:Transform3D in group:
				radius=maxf(radius,xf.origin.distance_to(a.center)+xf.basis.get_scale().length()*.5)
		a.set_meta("sky_far",clampf(ceilf(vantage+radius+7.),102.,288.))
	for k:String in batches:
		var obj:=MultiMeshInstance3D.new()
		var res:=MultiMesh.new()
		res.transform_format=MultiMesh.TRANSFORM_3D
		var m:=BoxMesh.new()
		m.size=Vector3.ONE
		m.material=surfaces[k]
		res.mesh=m
		res.instance_count=batches[k].size()
		for j in res.instance_count:res.set_instance_transform(j,batches[k][j])
		obj.multimesh=res
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj)
	if not a.get_parent().has_meta("inspect_meshes42"):batches.clear()
func urban()->void:
	# Two parallax planes of gutted high-rises beyond the tollgate.
	for j in range(2):
		for n in range(-9,10):
			var x:=n*(3.92+j*1.14)+rng.randf_range(-.52,.47)+j*2.7
			var z:float=-26.-j*16.-rng.randf()*3.
			var wid:float=3.0+rng.randf()*1.34
			var height:float=clampf(6.6+absf(x)*.87+rng.randf_range(-1.,4.7),7.,27.)*(1.+j*.22)
			span(Vector3(x,height*.5-1.,z),Vector3(wid,height+2.,3.55),"ink")
			span(Vector3(x+.25,height+.58,z),Vector3(wid*.59,1.15,2.87),"metal")
			var antenna:=rng.randf_range(.27,3.9)
			span(Vector3(x-.67,height+antenna*.5,z),Vector3(.104,antenna,.1),"ink")
			span(Vector3(x-.67,height+antenna,z),Vector3(.193,.227,.18),"blood")
			for b in int(height*.58):
				for u in 3:
					if rng.randf()<.64:continue
					var p:=Vector3(x+(u-1)*wid*.265,1.6*b+.51,z+1.79)
					span(p,Vector3(wid*.107,.69,.031),"gold" if rng.randf()<.34 else "blood")
	for s:float in [-1.,1.]:
		for j in 6:
			var z:=12.7-5.22*j
			var x:=s*(10.3+.75*sin(j*6.11+2.*s)-2.265)
			if j in [2,3] and s<0.:x-=5.
			if j==2 and s>0.:x+=3.86
			var ht:=6.6+fposmod((j*5.+s)*3.67,9.)
			span(Vector3(x-.17*s,ht-.56,z),Vector3(.31,.09,5.25),"rust")
			for off in [-2.46,2.46]:
				span(Vector3(x-.12*s,ht*.49,z+off),Vector3(.26,ht,.21),"metal")
			for k in range(floori(ht/2.5)):
				var y:=1.55+2.5*k
				for u in range(3):
					var p:=Vector3(x-.22*s,y,z+(u-1)*1.46)
					span(p-Vector3.UP*.72,Vector3(.36,.1,1.32),"metal")
					span(p+Vector3.UP*.11,Vector3(.055,.041,1.1),"ink")
					if posmod(k*7+u*11+int(s)+j*2,9)<3 and rng.randf()<.73:
						span(p-Vector3.UP*.48,Vector3(.038,.106,.61),"gold")
				if k>0 and (j+int(s))%2==0:
					span(Vector3(x-.61*s,y-.67,z),Vector3(1.11,.12,4.78),"metal")
					for i in range(-3,4):
						span(Vector3(x-1.11*s,y-.23,z+.72*i),Vector3(.048,.89,.05),"metal")
					span(Vector3(x-1.11*s,y+.18,z),Vector3(.07,.08,4.47),"metal")
					strut(Vector3(x-.85*s,y-.66,z-1.86),Vector3(x-.85*s,y+1.84,z+1.01),.11,"metal")
			if j in [1,4,5]:
				var p:=Vector3(x-s*.52,6.03,z)
				span(p,Vector3(.89,2.31,.45),"metal")
				for k in range(7):
					span(p+Vector3(0,.84-.28*k,.247),Vector3(.68,.105,.055),"neon" if k%4==0 else "gold")
		for i in 3:
			var z:=8.14-6.49*i
			catenary(Vector3(s*5.,4.25,z),Vector3(s*5.,4.25,z-6.51),.52+i*.096,.03)
			catenary(Vector3(s*7.9,6.53,z),Vector3(s*6.6,4.9,z-2.56),.41,.039)
	for k in range(3):
		catenary(Vector3(-8.58,8.35+k*.39,-5.7),Vector3(8.42,7.77+k*.26,-10.54),1.26+k*.55,.053 if k==1 else .029)
	for j in range(2):
		catenary(Vector3(-8.51,7.42+j*1.1,3.6),Vector3(8.7,8.17+j*.38,1.4),1.27+j*.41,.047)
	for i in 2:
		var side:=1. if i==0 else -1.
		for k in 4:
			var p:=Vector3(side*(4.16-.16*k),.018,6.64+k*.42)
			span(p,Vector3(.77,.012,.12),"brass",Basis(Vector3.UP,side*.5))
func cathedral()->void:
	for s:float in [-1.,1.]:
		for j in range(9):
			var p:=Vector3(s*(6.73+j*3.2),0,-24.4-rng.randf()*6.)
			var ht:float=9.6+rng.randf_range(-3.,8.)+j*.84
			span(p+Vector3.UP*ht*.5,Vector3(2.7,ht,2.8),"rock")
			a.pinnacle(p+Vector3.UP*ht,2.8,5.7)
			for k in 4:
				span(p+Vector3(.56*(k-1.5),ht-2.67,1.421),Vector3(.145,3.74,.083),"blood")
			span(p+Vector3.UP*(ht-.22),Vector3(3.43,.44,3.32),"metal")
			span(p+Vector3.UP*(ht-5.26),Vector3(3.43,.59,3.32),"metal")
		for z in [-9.74,5.74]:
			var p:=Vector3(s*6.78,0,z)
			for k in [-1.,1.]:
				var center:=p+Vector3(k*.72,0.,.86)
				span(center+Vector3.UP*3.76,Vector3(.28,6.28,.29),"metal")
				span(center+Vector3.UP*3.76+Vector3.BACK*.154,Vector3(.085,5.82,.095),"gold")
			for i in 4:
				var pos:=p+Vector3(s*(.75+i*1.58),6.82+i*.76,.0)
				strut(pos,pos+Vector3(.0,1.45,.0),.145,"metal")
				span(pos+Vector3.UP*1.4,Vector3(.151,.42,.18),"gold")
				var left:=pos-Vector3.UP*.33
				strut(left,left+Vector3(s*.7,-1.23,.0),.18,"rust")
		for j in 2:
			catenary(Vector3(s*3.17,10.72,-15.08),Vector3(s*14.46,11.3,-4.76+j*3.),3.61+j*1.32,.132,true)
		catenary(Vector3(s*6.78,7.48,5.74),Vector3(s*6.78,7.64,-9.74),2.29,.138,true)
		for j in 3:
			catenary(Vector3(s*(6.86+j*.54),6.21+j*.54,-1.38),Vector3(s*(6.86+j*.54),2.6,-1.37),.02,.089,true)
		for z in [12.,5.,-2.,-9.]:
			var p:=Vector3(s*11.8,0,z)
			span(p+Vector3.UP*2.,Vector3(1.1,4.1,1.27),"rock")
			a.pinnacle(p+Vector3.UP*4.,1.5,1.94)
			for n in range(-1,2):span(p+Vector3(-s*.582,2.08,n*.23),Vector3(.12,2.32,.085),"gold")
func factory()->void:
	var height:float=[6.29,8.58,9.76][a.chapter]
	for s:float in [-1.,1.]:
		for j in range(6):
			var z:=10.-5.*j
			for i in 3:
				var x:=s*(3.23+i*.18)
				var y:=height-i*.13
				span(Vector3(x,y,z),Vector3(.135,.138,4.98),"metal" if i!=1 else "rust")
				span(Vector3(x,y,z+.45),Vector3(.173,.193,.18),"gold" if j%3==2 else "brass")
			var p:=Vector3(s*9.17,height-.36,z)
			catenary(p,p-Vector3(0,.39,5.16),.52+.22*j,.079)
			catenary(p+Vector3(.28,.11,0),p-Vector3(-.12,.42,5.23),.88+.23*j,.038)
			if j%2!=1:continue
			var to:=Vector3(s*2.5,height,z-1.28)
			for k in range(3):
				catenary(p-Vector3(0,.0,.13*k),to,1.+k*.27,.056)
		for j in 15:
			var p:=Vector3(s*2.24,.037,10.28-j*1.56)
			span(p,Vector3(.066,.041,1.47),"metal")
			if j%3==0:
				span(p,Vector3(.071,.044,.4),"neon")
				g.gleam(p,.78,g.frost,.13)
		for i in 3:
			var p:=Vector3(s*10.46,2.16,-12.7+8.78*i)
			for k in 6:span(p+Vector3(0,.25*k,0),Vector3(.07,.061,1.47),"neon" if a.chapter!=2 else "gold")
func relay()->void:
	for s:float in [-1.,1.]:
		for j in range(5):
			var p:=Vector3(s*(14.+j*4.62),0,-22.34-rng.randf()*12.)
			var ht:=rng.randf_range(10.,21.)
			for k in range(3):
				span(p+Vector3(k*.8,ht*.5+k*.85,0.),Vector3(.63,ht+k*.85,1.11),"metal")
				span(p+Vector3(k*.8,ht+k*1.27,.0),Vector3(.2,.48,.4),"neon")
			for i in 4:
				strut(p+Vector3(0.,2.+i*2.5,.51),p+Vector3(1.64,4.7+i*2.5,.51),.14,"brass")
			catenary(p+Vector3.UP*ht*.82,Vector3(s*12.,7.,-4.),2.36,.1)
		for j in 12:
			var p:=Vector3(s*rng.randf_range(7.,24.),rng.randf_range(6.,25.),rng.randf_range(-43.,13.))
			var r:=rng.randf_range(.37,1.31)
			for i in 4:
				span(p+Vector3.UP*r*i*.46,Vector3(r*(1.+i*.33),r*.62,r*(1.9-i*.28)),"rock",Basis(Vector3(s*.23,r,-.54).normalized(),float(j)))
			span(p+Vector3.UP*r*.88,Vector3(r*1.87,.13,r*1.69),"neon")
