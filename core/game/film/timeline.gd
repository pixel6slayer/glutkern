extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Pure time cursor. Scene bindings belong to the caller. A held line freezes
## the time base. Finishing early samples the final tracks, never queued bursts.
signal cue(event:Dictionary)
signal line_changed
signal completed
var data:Dictionary
var clock:=0.0
var cursor:=0
var auto_read:=true
var line:Dictionary={}
var type_age:=0.0
var done:=false
var shot:=0
var cuts:=0
var speed:=32.0
var bindings:Dictionary
var camera:Camera3D
var eye:Camera3D
var use_eye:=false
var skipped:=false
var last_speaker:=""

static func vector(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

const CURVES=["ease","linear","hold","drop","brake"]
static func number(v)->bool:
	return (v is float or v is int) and is_finite(v)
static func v3(v)->bool:
	return v is Array and v.size()==3 and number(v[0]) and number(v[1]) and number(v[2])
static func text(v)->bool:
	return v is String and not v.strip_edges().is_empty()
static func validate(d:Dictionary)->String:
	if not number(d.get("duration")) or d.duration<=0:return Lex.t("film.timeline.00")
	for name in ["tracks","cues","shots"]:
		if not d.get(name) is Array:return Lex.t("film.timeline.01")+name
	if d.shots.is_empty() or not d.shots[0] is Dictionary or d.shots[0].get("at",-1)!=0:return Lex.t("film.timeline.02")
	var t:=-1.
	for s in d.shots:
		if not s is Dictionary or not number(s.get("at")) or s.at<=t or s.at>=d.duration:return Lex.t("film.timeline.03")
		t=s.at
		if s.get("ego",false):continue
		if not s.get("keys") is Array or s["keys"].is_empty():return Lex.t("film.timeline.04")
		if s.has("curve") and s.curve not in CURVES and s.curve!="rail":return Lex.t("film.timeline.05")
		var j:=-1.
		for k in s["keys"]:
			if not k is Array or k.size() not in [4,5] or not number(k[0]) or k[0]<=j or k[0]<0 or (j<0 and k[0]!=0):return Lex.t("film.timeline.06")
			if not v3(k[1]) or not v3(k[2]) or not number(k[3]) or k[3]<12 or k[3]>120 or (k.size()==5 and not number(k[4])):return Lex.t("film.timeline.07")
			j=k[0]
	var seen:Dictionary={}
	for tr in d.tracks:
		if not tr is Array or tr.size()!=3 or not text(tr[0]) or tr[1] not in ["p","r","light","show","size","color"] or not tr[2] is Array or tr[2].is_empty():return Lex.t("film.timeline.08")
		var field:String=tr[0]+"."+tr[1]
		if seen.has(field):return Lex.t("film.timeline.09")+field
		seen[field]=true
		t=-1
		for k in tr[2]:
			if not k is Array or k.size() not in [2,3] or not number(k[0]) or k[0]<0 or k[0]<=t or k[0]>d.duration:return Lex.t("film.timeline.10")+tr[0]
			if k.size()==3 and k[2] not in CURVES:return Lex.t("film.timeline.11")+field
			if tr[1] in ["p","r","size"] and not v3(k[1]):return Lex.t("film.timeline.12")+field
			if tr[1]=="show" and not k[1] is bool:return Lex.t("film.timeline.13")+field
			if tr[1]=="light" and (not number(k[1]) or k[1]<0):return Lex.t("film.timeline.14")+field
			if tr[1]=="color" and (not text(k[1]) or not k[1].is_valid_html_color()):return Lex.t("film.timeline.15")+field
			t=k[0]
	t=-1
	for e in d.cues:
		if not e is Dictionary or not number(e.get("at")) or e.at<t or e.at<0 or e.at>=d.duration:return Lex.t("film.timeline.16")
		if e.get("op") not in ["say","sound","burst","arc","trace","shake","pose","impact","flash","signal"]:return Lex.t("film.timeline.17")
		if e.op=="say" and (not text(e.get("text")) or not text(e.get("who")) or not number(e.get("hold",1.3)) or e.get("hold",1.3)<0):return Lex.t("film.timeline.18")
		if e.op in ["signal","sound"] and not text(e.get("id")):return Lex.t("film.timeline.19")
		if e.op=="sound" and (not number(e.get("db",-12.)) or not number(e.get("rate",1.)) or e.get("rate",1.)<=0):return Lex.t("film.timeline.20")
		if e.op in ["shake","flash"] and not number(e.get("value")):return Lex.t("film.timeline.21")
		if e.op in ["burst","arc","trace","impact"] and not v3(e.get("p")):return Lex.t("film.timeline.22")
		if e.op=="trace" and not v3(e.get("to")):return Lex.t("film.timeline.23")
		if e.op=="pose" and (not text(e.get("actor")) or not text(e.get("mode"))):return Lex.t("film.timeline.24")
		t=e.at
	return ""

func bind(d:Dictionary,nodes:Dictionary,free:Camera3D,first:Camera3D)->String:
	var reason:=validate(d)
	if reason!="":return reason
	if not is_instance_valid(free) or not is_instance_valid(first) or free==first:return Lex.t("film.timeline.25")
	for a in d.tracks:
		if not nodes.get(a[0]) is Node3D:return Lex.t("film.timeline.26")+str(a[0])
		if a[1] in ["color","light"] and not nodes[a[0]] is Light3D:return Lex.t("film.timeline.27")+a[0]
	for e in d.cues:
		if e.op=="pose" and not nodes.get(e.actor) is Node3D:return Lex.t("film.timeline.28")+str(e.actor)
	for s in d.shots:
		if s.has("follow") and not nodes.get(s.follow) is Node3D:return Lex.t("film.timeline.29")+str(s.follow)
	bindings=nodes
	camera=free
	eye=first
	data=d
	return ""

func begin(automatic:bool)->void:
	auto_read=automatic
	clock=0.
	cursor=0
	done=false
	skipped=false
	line={}
	type_age=0.
	shot=0
	cuts=0
	last_speaker=""
	sample()
	step(0.)

func letters()->int:
	return 0 if line.is_empty() else mini(line.text.length(),int(type_age*speed))

func advance()->void:
	if line.is_empty() or done:return
	if letters()<line.text.length():
		type_age=float(line.text.length()+1)/speed
	else:release_line()
	line_changed.emit()

func release_line()->void:
	line={}
	type_age=0.
	line_changed.emit()

func step(delta:float)->void:
	if done:return
	var remaining:=maxf(delta,0.)
	while true:
		if not line.is_empty():
			var needed:=maxf(line.get("hold",1.3)+line.text.length()/speed,1.8)
			var use:=minf(remaining,maxf(0.,needed-type_age)) if auto_read else remaining
			type_age=minf(needed,type_age+use)
			remaining-=use
			if not auto_read or type_age<needed-.00001:return
			release_line()
		var end:=minf(data.duration,clock+remaining)
		if cursor<data.cues.size() and data.cues[cursor].at<=end:
			var entry:Dictionary=data.cues[cursor]
			cursor+=1
			remaining=maxf(0.,end-entry.at)
			clock=entry.at
			sample()
			if entry.op=="say":
				line=entry
				type_age=0.
				last_speaker=entry.who
				line_changed.emit()
			else:cue.emit(entry)
			continue
		clock=end
		sample()
		if clock>=data.duration:finish(false)
		return

func finish(early:=true)->void:
	if done:return
	done=true
	skipped=early
	clock=data.duration
	cursor=data.cues.size()
	release_line()
	sample()
	completed.emit()

func sample()->void:
	for tr in data.tracks:
		var obj:Node=bindings[tr[0]]
		var keys:Array=tr[2]
		var i:=interval(keys,clock)
		var j:=mini(i+1,keys.size()-1)
		var a:Array=keys[i]
		var b:Array=keys[j]
		var amount:=weight_at(clock,a[0],b[0],a[2] if a.size()>2 else "ease")
		match tr[1]:
			"p":obj.position=vector(a[1]).lerp(vector(b[1]),amount)
			"r":obj.rotation_degrees=vector(a[1]).lerp(vector(b[1]),amount)
			"size":obj.scale=vector(a[1]).lerp(vector(b[1]),amount)
			"light":obj.light_energy=lerpf(a[1],b[1],amount)
			"color":obj.light_color=Color(a[1]).lerp(Color(b[1]),amount)
			"show":obj.visible=bool(a[1])
	while shot+1<data.shots.size() and data.shots[shot+1].at<=clock:
		shot+=1
		cuts+=1
	var setup:Dictionary=data.shots[shot]
	use_eye=setup.get("ego",false)
	if use_eye:
		if not eye.current:eye.make_current()
		return
	if not camera.current:camera.make_current()
	var frames:Array=setup["keys"]
	var sec:float=clock-setup.at
	var index:=interval(frames,sec)
	var next:=mini(index+1,frames.size()-1)
	var a:Array=frames[index]
	var b:Array=frames[next]
	var u:=weight_at(sec,a[0],b[0],setup.get("curve","ease"))
	var pos:=vector(a[1]).lerp(vector(b[1]),u)
	var look:=vector(a[2]).lerp(vector(b[2]),u)
	if setup.get("curve","")=="rail" and index!=next:
		var before:Array=frames[maxi(0,index-1)]
		var after:Array=frames[mini(frames.size()-1,next+1)]
		pos=vector(a[1]).cubic_interpolate(vector(b[1]),vector(before[1]),vector(after[1]),u)
		look=vector(a[2]).cubic_interpolate(vector(b[2]),vector(before[2]),vector(after[2]),u)
	if setup.has("follow"):look+=bindings[setup.follow].global_position
	camera.global_position=pos
	if (look-pos).cross(Vector3.UP).length_squared()>.00001:camera.look_at(look)
	camera.fov=lerpf(a[3],b[3],u)
	var roll:=lerpf(a[4] if a.size()>4 else 0.,b[4] if b.size()>4 else 0.,u)
	camera.rotate_object_local(Vector3.BACK,deg_to_rad(roll))

static func interval(keys:Array,t:float)->int:
	var i:=0
	while i+1<keys.size() and keys[i+1][0]<=t:i+=1
	return i

static func weight_at(t:float,a:float,b:float,curve:String)->float:
	var f:=clampf((t-a)/maxf(.000001,b-a),0.,1.)
	match curve:
		"hold":return 0.
		"ease":return f*f*(3.-2.*f)
		"drop":return f*f
		"brake":return 1.-(1.-f)*(1.-f)
	return f
