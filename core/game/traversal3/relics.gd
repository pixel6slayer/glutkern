extends RefCounted
## Session-only special equipment. Never writes the story inventory, unlock list
## or saved ammo capacities. No changes to the common actor catalogue.
var c:Node
var tool:=""
var charges:=0
var unlocked:=false
var volleys:=0
var bolts:Array=[]
var flash:=0.
var delay:=0.
var ammo_floor:Array=[]

func reset(fight:Node)->void:
	c=fight
	tool=""
	charges=0
	unlocked=false
	volleys=0
	flash=0.
	delay=0.
	ammo_floor.clear()
	for bolt in bolts:
		if is_instance_valid(bolt.mesh):bolt.mesh.queue_free()
	bolts.clear()

func get_item(m:Dictionary)->bool:
	if m.kind=="unmaykr":
		unlocked=true
		return true
	if tool!=m.kind:charges=0
	tool=m.kind
	var cap:=2 if tool=="hammer" else 3
	if charges>=cap:return false
	charges=mini(cap,charges+int(m.get("amount",cap)))
	return true

func recharge()->void:
	if tool=="hammer":charges=mini(2,charges+1)

func use_tool()->bool:
	if tool.is_empty() or charges<=0 or delay>0. or c.moves.active() or c.melee.active() or c.ended!=0 or c.bfg_time>=0.:return false
	var h:Node=c.h
	if h.ledge.active or h.transit.tick>=0. or h.wheel or h.field3.climbing or c.arsenal.cutting:return false
	var at:Vector3=h.player.global_position+Vector3.UP*.83
	if tool=="blade":
		var target:Dictionary=c.arsenal.target(c.melee.REACH,.79)
		if target.is_empty():return false
		var e:Dictionary=target.unit
		if e.key in ["WARD","HUNT","REGN","SPID","CYBR","VIGI"] or e.kind==4 or e.get("plate",0)>0:return false
		c.damage(e.id,maxi(901,e.hp),"melee",c.arsenal.centre(e))
		if e.alive:return false
		charges-=1
		c.beep("fx50_steel")
	else:
		if charges<2:return false
		charges=0
		for e in h.enemies:
			if not e.alive or e.key=="WARD":continue
			var pos:Vector3=c.arsenal.centre(e)
			if at.distance_squared_to(pos)>42.25 or c.cast_segment(at,pos,false).wall:continue
			var low:bool=e.key in ["POSS","SPOS","TROO","CPOS","GRGL","MEZB","SKUL"]
			if not low and e.kind<4:c.falter53.apply(e,1.35)
			c.damage(e.id,e.hp if low else 42,"hammer3",pos)
			c.drop(e.node.position,2,1)
		c.beep("BAREXP")
		for i in 12:
			var dir:=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/12.)
			c.splatter53.burst(c.splatter53.SPARK,at+dir*.32,dir,3,1.25)
	c.h.flash_world.pulse(at,Vector3.UP,Color("ff8133"),9.,.12)
	delay=.62
	flash=.31
	return true

func burst()->bool:
	if not unlocked or c.current_slot()!=5 or c.saw.active or c.bfg_time>=0. or c.wait_fire>0. or c.ended!=0 or c.moves.active():return false
	if volleys==0:
		if c.bfg_cells<1:return false
		c.bfg_cells-=1
		volleys=10
	volleys-=1
	c.wait_fire=.108
	var camera:Camera3D=c.h.eye
	for i in [-1,0,1]:
		var aim:Vector3=-camera.global_basis.z.rotated(camera.global_basis.y,i*.095)
		var origin:=camera.global_position
		var mesh:Sprite3D=c.shot_fx.sprite("ember",origin,.028,Color("ff4d7e"))
		bolts.append({"p":origin,"v":aim*39.,"age":0.,"mesh":mesh})
	c.beep("arc")
	return true

func step(dt:float)->void:
	delay=maxf(0.,delay-dt)
	flash=maxf(0.,flash-dt)
	for i in range(bolts.size()-1,-1,-1):
		var b:Dictionary=bolts[i]
		var hit:Dictionary=c.cast_segment(b.p,b.p+b.v*dt)
		b.age+=dt
		b.p=hit.point
		b.mesh.global_position=b.p
		if hit.who>=0:c.direct_hit(hit,35,"plasma")
		if hit.wall or hit.who>=0 or b.age>=1.6:
			if hit.barrel!=null:c.detonate(hit.barrel)
			c.splatter53.burst(c.splatter53.ENERGY,b.p,-b.v.normalized(),4)
			b.mesh.queue_free()
			bolts.remove_at(i)

func begin_overdrive()->void:
	ammo_floor=c.ammo.duplicate()
	for i in c.ammo.size():c.ammo[i]=maxi(c.ammo[i],12)

func end_overdrive()->void:
	for i in ammo_floor.size():
		var used:int=maxi(12,ammo_floor[i])
		c.ammo[i]=ammo_floor[i]+maxi(0,c.ammo[i]-used)
	ammo_floor.clear()
