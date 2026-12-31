extends RefCounted
## Slither, warp, air strike and plasma thrower. Timings use simulation time.
const IDS=["WHIP","PROW","GRGL","MEZB"]
static func warp_spot(c:Node,e:Dictionary)->Vector3:
	var h:Node=c.h
	var origin:Vector3=h.player.position
	var front:Vector3=-h.player.global_basis.z
	var source:Vector3=e.node.position+Vector3.UP
	for angle:float in [1.32,-1.32,.68,-.68,2.1,-2.1]:
		var aim:=origin+front.rotated(Vector3.UP,angle*(-1 if e.sequence%2 else 1))*4.3
		var ground:Dictionary=c.cast_segment(aim+Vector3.UP*.94,aim-Vector3.UP*2.,false)
		if not ground.wall:continue
		var dest:Vector3=ground.point+Vector3.UP*.012
		if h.arch.has_method("within") and not h.arch.within(dest):continue
		if c.cast_segment(source,dest+Vector3.UP,false).wall or c.cast_segment(dest+Vector3.UP,h.eye.global_position,false).wall:continue
		if c.cast_segment(dest+Vector3.UP*.08,dest+Vector3.UP*2.15,false).wall:continue
		var clear:=true
		for off:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var edge:=dest+off*.62
			if c.cast_segment(dest+Vector3.UP*.49,edge+Vector3.UP*.49,false).wall or not c.cast_segment(edge+Vector3.UP*.24,edge-Vector3.UP*.25,false).wall:clear=false
		for other:Dictionary in h.enemies:
			if other.alive and other.node.position.distance_to(dest)<1.9:clear=false
		if clear:return dest
	return Vector3.INF

static func tick(c:Node,e:Dictionary,p:Vector3,dist:float,dt:float)->void:
	var gate:RefCounted=c.encounters
	var eye:Vector3=c.h.eye.global_position
	if e.jet>0.:
		e.jet=maxf(0.,e.jet-dt)
		e.firing=.13
		e.pulse-=dt
		if e.pulse<=0.:
			e.pulse=.105
			fire(c,e,p,(e.aim-p).normalized(),17.,4,"ff5525",.31)
		return
	if e.wind>0.:
		e.wind=maxf(0.,e.wind-dt)
		if e.wind>0.:return
		var dir:Vector3=(e.aim-p).normalized()
		e.firing=.23
		e.attack_delay=1.28
		match e.spell:
			"warp":
				var dst:Vector3=e.warp41
				if dst.is_finite() and dst.distance_to(c.h.player.position)>2.35 and not c.cast_segment(p,dst+Vector3.UP,false).wall:
					if c.cast_segment(dst+Vector3.UP*.21,dst-Vector3.UP*.18,false).wall and not c.cast_segment(dst+Vector3.UP*.04,dst+Vector3.UP*2.1,false).wall:
						c.shot_fx.anim("WARP","ACDEF",p,.049,.26)
						e.node.position=dst
						c.shot_fx.anim("WARP","FEDCA",dst+Vector3.UP,.055,.34)
						c.beep("TELEPT")
				e.attack_delay=.44
			"rake","lash","maul":
				if dist<(3.32 if e.spell=="lash" else 2.45) and absf(eye.y-p.y)<1.65 and not c.cast_segment(p,eye,false).wall:
					c.saw.melee(c,e,17 if e.spell=="lash" else 10,p)
					c.beep("CLAW")
				e.attack_delay=.86
			"spray","spit","scythe":
				var whip:bool=e.spell=="scythe"
				for a:float in ([-.16,0.,.16] if e.spell=="spray" else ([-.08,.08] if whip else [0.])):
					fire(c,e,p,dir.rotated(Vector3.UP,a),12.8 if whip else 10.4,12 if whip else 7,"ff4431" if whip else ("cf65ff" if e.key=="PROW" else "ffc94b"))
				e.attack_delay=1.02 if whip else 1.48
			"jet":
				e.jet=.63
				e.pulse=0.
				c.beep("flame")
			"cannon":
				fire(c,e,p,dir,12.,9,"ff6a21")
				e.attack_delay=1.61
		return
	if e.attack_delay>0. or dist>39.:return
	if c.cast_segment(p,eye,false).wall:
		e.blocked+=.27
		e.attack_delay=.26
		return
	e.blocked=0.
	match e.key:
		"WHIP":gate.prepare(e,"lash" if dist<2.8 else ("scythe" if not e.loss else "spit"),.39 if dist<2.8 else .62)
		"PROW":
			if not e.loss and dist>3.1 and e.sequence%3==0:
				e.warp41=warp_spot(c,e)
				if e.warp41.is_finite():
					gate.prepare(e,"warp",.53)
					c.shot_fx.anim("WARP","ABCDE",e.warp41+Vector3.UP,.04,.5)
					c.beep("TELEPT")
					return
			gate.prepare(e,"maul" if dist<2.19 else ("spray" if e.sequence%2 else "spit"),.51)
		"GRGL":
			e.flying=not e.loss and dist>3. and e.sequence%3!=2
			gate.prepare(e,"rake" if dist<2.2 else "spit",.53)
		"MEZB":gate.prepare(e,("maul" if e.loss else "jet") if dist<4.4 else ("spit" if e.loss else "cannon"),.56)

static func fire(c:Node,e:Dictionary,p:Vector3,dir:Vector3,v:float,power:int,tint:String,life:=3.4)->void:
	var spr:Sprite3D=c.shot_fx.sprite("BAL1A0",p,.029,Color(tint)*1.7)
	c.saw.launch(c,e,{"mesh":spr,"v":dir*v,"damage":power,"time":life,"splash":"BAL1","owner":e.generation})
