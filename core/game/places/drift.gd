extends RefCounted
## 216 only, second crossing. All offsets are metres from the ore lip, -Z outbound.
## Keep graph, AI regions and encounter pins untouched. These are transient safe
## returns like Place.safe, never savegame checkpoints or additional waypoints.
const U=Vector3.UP
const ROCK=Vector3(9.15,.22,-4.17)
const BUS=Vector3(8.85,1.03,-11.)
const ORE_SIZE=Vector3(5.2,1.02,4.3)
const BUS_SIZE=Vector3(4.5,.51,4.4)
const RISE=.072
var edge:Dictionary
var aboard:=false
var seats:Array[Dictionary]=[]

func build(kit:RefCounted,e:Dictionary)->void:
	edge=e
	var art:=preload("res://places/wreckage.gd").new()
	art.start(kit,e.a)
	art.moorings()
	art.tug(e.carrier.body)
	var ore:=art.quarry(ROCK,ORE_SIZE)
	var bus:=art.collector(BUS,BUS_SIZE)
	art.finish()
	seats=[{"floor":e.carrier.body,"half":e.carrier.size*.5,"top":e.carrier.home},
		{"floor":ore,"half":Vector2(ORE_SIZE.x,ORE_SIZE.z)*.5,"top":e.a+ROCK},
		{"floor":bus,"half":Vector2(BUS_SIZE.x,BUS_SIZE.z)*.5,"top":e.a+BUS}]

func shore(a:Node,r:int,p:Vector3)->void:
	aboard=false
	if r!=1 and r!=2:return
	var lip:Vector3=edge.a if r==1 else edge.b
	var d:=p-lip
	if absf(d.x)>6.6 or absf(d.z)>3.6:return
	# A stance on either bank supersedes even a moving return. Keep away from
	# the rim, both machine sockets and the centre of the next combat wave.
	a.safe=lip+Vector3(clampf(d.x,-4.55,4.55),RISE,2.25 if r==1 else -2.25)

func support(a:Node,h:Node)->void:
	var p:CharacterBody3D=h.player
	if aboard:a.safe=edge.carrier.body.position+U*RISE
	if not p.is_on_floor() or h.ledge.active or p.velocity.y>.1:return
	for seat in seats:
		var tug:bool=seat.floor==edge.carrier.body
		var top:Vector3=seat.floor.position if tug else seat.top
		var d:=p.position-top
		if absf(d.y+h.footing.foot)>.06:continue
		if absf(d.x)>seat.half.x-.42 or absf(d.z)>seat.half.y-.42:continue
		# Never promote a fly-over, scrape on a rounded edge or another body.
		if (tug and aboard) or (not tug and not aboard and a.safe==top+U*RISE):return
		var hit:Dictionary=h.footing.ray(p.position+U*.16,p.position-U*.12)
		if hit.get("collider")==seat.floor and hit.normal.y>.99:
			aboard=tug
			a.safe=top+U*RISE
		return
