extends RefCounted
# Signed phase aligns frame 6 of every strip to the gameplay contact. All
# regions are created once. The existing hand shader lights the right arm.
const SHEETS=[preload("move0.png"),preload("move1.png"),preload("move2.png"),preload("move3.png"),
	preload("move4.png"),preload("move5.png"),preload("move6.png"),preload("move7.png"),preload("move8.png")]
const START=[0,0,4,7]
const REGION=Vector2(416,200)
const Tiles=preload("res://melee52/tiles.gd")
var offsets:Array[Vector2]=[]
var frames:Array[AtlasTexture]=[]
var action:=-1
var displayed:=-1

func _init()->void:
	for move in SHEETS.size():
		for tile in Tiles.FRAMES[move]:
			var texture:=AtlasTexture.new()
			texture.atlas=SHEETS[move]
			texture.region=Rect2(tile[0],tile[1],tile[2],tile[3])
			offsets.append(Vector2(tile[4],tile[5]))
			texture.filter_clip=true
			frames.append(texture)

# Guard, drawn position, carry through and weight settling in 200p pixels.
# Never lift the cropped bottom of a forearm off the edge. The drawn strip
# supplies the joint and chain motion. Frame 6 owns the unshifted hit pivot.
const TRACK=[
	[Vector2(12,21),Vector2(22,4),Vector2(-12,3),Vector2(9,8),.062],
	[Vector2(-10,14),Vector2(-31,8),Vector2(22,0),Vector2(27,4),.072],
	[Vector2(21,8),Vector2(8,3),Vector2(-7,0),Vector2(-10,5),.084],
	[Vector2(-46,18),Vector2(-24,0),Vector2(-22,17),Vector2(-18,10),.097],
	[Vector2(-48,22),Vector2(-18,5),Vector2(-28,3),Vector2(-10,17),.092],
	[Vector2(-22,7),Vector2(-10,11),Vector2(23,0),Vector2(21,6),.102],
	[Vector2(-49,12),Vector2(-19,0),Vector2(-9,21),Vector2(-19,15),.115],
	[Vector2(-38,23),Vector2(-14,0),Vector2(-8,20),Vector2(11,24),.123],
	[Vector2(-48,20),Vector2(-17,9),Vector2(-24,2),Vector2(-25,7),.114]]
static func seat(track:int,impact:float,finish:float)->float:
	return minf(TRACK[track][4],(finish-impact)*.31)

static func frame_index(age:float,impact:float,finish:float,track:=0)->int:
	if age<impact:
		var t:=clampf(age/impact,0.,1.)
		# Linger at full extension of the draw, accelerate into the last two cels.
		return clampi(floori(6.*(t+.047*sin(TAU*t))),0,5)
	var hold:=seat(track,impact,finish)
	if age<impact+hold:return 6
	return clampi(7+floori(9.*(age-impact-hold)/(finish-impact-hold)),7,15)

static func travel(track:int,age:float,impact:float,finish:float)->Vector2:
	var row:Array=TRACK[track]
	var load:Vector2=row[1]
	var carry:Vector2=row[2]
	if age<impact:
		var t:=age/impact
		var guard:Vector2=row[0]
		return guard.lerp(load,smoothstep(0.,.53,t))*(1.-smoothstep(.53,1.,t))
	var hold:=seat(track,impact,finish)
	var exit:=(age-impact-hold)/(finish-impact-hold)
	return carry.lerp(row[3],smoothstep(.39,1.,exit))*smoothstep(0.,.34,exit)

# Extra anticipation, break from the target and settling for normal melee.
# Keep the atlas, the pivot on cel 6, the scripted executions and A6 intact.
# The backswing is a low hook on 2, deep on the uppercut, high on the drop.
const LIFT8=[4.,10.,-9.,-5.,-6.,7.,-4.,-5.,9.]
const EXIT8=[9.,14.,3.,24.,16.,12.,10.,21.,21.]
func pose(melee:RefCounted,ui:Control,arm:TextureRect,regular:=false)->void:
	var u:float=ui.size.y/REGION.y
	action=START[melee.style]+(melee.breaker10 if regular and melee.breaker10>=0 else melee.next)
	displayed=frame_index(melee.age,melee.impact_time,melee.end_time,action)
	var deviation:=0.
	if regular:
		var phase:float=melee.age/melee.impact_time
		if phase<1.:
			deviation=LIFT8[action]*sin(PI*smoothstep(.03,.97,phase))
		elif melee.landed:
			# Short, fixed pivot during the new peak. Let the weapon leave
			# centre before full speed resumes so the new wound reads.
			var exit:float=melee.age-melee.impact_time
			var settle:=seat(action,melee.impact_time,melee.end_time)*.58
			if exit>=settle:
				var flow:float=(exit-settle)/(melee.end_time-melee.impact_time-settle)
				displayed=clampi(7+floori(9.*flow),7,15)
				deviation=EXIT8[action]*smoothstep(0.,.20,flow)*(1.-smoothstep(.42,.91,flow))
	var origin:=Vector2(ui.size.x*.5-160.*u,0.)
	var lower:=48. if melee.queued else 83.
	origin.y=u*(deviation+(1.-smoothstep(0.,3.,displayed))*48.+smoothstep(11.,15.,displayed)*lower)
	origin+=(offsets[action*16+displayed]+travel(action,melee.age,melee.impact_time,melee.end_time))*u
	arm.self_modulate=Color.WHITE
	melee.pose.px=u
	melee.pose.pulse=(.42+.03*melee.next if melee.landed else .0)*(1.-smoothstep(.0,.137,absf(melee.age-melee.impact_time)))
	if regular and melee.landed:
		var peak:float=.50+.068*melee.next+(.11 if melee.style>1 else .0)
		melee.pose.pulse=peak*(1.-smoothstep(.0,.089,melee.age-melee.impact_time))
	melee.pose.put(arm,frames[action*16+displayed],Vector2.ZERO,origin.round(),1.,1.,0.)
