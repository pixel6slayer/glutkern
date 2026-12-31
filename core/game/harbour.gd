extends "res://caldera.gd"
## Level 08: twin yellow lifting cranes over a flooded dock.
## Level 09: a procession beneath ribbed vaults and the burning iris.
var dock:bool
var cross:float
var rails:Color
var aperture:Array[MeshInstance3D]=[]
var opened:=0.
var gates:Array[MeshInstance3D]=[]
func _init(stage:int)->void:
	dock=stage==8
	super(7 if dock else 6)
	width=28. if dock else 31.
	depth=28. if dock else 31.
	height=8. if dock else 10.
	cross=4. if dock else 5.5
	tint=Color("69edd5") if dock else Color("ff431e")
	rails=Color("ffbb3c") if dock else Color("ee3439")
	focus_point=Vector3(0.,height+9.,-depth-.75)
func build_shell()->void:
	mat("lava",tint,"",tint,2.)
	mat("rim",rails,"",rails,3.8)
	mat("signal",Color("83f7f8"),"",Color("60c6ec"),4.)
	mat("alarm",rails,"",rails,3.2)
	mat("slate",Color("6b879b"),"dark")
	mat("vein",Color("a3645b"),"rust")
	mat("pump_race",rails,"",rails,2.4)
	mat("pump_rebar",Color("747786"),"dark")
	mat("pump_bone",Color("baa98a"),"walk")
	mat("pump_chip",Color("918984"),"rust")
	mat("obsidian",Color("3b304a"),"concrete")
	mat("brass",Color("e99142"),"rust")
	mat("steel",Color("c4d2da"),"walk")
	mat("gold",Color("ffa235") if dock else Color("c58454"),"warning",Color("ff8221"),.32)
	slab(Vector3(0,-.36,0),Vector3(width*2.,.72,depth*2.),"FLAT5_4" if dock else "RROCK03",true,0.,.043)
	for s:float in [-1.,1.]:
		var cladding:="METAL1" if dock else "GSTONE1"
		slab(Vector3(s*(width+.5),2.05,0),Vector3(1.,4.1,depth*2.),cladding,true)
		slab(Vector3(0,2.05,s*(depth+.5)),Vector3(width*2.,4.1,1.),cladding,true)
		# High perimeter, inside the silhouette of the industrial fence.
		box(Vector3(s*(width+.6),11.,0.),Vector3(1.,22.,depth*2.),"dark",true).hide()
		box(Vector3(0,11.,s*(depth+.6)),Vector3(width*2.,22.,1.),"dark",true).hide()
		for j in 13:
			var z:float=lerpf(-depth+1.,depth-1.,j/12.)
			var ht:float=6.+fposmod((j+2)*7.31+s*2.,10.)
			var q:=Vector3(s*(width+2.7),ht*.5,z)
			slab(q,Vector3(4.,ht,3.8),"TEKWALL4" if dock else "MARBLE2")
			box(q+Vector3(-s*2.1,ht*.17,0),Vector3(.32,ht*.56,.27),"lava")
			if j%2==0:
				prop(Vector3(s*(width-1.6),0,z),"TBLU" if dock else "TRED","ABCD",.058)
				bulb(Vector3(s*(width-2.7),5.,z),tint,12.,13.)
			var x:=s*(5.8+j%5*5.7)
			q=Vector3(x,ht*.61,depth+2.+j%3*3.)
			slab(q,Vector3(4.3,ht*1.22,3.6),cladding)
			box(q+Vector3(0,ht*.6,-1.89),Vector3(3.9,.51,.22),"alarm")
		for n in 14:
			var z:=depth-.63-n*4.
			slab(Vector3(s*10.4,.011,z),Vector3(2.4,.02,3.93),"FWATER1" if dock else "LAVA1",false,0.,.041,.72)
			for k:float in [-1.,1.]:box(Vector3(s*10.4+k*1.23,.035,z),Vector3(.13,.05,4.),"steel")
			if n%2==0:
				for k in 6:box(Vector3(s*10.4,.044,z-.96+k*.38),Vector3(2.4,.043,.09),"ink")
		for n in 17:
			box(Vector3(s*3.43,.017,depth-1.-n*2.34),Vector3(.17,.032,1.52),"rim" if n%4==0 else "trim")
		for j in 11:
			var x:=s*(3.+j*2.84)
			var ht:float=height+3.+fposmod(5.*j,9.)+absf(x)*.29
			slab(Vector3(x,ht*.5,-depth-3.2),Vector3(2.86,ht,4.2),cladding)
			for n in 3:box(Vector3(x,ht-.3-n*.54,-depth-1.),Vector3(2.18,.21,.23),"signal" if dock else "alarm")
func build_walks()->void:
	for s:float in [-1.,1.]:
		var x:float=(-17. if s<0. else 19.) if dock else (-21. if s<0. else 17.)
		var w:float=8. if x<0. else 10.
		var mid:float=1. if x<0. else 3.
		var z:float=-10. if dock else (-13. if s>0 else -11.)
		R.slope(self,x,depth-7.,mid,0.,cross,w)
		R.deck(self,x,cross,(mid+z)*.5,w,mid-z+.08)
		R.slope(self,x,z,-depth+5.,cross,height,w)
		# A second ramp approached from the far side of the arena.
		var inner:=7. if s<0. else 8.
		if (dock and s>0.) or (not dock and s<0.):
			R.slope(self,s*inner,-depth+6.,-9.,0.,cross,5.4)
			R.deck(self,s*inner,cross,-6.,5.4,6.1)
		for z0:float in [-8.,-.15]:
			for d:float in [-1.,1.]:
				var p:=Vector3(x+d*(w*.5-.42),cross*.5,z0)
				slab(p,Vector3(.63,cross,.84),"SUPPORT3",true)
				box(p+Vector3(0,0,.44),Vector3(.19,cross*.85,.07),"lava")
		for n in 3:
			for d:float in [-1.,1.]:box(Vector3(x+d*.66,.048,depth-6.72+n*1.15),Vector3(1.65,.066,.23),"signal",false,-d*.55)
	R.deck(self,0.,height,-depth+2.53,width*2.-2.,5.12)
	if dock:
		# Cargo pier across the eastern flank, with a shortcut over the channel.
		R.deck(self,4.8,cross,-5.7,18.48,5.75)
		R.deck(self,-7.75,2.05,7.,7.5,6.)
		R.slope(self,-10.21,14.,9.94,0.,2.05,2.54)
		R.deck(self,10.5,2.24,2.25,4.5,3.6)
	else:
		R.deck(self,-4.9,cross,-6.,8.5,6.1)
		R.deck(self,5.9,cross,-1.1,12.7,5.2)
		R.deck(self,-13.6,cross,0.,7.1,2.6)
		R.deck(self,10.,2.36,6.9,5.5,5.1)
		R.slope(self,10.,15.,9.38,0.,2.36,5.4)
		R.deck(self,-6.,2.4,4.,5.1,3.9)
		R.slope(self,-6.,11.,5.89,0.,2.4,5.)
	for s:float in [-1.,1.]:
		for j in 5:
			var p:=Vector3(s*(5.+j*4.),height*.5,-depth+2.)
			slab(p,Vector3(2.,height,3.),"SUPPORT3" if dock else "MARBLE2",true)
			box(p+Vector3(0,0,1.56),Vector3(.25,height*.95,.21),"lava")
func build_machines()->void:
	beacon=Node3D.new()
	add_child(beacon)
	beacon.position=focus_point
	for s:float in [-1.,1.]:
		cover_unit(s*6.9,15.2+s*1.6,3.9,2.35,2.7)
		cover_unit(s*12.,-13.2,3.4,2.95,3.1)
		cover_unit(s*(width-3.),3.8*s,3.,4.,4.8)
		if dock:
			crane(s)
			for q in 2:
				var p:=Vector3(s*24.,1.63,-15.+q*23.)
				slab(p,Vector3(4.,3.26,6.4),"CRATE1",true)
				for k in 5:box(p+Vector3(-s*2.03,0,k*1.38-2.77),Vector3(.14,3.26,.11),"gold")
		else:
			for k in 5:
				var z:=19.-k*10.6
				var x:=width-2.
				var last:=Vector3(s*x,0,z)
				for j in 6:
					var f:=float(j)/5.
					var p:=Vector3(s*(x-19.7*f*f),13.+15.*sin(f*1.51)-k*.52,z-4.*f)
					beam(last,p,1.93,2.5,"pump_bone")
					beam(last+Vector3(-s*.88,0,1.04),p+Vector3(-s*.88,0,1.04),.27,.33,"alarm")
					last=p
				beam(last,last+Vector3(-s*4.,-1.7,-.7),.64,.74,"brass")
				var base:=Vector3(s*(width-3.),0,z)
				cylinder(base+Vector3.UP*2.,2.,1.6,4.,"dark",true)
				prop(base+Vector3.UP*4.,"TRED","ABCD",.077)
			for j in 3:
				var p:=Vector3(s*13.4,0.,18.-j*9.)
				cylinder(p+Vector3.UP*1.5,1.19,.84,3.,"obsidian",true)
				cylinder(p+Vector3.UP*3.08,1.36,1.36,.18,"alarm")
				prop(p+Vector3.UP*3.16,"TRED","ABCD",.051)
	if dock:
		for s:float in [-1.,1.]:
			gates.append(box(Vector3(s*1.14,height+2.,-depth+3.16),Vector3(2.26,4.,.22),"gold"))
		for j in 3:
			var p:=Vector3(0.,height+6.6+j*.76,-depth+2.19)
			box(p,Vector3(23.-j*3.9,.44,1.),"gold")
			box(p+Vector3(0,.27,.54),Vector3(19.-j*3.1,.07,.07),"signal")
		for s in [-1,1]:
			for j in 3:box(Vector3(s*9.5,height+8.+j*1.4,-depth+2.12),Vector3(.62,2.,.85),"trim",false,s*.2)
		var cargo:=Vector3(-10.,10.5,-4.)
		slab(cargo,Vector3(4.7,3.1,3.1),"CRATE1",true)
		for s:float in [-1.,1.]:
			beam(cargo+Vector3(2.*s,1.56,0),cargo+Vector3(0,4.32,0),.12,.13,"ink")
		beam(cargo+Vector3.UP*4.32,cargo+Vector3.UP*12.7,.14,.14,"ink")
	else:
		for j in 3:
			var mesh:=TorusMesh.new()
			mesh.inner_radius=4.2+j*1.31
			mesh.outer_radius=mesh.inner_radius+.49
			mesh.rings=52
			mesh.ring_segments=9
			var ring:=MeshInstance3D.new()
			ring.mesh=mesh
			ring.material_override=mats.alarm if j!=1 else mats.brass
			beacon.add_child(ring)
			ring.rotation.x=PI*.5
		for i in 28:
			var angle:=TAU*i/28.
			var dir:=Vector3(cos(angle),sin(angle),0)
			var blade:=box(focus_point+dir*6.26,Vector3(1.91 if i%2 else 4.12,.4,.52),"gold" if i%2 else "lava")
			blade.rotation.z=angle
			aperture.append(blade)
		for j in range(-9,10):
			var w:=maxf(.42,7.22*sqrt(1.-pow(float(j)/9.,2)))
			box(focus_point+Vector3(0,j*.32,0),Vector3(w,.36,.25),"alarm")
			box(focus_point+Vector3(0,j*.32,.24),Vector3(maxf(.18,w*.25),.37,.34),"ink")
		bulb(focus_point+Vector3.BACK*3.,Color("ff2010"),65.,17.)
func crane(s:float)->void:
	var z:float=-4. if s<0 else -16.
	var y:float=21.4 if s<0 else 17.
	for r:float in [-1.,1.]:
		var org:=Vector3(s*(width-1.85),0,z+r*1.25)
		var top:=Vector3(s*21.,y,z+r*1.25)
		beam(org,top,1.31,1.33,"gold")
		beam(top,top+Vector3(-s*22.,0,0),.62,.66,"gold")
		beam(top+Vector3(0,2.,0),top+Vector3(-s*22.,2.,0),.44,.45,"gold")
		beam(top+Vector3(0,2.53,0),top+Vector3(-s*22.,2.53,0),.11,.11,"signal")
		for j in 11:
			beam(top+Vector3(-s*j*2,j%2*2.,0),top+Vector3(-s*(j+1)*2,(j+1)%2*2.,0),.31,.27,"brass")
		beam(top,top+Vector3(0,8.,0),.61,.62,"gold")
		for j in 3:beam(top+Vector3(0,7.85,0),top+Vector3(-s*(8.+j*6.),2.,0),.098,.097,"dark")
		box(top+Vector3(0,8.35,0),Vector3(.69,.66,.69),"alarm")
		bulb(top+Vector3(-s*7.,-1.,0),Color("ffb849"),50.,20.)
func animate(dt:float)->void:
	age+=dt
	opened=move_toward(opened,clampf(door.position.y*.28,0.,1.),dt)
	for j in gates.size():gates[j].position.x=(-1. if j==0 else 1.)*(1.14+opened*3.1)
	for j in aperture.size():
		var a:=TAU*j/aperture.size()+age*.14
		aperture[j].rotation.z=a+opened*.57
		aperture[j].position=focus_point+Vector3(cos(a),sin(a),0)*(6.26+sin(age*2.1)*.25+opened*1.84)
