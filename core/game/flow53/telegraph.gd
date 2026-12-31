extends RefCounted
## Preparation combines an authored stance with a pose-relative eye mark. The existing whole-body
## signal, defense and dodge share Pattern.threat on the world clock.
const BUFFER:=.105
# Preparation / exposed drive / close-range threshold on the long charge.
const TIMES:={"SARG":[.365,.355,.43],"BOS2":[.342,.345,.41],"BSPI":[.395,.365,0.]}
# Wind-up length, shoulder pull in hundredths of body height, signed rise.
# Recovery always follows the drive clock. No displacement of the collider.
const POSE={
	"POSS":[.32,-5,-4],"SPOS":[.34,6,-5],"CPOS":[.38,-7,-3],
	"TROO":[.33,9,3],"SKUL":[.31,0,10],"GRGL":[.35,6,9],
	"MEZB":[.36,-7,4],"DRON":[.37,0,7],"SARG":[.365,-3,-9],
	"BOS2":[.342,9,-7],"SKEL":[.35,-8,5],"HEAD":[.38,0,9],
	"FATT":[.43,5,-6],"BSPI":[.395,-6,-5],"PAIN":[.40,0,7],
	"WHIP":[.37,11,4],"PROW":[.32,-9,-7],"CANT":[.39,-4,8],
	"BOSS":[.41,10,6],"WARD":[.32,5,3],"HUNT":[.37,-7,5],
	"IRON":[.46,7,9],"VILE":[.39,0,10],"CYMA":[.45,-6,-6],
	"VIGI":[.43,7,7],"CYBR":[.47,-5,9],"SPID":[.43,6,-4],"REGN":[.48,-5,8]}
# Pixels in the first raised pose. Fallback diamond for turned or masked heads.
const FRONT={
	"POSSA":Vector4(14,6,18,6),"SPOSA":Vector4(14,6,18,6),"CPOSA":Vector4(19,7,23,7),
	"TROOA":Vector4(19,8,23,8),"SKULA":Vector4(17,29,26,29),"GRGLK":Vector4(48,13,52,13),
	"MEZBA":Vector4(19,6,24,6),"DRONA":Vector4(39,12,42,12),"SKELB":Vector4(24,7,30,7),
	"HEADA":Vector4(31,27,31,27),"FATTB":Vector4(40,8,47,8),"PAINA":Vector4(38,18,38,18),
	"WHIPA":Vector4(24,12,28,12),"PROWA":Vector4(29,13,33,13),"CANTA":Vector4(38,19,42,19),
	"BOSSA":Vector4(15,9,21,9),"WARDA":Vector4(21,8,21,8),"HSHDA":Vector4(39,20,44,20),
	"IRONA":Vector4(47,10,52,10),"VILEA":Vector4(12,9,16,9),"CYMAB":Vector4(40,8,47,8),
	"VIGIA":Vector4(47,10,52,10),"CYBRA":Vector4(39,11,45,11),"SPIDB":Vector4(116,29,129,29),
	"REGNA":Vector4(41,32,46,32),
	"POSSE":Vector4(10,4,14,4),"SPOSE":Vector4(11,4,15,4),"CPOSE":Vector4(19,5,24,5),
	"TROOE":Vector4(24,7,28,7),"SKULC":Vector4(16,25,26,25),"GRGLE":Vector4(21,14,25,14),
	"MEZBE":Vector4(18,6,22,6),"DRONE":Vector4(39,12,42,12),"SKELJ":Vector4(26,7,32,7),
	"HEADB":Vector4(31,27,31,27),"FATTG":Vector4(42,8,47,8),"PAIND":Vector4(44,20,44,20),
	"WHIPI":Vector4(30,12,34,12),"PROWE":Vector4(28,13,32,13),"CANTE":Vector4(38,19,42,19),
	"BOSSE":Vector4(27,7,33,7),"WARDH":Vector4(30,9,30,9),"HSHDH":Vector4(39,20,44,20),
	"IRONE":Vector4(59,10,64,10),"VILEG":Vector4(32,28,36,28),"CYMAG":Vector4(42,8,47,8),
	"VIGIE":Vector4(59,10,64,10),"CYBRE":Vector4(47,12,54,12),"SPIDG":Vector4(88,35,99,35),
	"REGNG":Vector4(62,34,66,34)}
# Hand-placed centres in the front poses. The Arachnotron's composed
# sprite includes the turret margin even after the hardpoint is removed.
const ANCHORS:={
	"SARG":[Vector4(14,24,24,24),Vector4(17,23,27,23),Vector4(15,23,25,23),Vector4(15,23,25,23),Vector4(17,14,28,14),Vector4(16,14,28,14),Vector4(17,11,28,14)],
	"BOS2":[Vector4(15,9,21,9),Vector4(21,8,26,8),Vector4(15,9,21,9),Vector4(21,8,26,8),Vector4(27,7,33,7),Vector4(36,8,42,8),Vector4(23,7,28,7)],
	"BSPI":[Vector4(47,30,55,30),Vector4(58,30,66,30),Vector4(46,30,54,30),Vector4(47,30,55,30),Vector4(58,30,66,30),Vector4(46,30,54,30),Vector4(40,34,50,34),Vector4(40,34,50,34)]}
var pending:={}
var budget:=0.
var frame_time:=0.

static func window(e:Dictionary)->float:
	# A genuine green drive starts earlier on long approaches. The final drive
	# curve and strike radius are unchanged. The warning never extends past contact.
	if e.key in TIMES:return TIMES[e.key][1]
	return minf(e.cast_time,.46 if e.key!="WARD" else .55)

static func prepare(e:Dictionary)->void:
	e.pre4=POSE.get(e.key,POSE.TROO)[0]
	e.total4=e.pre4

static func early(e:Dictionary)->bool:
	if not e.get("armed4",false) or e.spent56 or e.warn50>0.:return false
	if e.press53:return e.wind>0. and (e.pre4>0. or e.wind>window(e))
	if e.commit50>0. or e.rush>0.:return true
	if e.spell=="swoop" and (e.wind>0. or e.dive>0.):
		# Short dives need a lead before takeoff. For long dives, retain the
		# small warning until the last part of the actual flight.
		var gap:float=(e.node.position+Vector3.UP*1.12*float(e.size)).distance_to(e.aim)
		return maxf(0.,e.wind)+maxf(0.,gap-.82)/14.>.37
	return e.close48 and e.wind>.285

# First plant the feet / bank the wings. Switch to the actor's native
# raised weapon while the eyes are still lit. Preserve per-phase armour.
static func guard_pose(e:Dictionary,frame:String)->String:
	if not e.get("armed4",false) or e.total4<=0. or e.pain>0. or e.stagger07>0.:return frame
	var left:float=e.pre4 if e.press53 else (e.commit50 if e.commit50>0. else e.wind)
	if left<e.total4*.65:return frame
	var cel:="B" if e.key in ["FATT","CYMA","SKEL","SPID"] else ("K" if e.key=="GRGL" and e.flying else "A")
	return frame.left(4)+cel+frame.right(1)

static func animate(e:Dictionary,spr:Sprite3D)->void:
	if not e.get("armed4",false) or e.total4<=0.:return
	var row:Array=POSE.get(e.key,POSE.TROO)
	var lift:float=e.pre4 if e.press53 else (e.commit50 if e.commit50>0. else e.wind)
	var phase:=clampf(1.-lift/e.total4,0.,1.)
	var plant:=smoothstep(0.,.56,phase)
	var rise:=smoothstep(.15,.83,phase)
	var release:=1.-smoothstep(.81,1.,phase) if not e.press53 else 1.-smoothstep(0.,.56,e.phase56)
	var pixels:=1.89/(100.*spr.pixel_size)
	spr.offset.x+=roundf(row[1]*pixels*plant*release)
	spr.position.y+=roundf((row[2]*rise-2.8*sin(PI*plant))*release*pixels)*spr.pixel_size

static func clear_mark(e:Dictionary)->void:
	if not e.get("glint_a2",false):return
	e.glint_a2=false
	var ink=e.sprite.material_override
	if ink is ShaderMaterial:ink.set_shader_parameter("eye_hint",Vector4.ZERO)

static func mark(e:Dictionary)->void:
	var ink=e.sprite.material_override
	if not ink is ShaderMaterial or e.sprite.texture==null:return
	var pose:String=e.frame_id
	var donor52:=Doom.active and Doom.lib.wad52.has(pose)
	if donor52:pose=Doom.lib.wad52[pose]
	var i:=pose.unicode_at(4)-65 if pose.length()>=6 else -1
	var pixel:Vector4
	if pose.ends_with("1") and i>=0 and e.key in ANCHORS and i<ANCHORS[e.key].size():
		pixel=ANCHORS[e.key][i]
	elif donor52 and pose.begins_with("BSPI") and pose.ends_with("1") and i>=0 and i<ANCHORS.BSPI.size():
		# Raw BSPI has no extra 16 rows from the Arachnotron turret.
		pixel=ANCHORS.BSPI[i]-Vector4(0,16,0,16)
	elif pose.ends_with("1") and pose.left(5) in FRONT:
		pixel=FRONT[pose.left(5)]
	else:
		# Oblique, hidden or substituted eyes: a single, small diamond.
		var size:Vector2=e.sprite.texture.get_size()
		pixel=Vector4(floorf(size.x*.5),floorf(size.y*.36),-1.,-1.)
	e.glint_a2=true
	ink.set_shader_parameter("eye_hint",pixel)

static func visible(c:Node,e:Dictionary)->bool:
	if not e.alive or not early(e) or e.frozen>0. or e.stun48>0. or e.stagger07>0. or e.gulp>0. or e.pinned50:return false
	if c.ended!=0 or c.moves.active() or c.field.freeze>0. or c.h.wheel:return false
	if c.saw.ready() and (c.saw.suppressed or not c.saw.can_guard(c)):return false
	return c.saw.facing(c,e.node.position) and not c.cast_segment(c.arsenal.centre(e),c.h.eye.global_position,false).wall and not c.cast_segment(e.node.position+Vector3.UP*.58,c.h.player.position+Vector3.UP*.58,false).wall

func clear()->void:
	pending={}
	budget=0.

func tick(c:Node,dt:float)->void:
	# The buffer is short in input time even under combat slow motion.
	frame_time=dt/maxf(.01,c.tempo53.rate)
	if pending.is_empty():return
	budget-=frame_time
	if budget<0. or c.h.wheel or not c.saw.can_guard(c):clear()

func tap(c:Node,press:Dictionary)->void:
	clear()
	for e in c.h.enemies:
		if e.get("glint_a2",false) and visible(c,e):
			pending={"id":e.id,"life":e.generation,"attack":e.action4,"edge":press}
			budget=BUFFER-frame_time
			return

static func reserve(e:Dictionary,edge:Dictionary,age:float)->void:
	e.claim51=edge
	# A rush can take longer than a stationary step. The reservation
	# cannot outlive this charge, including interruptions and misses.
	e.until51=age+(2.2 if e.rush>0. or e.commit50>0. else (.94 if e.spell=="swoop" else .72))

func sync(c:Node)->void:
	var guard:RefCounted=c.saw
	for e in c.h.enemies:
		if e.get("glint_a2",false):clear_mark(e)
		# Preview actors in the shell or an older fixture need not own
		# a live combat record. Never signal one of those.
		if not e.alive or not e.has("action4"):
			if not pending.is_empty() and pending.id==e.get("id",-1):clear()
			continue
		if visible(c,e):mark(e)
		if pending.is_empty() or pending.id!=e.id:continue
		if budget<0. or pending.life!=e.generation or pending.attack!=e.action4 or pending.edge.paid or pending.edge.id!=guard.edge or pending.edge.id<=guard.cancelled:
			clear()
			continue
		if e.get("glint_a2",false):continue
		if guard.can_guard(c) and not c.h.wheel and guard.facing(c,e.node.position) and guard.Pattern.pulse(e)>0. and guard.Pattern.threat(c,e):
			reserve(e,pending.edge,guard.age)
		# No payout here. Only the ordinary, unspent contact can award it.
		clear()
