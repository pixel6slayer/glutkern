extends "res://second/roster.gd"
## Stock map actors. Only the sector coordinates, spawn pads and map outputs
## are supplied by the lab. Damage, death, cubes and payouts use the map code.
var key:String
var home:Vector3
var decay:=0.

func attach(host:Node,id:String,p:Vector3)->void:
	key=id
	h=host
	home=p
	world=h.arch
	var sector:={"id":0,"c":(p.y+3.)/Map.Y,"f":(p.y+1.4)/Map.Y-20.}
	m={"id":30 if id=="BBRN" else 32,"sectors":[sector]}
	read({"s":0,"type":88 if id=="BBRN" else 72,"p":Map.xy(p)})
	center=p+Vector3.UP*2.

func hp60()->int:return int(brain.hp if key=="BBRN" else figures[0].hp)
func alive()->bool:return hp60()>0

func discard()->void:
	var obj:Sprite3D=brain.obj if key=="BBRN" else figures[0].obj
	if is_instance_valid(obj):obj.queue_free()

func update_target(session:RefCounted,dt:float)->void:
	phase(dt)
	if not alive():
		decay+=dt
		return
	if brain.is_empty():return
	timer+=dt
	loop-=dt
	if loop>0.:return
	loop=.22
	cube_time-=.22
	if cube_time>0. or session.live_count()>=session.Config.LIMIT:return
	var i:=0
	while i<h.enemies.size() and h.enemies[i].alive:i+=1
	session.expand(i+1)
	for n in session.spawns.size():
		var p:Vector3=session.spawns[session.cursor]
		session.cursor=(session.cursor+1)%session.spawns.size()
		if session.free_site(p):
			fire_cube(i,p)
			return
