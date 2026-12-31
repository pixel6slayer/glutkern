extends RefCounted
## Owned by the actor's current life. No changes to locomotion, aim or ranged cooldown.
const REST:=2.
const NORMAL:=1.28
const HEAVY:=1.08

static func spawn(e:Dictionary)->void:
	e.rest4=0.
	e.after_stun4=false
	e.armed4=false
	e.pre4=0.
	e.total4=0.
	e.action4=0
	e.was_live4=false

static func available(e:Dictionary)->bool:
	return not e.get("after_stun4",false) and e.get("rest4",0.)<=0. and not e.get("armed4",false)

static func start(e:Dictionary)->void:
	e.armed4=true
	e.was_live4=false
	e.action4=e.get("action4",0)+1
	e.pre4=0.
	e.total4=0.

static func finish(e:Dictionary,parried:=false)->void:
	if not e.get("armed4",false) and not parried:return
	e.pre4=0.
	e.armed4=false
	e.after_stun4=parried
	e.rest4=0. if parried else REST

static func released(e:Dictionary)->void:
	if e.get("after_stun4",false):
		e.after_stun4=false
		e.rest4=REST

static func advance(e:Dictionary,dt:float)->void:
	if e.rest4>0.:
		e.rest4=maxf(0.,e.rest4-dt)
		if e.rest4<.000001:e.rest4=0.
	if e.after_stun4 and e.stun48<=0.:released(e)
	# Cover cancellation by damage, phase transitions or an external freeze.
	if e.armed4 and not ((e.press53 and e.wind>0.) or e.commit50>0. or e.rush>0. or e.dive>0. or (e.wind>0. and e.close48)):
		finish(e)
