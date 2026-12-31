extends "res://combat60/arena.gd"
## Original test hall. No map data, gameplay code or save keys from an importer.
var lane:=0
var defs:Array=[]
var resets:=0
const Trim3=preload("res://traversal3/trim.gd")
var limit:=-3.6

func _init()->void:
	entry=Vector3(0,.04,16)
	sites.assign([Vector3(-3,.03,1),Vector3(3,.03,1),Vector3(-3,.03,-8),Vector3(3,.03,-8)])

func build_shell()->void:
	mat("goal3",Color("68f5b2"),"",Color("44ffbb"),2.1)
	mat("core3",Color("ffd582"),"",Color("ff9828"),1.7)
	mat("tank3",Color("166b80"),"",Color("12a3af"),.46)
	mat("goo3",Color("783791"),"",Color("962eab"),.72)
	for s in [-1,1]:
		box(Vector3(s*5.8,5,0),Vector3(.6,24,42),"ink",true)
		box(Vector3(0,5,s*20.5),Vector3(12,24,1),"dark",true)
		for j in range(-4,5):
			var z:=j*4.4
			box(Vector3(s*5.45,5,z),Vector3(.14,19,3.98),"wall" if j%2==0 else "rust")
			box(Vector3(s*5.30,5,z+2.1),Vector3(.34,21,.34),"trim")
			for y in [1.35,6.35,11.35]:
				box(Vector3(s*5.31,y,z),Vector3(.17,.13,3.1),"cool" if j%2==0 else "hot")
			if j%2==0:
				beam(Vector3(s*5.22,10,z),Vector3(s*3.,15,z),.46,.42,"rust")
				box(Vector3(s*3.,15,z),Vector3(6.,.38,.54),"dark")
				box(Vector3(s*2.7,14.74,z),Vector3(3.2,.09,.26),"white")
	box(Vector3(0,16,0),Vector3(12,1,42),"ink",true)
	box(Vector3(0,-6,0),Vector3(12,1,42),"hazard",true)
	match lane:
		0:shaft()
		1:gantry()
		2:lockroom()
		3:pool_lane()
		4:pit()
	for j in range(lane+1):
		box(Vector3((j-lane*.5)*.49,3.,19.91),Vector3(.22,1.3,.07),"core3")

func lane_floor(z1:float,z2:float,y:=0.)->void:
	var z:=(z1+z2)*.5
	box(Vector3(0,y-.49,z),Vector3(11,.98,z2-z1),"walk",true)
	for s in [-1,1]:
		box(Vector3(s*4.85,y+.012,z),Vector3(.12,.022,z2-z1),"hot")
		for i in range(1,int(z2-z1),2):
			box(Vector3(s*3.97,y+.014,z1+i),Vector3(.84,.018,.12),"trim")
	box(Vector3(0,y-.18,z2+.01),Vector3(10.98,.14,.026),"cool")

func volume(id:String,kind:String,at:Vector3,size:Vector3,options:Dictionary={})->void:
	var m:={"id":id,"kind":kind,"zone":AABB(at-size*.5,size)}
	m.merge(options)
	defs.append(m)

func finish(y:=0.,needs:Array=[])->void:
	for s in [-1,1]:
		box(Vector3(s*2.,y+1.9,-16.),Vector3(.48,3.8,.7),"dark",true)
		box(Vector3(s*1.86,y+1.94,-15.63),Vector3(.09,3.56,.06),"goal3")
	box(Vector3(0,y+3.8,-16.),Vector3(4.5,.4,.7),"trim")
	box(Vector3(0,y+.016,-16.),Vector3(4.,.03,1.),"goal3")
	volume("exit","trigger",Vector3(0,y+1,-16.),Vector3(3.62,2.4,1.25),{"needs":needs})

func shaft()->void:
	lane_floor(10,20)
	lane_floor(-2,6,4)
	lane_floor(-20,-2,9)
	Trim3.new().plate(self,Vector3(0,0,12),Vector2(4,3))
	bulb(Vector3(0,.68,12),Color("57f5ff"),2.1,4.)
	volume("p","pad",Vector3(0,.11,12),Vector3(4,.45,3),{"height":6.2,"target":Vector3(0,4.04,3.6),"cooldown":.34})
	volume("cp","checkpoint",Vector3(0,4.26,3.4),Vector3(9,1,3.7),{"target":Vector3(0,4.04,3.6)})
	var cliff:=box(Vector3(0,6.48,-2.61),Vector3(11,5.04,1.22),"rust",true)
	Trim3.new().grips(self,Vector3(0,6.5,-2),Vector3.BACK,Vector2(5.2,5.))
	bulb(Vector3(0,7,-.85),Color("ff8845"),3.,6.)
	defs.append({"kind":"wall","id":"w","at":Vector3(0,6.5,-2),"normal":Vector3.BACK,"span":Vector2(5.2,5.),"body":cliff.get_child(0)})
	finish(9,["p"])

func token(id:String,kind:String,at:Vector3,color:String,opts:Dictionary={})->void:
	var node:=Node3D.new()
	add_child(node)
	node.position=at
	for i in 8:
		var theta:=i*TAU/8.
		var part:=box(Vector3(.43,0,0).rotated(Vector3.BACK,theta),Vector3(.08,.33,.15),color,false,0.,node)
		part.rotation.z=theta
	box(Vector3.ZERO,Vector3(.15,.43,.14),"arc_core",false,0.,node)
	if kind=="hook":
		for s in [-1,1]:box(Vector3(s*2.96,0,0),Vector3(5.,.13,.14),"trim",false,0.,node)
		defs.append({"id":id,"kind":kind,"at":at})
		return
	opts.item=node
	volume(id,kind,at-Vector3.UP*.64,Vector3(2.4,2.7,1.8),opts)

func gantry()->void:
	lane_floor(11.,20.)
	lane_floor(-1.,5.)
	lane_floor(-20.,-10.)
	token("battery","refill",Vector3(0,1.5,2),"cool",{"cooldown":2.,"jump":true})
	token("forge","hammer",Vector3(3.,1.,16.),"core3")
	token("ring","hook",Vector3(0,3.9,-10.65),"core3")
	volume("cp","checkpoint",Vector3(0,.45,2.4),Vector3(10.,1.4,3.8),{"target":Vector3(0,.04,2.)})
	finish()

func lane_panel(id:String,kind:String,position3:Vector3,extent:Vector3,opts:Dictionary={})->void:
	var mesh:=box(position3,extent,"rust" if kind=="break" else "dark",true)
	for s in [-1,1]:
		var bar:=box(Vector3(0,0,extent.z*.51+.018),Vector3(.125,extent.y*.85,.04),"red" if kind=="gate" else "core3",false,0.,mesh)
		bar.rotation.z=.62*s if kind!="switch" else PI*.25*(s+1)
	var m:={"id":id,"kind":kind,"body":mesh.get_child(0),"view":mesh}
	m.merge(opts)
	defs.append(m)

func lockroom()->void:
	lane_floor(6,20)
	lane_floor(-8,1,3)
	lane_floor(-20,-12,1)
	lane_panel("seal","break",Vector3(0,2.,10),Vector3(11.,4.,.34))
	var cabin:=AnimatableBody3D.new()
	cabin.position=Vector3(0,-.27,3.5)
	add_child(cabin)
	box(Vector3.ZERO,Vector3(10.93,.54,4.96),"trim",true,0.,cabin)
	for s in [-1,1]:box(Vector3(2*s,.28,0),Vector3(.17,.025,4.9),"cool",false,0.,cabin)
	defs.append({"kind":"lift","body":cabin,"offset":Vector3.UP*3.,"needs":["ride"],"id":"shaft","speed":1.95})
	# A missed ride must never strand a second approach at the bottom.
	volume("ride","trigger",Vector3(0,.2,3.5),Vector3(10.95,.68,2.74),{"time":6.5})
	volume("upper","checkpoint",Vector3(0,3.1,.38),Vector3(10.9,.76,1.9),{"target":Vector3(0,3.04,.22),"needs":["ride"]})
	lane_panel("key","switch",Vector3(0,4.55,-2),Vector3(1.68,1.62,.24),{"time":6.})
	lane_panel("door","gate",Vector3(0,5.,-4.),Vector3(11.,4.,.43),{"needs":["key"]})
	for s in [-1,1]:box(Vector3(s*1.6,4.77,-6.),Vector3(.35,3.6,.38),"tank3")
	volume("port","portal",Vector3(0,4.,-6.),Vector3(3.,2.5,.66),{"target":Vector3(0,1.04,-13.1),"direction":Vector3.FORWARD})
	finish(1,["port"])

func pool_lane()->void:
	limit=-4.76
	lane_floor(9.,20.)
	lane_floor(-6.,9.,-3.)
	lane_floor(-20.,-6.)
	token("suit","suit",Vector3(0,1.,12.),"core3",{"duration":10.})
	token("air","air",Vector3(0,-1.45,2.),"cool",{"cooldown":2.})
	var water:=box(Vector3(0,-.15,1.5),Vector3(11.,.035,15.),"tank3")
	var surf:StandardMaterial3D=water.material_override.duplicate()
	surf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	surf.albedo_color=Color(.19,.62,.75,.49)
	surf.cull_mode=BaseMaterial3D.CULL_DISABLED
	water.material_override=surf
	volume("tank","water",Vector3(0,-1.68,1.5),Vector3(11.,3.55,15.1))
	volume("acid","rad",Vector3(0,-1.68,1.5),Vector3(11.,3.55,15.1))
	box(Vector3(0,.025,-10.),Vector3(11.,.05,4.),"goo3")
	volume("mud","goo",Vector3(0,.2,-10.),Vector3(11.,.58,4.))
	finish()

func pit()->void:
	lane_floor(-20,20)
	token("station","module",Vector3(-3.,1.,10.),"tank3",{"mod":"beam"})
	token("edge","blade",Vector3(3.,1.,10.),"red",{"amount":1})
	token("life","life",Vector3(0,1.,13.),"goal3")
	token("core","collect",Vector3(0,1.,9.),"core3")
	token("buff","power",Vector3(0,1.,6.),"cool",{"effect":"onslaught","duration":12.})
	volume("guard","encounter",Vector3(0,1.,6.),Vector3(11.,2.6,2.5),{"needs":["core"],"actors":[
		{"key":"TROO","at":Vector3(-2,.04,-6.)},{"key":"SARG","at":Vector3(2,.04,-2.)}]})
	lane_panel("door","gate",Vector3(0,2.,-12.),Vector3(11.,4.,.44),{"needs":["core","guard"]})
	finish(0,["guard"])

func mount_rails(t:RefCounted)->void:
	if lane==1:t.arena_bar(Vector3(0,3.08,9.3),Vector3.FORWARD,[Vector3(0,0,14),Vector3(0,0,3)])

func finish_exposure(g:Node)->void:
	room_env.ambient_light_energy=.34
	ambient_fill.light_energy=.33
	if not is_compat:
		g.plane(Vector3(0,.027,15.),10.9,9.8,.76,.32,.18)
		g.drift(false)

func within(pos:Vector3)->bool:
	return absf(pos.x)<5.57 and absf(pos.z)<20.08 and pos.y>=limit and pos.y<15.95

func check_ground(host:Node)->void:
	if within(host.player.position):return
	resets+=1
	if host.field3!=null:host.field3.rescue()
	else:host.reset_player()
