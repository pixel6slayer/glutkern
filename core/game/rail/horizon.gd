extends RefCounted
## The train is the inertial frame. Each depth band has a finite set of
## instanced, repeating spans. No per-frame spawning, physics or allocations.
const LENGTH=144.
var spans:Array=[]
var bits:=0
var groups:=0
var bins:Dictionary={}
var rng:=RandomNumberGenerator.new()
var paint:Dictionary={}
var sector:=0
var speed:=0.

func put(k:String,p:Vector3,s:Vector3,angle:=0.)->void:
	if not bins.has(k):bins[k]=[]
	bins[k].append(Transform3D(Basis(Vector3.RIGHT,angle).scaled_local(s),p))

func flush(root:Node3D)->void:
	for k in bins:
		var batch:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.instance_count=bins[k].size()
		mm.mesh=BoxMesh.new()
		for i in mm.instance_count:mm.set_instance_transform(i,bins[k][i])
		batch.multimesh=mm
		if DisplayServer.get_name()=="headless":batch.set_meta("source_transforms",bins[k])
		batch.material_override=paint[k]
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)
		bits+=mm.instance_count
		groups+=1
	bins.clear()

func start(a:Node3D)->void:
	sector=a.sector
	rng.seed=1608+sector
	speed=[21.,27.,23.,30.,34.][sector]
	var fire:=Color(["ff9c45","52e5ff","ff5323","f65239","ffe399"][sector])
	for pair in [["iron","172737"],["deep","101822"],["lit","365262"],["fog","293546"],["gold",fire],["ice","96ddee"],["ember","b63325"],["water","1a405a"],["ripple","407e91"]]:
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(pair[1])
		if pair[0] in ["gold","ice"]:m.albedo_color*=1.62
		paint[pair[0]]=m
	for layer in 3:
		if layer==0:viaduct()
		elif layer==1 and sector==4:port()
		elif layer==1:works()
		else:skyline()
		var unit:=Node3D.new()
		flush(unit)
		# Three contiguous spans. Only the outer span can wrap, beyond fog.
		var band:=Node3D.new()
		a.add_child(band)
		for n in [-1,0,1]:
			var copy:Node3D=unit if n==0 else unit.duplicate()
			band.add_child(copy)
			copy.position.z=n*LENGTH
		spans.append(band)

func viaduct()->void:
	# Leave a free track beside the wagons for the pursuit engine.
	var spread:=4.87 if sector>=2 else 0.
	for side:float in [-1.,1.]:
		put("deep",Vector3(11.*side,-3.,0),Vector3(11.,.48,LENGTH))
		for x in ([9.,12.,14.,15.6] if sector>=2 else [9.,12.]):
			put("lit",Vector3(x*side,-2.61,0),Vector3(.32,.23,LENGTH))
		for i in 48:
			var z:=3.*i-70.5
			put("iron",Vector3(11.*side,-2.55,z),Vector3(6.,.25,.84))
			if i%4==0:
				put("gold",Vector3(side*13.4,-2.32,z),Vector3(.14,.08,4.7))
		for i in 4:
			var z:=36.*i-54.
			put("deep",Vector3((13.9+spread)*side,2.,z),Vector3(.89,18.,.65))
			put("lit",Vector3((13.3+spread)*side,3.,z),Vector3(.27,11.,.42))
			put("ice",Vector3((13.07+spread)*side,5.,z),Vector3(.14,2.,.18))
			put("iron",Vector3((12.4+spread)*side,9.3,z),Vector3(3.1,.64,.45))
			put("ember",Vector3((12.5+spread)*side,8.5,z),Vector3(.44,.8,.42))
			if side>0.:
				put("deep",Vector3(0,11.,z),Vector3(28.+spread*2.,.88,.8))
				put("lit",Vector3(0,10.43,z),Vector3(27.+spread*2.,.21,.36))
				for m in 3:put("gold",Vector3((m-1.)*7.,10.29,z),Vector3(3.,.08,.22))
		if sector==1:
			put("iron",Vector3(17.*side,6.,0),Vector3(.5,40.,LENGTH))
			put("deep",Vector3(8.5*side,14.,0),Vector3(17.,.55,LENGTH))
			for j in 12:
				put("lit",Vector3(16.*side,6.,j*12.-66.),Vector3(1.,23.,1.2))
				put("ice",Vector3(15.85*side,3.,j*12.-66.),Vector3(.45,.24,7.2))
			for y in [0.,1.2,8.]:put("deep",Vector3(16.1*side,y,0),Vector3(.6,.7,LENGTH))
		if sector==3:
			for i in 8:
				var z:=i*18.-63.
				var a:=.81 if i%2==0 else -.81
				put("iron",Vector3(19.7*side,2.4,z),Vector3(1.6,1.4,26.),a)
				put("ember",Vector3(18.86*side,2.4,z),Vector3(.06,.17,24.),a)

func works()->void:
	if sector==1:return
	for side:float in [-1.,1.]:
		for i in 6:
			var z:=24.*i-60.
			var x:=rng.randf_range(27.,38.)*side
			var y:=rng.randf_range(2.,11.) if sector!=3 else -7.
			put("iron",Vector3(x,y-15.,z),Vector3(11.,30.,16.))
			if sector==2 or i%3==0:
				for j in 2:
					var f:=Vector3(x+4.*side,y,z+6.*j)
					put("deep",f+Vector3.UP*5.,Vector3(2.,16.,2.))
					for b in 3:put("ember",f+Vector3.UP*(7.+b*2.),Vector3(2.2,.7,2.2))
					put("gold",f+Vector3.UP*13.,Vector3(1.7,.32,1.7))
					if sector==2:put("gold",f+Vector3.UP*14.,Vector3(.9,2.4,.84),.36)
			if sector==4 or sector==3:
				put("deep",Vector3(x,y+5.,z),Vector3(2.,14.,2.))
				put("lit",Vector3(x,y+10.,z-4.),Vector3(1.,1.,18.))
				put("gold",Vector3(x,y+10.66,z-13.),Vector3(.51,.46,.39))
			for b in 2:
				for j in 4:
					if rng.randf()>.75:continue
					put("gold" if j%3 else "ice",Vector3(x-5.53*side,y-1.6-2.6*b,z-5.+j*3.1),Vector3(.05,.35,1.93))

func skyline()->void:
	if sector==1:return
	for side:float in [-1.,1.]:
		if sector==4 and side>0.:continue
		for i in 11:
			var x:=side*rng.randf_range(51.,80.)
			var z:=i*13.-65.
			var y:=rng.randf_range(4.,39.)
			put("fog",Vector3(x,y-30.,z),Vector3(14.,60.,12.))
			put("fog",Vector3(x,y,z),Vector3(8.,3.,5.))
			if i%3==1:
				put("iron",Vector3(x,y+6.,z),Vector3(.8,13.,.8))
				put("ember",Vector3(x,y+12.6,z),Vector3(.85,.86,.89))
			for j in 5:
				if rng.randf()<.4:continue
				put("ice" if i%3==1 else "gold",Vector3(x-7.06*side,y-3.-j*4.,z),Vector3(.08,.38,6.))
		if sector!=4:put("ember" if sector==2 else "deep",Vector3(side*51.,-13.,0),Vector3(102.,1.,LENGTH))

func scroll(dt:float)->void:
	for i in spans.size():
		var b:Node3D=spans[i]
		b.position.z=wrapf(b.position.z+dt*speed*[1.,.72,.34][i],-LENGTH*.5,LENGTH*.5)

# Open water on one side, a wharf with heavy cranes on the other. The
# repeating spans end on open water so the masts never pop at a seam.
func port()->void:
	put("water",Vector3(0,-7.3,0),Vector3(254.,.84,LENGTH))
	put("iron",Vector3(-50.,-5.22,0),Vector3(48.,3.4,LENGTH))
	put("lit",Vector3(-26.,-3.5,0),Vector3(.4,.42,LENGTH))
	for i in 12:
		var z:=i*12.-66.
		put("deep",Vector3(-26.5,-4.5,z),Vector3(1.37,5.,1.4))
		put("gold",Vector3(-26.5,-1.92,z),Vector3(.61,.22,.61))
		for j in 3:
			var c:String=["fog","ember","iron","lit"][(i+j)%4]
			put(c,Vector3(-31.-j*4.,-2.,z),Vector3(3.6,3.,10.4))
			for k in 6:put("deep",Vector3(-29.13-j*4.,-2.,z-4.1+k*1.6),Vector3(.12,2.88,.12))
		for j in 9:
			put("ripple" if j%4 else "gold",Vector3(rng.randf_range(20.,88.),-6.83,z+float(j)-4.),Vector3(.29,.034,rng.randf_range(1.,5.)))
	for i in 3:
		var z:=i*48.-24.
		for dx in [-31.,-45.]:
			put("deep",Vector3(dx,6.,z),Vector3(1.8,20.,2.))
			for s:float in [-1.,1.]:
				put("deep",Vector3(dx,1.3,z+s*3.),Vector3(1.,.96,12.),s*.98)
		put("iron",Vector3(-38.,14.,z),Vector3(19.,2.2,5.))
		put("ember",Vector3(-38.,15.4,z),Vector3(19.,.5,5.))
		put("lit",Vector3(-31.,18.,z),Vector3(3.,5.,4.7))
		put("ice",Vector3(-29.4,19.,z),Vector3(.1,1.,3.8))
		put("deep",Vector3(-35.,20.,z-6.),Vector3(1.4,1.9,37.),.24)
		put("gold",Vector3(-35.,24.6,z-24.),Vector3(.52,.47,.44))
		put("lit",Vector3(-35.,14.,z-22.),Vector3(.19,18.,.19))
		put("ember",Vector3(-35.,5.,z-22.),Vector3(4.,3.,9.8))
	# Mooring lights and a low freighter. Tiny wakes keep the sea legible
	# even under the Balanced profile without a screen-space reflection pass.
	for i in 8:
		var z:=18.*i-63.
		put("deep",Vector3(35.,-5.5,z),Vector3(1.2,2.9,1.2))
		put("ice",Vector3(35.,-3.8,z),Vector3(.59,.53,.6))
	put("deep",Vector3(56.,-4.,-18.),Vector3(14.,8.,63.))
	put("ember",Vector3(56.,-4.,-18.),Vector3(14.3,1.21,63.2))
	for j in 4:
		put("iron",Vector3(56.,1.7,-44.+j*10.),Vector3(12.,3.4,9.))
	put("fog",Vector3(56.,5.,6.),Vector3(11.,10.,10.))
	put("lit",Vector3(56.,10.,6.),Vector3(13.,2.,13.))
	for k in 5:put("gold",Vector3(49.4,10.,k*2.+2.),Vector3(.1,.76,1.4))
	put("deep",Vector3(56.,14.,6.),Vector3(.46,9.,.5))
	put("ember",Vector3(56.,18.52,6.),Vector3(.6,.58,.61))
