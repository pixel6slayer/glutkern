extends RefCounted
## Pure objective state. A and B differ in this single activation condition.
var mixed:bool
var mask:=0
var complete:=false
var sequence:=[]
var steps:=0
var clear_tick:=-1
var contact_ticks:=0
var high_ticks:=0
var pit_ticks:=0
var still_ticks:=0
var distance:=0.
var fighting_distance:=0.
var ascent:=0.
var max_y:=-INF
var overlap_count:=0
var visible_sum:=0
var samples:=0
var danger_ticks:=0
var hp_loss:=0
var enemy_distance:=0.
var last:Vector3
var last_health:int
var previous:Dictionary={}

func _init(interleaved:bool,at:Vector3,protection:int)->void:
	mixed=interleaved
	last=at
	last_health=protection

func enabled(remaining:int)->bool:return mixed or remaining==0
func exit_ready(remaining:int)->bool:return mask==3 and remaining==0

func advance(at:Vector3,grounded:bool,remaining:int,stations:Array)->void:
	if complete:return
	steps+=1
	var delta:=at-last
	var step_length:=Vector2(delta.x,delta.z).length()
	distance+=step_length
	ascent+=maxf(0.,delta.y)
	max_y=maxf(max_y,at.y)
	last=at
	if remaining>0:
		contact_ticks+=1
		fighting_distance+=step_length
		if at.y>=3.7:high_ticks+=1
		if at.y<-.4:pit_ticks+=1
		if step_length<.01:still_ticks+=1
	elif clear_tick<0:clear_tick=steps
	if not grounded or not enabled(remaining):return
	for i in 3:
		var gap:Vector3=at-stations[i]
		if absf(gap.y)>.26 or maxf(absf(gap.x),absf(gap.z))>1.65:continue
		if i==2:
			complete=exit_ready(remaining)
		elif not mask&(1<<i):
			mask|=1<<i
			sequence.append([i+1,steps,remaining])
			if remaining>0:overlap_count+=1

func sample(h:Node,remaining:int)->void:
	if complete or h.fight.ended!=0:return
	var hp:int=h.fight.hp+h.fight.armor
	hp_loss+=maxi(0,last_health-hp)
	last_health=hp
	advance(h.player.position,h.player.is_on_floor(),remaining,h.arch.STOPS)
	if remaining==0:return
	var count:=0
	for e in h.enemies:
		if not e.alive:continue
		var point:Vector3=e.node.position
		if previous.has(e.generation):
			enemy_distance+=point.distance_to(previous[e.generation])
		previous[e.generation]=point
		if steps%6==0 and h.footing.ray(h.eye.global_position,h.fight.arsenal.centre(e)).is_empty():count+=1
	if steps%6==0:
		samples+=1
		visible_sum+=count
		if count>=3:danger_ticks+=1

func summary()->Dictionary:
	return {"mode":"B" if mixed else "A","complete":complete,"ticks":steps,"clear":clear_tick,
		"stops":sequence,"combat_stops":overlap_count,"combat_ticks":contact_ticks,
		"travel_xz":snappedf(distance,.01),"combat_xz":snappedf(fighting_distance,.01),
		"combat_high":high_ticks,"combat_low":pit_ticks,"combat_still":still_ticks,
		"ascent":snappedf(ascent,.01),"max_y":snappedf(max_y,.01),
		"los_mean":snappedf(float(visible_sum)/maxi(samples,1),.01),"los_3_plus":danger_ticks,
		"los_samples":samples,"hp_armor_loss":hp_loss,"enemy_travel":snappedf(enemy_distance,.01)}
