extends RefCounted
# Project after movement, including separation pushes. A short downward probe
# can follow steps and slopes but cannot select another floor through a roof.
const UP=Vector3.UP
const STEP=.345
static func air(e:Dictionary)->bool:return e.get("flying",false) or e.key=="HEAD"
static func fit(h:Node,e:Dictionary,start:Vector3,wanted:Vector3,dt:float)->Vector3:
	if not start.is_finite() or not wanted.is_finite():return e.get("safe55",start)
	var hgt:float=h.crowd.height(e)
	var move:Vector3=(wanted-start)*Vector3(1.,0.,1.)
	var hover:=air(e)
	var lift:=.24 if hover else (.877 if h.second.active else STEP)
	var foot:=start+move
	var ground:Dictionary=h.footing.ray(foot+UP*lift,foot-UP*(1.55 if hover else (1.22 if h.second.active else .66)))
	var next:=wanted
	if not ground.is_empty():
		if ground.normal.y<.59:return start
		var floor_y:float=ground.position.y+.012
		if floor_y-start.y>lift+.006:return start
		# A billboard has width even when its centre sits exactly on a slope.
		var slope:=Vector2(ground.normal.x,ground.normal.z).length()/maxf(.59,ground.normal.y)
		var offset:=minf(.185,slope*h.crowd.radius(e)*.62)
		if hover:next.y=maxf(next.y,floor_y+offset+.04)
		else:next.y=maxf(floor_y+offset,start.y-dt*7.)
	elif not hover:
		if move.length_squared()>.000001 and not h.footing.ray(start+UP*.19,start-UP*.28).is_empty():return start
		next.y=start.y-minf(dt*7.,.3)
	# Body and ceiling clearance are separate from walkable step height.
	if move.length_squared()>.000001:
		var dir:=move.normalized()
		var reach:=move+dir*minf(.58,h.crowd.radius(e)*.76)
		var waist:=start+UP*(maxf(start.y,next.y)-start.y+.48)
		if not h.footing.ray(waist,waist+reach).is_empty():return start
		var brow:=start+UP*(hgt-.08)
		if not h.footing.ray(brow,brow+reach).is_empty():return start
		# Wide bodies can hit a door jamb with their shoulders while the
		# centre ray still points through a gap. Never use a ray below a step.
		if h.crowd.radius(e)>.61 or move.length_squared()>.036:
			var side:=dir.cross(UP)*minf(.86,h.crowd.radius(e)*.71)
			var front:=move+dir*.17
			for shoulder in [waist+side,waist-side]:
				if not h.footing.ray(shoulder,shoulder+front).is_empty():return start
	var top:Dictionary=h.footing.ray(next+UP*.08,next+UP*(hgt+.045))
	if not top.is_empty():
		if not hover or top.normal.y>-.6:return start
		var cap:float=top.position.y-hgt-.05
		if cap<start.y-.27 or (not ground.is_empty() and cap<ground.position.y+.05):return start
		next.y=cap
	return next
