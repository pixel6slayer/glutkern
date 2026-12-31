extends RefCounted
# Ground-plane torso radii. Exclude horns, weapons, empty sprite margins.
const RAD={"WHIP":.44,"PROW":.47,"GRGL":.36,"MEZB":.39,"DRON":.42,"CANT":.56,"VIGI":.79,"REGN":.83,"PAIN":.94,"SKUL":.34,"WARD":.63,"HUNT":.84,"IRON":.79,"POSS":.34,"SPOS":.36,"CPOS":.39,"TROO":.38,"SARG":.56,
	"HEAD":.78,"SKEL":.53,"BSPI":.88,"BOS2":.60,"FATT":.92,"BOSS":.68,"CYBR":1.02,"CYMA":1.08,"VILE":.51,"SPID":1.42}
const PLAYER:=.29
func radius(a:Dictionary)->float:return RAD.get(a.key,.44*a.size)
func height(a:Dictionary)->float:
	return float(a.size)*(1.36 if a.key in ["SARG","BSPI"] else 1.81)
func flat(v:Vector3)->Vector3:return Vector3(v.x,0.,v.z)
func overlap(a:Dictionary,y:float,top:float)->bool:
	var feet:float=a.node.position.y
	return feet+.095<top and feet+height(a)>y+.095
func open(h:Node,a:Vector3,b:Vector3)->bool:
	var y:=maxf(a.y,b.y)+.24
	return h.footing.ray(Vector3(a.x,y,a.z),Vector3(b.x,y,b.z)).is_empty()

# Only actors yield. Never move the player into scenery or across a trigger.
func yield_space(h:Node,a:Dictionary,push:Vector3)->bool:
	var p:Vector3=a.node.position
	var end:=p+push
	var adjusted:Vector3=preload("res://terrain41.gd").fit(h,a,p,end,1./60.)
	if adjusted.is_equal_approx(p):return false
	a.node.position=adjusted
	return true

func player_contact(h:Node,a:Dictionary,start:Vector3,fast:bool,dt:float)->void:
	var body:CharacterBody3D=h.player
	var p:=body.position
	if not overlap(a,p.y+.025,p.y+1.715):return
	var gap:=flat(a.node.position-p)
	var limit:=PLAYER+radius(a)
	if gap.length_squared()>=limit*limit or not open(h,p,a.node.position):return
	var normal:=gap.normalized() if gap.length_squared()>.00001 else Vector3.RIGHT.rotated(Vector3.UP,a.id*2.4)
	var depth:=limit-gap.length()
	var travel:=flat(p-start)
	# A dash or a grapple parts a crowd sideways, retaining the actual
	# collision sweep against walls. Ordinary walking slides along the body.
	if fast and travel.length_squared()>.0001 and travel.dot(normal)>0.:
		var side:=travel.normalized().cross(Vector3.UP)
		if side.dot(normal)<0.:side=-side
		var across:=minf(dt*18.,limit-absf(side.dot(gap)))
		if not yield_space(h,a,side*across) and absf(side.dot(gap))<.06:
			yield_space(h,a,-side*across)
		gap=flat(a.node.position-p)
		depth=limit-gap.length()
		if depth<=0.:return
		normal=gap.normalized()
	var into:=clampf(travel.dot(normal),0.,depth)
	if into>0.:
		body.move_and_collide(-normal*into)
		if not fast:body.velocity-=normal*maxf(0.,body.velocity.dot(normal))
	depth=limit-flat(a.node.position-body.position).length()
	if depth>.0001:
		var push:=minf(depth,dt*8.)
		if not yield_space(h,a,normal*push):
			var side:=normal.cross(Vector3.UP)*push
			if not yield_space(h,a,side):yield_space(h,a,-side)

# Cache only the geometry used by this one solve. Preserve pair order,
# the original per-slot tie breaker and both constrained movement sweeps.
var living61:=PackedInt32Array()
var positions61:=PackedVector3Array()
var radii61:=PackedFloat64Array()
func resolve(h:Node,start:Vector3,fast:bool,dt:float)->void:
	var actors:Array=h.enemies
	var count:=0
	if actors.size()>living61.size():
		living61.resize(actors.size())
		radii61.resize(actors.size())
		positions61.resize(actors.size())
	for i in actors.size():
		var a:Dictionary=actors[i]
		if not a.alive:continue
		living61[count]=i
		radii61[count]=radius(a)
		positions61[count]=a.node.position
		count+=1
	# Reject distant pairs on the ground plane before reading actor state.
	for pass_id in 2:
		var touched:=false
		for u in count:
			var i:=living61[u]
			var a:Dictionary=actors[i]
			var pos:=positions61[u]
			var rad:=radii61[u]
			for v in u:
				var other:=positions61[v]
				var d:=pos-other
				d.y=0.
				var limit:=rad+radii61[v]
				if d.length_squared()>=limit*limit:continue
				var j:=living61[v]
				var b:Dictionary=actors[j]
				if not overlap(a,other.y,other.y+height(b)) or not open(h,pos,other):continue
				touched=true
				var axis:=d.normalized() if d.length_squared()>.00001 else Vector3.RIGHT.rotated(Vector3.UP,(i*7+j)*2.4)
				var correction:=axis*minf((limit-d.length())*.5,dt*2.8)
				var moved:=yield_space(h,a,correction)
				if not yield_space(h,b,-correction*(1. if moved else 2.)) and moved:yield_space(h,a,correction)
				pos=a.node.position
				positions61[u]=pos
				positions61[v]=b.node.position
		if not touched:break
	# In a pincer, allow walking to part the crowd too. The player's
	# collision with the level is never disabled.
	var close:=0
	var p:Vector3=h.player.position
	for a in actors:
		if a.alive and overlap(a,p.y+.025,p.y+1.715) and flat(a.node.position-p).length()<radius(a)+PLAYER+.22:
			close+=1
	for a in actors:
		if a.alive:player_contact(h,a,start,fast or close>=2,dt)
