extends Node
const DASH_LEN:=0.165
const DASH_SPEED:=22.8
const RECOVER_GROUND:=0.72
const Lex=preload("res://i18n/lex.gd")
const Index49=preload("res://glory49/book.gd")
var canvas55:Image
var skin55:ImageTexture
var chain58:=preload("res://glory49/chain58.gd").new()
var contacts55:=0
var recoil55:=0.
var last_uv55:=Vector2.ZERO
var stage49:RefCounted
var prepared49:Array=[]
var action49:RefCounted
var chooser49:=Index49.new()
var embers:RefCounted
var opening:=preload("res://kinetic/opening.gd").new()
var lead_in:=0.
# Long approaches run before the authored animation, on a separate clock.
var run_in61:=0.
var travel61:=0.
var lane61:=Vector3.ZERO
var pass61:=0
var tooth61:=0
const EDGE={"GRGL":Vector2(.5,.4),"MEZB":Vector2(.46,.51),"DRON":Vector2(.5,.38),"PROW":Vector2(.56,.47),"POSS":Vector2(.52,.48),"TROO":Vector2(.48,.44),"SPOS":Vector2(.5,.53),"CPOS":Vector2(.5,.56),"HEAD":Vector2(.49,.53),"BSPI":Vector2(.5,.62)}
var actor_serial:=-1
const Book=preload("res://finish_book.gd")
var pieces:=preload("res://fracture.gd").new()
var hands:=preload("res://strike.gd").new()
var plan:Dictionary={}
var recent:Dictionary={}
var old_pitch:=0.
var old_yaw:=0.
var old_fov:=75.
var lock_yaw:=0.
var turn_time:=.061
var focus:=Vector3.ZERO
var contact:=Vector3.ZERO
var lead:=false
var windup:=false
var style:=0
var finish:=0.
var impact:=0.
var h: Node3D
var fight: Node
var dash_stock:=2
var dash_time:=0.0
var dash_recharge:=0.0
var heading:=Vector3.ZERO
var timer:=0.0
var target:=-1
var inflicted:=false
var point:=Vector3.ZERO
var from_pos:=Vector3.ZERO
var finish_pos:=Vector3.ZERO
var other:TextureRect
var gloves: TextureRect
var fx: ColorRect
var callout: Label
var readout: Label

func setup(room: Node3D, combat: Node) -> void:
	h=room
	fight=combat
	gloves=TextureRect.new()
	gloves.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gloves.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	gloves.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	gloves.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fight.ui.add_child(gloves)
	gloves.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if Doom.active:
		gloves.stretch_mode=TextureRect.STRETCH_SCALE
		gloves.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		other=gloves.duplicate()
		fight.ui.add_child(other)
		other.hide()
	fx=ColorRect.new()
	fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fight.ui.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	callout=h.label("",20,Color("#ffe7a2"))
	callout.add_theme_font_override("font",preload("res://core52.tres"))
	callout.add_theme_color_override("font_outline_color",Color("160e0cd9"))
	callout.add_theme_constant_override("outline_size",6)
	fight.ui.add_child(callout)
	callout.set_anchors_preset(Control.PRESET_CENTER)
	callout.offset_left=-260.0
	callout.offset_right=260.0
	callout.offset_top=51.0
	callout.offset_bottom=80.0
	callout.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	readout=h.label("",17,Color("#ead19e"))
	fight.ui.add_child(readout)
	readout.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	readout.offset_left=-270.0
	readout.offset_right=-24.0
	readout.offset_top=-80.0
	readout.offset_bottom=-50.0
	readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	hands.setup(self)
	if Doom.active:
		# Use the same cache as the equipped Ballista. Its first lookup also
		# constructs the WAD-matched colour ramps and three spark frames.
		for frame in 8:fight.arms.ballista.frame(frame)
		for cue in ["lance","blade_charge","blade_fire"]:fight.sfx_key(cue)
	pieces.setup(h,fight.shot_fx)
	reset()

func reset() -> void:
	pass61=0
	pieces.clear()
	dash_stock=2
	dash_time=0.0
	fight.counter56.live=false
	dash_recharge=0.0
	cancel()

func release_pose58()->void:
	run_in61=0.
	travel61=0.
	canvas55=null
	skin55=null
	recoil55=0.
	stage49=null
	prepared49=[]
	action49=null
	embers=null
	lead_in=0.

func cancel() -> void:
	release_pose58()
	if chain58.active():
		old_yaw=chain58.home.x
		old_pitch=chain58.home.y
		old_fov=chain58.home.z
	chain58.reset()
	if target>=0:
		h.player.rotation.y=old_yaw
		h.eye.fov=old_fov
		h.eye.h_offset=0.
		h.eye.v_offset=0.
		h.eye.rotation.x=old_pitch
		if target<h.enemies.size():
			var victim:Dictionary=h.enemies[target]
			if actor_serial==victim.generation and is_instance_valid(victim.node):
				if not inflicted and victim.alive and not plan.get("direct57",false) and not plan.has("fuel6"):victim.stagger07=maxf(1.,victim.stagger07)
				victim.node.scale=Vector3.ONE*float(victim.get("size",1.))
				victim.node.rotation.z=0.0
	target=-1
	inflicted=false
	timer=0.0
	h.eye.rotation.z=0.0
	if is_instance_valid(gloves):
		hands.clear()
		gloves.hide()
		if is_instance_valid(other):other.hide()
		callout.hide()
		fx.color=Color(0,0,0,0)

func active() -> bool:
	return target>=0

func impact_hold61()->bool:
	return active() and inflicted and plan.get("weapon54",0)>0 and not chain58.active()

func begin_dash(dir: Vector3) -> bool:
	if fight.rules6!=null and "dash" not in fight.rules6.unlocked:return false
	if dash_stock<1 or active() or fight.ended<0 or dash_time>0.075 or h.ledge.active:return false
	if fight.melee.active():
		fight.melee.clear()
		fight.melee.reset_chain()
	heading=Vector3(dir.x,0,dir.z).normalized()
	if heading.length_squared()<0.5: heading=-h.player.global_basis.z
	fight.arsenal.detach()
	dash_stock-=1
	dash_recharge=0.0
	dash_time=DASH_LEN
	h.footing.begin()
	fight.beep("dash")
	fight.counter56.begin(fight)
	return true

func walk_override(dt: float, input_dir: Vector3) -> bool:
	pieces.tick(dt)
	if active():
		step_finisher(dt)
		fight.shot_fx.update_fx(dt)
		return true
	if Input.is_action_just_pressed("dash07"): begin_dash(input_dir)
	if dash_stock<2 and h.player.is_on_floor():
		dash_recharge+=dt
		if dash_recharge>=RECOVER_GROUND:
			dash_stock=2
			dash_recharge=0.0
	if dash_time<=0.0: return false
	# Clip the final stride instead of rounding its distance up to a frame.
	var used:=minf(dash_time,dt)
	dash_time=maxf(0.0,dash_time-dt)
	if dash_time<.000001:dash_time=0.
	h.player.velocity=heading*DASH_SPEED
	var ratio:float=h.footing.ratio53
	h.footing.ratio53*=used/maxf(dt,.000001)
	h.footing.move(used)
	h.footing.ratio53=ratio
	if h.player.is_on_wall(): dash_time=0.0
	if dash_time<=0.0: h.player.velocity*=0.30
	if dash_time<=0.: h.footing.finish_dash(h,heading)
	return true

func eligible(only:int=-1) -> int:
	if active() or fight.ended!=0: return -1
	var eye_pos: Vector3=h.eye.global_position
	var forward: Vector3=-h.eye.global_basis.z
	var best:=-1
	var limit:float=fight.melee.REACH+.001
	var score:=INF
	if only>=h.enemies.size():return -1
	for i in range(maxi(0,only),only+1 if only>=0 else h.enemies.size()):
		var e: Dictionary=h.enemies[i]
		if not e.get("alive",false) or float(e.get("stagger07",0.0))<=0.0: continue
		if e.key=="SKUL" or fight.duel56.blocked(e):continue
		var p:Vector3=fight.arsenal.centre(e)
		var delta:=p-eye_pos
		var dist:=delta.length()
		if dist<0.15 or dist>=limit or forward.dot(delta/dist)<0.70: continue
		var rank:float=1.-forward.dot(delta/dist)+dist*.00058
		if rank>=score or not chain58.route(self,h.player.global_position,e):continue
		score=rank
		best=i
	return best

func route(e:Dictionary)->int:
	var delta:Vector3=e.node.global_position-h.player.global_position
	var distance:=Vector2(delta.x,delta.z).length()
	var yaw:=atan2(-delta.x,-delta.z) if distance>.1 else float(h.player.rotation.y)
	var aim_height:float=(h.eye.global_position.y-e.node.global_position.y+tan(h.eye.rotation.x)*distance)/(1.89*float(e.size))
	var flank:bool=absf(wrapf(yaw-float(e.heading),-PI,PI))>1.0 or absf(wrapf(yaw-h.player.rotation.y,-PI,PI))>.145
	var airborne:bool=dash_time>0. or delta.y<-.65
	return Book.choose(e.key,aim_height,flank,airborne,recent.get(e.key,-1))

func pick49(e:Dictionary)->int:
	return chooser49.choose(fight,e,route(e))

func begin_finisher() -> bool:
	return begin_close_action(eligible())

func lock_distance58(e:Dictionary)->float:
	return (1.97 if e.key in ["FATT","BSPI","HEAD","CYMA","SPID"] else 1.65)*float(e.size)

func continue58(i:int)->bool:
	chain58.age10=-1.
	# Leave target set until the replacement pose is ready. This prevents
	# even one normal AI, weapon draw or input step between the victims.
	release_pose58()
	hands.clear()
	return _start58(i,-1,0,false,true)

func begin_close_action(i:int,forced:int=-1,weapon54:int=0,direct57:=false)->bool:
	if active() or (fight.rules6!=null and (weapon54!=0 or direct57)):return false
	return _start58(i,forced,weapon54,direct57,false)

func begin_saw6(i:int)->bool:
	if fight.rules6==null or i<0 or i>=h.enemies.size():return false
	var n:int=fight.rules6.saw_cost(fight,h.enemies[i])
	if n==0:return false
	return _start58(i,0,4,false,false,n)

func _start58(i:int,forced:int,weapon54:int,direct57:bool,continuing:bool,fuel6:=0)->bool:
	if i<0 or i>=h.enemies.size() or not h.enemies[i].alive or fight.ended!=0:return false
	var e:Dictionary=h.enemies[i]
	if e.key=="SKUL" or fight.duel56.blocked(e) or not is_instance_valid(e.node):return false
	if direct57:
		var arm=fight.melee
		if not arm.fodder57(e) or e.paid57 or weapon54<=0 or weapon54!=fight.kit50.path:return false
		if weapon54!=4 and (not chain58.sight(self,h.player.global_position,e) or h.crowd.flat(e.node.global_position-h.player.global_position).length()>lock_distance58(e)+.54):return false
		if not arm.active() or not arm.charged or not arm.connected or arm.tool57!=weapon54 or fight.kit50.count()<1:return false
		if not fight.arsenal.active(arm.tether) or arm.tether.generation!=e.generation:return false
	elif fuel6==0 and e.stagger07<=0.:return false
	contacts55=0
	old_pitch=h.eye.rotation.x
	old_yaw=h.player.rotation.y
	old_fov=h.eye.fov
	from_pos=h.player.global_position
	point=e.node.global_position
	var delta:=point-from_pos
	var flat:=Vector3(delta.x,0,delta.z)
	var distance:=flat.length()
	var scale_factor:float=e.size
	lock_yaw=atan2(-flat.x,-flat.z) if distance>.1 else old_yaw
	turn_time=.061+.084*clampf(absf(wrapf(lock_yaw-float(e.heading),-PI,PI))/PI,0.,1.)
	var variant:=0 if direct57 else (pick49(e) if forced<0 else forced)
	if weapon54>0:
		# Use an anatomical cut that has no firearm dependency.
		for candidate in [weapon54-1,3,2,1,0]:
			if Index49.weapon(e.key,candidate)<0:
				variant=candidate
				break
	if not Index49.available(fight,e,variant):return false
	if direct57:
		# Only a validated contact can debit this exact slot. Death cannot pay again.
		fight.kit50.spend(fight,false)
		e.paid57=true
	elif fight.rules6==null and not continuing and forced<0 and not h.lab.active:
		chain58.capture(self,i)
	if e.get("pinned50",false):
		fight.saw.flight.recall(fight)
		if is_instance_valid(fight.saw.flight.disc):fight.saw.flight.disc.hide()
	var furnace:bool=variant==Index49.FIRE
	var slot:=variant if variant<4 else 1
	actor_serial=e.generation
	embers=preload("res://kinetic/embers.gd").new() if furnace else null
	opening=preload("res://kinetic/opening.gd").new()
	fight.arsenal.interrupt(true)
	plan=h.parts.prepare(e.key,slot,e.get("loss",0),e.get("plate",0)>0)
	plan.variant=variant
	plan.weapon54=weapon54
	plan.direct57=direct57
	if fuel6>0:plan.fuel6=fuel6
	plan.ice49=e.frozen>0.
	plan.quick49=Index49.compact(h,e.key)
	plan.rank49=2 if plan.quick49 else Index49.CAST[e.key][0]
	plan.gear49=Index49.weapon(e.key,variant)
	pieces.held={}
	plan.title=Index49.label(e.key,variant,plan)
	if variant>=Index49.BLADE:
		action49=preload("res://glory49/gun.gd").new() if variant>=Index49.GUN else preload("res://glory49/action.gd").new()
		action49.setup(plan,e)
		plan.focus=action49.anchors[0]*Vector2(pieces.REF[e.key])
	opening.setup(e,plan.sign,plan.quick49)
	if furnace:
		plan.act="ash"
		plan.title=Lex.t("kinetic.ash")
		plan.tempo=[1.43,1.15,1.035,1.,.945][plan.rank49]
		plan.hit=1.006/plan.tempo
		plan.end=1.252/plan.tempo
		plan.focus=Vector2(pieces.REF[e.key])*Index49.point(e.key,"c",plan.loss)
	fight.arms.hide()
	fight.rig48.hide()
	fight.saw.lower()
	lead_in=opening.length
	if weapon54>0:
		plan.beats54=1+clampi(Index49.CAST[e.key][0],1,4)
		if weapon54==4:
			plan.beats54+=3
			plan.cut="diag"
		plan.period54=[0.,.29,.435,.52,.163][weapon54]
		if direct57:
			turn_time=.03
			plan.beats54=4 if weapon54==4 else 1
			plan.period54=.142 if weapon54==4 else fight.melee.impact_time/.58
			if weapon54==1:plan.cut="core"
			elif weapon54==2:plan.cut="cross"
		plan.title=Lex.t("kit.short"+str(weapon54))
		plan.hit=plan.period54*(plan.beats54-.42)
		plan.end=plan.hit+[0.,.275,.36,.404,.269][weapon54]
		plan.last54=-1
		plan.focus=Vector2(pieces.REF[e.key])*Index49.point(e.key,"c",plan.loss)
	if (direct57 or fuel6>0) and weapon54==4:
		# 5.4's authored tracks, framing and split planes. Use the normal 5.8
		# ledger above, never the old separate fuel or ammo transaction.
		var pattern:Array={"DRON":["split","core","diag"],"GRGL":["waist","cross","split"],"PROW":["cross","diag","waist"],"MEZB":["core","split","diag"]}.get(e.key,["diag","waist","split"])
		plan.act="saw"
		plan.slot=pass61
		plan.cut=pattern[pass61]
		plan.sign=-1. if pass61==1 else 1.
		plan.focus=Vector2(pieces.REF[e.key])*Vector2(EDGE.get(e.key,Vector2(.5,.52)))
		plan.hit=.42
		plan.end=plan.hit*.57/.29
		pass61=(pass61+1)%3
		lead_in=0.
		tooth61=0
		fight.beep("saw")
	h.clear_pad_gesture()
	if h.web_gyro!=null:h.web_gyro.reset()
	if is_instance_valid(h.touch_ui):h.touch_ui.clear()
	target=i
	style=slot
	impact=plan.hit+lead_in
	finish=plan.end+lead_in
	e.stagger07=0.
	e.pain=0.
	e.wind=0.
	e.firing=0.
	timer=0.
	lead=false
	windup=false
	inflicted=false
	dash_time=0.
	fight.counter56.live=false
	var framing_distance:float=1.5*scale_factor if plan.act=="saw" else lock_distance58(e)
	var reach:=maxf(distance-framing_distance,-1.24)
	finish_pos=from_pos+flat.normalized()*reach
	var excess:=maxf(0.,reach-2.25)
	lane61=from_pos+flat.normalized()*excess
	run_in61=.072+excess/23. if excess>.001 else 0.
	travel61=0.
	if direct57 and weapon54!=4:
		# The pre-contact swing and capsule sweep have already happened.
		timer=impact
		finish_pos=from_pos
		run_in61=0.
	h.player.velocity=Vector3.ZERO
	plan.personal=e.has("wounds") and e.wounds.damaged()
	if not action49 and not embers:stage49=pieces.Stencil.new()
	contact=point+Vector3.UP*scale_factor*1.17
	focus=contact
	return true

# The mask belongs to the exact pose after hardpoints, armour and wounds.
# Use the existing CPU caches only at acquisition, never copy a full frame back.
func surface49(tex:Texture2D)->Image:
	if tex.has_meta("wound_pixels"):return tex.get_meta("wound_pixels")
	return h.parts.source(plan,h.bank)

func pose(e:Dictionary)->void:
	var info:Array=h.bank[plan.pose]
	var s:Sprite3D=e.sprite
	var tex:Texture2D=h.parts.get_frame(plan.pose,plan.loss,info[0],plan.plated)
	if e.has("wounds"):tex=e.wounds.paint(e,plan.pose,false,tex,h.parts)
	if skin55:tex=skin55
	if stage49 and prepared49.is_empty():
		var stride:float=(timer-turn_time+.012)/maxf(.001,(impact-turn_time)*.86)
		var src:Image=surface49(tex) if stage49.original==null else stage49.original
		prepared49=pieces.template(plan,src,stage49,stride)
	if action49:tex=action49.skin(e,tex,self)
	if embers:tex=embers.paint(tex,e,(timer-lead_in)*plan.tempo,self)
	var dim:=tex.get_size()
	s.texture=tex
	s.flip_h=false
	s.pixel_size=1.89/float(h.bank[e.key+"A1"][0].get_height())
	s.offset.x=info[2]
	var y:=float(info[3])+(0. if e.key in ["HEAD","PAIN","SKUL","HUNT","DRON","CANT"] else 4.5)
	s.position=Vector3(0.,(dim.y*.5+y)*s.pixel_size,0.)
	var lunge:=sin(smoothstep(.04,impact,timer)*PI)
	var flinch:=maxf(0.,1.-absf(timer-lead_in-plan.hit*.49)*15.) if plan.act in ["combo","cross","slam"] else 0.
	if action49:
		flinch=action49.pulse*.55
		s.offset.x+=action49.side*flinch*dim.x*.048
	s.offset.x+=opening.shift*dim.x*.072
	s.position.y-=opening.recoil*.09
	s.offset.x+=plan.sign*(flinch*dim.y*.087-lunge*.023*dim.y)
	s.position.y+=(lunge*.029-flinch*.078)
	flinch+=recoil55*.8
	s.offset.x+=recoil55*plan.sign*dim.x*.048
	s.position.y+=recoil55*.057
	var ink:ShaderMaterial=s.material_override
	ink.set_shader_parameter("signal_value",0.)
	if embers or e.frozen>0.:ink.set_shader_parameter("burning",0.)
	if e.frozen>0.:ink.set_shader_parameter("frost",1.)
	ink.set_shader_parameter("frame",tex)
	ink.set_shader_parameter("reverse",1.)
	var bounce:Color=h.flash_world.bank55.sample(point+Vector3.UP*e.size)
	ink.set_shader_parameter("response",Vector3(1.11,1.,1.)+flinch*Vector3(.51,-.39,-.35)+Vector3(bounce.r,bounce.g,bounce.b)*.71)
	var shadow:Sprite3D=e.node.get_node("Silhouette")
	shadow.texture=tex
	shadow.position=s.position
	shadow.flip_h=false
	shadow.offset=s.offset
	shadow.pixel_size=s.pixel_size
	var px:float=e.size*s.pixel_size
	var aim:Vector2=plan.focus*dim/Vector2(pieces.REF[e.key])
	var side:Vector3=h.player.global_basis.x
	contact=point+side*(s.offset.x+aim.x-dim.x*.5)*px+Vector3.UP*(s.position.y*float(e.size)+(dim.y*.5-aim.y)*px)
	focus=contact.lerp(point+Vector3.UP*float(e.size)*1.13,.37)

# The finisher holds a single authored pose. The CPU image belongs to this
# actor only. Its initial pixels already include severed parts, dents and cuts.
# UVs are attached to this pose through camera recoil and all arm animation.
func bruise55(uv:Vector2,kind:int,strength:float)->Vector3:
	var e:Dictionary=h.enemies[target]
	var s:Sprite3D=e.sprite
	if action49:
		if not action49.body.original:pose(e)
		canvas55=action49.body.remaining
		skin55=action49.body.visible
	elif not skin55:
		if timer<=turn_time:pose(e)
		canvas55=surface49(s.texture).duplicate()
		if canvas55.get_format()!=Image.FORMAT_RGBA8:canvas55.convert(Image.FORMAT_RGBA8)
		skin55=ImageTexture.create_from_image(canvas55)
		skin55.set_meta("wound_pixels",canvas55)
	plan.personal=true
	contacts55+=1
	var before:Image=canvas55.duplicate() if action49 and action49.body.keep_masks else null
	last_uv55=e.wounds.contact55(canvas55,uv,e.key,kind,contacts55,strength,plan.ice49)
	if before:
		for y in before.get_height():
			for x in before.get_width():
				if before.get_pixel(x,y).a>=.45 and canvas55.get_pixel(x,y).a<.45:
					action49.body.removed55.append(y*before.get_width()+x)
	skin55.update(canvas55)
	s.texture=skin55
	s.material_override.set_shader_parameter("frame",skin55)
	e.node.get_node("Silhouette").texture=skin55
	if stage49:
		stage49=pieces.Stencil.new()
		prepared49=[]
	var local:Vector2=(last_uv55-Vector2(.5,.5))*Vector2(canvas55.get_size())
	var px:float=e.size*s.pixel_size
	var side:Vector3=h.player.global_basis.x
	var at:Vector3=point+side*(s.offset.x+local.x)*px+Vector3.UP*(s.position.y*float(e.size)-local.y*px)
	recoil55=.45+.55*strength
	var fx=fight.splatter53
	var dir:Vector3=h.eye.global_basis.z*.46+side*(.66 if contacts55%2 else -.66)+Vector3.UP*.43
	fx.burst(fx.ICE if plan.ice49 else fx.BLOOD,at,dir,roundi(8.+14.*strength),.86+strength*.52,plan.blood,true)
	if kind in [2,4] or plan.plated:fx.burst(fx.SPARK,at,dir,8,1.27,"",true)
	h.flash_world.pulse(at+h.eye.global_basis.z*.23,dir,Color("79dcff" if plan.ice49 else "ff713b"),7.+strength*12.,.082)
	return at

func aim55(i:int)->Vector2:
	if plan.weapon54==4:
		return Vector2(.31,.28).lerp(Vector2(.69,.72),float(i)/maxf(1.,plan.beats54-1.))
	var pattern:String=["","lchsh","slcsh","chsch"][plan.weapon54]
	return Index49.point(plan.id,pattern[i%pattern.length()],plan.loss)

func accent()->void:
	if timer<lead_in:return
	if plan.act=="saw":
		# Follow the same diagonal, transverse or descending pass as paint_saw.
		var across:Vector3=h.player.global_basis.x
		var drag:Vector3=[across+Vector3.UP,-across,Vector3.DOWN][plan.slot]
		var stroke:Vector2=[Vector2(.31,-.27),Vector2(-.43,.04),Vector2(-.045,.35)][plan.slot]
		var anchor:Vector2=EDGE.get(plan.id,Vector2(.5,.52))
		while tooth61<mini(5,floori((minf(timer,impact)*.29/impact-.155)*42.)):
			tooth61+=1
			var bite:=bruise55(anchor+stroke*(tooth61*.2-.8),4,.23+.09*tooth61)
			pieces.blood(bite+h.player.global_basis.z*.21,drag*.74,plan.blood,4,.78)
		return
	if plan.get("weapon54",0)>0:
		var beat:=floori((timer-lead_in)/plan.period54-.58+.00001)
		while plan.last54<mini(beat,plan.beats54-1):
			plan.last54+=1
			var index:int=plan.last54
			var w:int=plan.weapon54
			if index<plan.beats54-1:contact=bruise55(aim55(index),w,.32+.65*float(index)/plan.beats54)
			fight.beep("saw" if w==4 and index%2==0 else fight.melee.IMPACTS[w][clip54(index)])
			if plan.direct57 and w in [1,2]:
				fight.beep("fx61_drive" if index==plan.beats54-1 else ("fx61_links" if w==2 else "fx61_knuckle"))
				fight.splatter53.wave54(contact,h.eye.global_basis.z,fight.melee.TONES[w],2.5 if w==1 else 2.75)
			fight.splatter53.burst(fight.splatter53.BLOOD,contact,h.eye.global_basis.z,12,1.1,plan.blood,true)
			h.flash_world.pulse(contact,h.eye.global_basis.z,fight.melee.TONES[w],4.,.065)
		return
	if action49:
		action49.tick(self,h.enemies[target])
		return
	if embers:
		hands.clear()
		embers.jets(self,(timer-lead_in)*plan.tempo)
		return
	if not windup and timer>=lead_in+.104:
		windup=true
		match plan.act:
			"drop","sweep","cut","cross","stab":fight.beep("DBOPN")
			"shot","slam":fight.beep("SGCOCK")
			"rip","pluck","crush":fight.beep("DMPAIN")
			"charge":fight.beep("BFG")
			"return":fight.beep("WPNUP")
	if not lead and timer>=lead_in+plan.hit*.49:
		lead=true
		var forward:Vector3=-h.eye.global_basis.z
		if plan.act in ["combo","cross","slam"]:
			contact=bruise55(plan.focus/Vector2(pieces.REF[plan.id]),2 if plan.act=="cross" else 1,.68)
			fight.beep("strike")
			if plan.ice49:fight.gear_fx.scatter(contact,true,4,1.9)
			else:pieces.blood(contact-forward*.12,h.player.global_basis.x*(-plan.sign),plan.blood,8,.75)
			h.flash_world.pulse(h.eye.global_position,forward,Color("83ddff" if plan.ice49 else "ff9851"),9.,.069)
		elif plan.act in ["charge","return"]:
			var spark:Node3D=fight.shot_fx.sprite("PUFFA0",contact-forward*.19,.019,Color("72e9ff"))
			fight.shot_fx.transient(spark,.17,Vector3.ZERO,1.3)
			var light:OmniLight3D=fight.shot_fx.local_light(spark,Color("51bbff"),9.,3.2)
			fight.shot_fx.entries.back().light=light
			fight.shot_fx.entries.back().flux=9.
			fight.beep("arc")

func strike(e:Dictionary)->void:
	if not active() or inflicted or not e.alive or h.enemies[target].generation!=actor_serial or e.generation!=actor_serial:return
	inflicted=true
	if chain58.active() and not embers:
		chain58.age10=0.
		chain58.carry10=clampf((finish-impact)*.48,.112,.151)
	if not h.lab.active and not plan.get("direct57",false) and not plan.has("fuel6"):
		chooser49.record(e.key,plan.variant)
		recent[e.key]=plan.slot
	var forward:Vector3=-h.eye.global_basis.z
	fight.splatter53.finish(contact,plan,forward,embers!=null,plan.get("weapon54",0)==4)
	var color:=Color("83ddff" if plan.ice49 else "ff8044")
	if action49:
		color=action49.tint
	elif embers:
		fight.beep("FIRSHT")
		color=Color("ff5217")
	else:
		pieces.release(e,plan,contact,prepared49)
		if plan.get("weapon54",0)>0:
			color=fight.melee.TONES[plan.weapon54]
			if plan.act=="saw":fight.beep("strike")
			fight.beep("SLOP")
		match ("" if plan.get("weapon54",0)>0 else plan.act):
			"shot","slam":fight.beep("DSHTGN")
			"charge","return":
				var plasma:bool=e.key in ["HEAD","BSPI"]
				color=Color("49bcff") if plasma else Color("ff6115")
				fight.shot_fx.anim("PLSE" if plasma else "MISL","ABCDE" if plasma else "BCD",contact-forward*.17,.023,.24)
				fight.beep("BAREXP")
			"cut","drop","sweep","cross","stab":fight.beep("DBCLS")
			_:fight.beep("strike")
	h.flash_world.pulse(h.eye.global_position,forward,color,22.,.103)
	if plan.get("direct57",false):
		if plan.weapon54==4:fight.saws+=1
		fight.invuln=maxf(fight.invuln,.16)
	if fight.rules6==null and impact_hold61():fight.tempo53.contact(plan.weapon54,2,true)
	# All awards commit in combat.damage after the actual death.
	fight.damage(target,maxi(9999,e.hp))

func step_finisher(dt:float)->void:
	# A hitch must not skip the swept closing step and jump directly to
	# the contact test. Limit catch-up to avoid an unbounded frame.
	if is_finite(dt) and dt>1./30.+.000001:
		var left:=minf(dt,2.)
		while active() and left>.000001:
			var part:=minf(left,1./60.)
			step_clip61(part)
			left-=part
	else:step_clip61(dt)

func step_clip61(dt:float)->void:
	if not active():return
	if fight.ended!=0 or not is_finite(dt):
		cancel()
		return
	if chain58.age10>=0.:chain58.age10+=dt
	if chain58.crossing:
		chain58.step(self,dt)
		return
	var e:Dictionary=h.enemies[target] if target<h.enemies.size() else {}
	if e.is_empty() or actor_serial!=e.generation or not is_instance_valid(e.node) or (not inflicted and (not e.alive or fight.duel56.blocked(e))):
		if chain58.active():chain58.transition(self)
		else:cancel()
		return
	if travel61<run_in61:
		# Approach on foot, easing into the original closing shot. Recheck
		# geometry before the clip instead of striking through a closing door.
		travel61=minf(run_in61,travel61+dt)
		var u:=smoothstep(0.,run_in61,travel61)
		var displacement:Vector3=from_pos.lerp(lane61,u)-h.player.global_position
		var col:KinematicCollision3D=h.player.move_and_collide(displacement.limit_length(dt*36.))
		if col and col.get_normal().y>.65:h.player.move_and_collide(col.get_remainder().slide(col.get_normal()))
		h.player.rotation.y=lerp_angle(old_yaw,lock_yaw,u)
		h.eye.fov=old_fov+sin(u*PI)*4.5
		if travel61>=run_in61:
			if not chain58.route(self,h.player.global_position,e) or h.crowd.flat(point-h.player.global_position).length()>lock_distance58(e)+2.58:
				if not plan.has("fuel6"):e.stagger07=maxf(e.stagger07,.7)
				if chain58.active():chain58.transition(self)
				else:cancel()
				return
			from_pos=h.player.global_position
			finish_pos.y=from_pos.y
		return
	timer+=dt*chain58.speed(self)
	# A lift, closing door or moving actor can invalidate the sweep between
	# acquisition and impact. Never commit damage through the new obstacle.
	if not inflicted and timer>=impact and (e.node.global_position.distance_to(point)>.64 or not chain58.sight(self,h.player.global_position,e) or h.crowd.flat(point-h.player.global_position).length()>lock_distance58(e)+.54):
		if not plan.direct57 and not plan.has("fuel6"):e.stagger07=maxf(e.stagger07,.7)
		if chain58.active():chain58.transition(self)
		else:cancel()
		return
	var approach:=smoothstep(.0,.215,timer)
	var back:=0. if chain58.active() else smoothstep(impact+.056,finish,timer)
	var swing:float=plan.sign
	if timer<.256:
		var want:=from_pos.lerp(finish_pos,approach)
		var collision:KinematicCollision3D=h.player.move_and_collide(want-h.player.global_position)
		if collision and collision.get_normal().y>.65:
			h.player.move_and_collide(collision.get_remainder().slide(collision.get_normal()))
	h.player.rotation.y=lerp_angle(old_yaw,lock_yaw,(1. if run_in61>0. else approach)*(1.-back))
	recoil55=maxf(0.,recoil55-dt*8.6)
	if plan.act!="saw" and plan.get("weapon54",0)>0 and timer>=lead_in:
		var step:=clampi(floori((timer-lead_in)/plan.period54),0,plan.beats54-1)
		plan.focus=aim55(step)*Vector2(pieces.REF[plan.id])
	if action49:action49.before(self)
	if not inflicted and timer>turn_time:
		pose(e)
		if action49 and plan.variant>=Index49.GUN and action49.landed==action49.beats.size()-1 and opening.landed==opening.TIMES[opening.kind].size():action49.prepare_next(self)
	var look:Vector3=focus-h.eye.global_position
	var level:=maxf(.27,Vector2(look.x,look.z).length())
	var elevation:=atan2(look.y,level)
	var angle:float=atan2(-look.x,-look.z)
	var snap:=maxf(0.,1.-absf(timer-impact-.028)/.107)
	var progress:=clampf(timer/impact,0.,1.)
	var dip:=.116*sin(PI*progress) if plan.act in ["drop","slam"] else 0.
	var mass:=.55 if plan.act=="saw" else (.8 if plan.get("weapon54",0)==4 else 1.)
	h.eye.rotation.x=lerpf(old_pitch,clampf(elevation-.047+dip,-1.34,1.34),approach*(1.-back))+.037*snap*mass
	h.player.rotation.y=lerp_angle(h.player.rotation.y,angle,.71*approach*(1.-back))
	h.eye.rotation.z=swing*mass*(-.046*sin(progress*PI*.85)*(1.-back)+.057*snap)
	h.eye.h_offset=swing*.024*snap
	h.eye.v_offset=-.028*snap-.016*recoil55
	var framing:=clampf(60.+(float(e.size)*1.56-level)*18.,58.,87.)
	h.eye.fov=lerpf(old_fov,framing,smoothstep(.0,impact*.92,timer)*(1.-back))+4.8*snap
	if plan.act!="saw":opening.tick(self)
	if action49:action49.camera(self)
	accent()
	if timer>=impact and not inflicted:strike(e)
	if chain58.active() and inflicted and timer>=impact+.065:
		h.player.velocity=Vector3.ZERO
		fight.wait_fire=0.
		chain58.transition(self)
		return
	if timer>=finish:
		h.player.velocity=Vector3.ZERO
		fight.wait_fire=0.
		cancel()

func clip54(i:int)->int:
	var last:bool=i==plan.beats54-1
	match plan.weapon54:
		4:return 0
		1:return 3 if last else i%3
		2:return 2 if last else i%2
		_:return 0 if last else 1

func paint54(ui:Control,arm:TextureRect)->void:
	if plan.get("weapon54",0)==0 or plan.act=="saw" or travel61<run_in61:return
	var t:float=chain58.pose10(self)-lead_in
	if plan.weapon54==4:
		var at:Vector2=ui.size*.5 if h.eye.is_position_behind(contact) else h.eye.unproject_position(contact)
		fight.melee.saw_pose(arm,ui,at,t,minf(1.,t/plan.hit),smoothstep(0.,.074,t)*(1.-smoothstep(plan.hit+.04,plan.end,t)))
		return
	var span:float=plan.period54
	var i:=mini(floori(t/span),plan.beats54-1)
	var rig=fight.melee.rig52
	var track:int=rig.START[plan.weapon54]+clip54(i)
	var local:=maxf(0.,t-span*i)
	var duration:float=span if i<plan.beats54-1 else plan.end-span*i
	var frame:int=rig.frame_index(local,.58*span,duration,track)
	var tile:int=track*16+frame
	var u:=ui.size.y/200.
	var at:Vector2=Vector2(ui.size.x*.5-160.*u,0.)+(rig.offsets[tile]+rig.travel(track,local,.58*span,duration))*u
	var pose54=fight.melee.pose
	if plan.direct57 and plan.weapon54 in [1,2,3] and not h.eye.is_position_behind(contact):
		var focus_at:Vector2=h.eye.unproject_position(contact)
		var weight:=1.-smoothstep(.0,.56,absf((t-span*i)/span-.58))
		var shift:Vector2=(focus_at-ui.size*.5).limit_length(31.*u)*weight
		# Pivot the whole sprite at contact. Keep its cut wrist below the
		# bottom edge, including targets above the crosshair.
		var zoom:=1.+maxf(0.,-shift.y)/(100.*u)
		at=ui.size*.5+(at-ui.size*.5)*zoom+shift
		u*=zoom
	pose54.px=u
	pose54.pulse=.65 if frame==6 else .0
	arm.self_modulate=Color.WHITE
	pose54.put(arm,rig.frames[tile],Vector2.ZERO,at.round(),1.,1.,0.)

func draw_status()->void:
	readout.visible=false
	var pick:=-1 if active() else eligible()
	callout.visible=pick>=0
	if pick>=0:
		var victim:Dictionary=h.enemies[pick]
		var v:=pick49(victim)
		var prev:Dictionary=h.parts.prepare(victim.key,v if v<4 else 1,victim.get("loss",0))
		var nameplate:String=Index49.label(victim.key,v,prev)
		var melee_id:int=fight.melee.transition55(fight,victim)
		if melee_id>0:nameplate=Lex.t("kit.short"+str(melee_id))
		var pad=h.pad59
		var binding:String="[ "+pad.keys10[3]+" ]"
		if h.touch_active():binding=""
		elif h.pad:
			var first:String=pad.word10(pad.first10)
			var second:bool=fight.kit50.slots[1]>0 and fight.melee.saw_target10(fight).is_empty()
			binding="[ "+first+(" / "+pad.melee() if second else "")+" ]"
		callout.text=binding+"   GLORY KILL    /    "+nameplate
	if not active():
		fx.color=Color(.53,.77,.9,dash_time*.25)
		return
	if not chain58.present10():
		chain58.bridge_hands(self)
		fx.color=Color(0,0,0,0)
		return
	var xy:Vector2=h.eye.unproject_position(contact) if not h.eye.is_position_behind(contact) else gloves.get_viewport_rect().size*.5
	if travel61<run_in61:
		hands.clear()
		if hands.grip:
			hands.px=gloves.get_viewport_rect().size.y/800.
			hands.focal=gloves.get_viewport_rect().size*.5
			hands.pulse=0.
			hands.out=0.
			hands.grasp(plan.sign,Vector2(plan.sign*246.,473.-sin(travel61/run_in61*PI)*139.),-.21,3.15)
	elif plan.act=="saw":hands.paint_saw(plan,timer,xy)
	elif timer<lead_in:
		if plan.variant in [Index49.RIM,Index49.PRESS]:action49.wind_shield(self,hands,xy)
		else:opening.hands(hands,timer,xy)
	elif plan.get("weapon54",0)>0:hands.clear()
	elif embers:hands.clear()
	elif action49:action49.draw(self,hands,xy)
	else:hands.paint(plan,chain58.pose10(self)-lead_in,xy)
	fx.color=Color(1.,.51,.19,maxf(0.,1.-absf(chain58.pose10(self)-impact)*24.)*.145)
