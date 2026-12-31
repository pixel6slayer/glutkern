extends "res://abyss.gd"
## World units, Y up. Rows are aligned with Biomes.CITY_NAMES then the two bosses.
## Flanks [x,z,height,width,depth,approach sign], elevated cross streets (z),
## solid cover [x,z,width,depth,height], roofs above the fault [x,z,y,w,d].
## The optional last index suspends a bar BEFORE the indexed roof (or exit).
const STREETS=[
	# Hochbahn: continuous rail deck, switch sides at the broken track.
	[[-12,0,3.8,7,13,1],[12,1,3.8,6,12,1],[0],[[5,5,2,4,2],[-5,-4,3,2,1.5]], [[-7,-19,1,9,6],[1,-28,1.7,11,7]],-1],
	# Domplatz: open nave, two chapel terraces and a suspended crossing.
	[[-16,4,3,7,9,1],[13,-3,4.6,9,10,1],[],[[-6,6,2,2,4],[6,6,2,2,4],[-6,-4,2,2,4],[6,-4,2,2,4]], [[0,-26,1,9,9],[5,-33,.6,8,3]],0],
	# Kanalbogen: west gallery and a walkway along the waterworks.
	[[-12,5,3.4,8,11,-1],[15,5,3.4,5,8,1],[6],[[5,-3,2,8,1.2],[-5,-5,2,3,2.4]], [[-17,-19,.6,10,6],[-18,-28,1.6,8,7]],-1],
	# Westmarkt: staggered arcades, narrow stalls and a turn across the street.
	[[-14,-3,2.6,10,8,1],[10,8,3.2,6,9,-1],[],[[-5,9,3,2,1.65],[4,-5,4,2,2.6],[5,1,3,2,1.6]], [[10,-18,.9,7,5],[2,-24,1.7,9,5],[-5,-31,2.3,9,5]],-1],
	# Doppeldeck: a raised ring with two underpasses, split motorway.
	[[-13,1,4.3,6,15,1],[13,1,4.3,6,15,1],[-4,6],[[4,1,3,3,2],[-4,1,3,3,2]], [[-4,-20,1,8,8],[-4,-33,0,9,4]],1],
	# Roter Hof: opposite approaches, wide E/W service road and a low return.
	[[-10,7,3.5,6,10,-1],[15,-4,3.5,10,10,1],[],[[0,2,8,3,2.3],[-5,-5,3,3,1.2]], [[15,-19,1,11,7],[9,-27,1.9,8,4],[5,-33,1.3,7,4]],-1],
	# Senke: fighting on the low road between long asymmetric banks.
	[[-10,1,4.4,5,16,1],[12,0,2.6,9,17,1],[],[[-3,5,2,3,2],[4,-3,2,3,1.7]], [[0,-19,.7,7,7],[0,-33,.2,12,4]],1],
	# Ostbahnhof: eastern freight platform, cross the narrow end of the hall.
	[[-16,-2,3.6,6,10,1],[12,0,3.6,10,14,1],[-4],[[3,6,3,5,1.6],[-7,4,3,3,2.4]], [[18,-21,.6,8,11],[11,-30,1.3,8,4]],-1],
	# Zollhaus: approach through the back alley, then swing back to centre.
	[[-14,6,3,10,8,-1],[11,4,3,6,12,-1],[5],[[3,-5,4,3,2.2],[-4,-1,3,3,3]], [[-11,-26,.6,9,8],[-4,-33,1,9,3]],0],
	# Nordring: loop around a central freight island, cross a broken skyway.
	[[-15,0,4,7,8,1],[15,0,4,7,8,1],[0],[[0,0,5,6,2.3],[6,7,2,2,1.2],[-6,7,2,2,1.2]], [[4,-20,1,10,8],[12,-28,2,9,4],[15,-33,1,6,3]],-1],
	# Gaswerk: low loading bay, high storage tanks, a wide last leap.
	[[-15,-4,4.5,8,8,1],[10,5,2.5,6,11,1],[],[[4,-6,3,3,3],[-5,3,4,4,2.6],[-5,-4,2,3,1.1]], [[-12,-19,.9,8,6],[-11,-25,1.4,7,4]],2],
	# Scherbenallee: south viaduct and a long lateral zigzag over broken tenements.
	[[-11,6,3.7,6,9,-1],[12,7,3.7,8,9,1],[8],[[-5,-3,3,6,2],[5,1,3,6,2]], [[-9,-18,.8,8,5],[0,-25,1.6,10,6],[9,-32,2.2,10,5]],-1],
	# Crossfire: the Mancubi appear on opposite battlements.
	[[-12,1,3.6,7,13,1],[12,1,3.6,7,13,1],[],[[0,2,4,4,2.7],[-5,-5,2,2,1.6],[5,-5,2,2,1.6]], [],-1],
	# Siege: two rows of blast shields, short route through the centre.
	[[-16,0,3.8,7,12,1],[16,0,3.8,7,12,1],[],[[-5,5,3,3,3],[5,5,3,3,3],[-9,-4,3,3,2.6],[9,-4,3,3,2.6]], [],-1]]
const FACADES=["BRICK12","BIGBRIK2","MODWALL3","STUCCO1","BRICK6","CEMENT7","BRICK10","ZIMMER2","STONE2","TEKGREN2","PIPEWAL1","BRICKLIT"]
const SHOP=["BIGDOOR1","COMPSTA2","PANEL6","CRATELIT","LITEBLU4","BRICKLIT","BIGDOOR2","PIPES"]
var index:=0
var plan:Array
var banks:Array[Vector3]=[]
var spawns:Array[Vector3]=[]
var rail_points:Array[Vector3]=[]
var safe:=Vector3.ZERO
var route:Array[Vector3]=[]
var relic_pos:Vector3
var access:Array=[]
func _init(which:=0)->void:
	super(4)
	index=which
	plan=STREETS[which]
func tile(i:int)->String:return FACADES[posmod(index+i,FACADES.size())] if Doom.ii else "STONE2"
func build_shell()->void:
	mat("lava",tint,"",tint,2.4)
	mat("rim",trim_color,"",trim_color,1.66)
	mat("vein",Color("ac8587"),"dark")
	mat("slate",Color("8d7884"),"wall")
	mat("lane",Color("dcbb75"),"",Color("ffb341"),.08)
	mat("arc_core",trim_color,"",trim_color,2.8)
	mat("magma",Color("b83815"),"",Color("fa3810"),1.1)
	if Doom.active:
		mats.magma=material("LAVA1",.056,1.15)
		flowing(mats.magma,"LAVA",4)
	# Seamless collision for the entire plaza, separate surfaces for paving.
	block(Vector3(0,-.55,7),Vector3(46,1.1,40),"FLAT5_4",true)
	block(Vector3(0,-.55,-41),Vector3(46,1.1,10),"FLAT5_4",true)
	box(Vector3(0,-7.2,-24.5),Vector3(47,.4,25),"magma")
	block(Vector3(0,.01,7),Vector3(13,.018,39.99),"RROCK03",false,0.,.046)
	var cross_z:float=[-6.,1.,-5.,3.,1.,6.,-7.,2.,-3.,6.,1.,-5.,0.,1.][index]
	block(Vector3(0,.021,cross_z),Vector3(46,.016,7.),"RROCK03",false,0.,.046)
	for s:float in [-1.,1.]:
		box(Vector3(s*6.37,.024,7),Vector3(.1,.014,40),"lane")
		for i in 12:
			var z:=24.8-3.23*i
			if absf(z-cross_z)>4.:box(Vector3(.17*s,.032,z),Vector3(.086,.015,1.95),"lane")
		for i in 8:box(Vector3(s*5.,.04,cross_z-2.84+i*.81),Vector3(1.95,.016,.42),"floorline")
		# Ground-level shops face the arterial road. Windows use batched geometry.
		for j in 9:
			var z:=23.-j*8.
			var high:=8.+float(posmod(index*7+j*3+int(s)*5,10))
			block(Vector3(s*25.,(high-8.)*.5,z),Vector3(4.,high+8.,8.),tile(j+int(s)),true,0.,.045)
			block(Vector3(s*24.8,high,z),Vector3(4.5,.4,8.),"METAL1")
			if Doom.active:
				panel(Vector3(s*22.94,1.8,z),5.,3.55,SHOP[(index+j)%SHOP.size()],.17,-s*PI*.5)
				panel(Vector3(s*22.91,4.02,z),5.9,.52,"LITE3" if j%3 else "LITEBLU4",.68,-s*PI*.5)
		block(Vector3(s*12.45,3.,-43.9),Vector3(21,8.,3.5),tile(3),true)
		block(Vector3(s*14.,6.,-45.),Vector3(8,15.,4.),tile(6),true)
		for j in 3:
			block(Vector3(s*(4.+8*j),5+j*1.6,28.5),Vector3(8.,11.+j*3.2,3.),tile(j+5),true)
	block(Vector3(0,5,-46.5),Vector3(46,11.,1.),"METAL2",true)
	# A broken viaduct separates the north precinct from the playable plaza.
	build_fault()
func build_portal()->void:
	# Position the physics door before attaching it (sync_to_physics saves
	# that initial transform). The checkpoint facade is static.
	door=AnimatableBody3D.new()
	door.position=Vector3(0,0,-41.5)
	add_child(door)
	if Doom.active:slab(Vector3(0,1.89,0),Vector3(4.,3.78,.44),"BIGDOOR4",true,0.,0.,.33,door)
	else:box(Vector3(0,1.89,0),Vector3(4.,3.78,.44),"rust",true,0.,door)
	var start:=get_child_count()
	station()
	for i in range(start,get_child_count()):
		var part:=get_child(i) as Node3D
		if part:part.position.z-=26.5
func build_walks()->void:
	for j in 2:
		var b:Array=plan[j]
		var at:=Vector3(b[0],b[2],b[1])
		banks.append(at)
		roof(b,.0,tile(2+j))
		var top:float=at.z+float(b[5])*b[4]*.5
		var bottom:float=top+float(b[5])*maxf(5.,at.y*1.86)
		var width:=minf(b[3]-.4,4.6)
		var rot:=atan2(at.y*signf(bottom-top),absf(bottom-top))
		var length:=Vector2(bottom-top,at.y).length()
		var mid:=Vector3(at.x,at.y*.5-.13,(top+bottom)*.5)
		var ramp:=block(mid,Vector3(width,.24,length+.12),"STEP1",true)
		ramp.rotation.x=rot
		for s:float in [-1.,1.]:
			box(mid+Vector3(s*(width*.5-.12),.154,0),Vector3(.09,.04,length),"cool").rotation.x=rot
		access.append([Vector3(at.x,0,bottom),Vector3(at.x,at.y,top)])
		if Doom.active:
			panel(Vector3(at.x,at.y*.47,at.z-float(b[5])*(b[4]*.5+.04)),b[3]-.4,at.y*.89,SHOP[(index+3*j)%8],.24,PI if b[5]>0 else 0.)
	for z in plan[2]:
		var a:=banks[0]
		var b:=banks[1]
		var x1:float=a.x+plan[0][3]*.5
		var x2:float=b.x-plan[1][3]*.5
		block(Vector3((x1+x2)*.5,a.y-.22,z),Vector3(x2-x1,.44,3.6),"METAL4",true)
		for side:float in [-1.,1.]:
			box(Vector3((x1+x2)*.5,a.y-.17,z+side*1.81),Vector3(x2-x1,.09,.07),"hot")
	for b in plan[3]:
		block(Vector3(b[0],b[4]*.5,b[1]),Vector3(b[2],b[4],b[3]),"CRATE1" if b[4]<2.1 else tile(4),true)
		box(Vector3(b[0],b[4]-.14,b[1]),Vector3(b[2]+.03,.095,b[3]+.03),"trim")
	# Ground spawns keep the first shotgun fights in the open.
	spawns=[Vector3(0,0,-10.65),Vector3(-6,0,-10.45),Vector3(6,0,-10.45),Vector3(-20.,0,14.),Vector3(20.,0,14.),Vector3(0,0,10.3)]
	relic_pos=banks[0]+Vector3.UP*.81
	safe=Vector3(route[0].x,.04,-10.8)
func roof(b:Array,base:float,skin:String)->void:
	var h:float=b[2]-base
	block(Vector3(b[0],base+h*.5,b[1]),Vector3(b[3],h,b[4]),skin,true,0.,.04)
	block(Vector3(b[0],b[2]-.088,b[1]),Vector3(b[3]+.04,.175,b[4]+.04),"METAL3")
	block(Vector3(b[0],b[2]+.005,b[1]),Vector3(b[3]-.2,.01,b[4]-.2),"FLOOR4_8")
func build_fault()->void:
	var pads:Array=plan[4]
	if pads.is_empty():
		block(Vector3(0,-.48,-24.5),Vector3(9,.96,23),"CEMENT2",true)
		for side:float in [-1.,1.]:
			box(Vector3(4.4*side,.02,-24.5),Vector3(.12,.04,23),"cool")
		route=[Vector3(0,0,-11),Vector3(0,0,-38)]
		return
	route.append(Vector3(pads[0][0],0,-11))
	for j in pads.size():
		var b:Array=pads[j]
		roof(b,-7.5,tile(j+7))
		var top:=Vector3(b[0],b[2],b[1])
		route.append(top)
		if Doom.active:
			panel(top+Vector3(0,-1.7,b[4]*.5+.08),b[3]*.78,1.9,SHOP[(index+j+2)%8],.37)
		box(top+Vector3(0,-.17,b[4]*.5+.05),Vector3(b[3],.11,.07),"cool")
		for s:float in [-1.,1.]:
			box(top+Vector3((b[3]*.5-.16)*s,.02,0),Vector3(.11,.04,b[4]-.2),"cool")
	route.append(Vector3(pads.back()[0],0,-38.5))
	for j in range(route.size()-1):
		var dir:=route[j].direction_to(route[j+1])
		var yaw:=atan2(-dir.x,-dir.z)
		for s:float in [-1.,1.]:
			box(route[j]+Vector3.UP*.045+Vector3(.36*s,0,0).rotated(Vector3.UP,yaw),Vector3(.91,.05,.17),"hot",false,yaw-.56*s)
		if j==plan[5]:
			var near_z:float=-13. if j==0 else route[j].z-pads[j-1][4]*.5
			var far_z:float=-36. if j==pads.size() else route[j+1].z+pads[j][4]*.5
			rail_points.append(Vector3(route[j].x,(route[j].y+route[j+1].y)*.5+2.83,(near_z+far_z)*.5))
func mount_rails(t:RefCounted)->void:
	t.arena_bar(Vector3(0,2.96,14.),Vector3.FORWARD)
	t.arena_bar(Vector3(0,2.96,-9.6),Vector3.RIGHT)
	for point in rail_points:
		var j:int=plan[5]
		var ends:Array=[route[j],route[j+1]]
		for k in 2:
			var pad:Vector3=ends[k]
			pad.x=point.x
			ends[k]=pad
		t.arena_bar(point,Vector3.FORWARD,ends)
func build_machines()->void:
	build_motes()
	for s:float in [-1.,1.]:
		flame(Vector3(s*20.8,0.,-11.7),.056)
		flame(Vector3(s*5.2,.0,-39.),.051)
		for z in [19.,-8.]:
			var p:=Vector3(s*7.,4.62,z)
			box(p+Vector3(s*.7,0,0),Vector3(1.6,.15,.25),"dark")
			box(p+Vector3(s*1.4,-2.31,0),Vector3(.15,4.62,.15),"dark")
			box(p,Vector3(.85,.21,.23),"cool")
			bulb(p,Color("79dcff"),6.2,8.2)
	bulb(route[0]+Vector3.UP*2.,Color("ffa137"),6.,6.4)
	bulb(Vector3(0,-2,-23),Color("ff411d"),11.,19.)
func detail_pass()->void:
	for side:float in [-1.,1.]:
		for j in 6:
			var name_key:String=["TRE1","TLMP","POL5","COLU","ELEC","TRE2"][(j+index)%6]
			prop(Vector3(side*21.84,.0,23.-6.4*j),name_key,"ABCD" if name_key=="TLMP" else "A",.044)
		prop(Vector3(side*17,0,24),"BAR1","AB",.043)
		prop(Vector3(side*2.7,0,-38.1),"CBRA","A",.042)
		prop(Vector3(side*9,0,-40.2),"TRED","ABCD",.047)
	flame(banks[0]+Vector3(-1.9,0,-1.65),.034,false)
func spawn_site(i:int,w:int,avatar:Vector3)->Vector3:
	var h=get_parent()
	var boss:=index>=12
	var p:=spawns[(i+(w-1)*2)%6]
	if w==h.fight.maxwaves and index==12 and i<2:p=banks[i]
	elif w==h.fight.maxwaves and index==13:p=spawns[i]
	elif not boss and (not h.endless.enabled or h.endless.depth>2) and i in [2,4]:p=banks[int(i==4)]
	if w>1 and p.distance_to(avatar)<3. and not (index==12 and i<2):
		p=Vector3(-19.8 if avatar.x>=0 else 19.8,0,21.-i*1.6)
	return p+Vector3.UP*.012
func check_ground(h:Node)->void:
	var p:CharacterBody3D=h.player
	if p.is_on_floor() and p.position.y>-.5:
		if p.position.z>=-13. and p.position.z< -8.:safe=Vector3(p.position.x,.05,-11.)
		elif p.position.z< -13.:
			for j in range(1,route.size()-1):
				var b:Array=plan[4][j-1]
				if absf(p.position.x-b[0])<b[3]*.5 and absf(p.position.z-b[1])<b[4]*.5:safe=route[j]+Vector3.UP*.05
			if p.position.z<=-36.:safe=route.back()+Vector3.UP*.05
	elif p.position.y< -3.4:
		p.position=safe
		p.velocity=Vector3.ZERO
		h.ledge.reset()
		h.footing.clear()
		h.transit.tick=-1.
		h.transit.release=0.
		h.fight.moves.dash_time=0.
		h.floor_grace=.1
		h.air_jump=true
		h.transit.drops+=1

func supplies(c:Node,story:bool)->void:
	c.drop(banks[1]+Vector3(-1.6,0,-1.45),2,1)
	c.drop(Vector3(-18.9,0,19.),0,26)
	c.drop(Vector3(19.8,0,-9.),2,1)
	c.drop(Vector3(-19.8,0,-8.),1,35)
	c.drop(Vector3(0,0,-7.65),2,1)
	if story:c.drop(Vector3(19.8,0,19.),2,1)
	else:c.drop(banks[1]+Vector3(1.,0,1.3),1,65)
func skyline(t:Node)->void:
	# Batches share the existing metal, glass and soot materials.
	t.rng.seed=3419+index
	landmarks(t)
	for side:float in [-1.,1.]:
		for j in 9:
			var z:=23.-j*8.
			var high:=8+posmod(index*7+j*3+int(side)*5,10)
			var pos:=Vector3(side*22.87,0,z)
			for floor_y in range(5,high-1,2):
				t.span(pos+Vector3.UP*(floor_y+.56),Vector3(.34,.14,7.99),"metal")
				for k in 4:
					var window:=pos+Vector3(0,floor_y,-2.82+1.88*k)
					t.span(window,Vector3(.14,1.23,1.26),"ink")
					if t.rng.randf()<.46:t.span(window+Vector3(-side*.087,0,0),Vector3(.04,.93,.91),"gold" if k%3 else "blood")
			t.span(pos+Vector3(0,high*.5,-3.85),Vector3(.38,high,.27),"rust")
			if j in [1,3,6]:
				t.catenary(pos+Vector3(0,9.,0),pos*Vector3(-1,1,1)+Vector3(0,11.,-2),2.,.058)
	for layer in 2:
		for j in range(-10,11):
			var height:float=t.rng.randf_range(8.,25.)+layer*6.
			var base:=Vector3(j*6.+layer*2.7,0,-53.-layer*11.-t.rng.randf()*3.)
			t.span(base+Vector3.UP*height*.5,Vector3(5.,height,5.),"ink" if layer else "metal")
			t.span(base+Vector3.UP*(height+.73),Vector3(3.2,1.5,3.),"ink")
			for y in range(5,int(height)-1,2):
				for x in [-1.4,0.,1.4]:
					if t.rng.randf()<.39:t.span(base+Vector3(x,y,2.54),Vector3(.87,.64,.06),"gold" if layer else "blood")
			if j%3==0:
				t.span(base+Vector3.UP*(height+3.),Vector3(.16,6.,.16),"metal")
				t.span(base+Vector3.UP*(height+6.),Vector3(.32,.33,.32),"blood")
	for j in range(route.size()-1):
		var pos:=route[j]
		for k in 7:
			t.strut(pos+Vector3(k-3,-.24,-1.7),pos+Vector3(k-3,-1.4,-3.5),.07,"rust")
func wet_streets(g:Node)->void:
	g.plane(Vector3(0,.044,7),12.65,39.6,1.16,.41,.69)
	g.plane(Vector3(0,.028,-39.),35.,5.8,.85,.39,.35)
	for bank in banks:g.plane(bank+Vector3.UP*.025,4.8,6.,.87,.39,.24)
	for s:float in [-1.,1.]:
		for z in [19.,-8.]:
			var p:=Vector3(s*7.,4.62,z)
			g.gleam(p,2.4,g.frost,.78,false,.74)
			g.haze(p,p+Vector3(-s, -5.,-.2),4.,g.frost,.37,.16)
		g.haze(Vector3(16.*s,12.,-28.),Vector3(5.*s,-3.,-20.),11.,g.warm,.25,.19,1.)

# Locate the next takeoff or landing rather than pointing across a collapsed road.
func waymark(p:Vector3)->Vector3:
	if p.z<=-35.85:return Vector3.ZERO
	if p.z> -13.1 and (p.z> -8. or absf(p.x-route[0].x)>3.):return route[0]+Vector3.UP*.65
	for j in plan[4].size():
		var b:Array=plan[4][j]
		if p.z>b[1]+b[4]*.5-.16:return route[j+1]+Vector3.UP*.74
	return route.back()+Vector3.UP*.65

# Crown shapes give the skyline a different bearing even from the far sidewalk.
# Uses the same batched meshes as the windows and utility cables.
func landmarks(t:Node)->void:
	var x:float=route[0].x
	var base:=Vector3(x,0,-49.)
	match index:
		1,5,12: # Twin spires with inset lancet windows
			for side:float in [-1.,1.]:
				var q:=base+Vector3(side*5.,0,0)
				t.span(q+Vector3.UP*9.,Vector3(4.,18.,4.),"rock")
				for k in 6:
					t.span(q+Vector3.UP*(18.+k),Vector3(4.2-k*.64,1.,4.2-k*.64),"metal")
				for k in [-1.,0.,1.]:
					t.span(q+Vector3(k,13.,2.05),Vector3(.4,5.-absf(k),.09),"blood")
				t.span(q+Vector3.UP*24.6,Vector3(.15,3.8,.15),"gold")
		2,6,10,13: # Blast furnaces and their red obstruction lights
			for k in 3:
				var p:=base+Vector3(k*4.-4.,0,0)
				var high:=15.+posmod(k+index,3)*4.
				t.span(p+Vector3.UP*high*.5,Vector3(2.4,high,2.4),"rust")
				for j in 3:t.span(p+Vector3.UP*(high-.2-j*1.6),Vector3(2.53,.39,2.53),"blood")
				t.span(p+Vector3.UP*7.,Vector3(4.,14.,4.),"metal")
		_: # Suspended freight crane over the ruined road
			var foot:=Vector3(18.*signf(x) if x!=0 else -18.,0,-34.)
			var tip:=Vector3(x*.25,14.,-28.)
			for s:float in [-1.,1.]:
				var end:=foot+Vector3(s*1.45,0,0)
				t.strut(end,foot+Vector3.UP*18.,.38,"rust")
				t.strut(end+Vector3.UP*14.,tip,.42,"metal")
				t.strut(foot+Vector3.UP*18.,tip,.083,"ink")
			t.strut(tip,tip-Vector3.UP*4.,.065,"ink")
			t.span(tip-Vector3.UP*4.4,Vector3(1.,.75,.8),"gold")
	# Trestles mark the grade-separated streets without cluttering their decks.
	for z in plan[2]:
		for s:float in [-1.,1.]:
			var edge:float=z+s*1.86
			for j in range(-6,6):
				t.strut(Vector3(j,banks[0].y-.4,edge),Vector3(j+1,banks[0].y-.05,edge),.068,"brass")
