extends Control
## Read-only projections. Do not query or advance AI timers in the renderer.
const Lex=preload("res://i18n/lex.gd")
const Font60=preload("res://core52.tres")
const Ice=Color("82ddff")
const Gold=Color("ffcc67")
const Lime=Color("77ff79")
var lab:RefCounted
var cam:Camera3D
var rendered:=0
var canvas:Object

func state(e:Dictionary)->String:
	if e.frozen>0.:return "frozen"
	if e.stagger07>0.:return "stagger"
	if e.pinned50:return "pin"
	if e.key=="WARD":
		if e.exposed>0.:return "openState"
		if e.wind<=0. and e.firing<=0.:return "block"
	if e.pain>0. or e.get("stun48",0.)>0.:return "pain"
	if e.wind>0. or e.firing>0. or e.get("rush",0.)>0.:return "attack"
	if e.get("evade",0.)>0.:return "evade"
	return "chase"

func phase(e:Dictionary)->String:
	if e.frozen>0. or e.stagger07>0. or e.pinned50:return "–"
	if e.wind>0.:
		var action:="lunge" if e.get("press53",false) else "wind"
		return Lex.t("lab60."+action)+" %d ms"%ceili(e.wind*1000.)
	if e.get("rush",0.)>0.:return Lex.t("lab60.lunge")
	if e.firing>0.:return Lex.t("lab60.fire")
	return Lex.t("lab60.cool")+" %d ms"%maxi(0,ceili(e.attack_delay*1000.))

func projected(p:Vector3,w:float,ht:float,tone:Color,round_shape:=false)->void:
	var v:=cam.unproject_position(p)
	var r:=Vector2(v.distance_to(cam.unproject_position(p+cam.global_basis.x*w)),v.distance_to(cam.unproject_position(p+cam.global_basis.y*ht)))
	if not round_shape:
		canvas.draw_rect(Rect2(v-r,r*2.),tone,false,1.55)
		return
	var edge:=PackedVector2Array()
	for i in 17:edge.append(v+Vector2.from_angle(i*PI/8.)*r)
	canvas.draw_polyline(edge,tone,1.7)

func _draw()->void:
	if not lab.active:return
	var c:Node=lab.h.fight
	if c.ended!=0 or c.moves.active() or c.kit50.menu.opened or lab.h.wheel:return
	render(self)
	canvas=null

func render(target:Object)->void:
	canvas=target
	var h:Node=lab.h
	var c:Node=h.fight
	var d:Dictionary=lab.cfg.debug
	cam=h.eye
	rendered=0
	var pt:=clampi(roundi(size.y/52.),13,20)
	for e in h.enemies:
		if not e.alive or not e.node.visible:continue
		var p:Vector3=e.node.position
		var mid:=p+Vector3.UP*.96*float(e.size)
		if cam.is_position_behind(mid) or not get_rect().has_point(cam.unproject_position(mid)):continue
		rendered+=1
		if d.zones:
			projected(mid,c.hit_radius(e),.94*e.size,Ice)
			var neck:float=c.neck_height(e)
			projected(p+Vector3.UP*(neck+1.93)*.5*e.size,c.head_radius(e)*e.size,(1.93-neck)*.5*e.size,Gold)
		if d.weak and h.parts.applicable(e.key):
			for bit in ([1,2] if h.parts.paired(e.key) else [1]):
				var socket:Vector3=h.parts.socket(e,bit)
				if h.parts.hit(e,socket)!=bit or cam.is_position_behind(socket):continue
				var bounds:Vector3=h.parts.module_radius(e)*e.size
				projected(socket,bounds.x,bounds.y,Color("ff825d"),true)
		var lines:=PackedStringArray()
		if d.vital:lines.append("%d / %d"%[e.hp,e.total]+("   + %d"%e.plate if e.get("plate",0)>0 else ""))
		if d.mind:lines.append("#%02d  "%(e.id+1)+Lex.t("lab60."+state(e)))
		if d.phase:lines.append(phase(e))
		var green:bool=d.green and c.saw.signal_strength(c,e)>0.
		if green:lines.append(Lex.t("lab60.counter"))
		if lines.is_empty():continue
		var tip:=cam.unproject_position(p+Vector3.UP*2.08*e.size)
		tip.y=clampf(tip.y,78.+(pt+3.)*lines.size(),size.y-100.)
		for i in lines.size():
			var w:=Font60.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
			var start:=Vector2(clampf(tip.x-w*.5,4.,size.x-5.-w),tip.y-(lines.size()-i)*(pt+3))
			canvas.draw_rect(Rect2(start-Vector2(4,0),Vector2(w+8.,pt+3)),Color("06101ce5"))
			canvas.draw_string(Font60,start+Vector2(0,pt),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Lime if green and i==lines.size()-1 else Color("fff0d6"))
	if d.vital:
		for t in lab.targets:
			if not t.alive():continue
			var where:Vector3=t.home+Vector3.UP*2.7
			if cam.is_position_behind(where):continue
			var xy:=cam.unproject_position(where)
			var line:String=lab.actor_name(t.key)+"   "+str(t.hp60())
			var width:=Font60.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
			canvas.draw_rect(Rect2(xy-Vector2(width*.5+4,pt),Vector2(width+8.,pt+5)),Color("06101ce5"))
			canvas.draw_string(Font60,xy-Vector2(width*.5,0),line,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Lime)
	if d.green:
		for shot in c.orbs:
			if not shot.get("green",false) or shot.get("rebound",false) or shot.time<=0.:continue
			var at:Vector3=shot.mesh.global_position
			if not cam.is_position_behind(at):canvas.draw_arc(cam.unproject_position(at),12.,0.,TAU,16,Lime,1.7)

