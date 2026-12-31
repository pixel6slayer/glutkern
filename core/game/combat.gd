extends Node
const Lex=preload("res://i18n/lex.gd")
## Fictional arena combat. Owns weapon state/rules; Hangar owns its camera/collision/renderer.
const Pursuit=preload("res://combat50/pursuit.gd")
const PUMP:=preload("res://pumpwerk.gd")
const ARMS:=preload("res://arms07.gd")
const SHOT_FX:=preload("res://fx07.gd")
var rules6:RefCounted
var kit50:=preload("res://combat50/loadout.gd").new()
var rig48:TextureRect
var arms: Control
var muzzle57:=preload("res://combat56/muzzle57.gd").new()
var shot_fx: Node3D
var gulp_fx:=preload("res://gulp35.gd").new()
var gear_fx:=preload("res://equipment_fx.gd").new()
const MOVES:=preload("res://motion07.gd")
var moves: Node
var glory_requested:=false
const AMMO_MAX := [14,48,80,10]
const TYPES:=["TROO","POSS","MOTH","TANK","KING"]
var GUNS:=["SCHROTFLINTE","SCHWERE KANONE","PLASMAGEWEHR","RAKETENWERFER"]
var double_barrel:=false
var bfg_time:=-1.
var reload_fx:=0.
var next_fx:=0
var regular:=preload("res://normal_break.gd").new()
var corpses:Array[Dictionary]=[]
const MONSTERS=[
 [["TROO","POSS","TROO"],["TROO","SPOS","TROO"]],
 [["TROO","SPOS","TROO"],["HEAD","TROO","POSS","SPOS"],["TROO","SARG","HEAD","SPOS"]],
 [["SPOS","TROO","BOSS","HEAD"],["HEAD","HEAD","TROO","CPOS","TROO"],["BSPI","SPOS","SARG","HEAD","TROO"]],
 [["HEAD","CPOS","HEAD","TROO","SPOS"],["SKEL","HEAD","TROO","SARG","HEAD"],["HEAD","BOS2","TROO","SPOS","HEAD","BSPI"]],
 [["SKEL","TROO","HEAD","CPOS"],["SPOS","FATT","HEAD","HEAD","TROO"],["BSPI","BOS2","HEAD","CPOS","TROO"]],
 [["BOSS","HEAD","TROO","HEAD","SPOS"],["BOS2","FATT","HEAD","SPOS","TROO"],["CYBR","HEAD","CPOS"]],
 [["SKEL","POSS","FATT","TROO","HEAD"],["BSPI","BOS2","SPOS","TROO","SKEL"],["FATT","BOSS","HEAD","TROO","SPOS","SARG"]],
 [["BSPI","CPOS","SKEL","TROO","HEAD"],["FATT","SKEL","SPOS","TROO","HEAD","BSPI"],["BOSS","BOS2","HEAD","SKEL","TROO","POSS"]],
 [["BSPI","POSS","SKEL","TROO","FATT","HEAD"],["SKEL","SARG","BOS2","BSPI","TROO","POSS"],["FATT","BOSS","CPOS","BSPI","HEAD","SPOS"]],
 [["SKEL","BSPI","BOS2","TROO","HEAD","SPOS"],["FATT","BOSS","SPOS","TROO","SKEL","HEAD"],["BOSS","BSPI","FATT","SKEL","TROO","HEAD"]]]
const COMMON={"CPOS":"SPOS","FATT":"BOSS","BOS2":"BOSS","SKEL":"SARG","BSPI":"SARG"}
const SIZES={"WHIP":1.11,"PROW":1.05,"GRGL":.87,"MEZB":.98,"DRON":.88,"CANT":1.12,"VIGI":1.62,"REGN":1.85,"PAIN":1.18,"SKUL":.51,"WARD":1.32,"HUNT":1.49,"IRON":1.58,"SARG":1.02,"BOSS":1.38,"BOS2":1.34,"SKEL":1.39,"FATT":1.37,"BSPI":1.09,"HEAD":1.04,"CYBR":2.09,"VILE":1.49,"CYMA":1.54,"SPID":1.84}
const SFX={"shot":"SHOTGN","cannon":"PISTOL","arc":"PLASMA","rocket":"RLAUNC","sticky":"FIRSHT","boom":"RXPLOD","precision":"SHOTGN","refill":"ITEMUP","glory":"SLOP","saw":"SAWHIT","strike":"PUNCH","arrive":"DOROPN","snarl":"BGSIT1","pulse":"BFG","flame":"FIRSHT","dash":"ITMBK"}
func monster(k:int,i:int,wave_index:int)->String:
	if h.endless.enabled:return h.endless.waves[wave_index-1][i]
	if h.fixed.active:return h.fixed.waves[wave_index-1][i]
	if h.story.on():return h.story.WAVES[h.stage_id][wave_index-1][i]
	if not Doom.active:return TYPES[k]
	var id:String=MONSTERS[h.stage_id][wave_index-1][i]
	return id if Doom.ii else COMMON.get(id,id)

func toggle_double(force:bool=false)->void:
	if not Doom.ii or not slot_unlocked(4):return
	var chosen:=true if force else not double_barrel
	var old:=current_slot()
	if gear!=0:select_gear(0)
	if chosen==double_barrel and not bfg_selected and not ballista_selected:return
	arsenal.swapped()
	bfg_selected=false
	ballista_selected=false
	double_barrel=chosen
	last_slot=old
	arms.double_barrel=chosen
	arms.last_gear=-2
	reload_fx=0.
	GUNS[0]="DOPPELFLINTE" if chosen else "SCHROTFLINTE"
	say(Lex.t("weapon.4" if chosen else "weapon.0"),.82)
	beep("WPNUP")

const MODS:=["HAFTBOMBEN","PRÄZISIONSBOLZEN","HITZESTOSS","ZIELSALVE"]
const WAVES:=[
 ["010","010"],
 ["010","2011","0321"],
 ["1032","22010","31320"],
 ["21201","32032","230123"],
 ["3021","13220","33210"],
 ["32021","33210","421"],
 ["31302","33103","332013"],
 ["31302","331023","332301"],
 ["313032","333301","331321"],
 ["333021","331032","333302"]]
var field:Node3D
var armor:=0
var flame:=0.
var nade:=0.
var ice_cooldown:=0.
var saw:=preload("res://shield/guard.gd").new()
var ice_selected:=false
var ballista_selected:=false
# gear indexes the ammunition family. Public weapon slots are distinct.
var chaingun_selected:=false
var modules9:=preload("res://traversal3/modules.gd").new()
const POOL9=[0,1,2,3,0,2,2,1]
const ORDER9=[0,4,1,7,2,6,3,5]
func pose_slot9()->int:return 0 if current_slot()==4 else current_slot()
func wheel_count9()->int:return 8 if slot_unlocked(7) else 7
func shared9()->Dictionary:
	return {"choices":modules9.choices(),"last":last_slot}

var encounters:RefCounted
var bfg_cells:=0
var bfg_selected:=false
var pad_melee_requested:=false
var last_slot:=1
const SLOT_PICS:=["SHOTA0","MGUNA0","PLASA0","LAUNA0","SGN2A0","BFGGA0","PLASA0","MGUNA0"]
const SLOT_TITLES:=["SCHROTFLINTE","SCHWERE KANONE","PLASMAGEWEHR","RAKETENWERFER","DOPPELFLINTE","BFG 9000","BALLISTA","CHAIN-GUN"]
# Snapshot mirror for older readers only. Loadout.stock owns every charge.
var rage:=0
var arena55:=preload("res://visual55/arena.gd").new()
const duel56=preload("res://combat56/duel.gd")
const Guidance56=preload("res://combat56/guidance.gd")
var counter56:=preload("res://combat56/counter.gd").new()
var director53:=preload("res://flow53/director.gd").new()
var splatter53:=preload("res://flow53/splatter.gd").new()
var falter53:=preload("res://flow53/falter.gd").new()
var tempo53:=preload("res://flow53/tempo.gd").new()
var melee:=preload("res://blood_punch.gd").new()
var invuln:=0.
var protection57:=0.
var burn_time:=0.
var fired:=false
var alt:=false
var requests:Array[String]=[]
var drops:Array[Dictionary]=[] # authored map items and scripted supplies only
var loot58:=preload("res://rewards58/stream.gd").new()
var song:AudioStreamPlayer
var screen:Control
var previous:=1
var audible:=true
var score:=preload("res://silence.gd").new()
var web_sfx:=preload("res://sfx_pool.gd").new()
var music_on:=true

var kills:=0
var finishes:=0
var saws:=0
var elapsed:=0.
var hurt_dir:=0.
var free_cells:=0.
var boss_phase:=0
var unlock:int:
	get:return mini(4,h.stage_id+2)
var maxwaves:int:
	get:
		if h.endless.enabled:return h.endless.waves.size()
		if h.fixed.active:return h.fixed.waves.size()
		return h.story.WAVES[h.stage_id].size() if h.story.on() else WAVES[h.stage_id].size()

const GLORY_AMMO := Vector2i(1,4)
const SPREAD := [Vector2.ZERO,Vector2(.046,.025),Vector2(-.046,.025),Vector2(.055,-.032),Vector2(-.055,-.032),Vector2(.0,.049),Vector2(.002,-.053)]
var h: Node3D
var ammo: Array[int]=[9,28,0,0]
var gear: int=0
var brink59:=preload("res://brink59/life.gd").new()
var hp: int=100:
	set(value):
		if value>hp and brink59.spent and is_instance_valid(h):
			brink59.healed(value,h.story.life())
		hp=value
var wave: int=1
var ended: int=0
var quiet: float=0.0
var slow41:=0.
var gap: float=-1.0
var wait_fire: float=0.0
var kick: float=0.0
var flash_time: float=0.0
var hit_time: float=0.0
var hurt_time: float=0.0
var toast_time: float=0.0
var toast: String=""
var last_mod := false
var last_primary := false
var sticky: Array[Dictionary]=[]
var orbs: Array[Dictionary]=[]
var fx: Array[Dictionary]=[]
# A tracer and the next short trail segment can use the same GPU mesh.
# Enemy telegraphs in fx are separate and must never enter this pool.
const TRACE_LIMIT57=32
var trace_pool57:Array[MeshInstance3D]=[]
var beam57:=BoxMesh.new()
var ui: CanvasLayer
var sounds: Dictionary={}
var palette: Dictionary={}
var test_mode := false
var arsenal:RefCounted
var generation:=0

func setup(room: Node3D, scripted: bool) -> void:
	h=room
	# Includes hosts with their own _ready() and the common combat setup.
	if room.get("rules6")!=null:room.rules6.install(self)
	test_mode=scripted
	encounters=preload("res://encounters39.gd").new(self)
	arsenal=preload("res://arsenal.gd").new(self)
	var sound_paths={"shot":"shotgun","cannon":"cannon","sticky":"sticky_launch","boom":"sticky_pop","precision":"precision","refill":"ammo","glory":"glory","saw":"saw"}
	for k in ["air","chain","rise","jab","cross","lift","drive","shear","rake","break","quake","fall"]:
		sound_paths["fx52_"+k]="fx52_"+k
	for k in ["counter","fissure","swarm","turret","storm"]:
		sound_paths["fx51_"+k]="fx51_"+k
	for k in ["confirm","pin","bounce","split","charge","crack","arc","steel"]:
		sound_paths["fx50_"+k]="fx50_"+k
	for k in ["equip","raise","guard","parry","break","wind","release","cut","recall","catch","signal"]:
		sound_paths["sh48_"+k]="sh48_"+k
	for k in ["arc","rocket","dash","arrive","snarl","flame","strike","pulse","gulp"]: sound_paths[k]=k
	sound_paths["fx56_slip"]="fx56_slip"
	sounds["fx59_heart"]=brink59.heartbeat()
	song=AudioStreamPlayer.new()
	add_child(song)
	score.setup(self)
	for k in sound_paths:
		var p: String="res://audio/"+sound_paths[k]+".wav"
		if ResourceLoader.exists(p): sounds[k]=load(p)
	shot_fx=SHOT_FX.new()
	h.add_child(shot_fx)
	falter53.setup(h)
	splatter53.setup(h)
	loot58.setup(h)
	shot_fx.pixels53=splatter53
	gear_fx.setup(shot_fx)
	make_hud()
	moves=MOVES.new()
	add_child(moves)
	moves.setup(h,self)
	# Decode the left reaching hand once during loading, never on a throw.
	if moves.hands.grip!=null and screen.ledge_hand.frames.is_empty():screen.ledge_hand.make(moves.hands.grip)
	regular.setup(h,shot_fx)
	round_reset()

# Mix short, rate-corrected layers from the player's WAD once.
func energy_sound(key:String)->AudioStreamWAV:
	var layers:Array={
		"lance":[["PLASMA",.65,.71,.0],["RLAUNC",1.58,.46,.016],["RXPLOD",1.65,.24,.046]],
		"blade_charge":[["BFG",.75,.65,.0],["ITMBK",.55,.33,.06]],
		"blade_fire":[["PLASMA",.49,.63,.0],["RXPLOD",.77,.57,.028]]}[key]
	var mix:=PackedFloat32Array()
	mix.resize(13230 if key=="blade_charge" else 9720)
	for layer in layers:
		var sample:AudioStreamWAV=Doom.lib.sound(layer[0])
		if sample==null:continue
		var pcm:=sample.data
		var p:=0.
		var step:float=layer[1]*sample.mix_rate/11025.
		for i in range(int(layer[3]*11025.),mix.size()):
			if p>=pcm.size()-1:break
			mix[i]+=lerpf(pcm.decode_s8(int(p)),pcm.decode_s8(int(p)+1),fmod(p,1.))*layer[2]
			p+=step
	var data:=PackedByteArray()
	data.resize(mix.size())
	for i in mix.size():
		data.encode_s8(i,clampi(roundi(mix[i]*minf(1.,(mix.size()-i)/277.)),-127,127))
	var result:=AudioStreamWAV.new()
	result.mix_rate=11025
	result.format=AudioStreamWAV.FORMAT_8_BITS
	result.data=data
	return result
func sfx_key(k:String)->String:
	if k=="fx59_heart" or k=="fx56_slip" or k.begins_with("sh48_") or k.begins_with("fx50_") or k.begins_with("fx51_") or k.begins_with("fx52_"):return k
	if Doom.active and k in ["lance","blade_charge","blade_fire"]:
		if not sounds.has(k):sounds[k]=energy_sound(k)
		return k
	# Keep the dedicated fuel burst even when the WAD has a fireball sound.
	if not Doom.active or (k in ["flame","gulp"] and sounds.has(k)):return k
	if not sounds.has("wad/"+k):
		var stream:=Doom.lib.sound(SFX.get(k,k))
		if stream:sounds["wad/"+k]=stream
	return "wad/"+k

# Short low and high layers from the existing impact recordings.
const LAYERS61={"fx61_drive":["fx52_quake",.79,-12.],"fx61_knuckle":["fx52_drive",1.33,-16.],"fx61_links":["fx52_chain",.78,-14.],"fx61_teeth":["fx52_shear",1.54,-13.]}
func beep(k: String) -> void:
	if DisplayServer.get_name()=="headless" or (test_mode and not OS.get_cmdline_user_args().has("--reel")):return
	var layer:Array=LAYERS61.get(k,[])
	k=sfx_key(k if layer.is_empty() else layer[0])
	if sounds.has(k) and audible:
		var voice:=web_sfx.take(self) if h.web_build else AudioStreamPlayer.new()
		voice.stream=sounds[k]
		voice.volume_db=(-7. if k in ["wad/DSHTGN","wad/shot"] else -12.) if Doom.active else (-10. if k!="snarl" else -16.)
		if k=="flame":voice.volume_db=-8.5
		if k=="gulp":voice.volume_db=-6.
		if k=="fx59_heart":
			voice.volume_db=-5.
			voice.pitch_scale=1.
		elif k.begins_with("fx52_"):
			voice.volume_db=-12. if k in melee.SWING else -6.5
			voice.pitch_scale=1.
		elif k.begins_with("fx51_"):
			voice.volume_db=-6. if k=="fx51_counter" else -9.
			voice.pitch_scale=1.
		elif k.begins_with("sh48_"):
			voice.volume_db=-9. if k in ["sh48_parry","sh48_break"] else (-16. if k in ["sh48_raise","sh48_wind","sh48_recall","sh48_signal"] else -12.)
			voice.pitch_scale=1.+.027*sin(saw.age*42.)
		else:voice.pitch_scale=randf_range(.94,1.06)
		if not layer.is_empty():
			voice.pitch_scale=layer[1]
			voice.volume_db=layer[2]
		if not h.web_build:
			add_child(voice)
			voice.finished.connect(voice.queue_free)
		voice.play()

func music()->void:
	score.refresh()

func round_reset() -> void:
	tempo53.clear()
	falter53.clear()
	splatter53.clear()
	loot58.clear()
	arena55.reset()
	director53.reset()
	counter56.reset()
	h.wheel=false
	h.clear_pad_gesture()
	h.footing.ratio53=1.
	h.endless.signal46.reset()
	h.transit.reset(h)
	h.story.reset()
	saw.reset(h)
	arms.right_hand=saw.active
	arms.stance.blend=float(saw.active)
	regular.reset()
	melee.clear()
	arsenal.reset()
	modules9.reset(self)
	arms.fittings9=modules9
	slow41=0.
	if is_instance_valid(moves): moves.reset()
	if rules6!=null:rules6.reset(self)
	glory_requested=false
	shot_fx.clear()
	for drum in h.arch.drums:drum.show()
	arms.bfg_time=-1.
	bfg_time=-1.
	for corpse in corpses:
		if is_instance_valid(corpse.sprite):corpse.sprite.queue_free()
	corpses.clear()
	double_barrel=false
	arms.double_barrel=false
	GUNS[0]="SCHROTFLINTE"
	reload_fx=0.
	for tick_objects in [sticky,orbs,fx]:
		for item in tick_objects:
			if is_instance_valid(item["mesh"]): item["mesh"].queue_free()
		tick_objects.clear()
	ammo.assign([9,0,0,0] if h.story.on() else [9,28,0,0])
	armor=0
	flame=0.
	nade=0.
	ice_cooldown=0.
	bfg_selected=false
	ballista_selected=false
	chaingun_selected=false
	bfg_cells=0
	last_slot=1
	pad_melee_requested=false
	rage=0
	free_cells=0.
	burn_time=0.
	invuln=0.
	protection57=0.
	boss_phase=0
	fired=false
	alt=false
	requests.clear()
	previous=1
	for d in drops: d.mesh.queue_free()
	drops.clear()
	if h.restart.restoring:
		# Stay on the same pair and transport. Do not consume a playlist draw.
		score.hot=false
		score.mix=0.
		score.blend()
	else:score.enter()
	hp=h.story.life()
	gear=0
	if not h.story.on():ammo[2]=48
	if not h.story.on() and h.stage_id>=2:ammo[3]=7
	if (h.fixed.active or h.second.active) and not h.story.on():
		ammo.assign(h.story.LOADS[2])
		bfg_cells=2 if h.practice else 1
	wave=1
	ended=0
	gap=-1.0
	quiet=1.1
	wait_fire=0.0
	kick=0.0
	hit_time=0.0
	hurt_time=0.0
	flash_time=0.0
	last_mod=false
	last_primary=false
	h.eye.fov=75.0
	h.door_open=false
	if h.bench.active:h.bench.blank()
	elif h.second.active:h.arch.roster.begin()
	else:
		for i in range(h.enemies.size()):
			spawn(i,1)
	if not h.checkpoint.is_empty():
		var ck:Dictionary=h.checkpoint
		hp=int(ck.hp)
		bfg_cells=clampi(ck.get("cores",0),0,2)
		armor=int(ck.armor)
		gear=int(ck.gear)
		if slot_unlocked(4) and ck.get("ssg",false):
			double_barrel=true
			arms.double_barrel=true
			GUNS[0]="DOPPELFLINTE"
		previous=0 if gear!=0 else 1
		ammo.assign(ck.ammo)
		kills=int(ck.kills)
		finishes=int(ck.finishes)
		saws=int(ck.saws)
		elapsed=float(ck.elapsed)
	else:
		kills=0
		finishes=0
		saws=0
		elapsed=0.
	h.story.prepare(self)
	var guns9:Variant=h.checkpoint.get("guns9",{})
	if not guns9 is Dictionary:guns9={}
	modules9.configure(guns9.get("choices",[]))
	brink59.restore(self,h.checkpoint)
	kit50.reset(self)
	var saved_slot:int=h.checkpoint.get("selected",-1)
	if saved_slot in [5,6,7] and slot_unlocked(saved_slot):equip_slot(saved_slot)
	var previous9:Variant=guns9.get("last",-1)
	if (previous9 is int or previous9 is float) and int(previous9) in ORDER9 and slot_unlocked(int(previous9)) and int(previous9)!=current_slot():last_slot=int(previous9)
	if last_slot==current_slot() or not slot_unlocked(last_slot):
		for pending in ORDER9:
			if slot_unlocked(pending) and pending!=current_slot():
				last_slot=pending
				break
	if h.bench.active:pass
	elif h.endless.enabled:
		var tour=h.endless.tour
		var region:String=Lex.t("region."+str(tour.zone)) if tour.zone>=0 else Lex.t("sector."+str(h.stage_id))
		var prefix:String=[Lex.t("map.mid"),Lex.t("map.end")][int(tour.leg==7)] if tour.leg in [3,7] else region
		say(prefix+"    /    "+h.endless.label(),2.3)
	elif h.second.active:say(h.second.label(),2.3)
	elif h.rail46.active:h.rail46.entered()
	elif h.fixed.active:say(h.fixed.caption(h.practice),2.3)
	elif h.story.on():say(Lex.t("combat.00")+Lex.t("sector."+str(h.stage_id)),1.85)
	else:say([Lex.t("intro.00"),Lex.t("intro.01"),Lex.t("intro.02"),Lex.t("intro.03"),Lex.t("intro.04"),Lex.t("intro.05") if Doom.active else Lex.t("intro.06"),Lex.t("intro.07"),Lex.t("intro.08"),Lex.t("intro.09"),Lex.t("intro.10")][h.stage_id],2.65)
	if is_instance_valid(field):field.queue_free()
	if is_instance_valid(h.exit_beacon):h.exit_beacon.queue_free()
	field=preload("res://field.gd").new()
	h.arch.add_child(field)
	field.scale=Vector3.ONE if h.rail46.active else Vector3.ONE/h.Arena.factor(h.stage_id)
	field.setup(h,self)
	if h.bench.active:h.bench.deploy(self)
	elif h.second.active:
		if h.story.on():h.story.place(self)
		if h.story.weapon(5) or h.story.on() and "w5" in h.second.finds():drop(h.arch.armory(2),4,1)
	else:spawn_supply()
	update_ui()

func spawn(i: int, n_wave: int,ally:String="",at:Vector3=Vector3.INF) -> void:
	var actual:=n_wave
	if h.endless.enabled or h.fixed.active:n_wave=posmod(n_wave-1,3)+1
	var a: Dictionary=h.enemies[i]
	var p: Node3D=a["node"]
	var spawn_points: Array[Vector3]=[Vector3(0,0.008,-1.7),Vector3(-2.2,0.008,-4.25),Vector3(2.2,0.008,-7.65)]
	if n_wave==2:
		spawn_points=[Vector3(-2.45,.008,-1.85),Vector3(2.45,.008,-3.65),Vector3(.4,.008,-7.6)]
	if h.stage_id==1: spawn_points=PUMP.ENCOUNTER_A if n_wave==1 else PUMP.ENCOUNTER_B
	var pattern:String=h.story.pattern(actual) if h.story.on() or h.fixed.active else WAVES[h.stage_id][n_wave-1]
	if i>=pattern.length() and ally.is_empty():
		a.alive=false
		a.remains=false
		p.hide()
		return
	var kind:int=int(pattern[i]) if ally.is_empty() else h.story.KIND[ally]
	if h.stage_id==1:
		spawn_points=spawn_points.duplicate()
		if n_wave==3:
			spawn_points[0]=Vector3(1.,.01,2.)
			spawn_points[1]=Vector3(-3.9,.01,-4.88)
			spawn_points[2]=Vector3(3.2,.01,-8.)
		spawn_points.append(Vector3(2.1,.008,2.8))
	if h.stage_id>=2:
		var layout:Array=[
			[Vector2(0,1),Vector2(-3,-4),Vector2(2,-8),Vector2(3.55,-2.3),Vector2(-2,4.5),Vector2(2,7)],
			[Vector2(-2,3),Vector2(3,-4),Vector2(.6,-10),Vector2(-3.64,-2.5),Vector2(3,5),Vector2(-6,5)],
			[Vector2(0,-5),Vector2(-3.3,-4),Vector2(2.4,.74),Vector2(1.4,-9),Vector2(-2.2,3.8),Vector2(-4,6)]][n_wave-1]
		spawn_points=[]
		for v:Vector2 in layout: spawn_points.append(Vector3(v.x,.009,v.y))
	if h.stage_id>=6:
		var high:float=3. if h.stage_id==6 else 5.
		var west:float=-13.75 if h.stage_id==6 else -18.
		var placements:Array=[
			[Vector3(-2,.01,6),Vector3(-4,.01,-5),Vector3(15,high,-4),Vector3(3,.01,8),Vector3(west+4,high,-6),Vector3(3,.01,-12)],
			[Vector3(west,high,-3),Vector3(4,.01,-8),Vector3(2,.01,11),Vector3(-4,.01,6),Vector3(15,high,-11),Vector3(.1,.01,-6)],
			[Vector3(15,high,-5),Vector3(-4,.01,-9),Vector3(1.,high,1.),Vector3(west,high,-9),Vector3(1,.01,10),Vector3(-2,.01,5)]]
		spawn_points.assign(placements[n_wave-1])
	if h.stage_id>=8:
		var r=h.Arena
		var ix:int=h.stage_id
		var y:float=r.mid(ix)+.01
		var x1:float=r.rail(ix,false)
		var x2:float=r.rail(ix,true)
		var mid:=Vector3(-1.6 if ix==8 else -4.7,y,-5.9)
		var layout2:Array=[
			[Vector3(0,.01,8.),Vector3(-4,.01,-12.),Vector3(x2-3.4,y,.2),Vector3(-3.8,.01,12.),Vector3(x1,y,-4.),mid],
			[Vector3(x1,y,-6.8),Vector3(3.2,.01,-11.),Vector3(1.7,.01,10.),mid,Vector3(x2,y,-6.),Vector3(-1.8,.01,3.)],
			[Vector3(x2,y,-7.),Vector3(-3.,.01,-8.),mid,Vector3(x1,y,-4.),Vector3(1.,.01,12.),Vector3(3.8,.01,4.)]]
		spawn_points.assign(layout2[n_wave-1])
	var size:float=[1.,.96,.89,1.26,1.97][kind]
	a.key=monster(kind,i,actual) if ally.is_empty() else ally
	encounters.init(a)
	a.loss=0
	generation+=1
	a.generation=generation
	a.yield55=0
	a.shock52=0.
	a.volt61=0.
	a.reaction52=Vector3.ZERO
	a.reaction_time52=0.
	a.wounds=preload("res://wounds39.gd").new()
	a.hardpoints=h.parts.hp(a.key)
	if Doom.active:size=SIZES.get(a.key,size)
	a.size=size
	a.firing=0.
	Pursuit.init(a)
	falter53.spawn(a)
	director53.spawn(a)
	duel56.spawn(a)
	a.paid57=false
	a.rush=0.
	a.rush_dir=Vector3.ZERO
	a.kind=kind
	a.blocked=0.
	a.fire=0.
	a.heat_lock=0.
	a.gulp=0.
	a.frame_id=""
	a.wind=0.
	a.aim=Vector3.ZERO
	a.burst=0
	if h.endless.enabled and h.stage_id<2:
		var extra: Array=[Vector3(4.5,.01,2.1),Vector3(-3.1,.01,5.25),Vector3(3.35,.01,-10.)]
		while spawn_points.size()<6:spawn_points.append(extra[spawn_points.size()-3])
	a.spawn=at if at.is_finite() else (h.arch.spawn_site(i,actual,h.player.position) if h.stage_id==4 else spawn_points[i%spawn_points.size()]*h.Arena.factor(h.stage_id))
	# Keep long-range snipers off the outer rails until the first draft.
	if not at.is_finite() and h.endless.enabled and h.endless.depth<=2 and h.stage_id>=6 and a.spawn.y>1.:
		a.spawn=Vector3([-2.,2.,.4,-3.1,3.8,1.][i],.01,[-5.,-7.,3.,7.,-4.,-10.][i])
	if h.endless.enabled and not at.is_finite():a.spawn=h.endless.route.spawn_safe(a.spawn,i)
	p.position=a.spawn
	if h.stage_id!=4 and n_wave>1 and p.position.distance_to(h.player.position)<2.9:
		p.position=Vector3(-1.3+i*.55,.01,-10.8 if h.player.position.z>0 else 4.65)
	if h.endless.enabled and not at.is_finite():p.position=h.endless.route.spawn_safe(p.position,i)
	if at.is_finite():p.position=at
	if kind==2: p.position.y+=.2 if h.stage_id==3 and absf(p.position.z+1.5)<2.05 else 1.42
	p.rotation=Vector3.ZERO
	p.scale=Vector3.ONE*size
	p.show()
	a.alive=true
	a.hp=h.story.HP.get(a.key,[92,57,240,430,2500][kind])
	if not h.endless.enabled and h.difficulty==2:a.hp=roundi(a.hp*1.22)
	a.total=a.hp
	a.attack_delay=1.0+float(i)*.36
	if n_wave>1 or not ally.is_empty():
		if Doom.active:shot_fx.anim("TFOG","ABCDEFGHIJ",p.position+Vector3.UP,.039,.41)
		else:shot_fx.explosion(p.position+Vector3.UP)
	a["heading"]=0.0
	a["pain"]=0.0
	a["stagger07"]=0.0
	a["frozen"]=0.
	a["gait"]=0.0
	a["id"]=i
	arena55.track(a)

func input_event(event: InputEvent) -> void:
	if event.is_action_pressed("shield48"):
		saw.swap(self)
		return
	if bfg_time>=0.:
		# A manual recall needs no new throw animation. The left arm can
		# recover a lodged saw during the BFG discharge.
		if saw.active and saw.flight.phase==saw.flight.BITE and not moves.active() and (event.is_action_pressed("controller_equipment") or event.is_action_pressed("grenade")):
			requests.append("throw48")
		return
	if moves.active():return
	if event.is_action_pressed("glory07"): glory_requested=true
	if event.is_action_pressed("controller_melee") and ended==0:pad_melee_requested=true
	if saw.active and ended==0 and not moves.active() and (event.is_action_pressed("controller_equipment") or event.is_action_pressed("grenade")):
		requests.append("throw48")
		return
	if event.is_action_pressed("controller_equipment") and ended==0 and not saw.active:requests.append("ice" if ice_selected and h.story.has_ice() else "grenade")
	if moves.active() or ended<0: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: fired=true
		if event.button_index==MOUSE_BUTTON_RIGHT: alt=true
	for k:String in ["flame","grenade","ice","punch","punch2"]:
		if event.is_action_pressed(k) and ended==0 and not (saw.active and k in ["grenade","ice"]): requests.append(k)
	if event.is_action_pressed("mod_change"):
		arsenal.toggle()
		return
	if event.is_action_pressed("ballista_slot"):
		equip_slot(6)
		return
	if event.is_action_pressed("bfg_slot"):
		equip_slot(5)
		return
	if Doom.active and event.is_action_pressed("bfg") and not h.transit.active:
		arsenal.interrupt(true)
		begin_bfg()
		return
	if event.is_action_pressed("gear_three"):select_gear(2)
	if event.is_action_pressed("gear_four"):select_gear(3)
	if event.is_action_pressed("gear_one"):
		if current_slot()>=5:equip_slot(0)
		elif gear==0 and Doom.ii:toggle_double()
		else:select_gear(0)
	if event.is_action_pressed("double_barrel"):toggle_double(true)
	if event.is_action_pressed("gear_two"): select_gear(1)
	if event.is_action_pressed("chaingun_slot"): equip_slot(7)
	if event.is_action_pressed("gear_swap"): equip_slot(last_slot)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		cycle_owned(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)



func slot_art(i:int)->Texture2D:
	if i==1:return arms.cannon9.icon()
	return arms.ballista.icon() if i==6 else Doom.gfx(SLOT_PICS[i])

func current_slot()->int:
	if chaingun_selected:return 7
	if ballista_selected:return 6
	if bfg_selected:return 5
	return 4 if gear==0 and double_barrel else gear

func cycle_owned(direction:int)->void:
	var order:=ORDER9
	var current:=order.find(current_slot())
	for step_index in range(1,order.size()+1):
		var next:int=order[posmod(current+step_index*direction,order.size())]
		if slot_unlocked(next):
			equip_slot(next)
			return

func mod_ready()->bool:
	if saw.active:return false
	if modules9.key(current_slot())!="":return true
	if chaingun_selected:return false
	if bfg_selected:return h.get("field3")!=null and h.field3.relics.unlocked
	if not h.story.on():return true
	if ballista_selected:return h.story.mod(5)
	var i:=current_slot()
	return h.story.mod(i+4 if i in [2,3] and arsenal.legacy[i-2] else i)

func slot_unlocked(slot:int)->bool:
	if slot<0 or slot>=POOL9.size():return false
	if h.story.on():return h.story.weapon(slot)
	return slot>=0 and ((slot<4 and slot<unlock) or (slot==4 and Doom.ii) or (slot==5 and Doom.ii and h.stage_id>=2) or (slot==6 and Doom.ii) or (slot==7 and unlock>=2))

func equip_slot(slot:int)->void:
	if bfg_time>=0. or not slot_unlocked(slot):return
	var old:=current_slot()
	if old==slot:return
	arsenal.swapped()
	bfg_selected=slot==5
	ballista_selected=slot==6
	chaingun_selected=slot==7
	if chaingun_selected:gear=1
	if slot>=5:
		reload_fx=0.
		update_ui()
	else:
		if slot==4:toggle_double(true)
		else:
			select_gear(slot)
			if slot==0 and double_barrel:toggle_double()
	last_slot=old

func pad_melee(slot:=0)->void:
	if ended!=0 or moves.active():return
	# A dash wins over a fresh latch. Do not lose a live riposte or
	# an eligible Glory Kill to an incidental panel behind the victim.
	if slot==0 and h.get("field3")!=null:
		if h.field3.climbing:
			h.field3.drop()
			return
		if moves.dash_time>0. or Input.is_action_just_pressed("dash07"):return
		if not melee.active() and saw.counter_target(self).is_empty() and moves.eligible()<0:
			# Visible targets inside normal melee reach beat a wall behind them.
			if arsenal.target(melee.REACH+.001,.70).is_empty() and h.field3.punch():return
	if rules6!=null:
		rules6.press(self,slot)
		return
	request_slot10(slot)

func request_slot10(slot:int,hook:Dictionary={})->void:
	var weapon:int=kit50.slots[slot]
	var only:int=-1 if hook.is_empty() else hook.unit.id
	# Context is a real action even before melee 1 has a weapon. A rotary
	# saw in the other slot must never be borrowed for an empty R3 press.
	if slot==0 and not melee.active() and moves.eligible(only)>=0:
		if weapon>0:kit50.use57(self,weapon)
		if melee.execute54(self,only):return
	if weapon<=0:
		if slot==1:say(Lex.t("dual.empty"),1.)
		return
	melee.request57(self,weapon,hook)

func select_gear(next: int) -> void:
	if next<0 or next>=4:return
	if bfg_time>=0.:return
	if h.story.on() and (next<0 or next>=4 or not slot_unlocked(next)):
		say(Lex.t("combat.01"),1.)
		return
	if not h.story.on() and next>=unlock:
		say(Lex.t("combat.02")%next,1.)
		return
	var old:=current_slot()
	bfg_selected=false
	ballista_selected=false
	chaingun_selected=false
	if next!=gear or old>=5:arsenal.swapped()
	if next==gear:
		if old>=5:last_slot=old
		return
	last_slot=old
	previous=gear
	gear=next
	reload_fx=0.
	# Swap cancels a held scope, not same-weapon shot cadence or its existing sticky.
	wait_fire=minf(wait_fire,0.14)
	kick=0.49
	update_ui()

func read_triggers(lmb:bool,rmb:bool,rt:float,lt:float)->int:
	var touch:bool=h.touch_active()
	return int(lmb or rt>.31 or (touch and h.touch_ui.fire))+2*int(rmb or lt>.31 or (touch and h.touch_ui.mod))

func step(dt:float,paused:bool)->void:
	arms.right_hand=saw.active
	ui.visible=not paused
	if h.wheel:
		fired=false
		alt=false
		requests.clear()
		pad_melee_requested=false
		glory_requested=false
	if not paused:
		splatter53.tick(dt)
		melee.tick(self,dt)
	if h.transit.active:
		saw.lower()
		# Do not run field hazards, pickups, ordnance, timers or AI in transit.
		requests.clear()
		glory_requested=false
		pad_melee_requested=false
		fired=false
		alt=false
		hurt_time=0.
		flash_time=0.
		hit_time=0.
		h.eye.fov=lerpf(h.eye.fov,81. if moves.dash_time>0. else 75.,minf(dt*10.,1.))
		arms.update_pose(dt,pose_slot9(),h.player.velocity.length(),h.clock,false)
		update_ui()
		return
	if paused or moves.active() or ended<0:
		saw.lower()
		arsenal.interrupt(true)
		fired=false
		alt=false
		requests.clear()
	if paused:
		pad_melee_requested=false
		glory_requested=false
		last_primary=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		last_mod=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		return
	if ended<0:
		if saw.away:
			saw.flight.clear()
			saw.away=false
		update_ui()
		return
	loot58.tick(self,dt)
	brink59.flash=maxf(0.,brink59.flash-dt)
	counter56.flash=maxf(0.,counter56.flash-dt)
	elapsed+=dt
	if bfg_time>=0.:tick_bfg(dt)
	if Doom.active:
		tick_dead(dt)
		if not moves.active():regular.advance(dt)
		if reload_fx>0.:
			reload_fx+=dt
			if next_fx==4 and reload_fx>.17:
				beep("SGCOCK")
				reload_fx=0.
			elif next_fx<3 and reload_fx>float([.205,.43,.667][next_fx]):
				beep(["DBOPN","DBLOAD","DBCLS"][next_fx])
				next_fx+=1
				if next_fx==3:reload_fx=0.
	arsenal.capture_close()
	if pad_melee_requested or requests.has("punch") or requests.has("punch2"):
		var second:bool=not pad_melee_requested and requests.has("punch2")
		for action in ["punch","punch2"]:
			while requests.has(action):requests.erase(action)
		pad_melee_requested=false
		pad_melee(int(second))
	if glory_requested:
		glory_requested=false
		melee.execute54(self)
	if moves.active():
		saw.lower()
		last_primary=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		last_mod=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		update_ui()
		arms.update_pose(dt,pose_slot9(),0.0,h.clock,false,true)
		return
	while not requests.is_empty():
		equipment(requests.pop_front())
	quiet=maxf(0.0,quiet-dt)
	slow41=maxf(0.,slow41-dt)
	flame=maxf(0.,flame-dt)
	nade=maxf(0.,nade-dt)
	ice_cooldown=maxf(0.,ice_cooldown-dt)
	protection57=maxf(0.,protection57-dt)
	invuln=maxf(protection57,invuln-dt)
	burn_time=maxf(0.,burn_time-dt)
	field.step(dt)
	if ended<0:
		update_ui()
		return
	# The field stops AI. The player can still shoot, so an open guard
	# continues to expire. Normal simulation ticks it in tick_enemies.
	if (field.freeze>0. and not h.second.active) or quiet>0.:
		for unit in h.enemies:
			if unit.alive and unit.key=="WARD":duel56.tick(unit,dt)
	h.story.tick(dt)
	tick_supplies(dt)
	if not h.story.on() and not melee.active() and ammo[0]+ammo[1]+ammo[2]+ammo[3]==0:
		free_cells+=dt
		if free_cells>=2.:
			ammo[1]=8
			free_cells=0.
			say(Lex.t("combat.03"),1.)
	else:free_cells=0.
	hurt_time=maxf(0.0,hurt_time-dt)
	hit_time=maxf(0.0,hit_time-dt)
	flash_time=maxf(0.0,flash_time-dt)
	toast_time=maxf(0.0,toast_time-dt)
	# Preserve sub-tick remainders only on uninterrupted A9 fire.
	modules9.late9=clampf(dt-wait_fire,0.,.034) if last_primary and wait_fire>0. else 0.
	wait_fire=maxf(0.0,wait_fire-dt)
	kick=move_toward(kick,0.0,dt*4.25)
	var buttons:=guard_menu62(not h.touch_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),not h.touch_enabled and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),h.pad_axis(JOY_AXIS_TRIGGER_RIGHT),h.pad_axis(JOY_AXIS_TRIGGER_LEFT))
	var primary:bool=bool(buttons&1) and not h.wheel
	saw.flight.tick(self,dt)
	if ended==0:kit50.tick(self,dt)
	saw.tick(self,dt,bool(buttons&2),alt)
	var mod:bool=bool(buttons&2) and not h.wheel and not saw.active and not saw.suppressed
	if saw.active or saw.suppressed:alt=false
	arsenal.tick(dt)
	var zoom: bool=mod and mod_ready() and modules9.key(1)=="" and not chaingun_selected and not arsenal.release_required and gear==1 and ended==0 and not bfg_selected and not ballista_selected
	modules9.scoped9=zoom
	h.eye.fov=lerpf(h.eye.fov,47.0 if zoom else (81.0 if moves.dash_time>0.0 else 75.0),minf(dt*12.0,1.0))
	if not test_mode and not h.wheel and ended==0 and not melee.active():
		var drive3:bool=h.get("field3")!=null and h.field3.boost=="overdrive"
		if drive3:h.field3.relics.begin_overdrive()
		arsenal.input_step(dt,primary,mod,fired,alt)
		if drive3:h.field3.relics.end_overdrive()
	elif ended!=0:arsenal.interrupt(true)
	fired=false
	alt=false
	last_primary=primary
	last_mod=mod
	tick_bombs(dt)
	tick_orbs(dt)
	tick_fx(dt)
	shot_fx.update_fx(dt)
	var speed: float=Vector2(h.player.velocity.x,h.player.velocity.z).length()
	arms.blade_progress=arsenal.cut/arsenal.BLADE_TIME if ballista_selected else 0.
	arms.update_pose(dt,pose_slot9(),speed,h.clock,zoom)
	if melee.active():arms.hide()
	if gear==2 and arsenal.heat>0 and not bfg_selected and not ballista_selected:
		arms.main.self_modulate=Color.WHITE.lerp(Color(1.6,.72,.44),arsenal.heat/21.)
	if ended==0 and h.arch.has_method("waiting"):
		var stage_wave:=wave+1 if gap>=0. else wave
		if stage_wave<=maxwaves and (gap>=0. or (wave==1 and h.arch.previous_gate<0)):
			if h.arch.waiting(stage_wave,h.player.position):
				score.hot=false
				h.arch.summon=true
				if gap>=0.:gap=maxf(.001,gap-dt)
				update_ui()
				return
			h.arch.previous_gate=stage_wave
			h.arch.summon=false
	if h.bench.active:
		if ended==0 and quiet==0. and field.freeze<=0.:
			score.hot=h.bench.live_count()>0
			h.bench.target_step(dt)
			arena55.tick(self,dt)
			tick_enemies(dt)
		update_ui()
		return
	if h.second.active:
		if ended==0:
			arena55.tick(self,dt)
			h.arch.roster.tick(dt)
			if quiet==0.:tick_enemies(dt)
		update_ui()
		return
	if ended==0 and quiet==0.0:
		if field.freeze<=0.:
			score.hot=true
			arena55.tick(self,dt)
			tick_enemies(dt)
		var present:=0
		for a in h.enemies:
			if a["alive"]: present+=1
		if ended<0:return
		if present==0 and gap<0.0:
			gap=1.1
			say(Lex.t("combat.04")%wave if wave<maxwaves else (Lex.t("combat.05") if h.stage_id==4 and not h.endless.enabled and not h.fixed.active and not field.bonus else Lex.t("combat.06")),1.25)
		if gap>=0.0:
			gap-=dt
			if gap<0.0:
				for bomb in sticky:bomb.mesh.queue_free()
				sticky.clear()
				if wave>=maxwaves:
					ended=1
					for o in orbs: o.mesh.queue_free()
					orbs.clear()
					if (h.endless.enabled or h.fixed.active) and h.stage_id==4:h.arch.unlock_station()
					if h.endless.enabled or h.fixed.active or h.stage_id!=4 or field.bonus:open_exit()
					else:say(Lex.t("combat.07"),4.)
				else:
					wave+=1
					for i in range(h.enemies.size()): spawn(i,wave)
					quiet=.72
					beep(Doom.ROSTER[h.enemies[0].key][5] if Doom.active else "snarl")
					say(("CYBERDEMON" if Doom.active else Lex.t("combat.08")) if h.enemies[0].key=="CYBR" else Lex.t("combat.09")%wave,1.36)
	update_ui()

func open_exit()->void:
	if h.door_open:return
	h.door_open=true
	beep("arrive")
	h.signal_exit()
	if h.endless.enabled:h.endless.signal46.unlock(self)

func fire(mod: bool) -> bool:
	if mod and (saw.active or modules9.key(current_slot())!="" or chaingun_selected):return false
	if h.story.on() and (not slot_unlocked(current_slot()) or (mod and not mod_ready())):return false
	if ended!=0 or moves.active() or bfg_time>=0.:return false
	if bfg_selected:return not mod and begin_bfg()
	if ballista_selected:return arsenal.blade() if mod and mod_ready() else (false if mod else arsenal.lance())
	if mod:
		if gear==0 and double_barrel:return arsenal.grapple()
		if gear==0 and arsenal.magazine<=0:return arsenal.warning(Lex.t("combat.10"))
		if gear==1 and arsenal.bolt>0.:return false
		if gear==2 and not arsenal.legacy[0]:return arsenal.blast()
		if gear==3 and not arsenal.legacy[1]:return arsenal.fire_salvo()
	if gear==3 and mod:
		for g in sticky:
			if g.get("rocket",false):
				g.remote=true
				g.fuse=0.
		return true
	if wait_fire>0.:return false
	var cost:int=([1,6,8,1][gear] if mod else 1)
	if gear==0 and double_barrel:cost=2
	if ammo[gear]<cost:
		wait_fire=.18
		say(Lex.t("combat.11"),1.3)
		return false
	ammo[gear]-=cost
	if h.get("field3")!=null:
		if h.field3.climbing:h.field3.drop()
		if gear==1:h.field3.use_surface(48.,"shot")
	if mod and gear==0:arsenal.use_sticky()
	if mod and gear==1:
		arsenal.bolt=arsenal.BOLT_TIME*(.67 if h.story.mastery(1)>0 else 1.)
		arsenal.counts[1]+=1
	if not mod and gear==2:arsenal.plasma()
	muzzle57.begin(self,current_slot(),mod)
	h.pulse_muzzle(gear,mod,muzzle57.at)
	wait_fire=[[.47,.38],[.132,.49],[.092,.68],[.79,.79]][gear][int(mod)]
	if Doom.active and gear==0 and not double_barrel:
		next_fx=4
		reload_fx=.001
	if double_barrel and gear==0:
		wait_fire=.635 if h.story.tune(4)>0 else .84
		next_fx=0
		reload_fx=.001
	if not mod and gear in [1,2] and h.story.tune(current_slot())>0:wait_fire*=.81
	if chaingun_selected:wait_fire=modules9.pace9(7,.050 if h.story.tune(7)>0 else .060)
	kick=1.0 if gear==0 else (.83 if mod else .42)
	flash_time=.072 if gear==0 or mod else .055
	if chaingun_selected:kick=.28
	var origin: Vector3=h.eye.global_position
	var b: Basis=h.eye.global_transform.basis
	var forward: Vector3=-b.z.normalized()
	if (h.second.active or (h.bench.active and not h.bench.targets.is_empty())) and gear!=3 and not (gear==0 and mod):
		var end:Vector3=cast_segment(origin,origin+forward*(20. if gear==0 else 48.)).point
		var strength:=45 if gear==0 or mod else 16
		if h.second.active:h.arch.shot(origin,end,strength)
		else:
			for target60 in h.bench.targets:target60.shot(origin,end,strength)
	if gear==3:
		var p:=origin+forward*.001
		sticky.append({"pos":p,"v":forward*(32. if h.story.tune(3)>0 else 25.),"fuse":3.2 if h.second.active and h.second.number==30 else 1.8,"mesh":shot_fx.sprite("fireball",p,.024),"attached":-1,"offset":Vector3.ZERO,"rocket":true})
		muzzle57.attach(self,sticky.back())
		beep("rocket")
	elif gear==2:
		var touch:=cast_segment(origin,origin+forward*48.)
		detonate(touch.barrel)
		var pos:Vector3=touch.point
		var ix:int=touch.who
		muzzle57.tracer(self,pos,Color("47ffff"),.049 if mod else .022)
		if touch.wall and ix<0:splatter53.burst(splatter53.ENERGY,pos,-forward,6)
		if Doom.active:shot_fx.anim("PLSE","ABCDE",pos-forward*.14,.021,.22)
		else:shot_fx.impact(pos,forward,ix<0,mod)
		if ix>=0:
			direct_hit(touch,72 if mod else (21 if h.story.tune(2)==2 and h.enemies[ix].fire>0. else 13),"plasma")
			if mod:
				var used:=[ix]
				for n in range(3):
					var closest:float=9.4 if h.story.mastery(6)>0 else 6.8
					var k:=-1
					for e in h.enemies:
						if not e.alive or e.id in used: continue
						var v:Vector3=e.node.position+Vector3.UP-pos
						if v.length()<closest and not cast_segment(pos,pos+v,false).wall:
							k=e.id
							closest=v.length()
					if k<0: break
					var target:Vector3=h.enemies[k].node.position+Vector3.UP
					trace(pos,target,Color("a7ffff"),.093)
					if h.story.mastery(6)==2:
						h.enemies[k].wind=0.
						falter53.apply(h.enemies[k],.17)
						h.enemies[k].attack_delay=maxf(.67,h.enemies[k].attack_delay)
					damage(k,58-n*9,"plasma",target)
					used.append(k)
					pos=target
		beep("pulse" if mod else "arc")
	elif gear==0 and mod:
		var p:=origin+forward*.001
		sticky.append({"bomb":true,"pos":p,"v":forward*23.0,"fuse":1.65,"mesh":shot_fx.sprite("sticky",p,.014),"attached":-1,"offset":Vector3.ZERO})
		muzzle57.attach(self,sticky.back())
		beep("sticky")
	elif gear==0:
		var marked:=false
		for j in range(20 if double_barrel else SPREAD.size()):
			var offset:Vector2=SPREAD[j] if j<7 else Vector2(cos(j*2.4)*.123,sin(j*2.4)*.079)*(.62+.38*(j%3)*.5)
			if not double_barrel and h.story.tune(0)>0:offset*=.72
			var r:Vector3=(forward+b.x*offset.x+b.y*offset.y).normalized()
			var touch:=cast_segment(origin,origin+r*20.0)
			if j==0 or (double_barrel and j==1):
				muzzle57.tracer(self,touch.point,Color("f7ad5b"),.009,(2*j-1) if double_barrel else 0)
			detonate(touch.barrel)
			if touch["who"]>=0:
				var foe:Dictionary=h.enemies[touch.who]
				if double_barrel and not marked and foe.fire>0. and h.story.tune(4)==2:loot58.reward(self,foe,1,8)
				marked=true
				var pellet:=maxi(5,16-int(float(touch["travel"])*.50))
				if not double_barrel and foe.frozen>0. and h.story.tune(0)==2:pellet=roundi(pellet*1.6)
				direct_hit(touch,pellet,"double" if double_barrel else "buck")
			if j in [0,3,6] and (touch["who"]>=0 or touch["wall"]):
				shot_fx.impact(touch["point"],r,touch["who"]<0,true)
		if marked: hit_time=.17
		beep("DSHTGN" if double_barrel else "shot")
	else:
		var touch:=cast_segment(origin,origin+forward*48.0)
		detonate(touch.barrel)
		if touch.who>=0:
			var e:Dictionary=h.enemies[touch.who]
			var weak:=head_zone(e,touch)
			var starting_hp:int=e.hp
			if chaingun_selected:
				direct_hit(touch,(14 if weak else 10)+(1 if h.story.tune(7)==2 else 0),"lead")
			else:direct_hit(touch,(112 if weak else (85 if touch.module else 74)) if mod else (24 if weak else 17),"bolt" if mod else "lead")
			modules9.register9(e,starting_hp,weak,mod)
			if mod and not e.alive and e.key in ["POSS","SPOS","TROO","CPOS"]:
				var piercing:=cast_segment(touch.point+forward*.07,origin+forward*48.)
				if piercing.who>=0:direct_hit(piercing,69,"bolt")
			if not mod and not chaingun_selected and weak and h.story.tune(1)==2:ammo[1]+=1
			if mod and weak:beep("strike")
		muzzle57.tracer(self,touch.point,Color("fff0b0" if mod else ("ff995b" if chaingun_selected else "ffc966")),.025 if mod else .009)
		if touch["who"]>=0 or touch["wall"]:
			shot_fx.impact(touch["point"],forward,touch["who"]<0,mod)
		beep("precision" if mod else ("PISTOL" if chaingun_selected else "cannon"))
	update_ui()
	return true

static func hit_radius(e:Dictionary)->float:
	return (1.03 if e.key=="SPID" else (.72 if e.key=="CYMA" else .56))*float(e.size)

static func neck_height(e:Dictionary)->float:
	return 1.52 if e.key=="DRON" else (1.43 if e.key=="CANT" else 1.34)

static func head_radius(e:Dictionary)->float:
	return .29 if e.key in ["DRON","CANT"] else .36

func cast_segment(a: Vector3,b: Vector3, actors: bool=true) -> Dictionary:
	var physics: PhysicsDirectSpaceState3D=h.get_world_3d().direct_space_state
	var query:=PhysicsRayQueryParameters3D.create(a,b,1,[h.player.get_rid()])
	var wall:=physics.intersect_ray(query)
	var d:=b-a
	var extent:=d.length()
	var dir:=d.normalized()
	var pos: Vector3=b
	var clip:=extent
	if not wall.is_empty():
		pos=wall["position"]
		clip=a.distance_to(pos)
	var who: int=-1
	var module:=0
	if actors:
		for i in range(h.enemies.size()):
			var e: Dictionary=h.enemies[i]
			if not e["alive"]: continue
			var target: Vector3=e["node"].position+Vector3(0,.96,0)*float(e.size)
			var m:=target-a
			var t:=dir.dot(m)
			if e.key in ["DRON","CANT"]:
				var plane:=Vector3(m.x,0.,m.z).normalized()
				if absf(dir.dot(plane))>.1:t=m.dot(plane)/dir.dot(plane)
			elif h.parts.applicable(e.key):
				var normal:=Vector3(sin(e.heading),0.,cos(e.heading))
				if absf(dir.dot(normal))>.18:t=m.dot(normal)/dir.dot(normal)
			if t<0.0 or t>clip: continue
			var diff:=absf((a+dir*t).y-target.y)
			var foot_delta: Vector3=(a+dir*t)-target
			var part:int=h.parts.hit(e,a+dir*t)
			if part!=0 or (diff<=.94*float(e.size) and Vector2(foot_delta.x,foot_delta.z).length()<=hit_radius(e)):
				module=part
				clip=t
				pos=a+dir*t
				who=i
	var barrel:Sprite3D
	if actors and Doom.active:
		for drum:Sprite3D in h.arch.drums:
			if not drum.visible:continue
			var t:=dir.dot(drum.global_position-a)
			if t<0. or t>clip:continue
			var m:Vector3=a+dir*t-drum.global_position
			if absf(m.y)>.54 or Vector2(m.x,m.z).length()>.36:continue
			who=-1
			clip=t
			pos=a+dir*t
			barrel=drum
	return {"module":module if who>=0 else 0,"point":pos,"who":who,"travel":clip,"wall":not wall.is_empty() or barrel!=null,"barrel":barrel}

func detonate(drum:Sprite3D)->void:
	if drum==null or not drum.visible:return
	drum.hide()
	var p:=drum.global_position
	splatter53.burst(splatter53.METAL,p,Vector3.UP,11,1.3)
	splatter53.burst(splatter53.FIRE,p,Vector3.UP,15,1.37)
	splatter53.burst(splatter53.ASH,p,Vector3.UP,7)
	shot_fx.anim("BEXP","ABCDE",p+Vector3.UP*.12,.047,.39)
	beep("BAREXP")
	for e in h.enemies:
		if not e.alive:continue
		var b:Vector3=e.node.position+Vector3.UP*e.size
		var d:=p.distance_to(b)
		if d<4.7 and not cast_segment(p,b,false).wall:damage(e.id,roundi(208.-36.*d),"barrel",exposure(e,p),0,b-p)
	if p.distance_to(h.player.position)<3.15 and not cast_segment(p,h.eye.global_position,false).wall:injury(15,p)
	for barrel:Sprite3D in h.arch.drums:
		if barrel.visible and p.distance_to(barrel.global_position)<3.35 and not cast_segment(p,barrel.global_position,false).wall:detonate(barrel)


func head_zone(e:Dictionary,touch:Dictionary)->bool:
	if touch.get("module",0)!=0 or not touch.point.is_finite():return false
	var local:Vector3=(touch.point-e.node.position)/float(e.size)
	var radius:=head_radius(e)
	var neck:=neck_height(e)
	return local.y>=neck and local.y<=1.93 and Vector2(local.x,local.z).length()<=radius

func direct_hit(touch:Dictionary,amount:int,source:String="lead")->void:
	var e:Dictionary=h.enemies[touch.who]
	if not e.alive:return
	if rules6!=null and amount>0:rules6.direct(self,e,source)
	if Pursuit.rear(e,h.eye.global_position):
		amount=roundi(amount*(2.35 if e.weak50>0. else 1.72))
		if e.pain<=0.:beep("fx50_steel")
	var bit:int=touch.module
	var precise:=source in ["bolt","ballista"]
	if precise and head_zone(e,touch):
		if e.key=="DRON" or (e.key=="CANT" and encounters.band.open_veil(e)):
			# One lethal direct hit. No shared path from splash, burn or shrapnel.
			e.hollow=true
			damage(e.id,e.hp,"crown",touch.point)
			if not e.alive:
				shot_fx.anim("APBX","ABCDE",touch.point,.057,.27)
				moves.pieces.blood(touch.point,Vector3.UP,"red",14,1.1)
				beep("BAREXP")
				for j in 3:loot58.scatter(self,touch.point+Vector3.RIGHT*(j-1)*.14,2,1)
			return
		elif source=="ballista":amount=roundi(amount*1.3)
	if e.key=="IRON" and bit!=0:
		if precise and e.wind>0. and e.spell=="hammer" and e.plate>0:e.hardpoints[0]=0
		else:bit=0
	if duel56.blocked(e):bit=0
	if bit==0 or (e.loss&bit)!=0:
		damage(touch.who,amount,source,touch.point)
		return
	e.hardpoints[bit-1]-=amount*(2 if source=="bolt" and h.story.mastery(1)==2 else 1)
	if e.hardpoints[bit-1]<=0:
		e.loss|=bit
		if h.get("field3")!=null:h.field3.relics.recharge()
		h.flash_world.pulse(touch.point,-h.eye.global_basis.z,Color("ffc26d"),9.,.083)
		splatter53.burst(splatter53.SPARK,touch.point,h.eye.global_basis.z,13,1.3,"",true)
		splatter53.burst(splatter53.METAL,touch.point,Vector3.UP,11,1.22,"",true)
		falter53.interrupt(e)
		e.wind=0.
		e.firing=0.
		e.attack_delay=.5
		beep("BAREXP")
		shot_fx.anim("MISL","BCD",touch.point,.021,.19)
		moves.pieces.blood(touch.point,Vector3.UP,"red",8,.9)
		if e.key in h.parts.COMP:
			encounters.band.broken(e)
		elif e.key=="SPID":
			e.volley=0
			say(Lex.t("combat.12"),.9)
		elif e.key in ["BSPI","CYBR"]:
			say(Lex.t("combat.13") if e.key=="BSPI" else Lex.t("combat.14"),1.05)
			if e.key=="CYBR":field.shock(e.node.position)
		else:say((Lex.t("part.SKEL" if e.key=="SKEL" else "part.FATT"))+"   /   "+(Lex.t("combat.15") if bit==1 else Lex.t("combat.16"))+Lex.t("combat.17"),.76)
	# Body and gun have separate budgets. Two clean precision hits disarm
	# even the Revenant while leaving enough HP for its second behaviour.
	if e.key=="HUNT" and not e.loss:
		splatter53.contact(e,touch.point,source,amount,true)
		e.wounds.strike(e,h.eye.global_position,touch.point,source,maxi(1,amount/2),bit)
		hit_time=.14
		return
	damage(touch.who,maxi(1,roundi(amount*.54)),source,touch.point,bit)

func damage(index: int, amount: int, source:String="lead",point:Vector3=Vector3.INF,module:=0,spray53:=Vector3.ZERO) -> void:
	var e: Dictionary=h.enemies[index]
	if not e["alive"]: return
	if duel56.blocked(e):
		if not counter56.warned:
			counter56.warned=true
			say(Lex.t("slip56.ward") if rules6==null else rules6.tr6("Bei grünen Augen schießen","Shoot when the eyes flash green"),2.9)
		if e.guard41<=0. and point.is_finite():
			splatter53.burst(splatter53.METAL,point,h.eye.global_position-point,4,.72)
			beep("fx50_steel")
		e.guard41=.22
		return
	if h.get("field3")!=null and e.key!="WARD" and amount>0 and amount<900:
		if h.field3.boost=="onslaught" and source not in ["burn","pin50","crush","barrel"]:amount*=4
		if h.field3.boost=="berserk" and source in ["melee","punch"] and not e.get("elite",false):amount=maxi(amount,e.hp)
	# Shock enhances subsequent attacks, never an execution marker, DOT or map hazard.
	if e.get("volt61",0.)>0. and amount>0 and amount<900 and source not in ["burn","pin50","crush","barrel","rune50"]:
		amount=roundi(amount*kit50.runes.VOLT_BONUS)
	if source not in ["punch","burn","pin50"] and e.generation==melee.link_generation:melee.unlink55()
	hit_time=.14
	var surface53:bool=e.get("plate",0)>0 or module!=0
	if e.get("elite",false) or e.key=="CANT":
		var old_plate:int=e.plate
		amount=encounters.intercept(e,amount,source)
		if old_plate>e.plate and Doom.active and e.has("wounds"):
			if e.plate==0:e.wounds.plate_lost52()
			elif source=="punch" and e.has("hit52"):e.wounds.record52(e,h.eye.global_position,point,true)
			if source=="punch" and amount<=0:
				e.pain=.13
				if e.plate==0 and e.has("hit52"):e.wounds.record52(e,h.eye.global_position,point,false)
		if e.key=="VILE" and e.wind>0. and (amount>=80 or source=="punch"):
			e.wind=0.
			falter53.apply(e,.24)
			e.attack_delay=.89
			e.sequence=maxi(0,e.sequence-1)
	if amount<9000 and not (moves.active() and moves.inflicted and moves.target==index):
		splatter53.contact(e,point,source,amount,surface53 or amount<=0,spray53)
	if amount<=0:return
	var armor_only:bool=e.get("plate",0)>0 and e.key in ["IRON","CYMA","REGN","HUNT"] and module==0
	if source!="pin50" and Doom.active and not armor_only and amount>0 and amount<9000 and e.has("wounds") and not (moves.active() and moves.inflicted and moves.target==index):
		e.wounds.strike(e,h.eye.global_position,point,source,amount,module)
	e["hp"]-=amount
	if e.kind==4 and e.hp<=0 and amount<900 and e.stagger07<=0.:
		e.hp=1
	if e.key!="SKUL" and 0<int(e.hp) and int(e.hp)<=maxi(24,roundi(e.total*.34 if e.kind!=4 else e.total*.085)):
		falter53.interrupt(e)
		e["stagger07"]=minf(e.exposed,2.75) if e.key=="WARD" else 2.75
	e["pain"]=.16
	if e["hp"]<=0:
		if amount<9000 and not moves.active() and point.is_finite():
			splatter53.burst(splatter53.ICE if e.frozen>0. else splatter53.BLOOD,point,Vector3.UP+spray53.normalized(),12+mini(23,amount/9),1.37,splatter53.blood(e),true)
		if e.pinned50:saw.flight.recall(self)
		e["alive"]=false
		if not arsenal.hook.is_empty() and arsenal.hook.generation==e.generation:arsenal.detach()
		if e.key=="PAIN" and amount<9000 and e.frozen<=0. and not moves.active():encounters.band.birth(e)
		e.remains=e.key in encounters.FODDER and e.frozen<=0. and not e.returned and not (moves.active() and moves.target==index)
		kills+=1
		if e.frozen>0.:gear_fx.scatter(e.node.position+Vector3.UP*float(e.size),true,11,4.7)
		var executed:bool=moves.active() and moves.inflicted and moves.target==index
		if executed and h.get("field3")!=null:h.field3.relics.recharge()
		var instant:bool=executed or source in ["punch","melee"]
		brink59.death(self,e,source,executed)
		if e.fire>0.:loot58.reward(self,e,1,16,instant)
		elif rules6!=null and source=="crown":loot58.reward(self,e,0,12)
		# A charged hit owns its own pack. Keep the heavy's regular backpack
		# for a standard Glory Kill, but never mint a second melee award.
		if rules6==null and e.kind==3 and not e.paid57 and source not in ["punch","melee"]:loot58.reward(self,e,2,1,executed)
		if moves.active() and moves.inflicted and moves.target==index:
			if not moves.embers:finish_remains49(e,amount)
		elif Doom.active:
			if (moves.active() and e.frozen<=0.) or not regular.split(e,source):fallen(e,amount)
			else:
				beep("SLOP" if source in ["double","rocket","bfg"] else Doom.ROSTER[e.key][6])
				if e.kind==4:
					invuln=1.2
					beep("boom")
		else:burst(e)
		e["node"].hide()
		hit_time=.26
		var spr: Sprite3D=e["sprite"]
		if not moves.active():shot_fx.impact(e["node"].position+Vector3.UP*.86,Vector3.FORWARD,false,true)
		spr.modulate=Color.WHITE

# Older QA scripts call this alias. It obeys normal equipment, reach and cooldown rules.
func try_melee(only:int=-1)->bool:
	if ended!=0 or moves.active() or melee.active() or not kit50.usable():return false
	if melee.execute54(self,only):return true
	var t:Dictionary=arsenal.target(melee.REACH,.70)
	if t.is_empty() or (only>=0 and t.unit.id!=only):return false
	melee.begin(self,t)
	return melee.active()

func finish_reward(extra:=0,at:=Vector3.INF) -> void:
	if rules6!=null:
		rules6.glory(self,at)
		return
	invuln=.48
	finishes+=1
	if moves.plan.get("weapon54",0)==4:saws+=1
	kit50.reward57(self,.5)
	# Only committed kills count, never skipped or replaced candidates.
	var old_hp:=hp
	var old_ammo:=Vector2i(ammo[0],ammo[1])
	var rounds:=Vector4i(GLORY_AMMO.x+extra/3,GLORY_AMMO.y+extra,6+extra,1)
	var actual:=0
	var emitted:=0
	for i in 4:
		if i!=0 and not slot_unlocked(i) and not (i==1 and slot_unlocked(7)) and not (i==2 and slot_unlocked(6)):continue
		var gain:=clampi(h.story.cap(i)-ammo[i],0,rounds[i])
		emitted+=rounds[i]
		actual+=gain
		ammo[i]+=gain
	var earned:=Vector2i(ammo[0],ammo[1])-old_ammo
	hit_time=.28
	brink59.payout(self,at,25+extra*3,true)
	loot58.stream(self,at,2,emitted,actual)
	var tag:String=moves.plan.get("title","")
	say(Lex.t("combat.21") % [tag,hp-old_hp,earned.x,earned.y],1.8)
	beep("glory")

func tick_enemies(dt: float) -> void:
	if counter56.live:counter56.contacts(self)
	director53.plan(self,dt)
	for a in h.enemies:
		if not a["alive"]: continue
		if a.key=="WARD":
			duel56.tick(a,dt)
			if a.exposed>0.:a.pain=maxf(0.,a.pain-dt)
		if a.key=="CANT" and a.veil53>0.:a.veil53=maxf(0.,a.veil53-dt)
		if a.get("reaction_time52",0.)>0.:a.reaction_time52=maxf(0.,a.reaction_time52-dt)
		if a.get("volt61",0.)>0.:a.volt61=maxf(0.,a.volt61-dt)
		if a.get("shock52",0.)>0.:a.shock52=maxf(0.,a.shock52-dt)
		if a.get("rush",0.)>0. or a.get("commit50",0.)>0.:
			if a.frozen>0. or a.stun48>0. or a.pinned50 or a.stagger07>0. or a.gulp>0.:Pursuit.interrupt(a)
		if a.heat_lock>0.:a.heat_lock=maxf(0.,a.heat_lock-dt)
		if a.gulp>0.:continue
		if a.frozen>0.:
			a.frozen=maxf(0.,a.frozen-dt)
			if a.frozen==0.:gear_fx.scatter(a.node.position+Vector3.UP*float(a.size),true,5,1.6)
			continue
		if a.fire>0.:
			a.fire=maxf(0.,a.fire-dt)
			if int(a.fire*8.)!=int((a.fire+dt)*8.):
				damage(a.id,2,"burn",a.node.position+Vector3.UP*a.size*.89)
				if not a.alive:continue
		if a.kind==4 and not h.endless.enabled and not h.fixed.active and not h.second.active and not h.bench.active:
			var phase:=2 if a.hp<a.total*.333 else (1 if a.hp<a.total*.67 else 0)
			if phase>boss_phase:
				boss_phase=phase
				beep("snarl")
				say((Lex.t("combat.22") if Doom.active else Lex.t("combat.23"))%(phase+1),1.4)
				drop(Vector3(-2,0,2),2,1)
				drop(Vector3(2,0,-6),0,24)
				for ix in [3,4]:
					if not h.enemies[ix].alive:
						spawn(ix,2)
						h.enemies[ix].node.position=Vector3(-3. if ix==3 else 3.,.02,-8.7)
		if a.pinned50:continue
		if falter53.tick(self,a,dt):continue
		var stagger:=float(a.get("stagger07",0.0))
		if stagger>0.0:
			a["stagger07"]=maxf(stagger-dt,0.0)
			continue
		if a.key=="WARD" and a.exposed>0.:continue
		var body: Node3D=a["node"]
		var origin310:=body.position
		var target: Vector3=h.player.position
		var vec:=target-body.position
		var flat:=Vector3(vec.x,0,vec.z)
		var distance:=flat.length()
		var pace:float=a.tempo50[6]
		var delta: Vector3=flat.normalized()
		a["attack_delay"]=float(a["attack_delay"])-dt/pace
		a.firing=maxf(0.,a.firing-dt)
		a["pain"]=maxf(0.0,float(a["pain"])-dt)
		if a.press53:
			if a.wind<=0. or director53.phase_change(a):
				falter53.interrupt(a)
			else:
				director53.swing(self,a,dt)
				continue
		if a.queue53 and a.id==director53.decision:
			director53.start(self,a,delta)
			continue
		if a.key in ["SARG","BOS2"] and Pursuit.charge(self,a,delta,distance,vec.y,dt):continue
		a["heading"]=atan2(delta.x,delta.z)
		const Terrain=preload("res://terrain41.gd")
		if Terrain.air(a) and a.dive<=0. and a.wind<=0.:
			body.position.y=move_toward(body.position.y,director53.altitude(self,a,distance),dt*4.2)
		var velocity:=Vector3.ZERO
		if a.dive<=0. and a.wind<=0. and a.get("volley",0)<=0 and a.jet<=0.:
			velocity=director53.move(self,a,dt,delta,distance,vec.y)
		if velocity.length_squared()>.0001:
			var from:=body.position+Vector3.UP*.57
			var speed50:=velocity.length()
			var wish:=velocity/speed50
			if distance<.9 and (a.approach==null or absf(vec.y)<=2.02):wish=-delta
			elif h.arch.has_method("path_heading") and a.evade<=0.:wish=h.arch.path_heading(body.position,target,wish)
			for other in h.enemies:
				if not other["alive"] or other["id"]==a["id"]: continue
				if not h.crowd.overlap(a,other.node.position.y,other.node.position.y+h.crowd.height(other)):continue
				var separation:Vector3=h.crowd.flat(body.position-other.node.position)
				var spacing:=separation.length()
				var space:float=h.crowd.radius(a)+h.crowd.radius(other)+.38
				if spacing<space and spacing>.02:
					var away:=separation/spacing
					wish+=(away+away.cross(Vector3.UP)*.38)*(space-spacing)*.94
			wish=wish.normalized()
			var z:=cast_segment(from,from+wish*.75,false)
			if float(z["travel"])>.54:
				body.position+=wish*dt*speed50
				a.gait+=dt*clampf(4.1+speed50*1.22,5.1,14.4)
			else:
				var turn:=Vector3(-wish.z,0,wish.x)*float(a.side50)
				if int(a["id"])%2==1:turn=-turn
				var side:=cast_segment(from,from+turn*.75,false)
				if float(side["travel"])>.54:
					body.position+=turn*dt*1.58
					a["gait"]=float(a["gait"])+dt*6.0
				else:a.side50=-a.side50
		body.position=Terrain.fit(h,a,origin310,body.position,dt)
		if velocity.length_squared()>.01 and body.position.distance_squared_to(origin310)<.000001:
			a.flank50+=dt
			if a.flank50>.32:
				a.side50=-a.side50
				a.flank50=0.
				a.blocked+=.27
		else:a.flank50=0.
		if h.second.active:h.arch.roster.cross(a,origin310,body)
		h.crowd.player_contact(h,a,target,false,dt)
		if h.arch.has_method("keep_in_arena"):
			body.position=h.arch.keep_in_arena(origin310,body.position,a.spawn)
		if h.stage_id==4 and not h.arch.has_method("reached"):body.position.z=maxf(-12.2,body.position.z)
		var muzzle:=body.position+Vector3.UP*(1.71 if a.key=="DRON" else 1.12)*float(a.size)
		if a.wind>0.:saw.warn(self,a,distance,dt)
		# The winner has already started. Waiting actors still move. No
		# competing close cast can be selected by the legacy dispatcher.
		if a.queue53 or a.ranged53:continue
		if a.attack_delay<=0. and a.wind<=0. and a.sight53 and distance<40. and a.jet<=0. and a.volley<=0 and a.dive<=0.:
			director53.ranged_gap=.093 if director53.close_count==0 else .144
		if a.special40:
			encounters.band.tick(a,muzzle,distance,dt)
			continue
		if a.get("elite",false):
			encounters.tick(a,muzzle,distance,dt)
			continue
		if a.wind>0.:
			a.wind-=dt
			if a.wind<=0.:
				var v:Vector3=(a.aim-muzzle).normalized()
				var count:=1
				if a.kind==4: count=5+Pursuit.phase(a)*2
				if a.kind==2: count=3
				a.firing=.155
				if Doom.active:
					doom_attack(a,muzzle,v,distance)
				elif a.close48 and a.kind==3 and distance<2.6 and absf(vec.y)<1.9 and not cast_segment(muzzle,h.eye.global_position,false).wall:
					saw.melee(self,a,21,muzzle)
				elif not a.close48:
					var speed:float=[7.8,12.4,8.1,6.8,8.8+Pursuit.phase(a)][a.kind]
					var color:Color=[Color("ff8741"),Color("43eaff"),Color("e87dff"),Color("ffbf51"),Color("ff4822")][a.kind]
					for n in range(count):
						var dir:=v.rotated(Vector3.UP,(n-(count-1)*.5)*.167)
						saw.launch(self,a,{"mesh":shot_fx.sprite("fireball",muzzle,.021 if a.kind>=3 else .016,color),"v":dir*speed,"time":3.4,"damage":[12,9,8,15,12][a.kind]},count)
				a.attack_delay=float([1.54,1.61,1.92,1.36,1.08-Pursuit.phase(a)*.21][a.kind])*float([1.24,1.,.78][h.difficulty])
				if a.loss and a.key=="CYBR":a.attack_delay=1.78-Pursuit.phase(a)*.21
				if a.loss and a.key=="BSPI":a.attack_delay=1.42
		elif distance<32.0 and float(a.attack_delay)<=0.0 and Pursuit.Approach.ranged(a,vec.y):
			var line:=cast_segment(muzzle,h.eye.global_position,false)
			if not line.wall and Pursuit.Approach.port(self,a,muzzle,h.player.position+Vector3.UP*1.09):
				a.aim=h.player.position+Vector3.UP*1.09
				if a.kind in [1,4]:a.aim+=Vector3(h.player.velocity.x,0,h.player.velocity.z)*(.43 if h.difficulty==2 else .26)
				if h.second.active and h.arch.hidden>0. and distance>3.1:
					a.aim+=Vector3(-delta.z,0.,delta.x).normalized()*minf(distance*.23,4.2)*sin(2.31*h.clock+a.id*5.13)
				saw.Pattern.windup(a)
				# This was a shot at commit time. Never turn it into a
				# contact when the player rushes in on its last frames.
				a.lock48=true
				a.wind=.49 if a.kind>=3 else .34
				if a.loss==3 and absf(vec.y)<1.9 and distance>2.65:a.wind=0.
				if not Doom.active:shot_fx.transient(shot_fx.sprite("ember",muzzle,.028),a.wind,Vector3.ZERO,2.7)
				a.blocked=0.
			else:
				a.attack_delay=.28
				a.blocked+=.28
				if a.blocked>4.2:
					a.side50=-a.side50
					a.blocked=1.45

func tick_bombs(dt: float) -> void:
	for j in range(sticky.size()-1,-1,-1):
		var g: Dictionary=sticky[j]
		var mesh: Node3D=g["mesh"]
		g["fuse"]-=dt
		var p: Vector3=g["pos"]
		var i: int=g["attached"]
		if i>=0:
			if h.enemies[i]["alive"]:
				p=h.enemies[i]["node"].position+g["offset"]
		elif i==-1:
			if g.has("seek"):arsenal.home(g,dt)
			var v: Vector3=g["v"]
			if not g.get("rocket",false) and not g.get("bfg",false): v.y-=dt*5.2
			var step_to:=p+v*dt
			var hit:=cast_segment(p,step_to)
			detonate(hit.barrel)
			p=hit["point"]
			g["v"]=v
			if g.get("bfg",false):
				if hit.wall or hit.who>=0:
					p-=v.normalized()*.06
					g.fuse=0.
				mesh.texture=Doom.gfx("BFS1A0" if int(h.clock*22.)%2==0 else "BFS1B0")
			if g.get("rocket",false):
				if hit.wall or hit.who>=0:
					p-=v.normalized()*.06
					g.fuse=0.
			if g.get("ice",false) and (hit.wall or hit.who>=0):
				p-=v.normalized()*.06
				g.fuse=0.
			if g.get("bomb",false) and (hit.who>=0 or hit.wall):
				g.fuse=.65
				g.bonus=bool(hit.module)
				arsenal.attached_count+=1
			if hit["who"]>=0:
				if Doom.active:gulp_fx.catch_bomb(h.enemies[hit.who],g,p,v)
				if hit.module and not g.get("ice",false) and not g.get("bfg",false):direct_hit(hit,64,"rocket" if g.get("rocket",false) else "bomb")
				g["attached"]=hit["who"]
				g["offset"]=p-h.enemies[hit["who"]]["node"].position
			elif hit["wall"]:
				g["attached"]=-2
		if g.has("swallow"):
			var eater:Dictionary=h.enemies[g.attached]
			if not eater.alive or eater.generation!=g.swallow:
				mesh.queue_free()
				sticky.remove_at(j)
				continue
			eater.gulp=maxf(0.,g.fuse)
			if g.fuse<=gulp_fx.DURATION*3./7. and not g.has("gulp_sound"):
				g.gulp_sound=true
				beep("gulp")
		g["pos"]=p
		var draw_at:Vector3=muzzle57.visible_pos(self,g,p)
		if g.get("rocket",false) and i==-1 and g.fuse>0.:
			shot_fx.transient(shot_fx.sprite("dust",draw_at,.01),.2,Vector3.UP*.15,1.)
		if g.has("exit57") and g.fuse>0.:
			var trail:=Color("8affce" if g.get("bfg",false) else "ff924a")
			var from:Vector3=mesh.position
			if from.distance_squared_to(draw_at)>.001:trace(from,cast_segment(from,draw_at,false).point,trail,.018)
		mesh.position=draw_at
		if g.get("frag",false) or g.get("ice",false):
			var pulse:=.5+.5*cos(g.fuse*34.)
			mesh.modulate=Color.WHITE*(1.+.45*pulse)
			mesh.modulate.a=1.
			mesh.pixel_size=.018+.002*pulse
		if g["fuse"]<=0.0:
			if g.get("frag",false) and not g.has("swallow"):gear_fx.burst(p,false)
			if g.get("bomb",false):arsenal.detonations+=1
			if g.has("swallow"):
				var mouth:Dictionary=h.enemies[g.attached]
				mouth.hp=mini(mouth.hp,18)
				falter53.interrupt(mouth)
				mouth.stagger07=2.75
				mouth.wind=0.
				beep("boom")
				shot_fx.anim("MISL","BCD",p,.014,.17)
			elif g.get("bfg",false):bfg_burst(p,int(g.attached))
			elif g.get("ice",false):ice_burst(p)
			else:blast(p,int(g["attached"]),g.get("rocket",false) or g.get("frag",false) or g.get("bonus",false),"rocket" if g.get("rocket",false) else "bomb",g.get("frag",false),g.get("remote",false))
			mesh.queue_free()
			sticky.remove_at(j)

const HEAVY_RADIUS:=4.45
func exposure(e:Dictionary,origin:Vector3)->Vector3:
	# Facing side of the blast, with a larger vertical than lateral extent.
	var center:Vector3=e.node.position+Vector3.UP*e.size*.96
	return center+(origin-center).normalized()*Vector3(.44,.77,.44)*float(e.size)

func blast(p: Vector3,direct: int,heavy:bool=false,source:String="bomb",frag:bool=false,remote:bool=false) -> void:
	shot_fx.explosion(p)
	if p.distance_squared_to(h.eye.global_position)<324.:
		h.flash_world.pulse(p,Vector3.DOWN,Color("ff942f"),24. if heavy else 14.,.13)
		splatter53.wave54(p,Vector3.UP,Color("ff872e"),3.65 if heavy else 2.71)
		splatter53.burst(splatter53.EMBER,p,Vector3.UP,18,1.6)
		if heavy and splatter53.preset()==0:
			splatter53.burst(splatter53.METAL,p,Vector3.UP,7,1.5)
			splatter53.impact.wave(p+Vector3.UP*.38,h.eye.global_position-p,Color("ffc158"),1.93)
	splatter53.burst(splatter53.FIRE,p,Vector3.UP,14 if heavy else 8,1.31)
	splatter53.burst(splatter53.ASH,p,Vector3.UP,8)
	if h.second.active:h.arch.roster.explode(p,source)
	elif h.bench.active:
		for target60 in h.bench.targets:target60.explode(p,source)
	# Only the player's launcher uses this source, including guided and
	# remotely detonated rounds. Hostile missiles are resolved in tick_orbs.
	if source=="rocket":
		var centre:Vector3=h.player.global_position+Vector3.UP*.87
		var distance:=centre.distance_to(p)
		if distance<HEAVY_RADIUS and not is_equal_approx(distance,HEAVY_RADIUS):
			if distance<.001 or not cast_segment(p,centre,false).wall:
				injury(ceili(32.*pow(1.-distance/HEAVY_RADIUS,1.2)),p)
	for drum:Sprite3D in h.arch.drums:
		if drum.visible and p.distance_to(drum.global_position)<3.4 and not cast_segment(p,drum.global_position,false).wall:detonate(drum)
	beep("boom")
	for j in range(h.enemies.size()):
		var e: Dictionary=h.enemies[j]
		if not e["alive"]: continue
		var t: Vector3=e["node"].position+Vector3.UP*.86
		var d:=p.distance_to(t)
		var tier:int=h.story.rank("g") if frag else 0
		var radius:float=(HEAVY_RADIUS if heavy else 2.75)+(1.25 if tier==3 else 0.)
		if source=="rocket":
			if h.story.tune(3)==2:radius+=.85
			if remote and h.story.mastery(7)>0:radius+=1.2
		elif not frag and h.story.mastery(0)>=2:radius+=1.05
		if j==direct or (d<=radius and float(cast_segment(p,t,false)["travel"])>=d-.06):
			if remote and h.story.mastery(7)==2 and not duel56.blocked(e):
				e.fire=maxf(e.fire,2.45)
				if Doom.active:e.wounds.ignite(e,h.eye.global_position,p if j==direct else exposure(e,p))
			var amount: int=(162 if j==direct else maxi(25,142-int(d*26.))) if heavy else (86 if j==direct else maxi(22,71-int(d*15.0)))
			if rules6!=null and source=="rocket" and j==direct and not frag and not remote:rules6.direct(self,e,source)
			var scar:Vector3=p if j==direct else exposure(e,p)
			damage(j,roundi(amount*1.35) if tier>=2 else amount,source,scar,0,t-p)

func tick_orbs(dt: float) -> void:
	saw.cue=false
	for j in range(orbs.size()-1,-1,-1):
		var shot: Dictionary=orbs[j]
		var orb: Node3D=shot["mesh"]
		var p:=orb.position
		if shot.time<=0. and not shot.get("lob",false) and not shot.get("rebound",false):
			orb.queue_free()
			orbs.remove_at(j)
			continue
		if shot.has("guide56"):Guidance56.guide(self,shot,p,dt)
		if shot.get("lob",false):shot.v.y-=16.*dt
		var q: Vector3=p+shot["v"]*minf(shot.time,dt)
		var target: Vector3=h.player.position+Vector3.UP*1.04
		var touch:=Geometry3D.get_closest_point_to_segment(target,p,q)
		if shot.get("rebound",false):
			shot["time"]-=dt
			splatter53.trail54(p,false,shot.get("form55",0),shot.v.normalized(),true)
			if saw.sweep(self,shot,p,q,dt):
				orb.queue_free()
				orbs.remove_at(j)
			continue
		if shot.has("trail54"):
			shot.trail54-=dt
			if shot.trail54<=0.:
				shot.trail54=shot.span54
				splatter53.trail54(p,shot.green,shot.get("form55",0),shot.v.normalized())
		var wall:=cast_segment(p,q,false)
		if counter56.live and shot.get("green",false) and shot.time>0.:
			# Shorten both paths at the same instant, whether the orb
			# expired or struck cover part-way through the physics step.
			var end:Vector3=wall.point.move_toward(p,.015) if wall.wall else q
			var fraction:=minf(1.,shot.time/maxf(dt,.000001))
			if wall.wall:fraction*=p.distance_to(end)/maxf(p.distance_to(q),.000001)
			if counter56.cross(self,shot,p,end,fraction):
				orb.queue_free()
				orbs.remove_at(j)
				continue
		if not wall.wall or p.distance_squared_to(touch)<p.distance_squared_to(wall.point):
			if saw.approach(self,shot,p,q,touch.distance_to(target)):continue
		shot["time"]-=dt
		if Doom.active and (wall.wall or touch.distance_to(target)<.63):
			var form:int=shot.get("form55",0)
			splatter53.burst(splatter53.SPARK,p,-shot.v,8+form*2,1.21)
			if form==2:splatter53.burst(splatter53.EMBER,p,-shot.v,11)
			if form in [3,5]:splatter53.impact.wave(p,-shot.v,Color("ffb446" if form==3 else "ff738c"),.89)
			h.flash_world.pulse(p,-shot.v.normalized(),Color("ff993e"),4.6,.083)
			var impact_key:String=shot.get("splash","BAL1")
			if impact_key in ["APBX","BAL7"]:impact_key="BAL1"
			shot_fx.anim(impact_key,"BCD" if impact_key=="MISL" else "CDE",p,.023,.24)
		if shot.get("lob",false) and (wall.wall or touch.distance_to(target)<.63 or shot.time<=0.):
			shot_fx.explosion(p)
			if p.distance_to(target)<2.78 and not cast_segment(p,target,false).wall:hostile(17,p)
			orb.queue_free()
			orbs.remove_at(j)
			continue
		if touch.distance_to(target)<.63 and not wall["wall"]:
			var guarded:bool=(modules9.blocks_round(p)) or saw.defend(self,shot.damage,p,false)!=0
			if not guarded and shot.get("slow",false) and not h.god_mode and invuln<=0. and moves.dash_time<=0. and not moves.active():
				slow41=1.38
				say(Lex.t("combat.24"),.86)
			if not guarded:injury(int(shot["damage"]),p)
			orb.queue_free()
			orbs.remove_at(j)
		elif wall["wall"] or shot["time"]<=0.0:
			orb.queue_free()
			orbs.remove_at(j)
		else:
			orb.position=q
	counter56.end_step(self)

func hostile(n:int,origin:Vector3)->void:
	if modules9.blocks_round(origin):return
	if saw.defend(self,n,origin,false)==0:injury(n,origin)

func injury(hit: int,source:Vector3=Vector3.ZERO,committed:=false,periodic:=false) -> void:
	if hit<=0 or hp<=0:return
	if h.god_mode or protection57>0. or ended!=0 or moves.active() or (not committed and (invuln>0. or moves.dash_time>0.)): return
	if h.get("field3")!=null and h.field3.boost=="shield":return
	var incoming:Vector3=h.player.to_local(source)
	hurt_dir=atan2(incoming.x,-incoming.z)
	hit=ceili(hit*float([.63,1.,1.43][h.difficulty]))
	hit=brink59.resolve(self,hit,periodic)
	if (hit>0 or brink59.exposed) and h.endless.enabled and h.endless.signal46.mode==h.endless.signal46.BATTLE:h.endless.signal46.took_hit=true
	invuln=0. if brink59.exposed else .22
	hp=maxi(0,hp-hit)
	if hp==0 and h.get("field3")!=null and h.field3.lives>0:
		h.field3.lives-=1
		hp=h.story.life()
		invuln=1.5
	hurt_time=.37
	if Doom.active:beep("PLDETH" if hp==0 else "PLPAIN")
	if hp==0:
		brink59.flash=0.
		tempo53.clear()
		h.wheel=false
		h.clear_pad_gesture()
		ended=-1
		if h.endless.enabled:h.endless.died()
		say(Lex.t("combat.25"),20.0)

func fx_material(color: Color) -> StandardMaterial3D:
	if palette.has(color): return palette[color]
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=color
	m.emission_enabled=true
	m.emission=color
	m.emission_energy_multiplier=1.2
	palette[color]=m
	return m

func globe(at: Vector3,size: float, color: Color) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	var ball:=SphereMesh.new()
	ball.radius=size
	ball.height=size*2.0
	ball.radial_segments=9
	ball.rings=4
	m.mesh=ball
	m.material_override=fx_material(color)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(m)
	m.position=at
	return m

func trace(a: Vector3,b: Vector3,color: Color,thickness: float) -> void:
	var distance:=a.distance_to(b)
	if distance<.05: return
	var p:MeshInstance3D
	if not trace_pool57.is_empty():p=trace_pool57.pop_back()
	if not is_instance_valid(p):
		p=MeshInstance3D.new()
		p.mesh=beam57
		p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(p)
	p.material_override=fx_material(color)
	var axis:Vector3=(b-a)/distance
	var frame:=Basis.looking_at(axis,Vector3.UP if absf(axis.y)<.998 else Vector3.RIGHT)
	p.transform=Transform3D(frame.scaled_local(Vector3(thickness,thickness,distance)),(a+b)*.5)
	p.show()
	fx.append({"mesh":p,"time":.043,"scale":false,"beam57":true})

func tick_fx(dt: float) -> void:
	for i in range(fx.size()-1,-1,-1):
		var effect:=fx[i]
		effect["time"]-=dt
		if effect["time"]<=0.0:
			if effect.get("beam57",false) and trace_pool57.size()<TRACE_LIMIT57:
				effect.mesh.hide()
				trace_pool57.append(effect.mesh)
			else:effect.mesh.queue_free()
			fx.remove_at(i)
		elif effect["scale"]: effect["mesh"].scale+=Vector3.ONE*dt*4.5

func say(line: String, seconds: float) -> void:
	toast=line
	toast_time=seconds

func make_hud() -> void:
	ui=CanvasLayer.new()
	ui.layer=3
	h.add_child(ui)
	arms=ARMS.new()
	if rules6!=null:arms.view18=kit50.menu.view
	rig48=preload("res://shield/rig.gd").new()
	ui.add_child(rig48)
	rig48.setup()
	ui.add_child(arms)
	screen=preload("res://display.gd").new()
	screen.c=self
	ui.add_child(screen)

func update_ui() -> void:
	if not is_instance_valid(arms): return
	screen.queue_redraw()
	if is_instance_valid(moves):
		rig48.render(self,screen.size)
		moves.draw_status()

func ice_burst(pos:Vector3)->void:
	for a in h.enemies:
		if not a.alive:continue
		var point:Vector3=a.node.position+Vector3.UP*.9
		if pos.distance_to(point)>(5.8 if h.story.rank("i")>=2 else 4.4) or cast_segment(pos,point,false).wall:continue
		if duel56.blocked(a):continue
		falter53.interrupt(a)
		a.frozen=(.75 if a.kind==4 else 3.2)*(1.4 if h.story.rank("i")==3 else 1.)
		if a.key=="WARD":a.frozen=minf(a.exposed,.41)
		a.wind=0.
		splatter53.burst(splatter53.ICE,exposure(a,pos),point-pos,6,.71)
	splatter53.impact.wave(pos,Vector3.UP,Color("a7f6ff"),3.5,true)
	h.flash_world.pulse(pos,Vector3.DOWN,Color("7cd8ff"),26.,.18)
	splatter53.burst(splatter53.ICE,pos,Vector3.UP,14,1.21,"",true)
	gear_fx.burst(pos,true)
	beep("FIRXPL")
	say(Lex.t("gear.ice"),.8)

func equipment(which:String) -> void:
	if which=="throw48":
		if rules6==null:saw.flight.cast(self)
		return
	if saw.active and which in ["ice","grenade"]:return
	var pos:Vector3=h.eye.global_position
	var forward:Vector3=-h.eye.global_basis.z
	if which in ["grenade","ice"]:
		var ice:=which=="ice"
		if ice:
			if not h.story.has_ice() or ice_cooldown>0.:return
			ice_cooldown=14.
		else:
			if not h.story.has_frag() or nade>0.:return
			nade=8.
		beep("sticky")
		var v:=forward*15.+Vector3.UP*2.15
		sticky.append({"pos":pos,"v":v,"fuse":.85,"mesh":gear_fx.launch(pos,ice),"attached":-1,"offset":Vector3.ZERO,"frag":not ice,"ice":ice})
		return
	if which in ["punch","punch2"]:pad_melee(int(which=="punch2"))
	if which!="flame" or flame>0.:return
	var tier:int=h.story.flame_level()
	if rules6!=null and tier==0:return
	var reach:=7.5 if tier>=2 else 6.6
	var cosine:=.64 if tier>=2 else .72
	flame=h.story.flame_cooldown()
	burn_time=.55
	beep("flame")
	gear_fx.jet(self,pos,forward,reach,tier>=2)
	splatter53.burst(splatter53.EMBER,pos+forward,forward,23,1.34)
	h.flash_world.pulse(pos,forward,Color("ff6931"),40.,.29)
	for e in h.enemies:
		if not e.alive:continue
		var point:Vector3=e.node.position+Vector3.UP*float(e.size)
		var d:=point-pos
		if d.length()>reach or d.normalized().dot(forward)<cosine:continue
		if cast_segment(pos,point,false).wall:continue
		if duel56.blocked(e):continue
		e.fire=3.5 if tier==3 else 3.
		splatter53.burst(splatter53.FIRE,exposure(e,pos),Vector3.UP,8)
		if Doom.active:e.wounds.ignite(e,h.eye.global_position,point)
		if rules6==null:armor=mini(h.story.shield(),armor+6)
		loot58.reward(self,e,1,7)


func spawn_supply() -> void:
	encounters.supply()
	var start:Vector3=h.Arena.start(h.stage_id)
	if h.fixed.active:
		# A separate core beside the BFG survives a retry after discovery.
		var discovery:bool=h.story.on() and "w5" in h.fixed.available(h.story.ids)
		if not h.practice and (discovery or (h.fixed.boss and slot_unlocked(5))):
			drop(start+Vector3(2.55,0,-4.35),4,1)
	elif (h.endless.enabled and h.story.weapon(5) and h.endless.depth%4==0) or (not h.endless.enabled and h.stage_id in ([8,5] if h.story.on() else [2,7,5])):
		drop(start+Vector3(3.2,0,-6.9),4,1)
	if h.story.on():
		h.story.place(self)
		return
	if h.stage_id==4:
		h.arch.supplies(self,false)
		return
	var f:Vector3=h.Arena.factor(h.stage_id)
	drop(h.Arena.LANDINGS[h.stage_id]*f,2,1)
	if h.stage_id>=6:
		var y:float=h.Arena.mid(h.stage_id)
		for x:float in [h.Arena.rail(h.stage_id,false),h.Arena.rail(h.stage_id,true)]:
			drop(Vector3(x*.7,0,19.65 if h.stage_id>=8 else 15.),0 if x>0 else 2,26)
			drop(Vector3(x,y,-1.7),1 if x<0 else 2,42)
			drop(Vector3(x*.72,0,-6.8),2 if x>0 else 0,28)
			drop(Vector3(x*.65,h.Arena.HEIGHT[h.stage_id],h.Arena.TOP[h.stage_id]+1.7),0,28)
		return
	for i in range(4):
		var v:Vector3=[
			[Vector3(-2,0,3.8),Vector3(3,0,-8.),Vector3(5.8,1.9,-9.6),Vector3(-5.4,1.9,-10.9)],
			[Vector3(1.,0,4.),Vector3(-5.,0,-1.),Vector3(1.,2.36,-2.68),Vector3(3.,0,-11.)],
			[Vector3(-3.7,0,6.6),Vector3(3.7,0,6.6),Vector3(-4,0,-10.7),Vector3(4,0,-10.7)]][mini(2,h.stage_id)][i]
		drop(v*f,[0,2,1,2][i],25)
	if h.stage_id==2:
		for x in [-8.,8.]:drop(Vector3(x,2.36,-2.)*f,0,35)
	if h.stage_id==3:drop(Vector3(0,2.36,-1.5)*f,1,45)
	if h.stage_id==4:drop(Vector3(7.62,2.36,-1.22)*f,1,65)

func drop(p:Vector3,k:int,gain:int) -> void:
	if not p.is_finite():return
	# Keep authored pickups, coins and BFG cells. Reuse an ordinary drop
	# under sustained farming instead of leaving hundreds of MeshInstances.
	if k<3 and drops.size()>=48:
		for i in drops.size():
			var old:Dictionary=drops[i]
			if old.k!=k:continue
			if old.p.distance_squared_to(p)<1. or drops.size()>=64:
				old.p=p
				old.mesh.position=p+Vector3.UP*.52
				old.gain=mini(100,old.gain+gain)
				drops.remove_at(i)
				drops.append(old)
				return
	var root:=Node3D.new()
	h.add_child(root)
	if moves.active():root.hide()
	if k>=3:
		var marker:=Label3D.new()
		marker.text=Lex.t("combat.26") if k==3 else "BFG"
		if k==3:marker.set_meta("ui_key","combat.26")
		marker.font=h.FACE
		marker.font_size=42
		marker.outline_size=9
		marker.modulate=Color("ffcf52" if k==3 else "85ff6d")
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.position.y=.68
		marker.pixel_size=.008
		root.add_child(marker)
	if Doom.active:
		var pic:=Doom.billboard(root,Vector3.ZERO,["MEDIA0","ARM1A0","BPAKA0","BON2A0","CELPA0"][k],.031)
		if k==3:
			pic.texture=coin_icon()
			pic.pixel_size=.036
		if k==4:pic.modulate=Color("6bff54")
		root.position=p+Vector3.UP*.43
		drops.append({"p":p,"mesh":root,"k":k,"gain":gain})
		return
	var ink:Color=[Color("57faff"),Color("8aff73"),Color("ffbb52"),Color("ffcf52"),Color("85ff6d")][k]
	for i in range(3):
		var n:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=Vector3(.32,.33,.31) if i==0 else Vector3(.1,.45,.38)
		n.mesh=box
		n.material_override=fx_material(Color("0f191f") if i==0 else ink)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
		if i>0:
			match k:
				0: n.rotation.z=PI*.5*(i-1)
				1:
					n.rotation.z=(1. if i==1 else -1.)*.43
					n.position.x=-.1 if i==1 else .1
				2: n.position.x=-.1 if i==1 else .1
	root.position=p+Vector3.UP*.52
	drops.append({"p":p,"mesh":root,"k":k,"gain":gain})

static var coin_tex:Texture2D
func coin_icon()->Texture2D:
	if coin_tex:return coin_tex
	var img:=Image.create(23,23,false,Image.FORMAT_RGBA8)
	for y in 23:
		for x in 23:
			var d:=Vector2(x-11,y-11)
			var r:=d.length()
			if r>11.2:continue
			var light:=d.x+d.y<0.
			var clr:="461c12" if r>10.4 else (("fff59c" if light else "aa4815") if r>8.6 else ("753316" if light else "de8120"))
			if (r>4. and r<6.2 and (x<=12 or y<=11)) or (x>=13 and x<=18 and y>=7 and y<=x-6):clr="fff9bf"
			img.set_pixel(x,y,Color(clr))
	coin_tex=ImageTexture.create_from_image(img)
	return coin_tex

func tick_supplies(dt:float) -> void:
	if hp<=0 or ended<0:return
	for j in range(drops.size()-1,-1,-1):
		var d:=drops[j]
		d.mesh.show()
		if not Doom.active:d.mesh.rotation.y+=dt*1.85
		d.mesh.position.y=d.p.y+.49+sin(h.clock*3.+j)*.084
		if (h.player.position+Vector3.UP*.81).distance_to(d.mesh.position)>(h.story.pickup_range() if d.k<3 else 1.64):continue
		if cast_segment(h.eye.global_position,d.mesh.position,false).wall:continue
		if d.k==4:
			if not slot_unlocked(5) or bfg_cells>=(h.bench.base.cap4 if h.bench.active else 2):continue
			bfg_cells+=1
			say(Lex.t("combat.27")%bfg_cells,1.35)
		elif d.k==3:
			h.endless.coins+=1
			say(Lex.t("combat.28")%h.endless.coins,1.35)
		elif d.k==0:
			if hp>=h.story.life(): continue
			hp=mini(h.story.life(),hp+d.gain)
		elif d.k==1:
			if armor>=h.story.shield():continue
			armor=mini(h.story.shield(),armor+d.gain)
		else:
			var before:=ammo.duplicate()
			for k in range(4 if h.story.on() else maxi(3,unlock)):
				if not h.story.on() or h.story.supply(k):
					ammo[k]=mini(h.story.cap(k),ammo[k]+([6,20,30,3][k] if h.story.on() else [5,16,28,2][k]))
			if before==ammo:continue
		beep("refill")
		d.mesh.queue_free()
		drops.remove_at(j)

func burst(e:Dictionary) -> void:
	shot_fx.scatter(e,-h.eye.global_basis.z,h.eye.global_basis.x,moves.style if moves.active() else -1)
	if not moves.active():beep("strike")
	var pos:Vector3=e.node.position+Vector3.UP*float(e.size)
	for j in range(12):
		var n:Sprite3D=shot_fx.sprite("ember",pos,.021,Color("fa381b") if j%3 else Color("ffc870"))
		shot_fx.transient(n,.35,Vector3(randf_range(-3.,3.),randf_range(-2.,2.5),randf_range(-2.2,2.2)),.55)
	if e.kind>=3:shot_fx.explosion(pos)
	if e.kind==4:
		beep("boom")
		invuln=1.2

func fallen(e:Dictionary,amount:int,severed:bool=false)->void:
	if e.get("loss",0) and e.key!="HUNT":
		# Original death frames have both cannons. Use the already split
		# finish or matched bloody remains, never intact death sprites.
		var at:Vector3=e.node.position+Vector3.UP*.82
		if not severed:moves.pieces.blood(at,Vector3.UP,"red",22,1.23)
		if not severed:moves.pieces.pool(e.node.position,"red",.034)
		beep("SLOP")
		return
	var r:Array=Doom.ROSTER[e.key]
	var extreme:bool=(amount>400 or e.hp< -32) and not r[4].is_empty()
	var seq:String=r[4] if extreme else r[3]
	var px:float=1.89*e.size/float(h.bank[e.key+"A1"][0].get_height())
	var prefix:String=e.key
	if e.key=="HUNT" and e.loss:
		prefix="PILT"
		seq="KLMNOPQ"
	var obj:=Doom.billboard(shot_fx,e.node.position,Doom.lib.names[prefix+seq[0]+"0"],px)
	var ground:Vector3=e.node.position
	if e.key in ["GRGL","HEAD","HUNT","REGN","CANT","DRON","PAIN","SKUL"]:
		# Boss class 4 flies too. Keep the corpse on the actual catwalk
		# beneath the feet rather than at cruising altitude or world zero.
		var floor_hit:=cast_segment(ground+Vector3.UP*.13,ground-Vector3.UP*128.,false)
		ground.y=floor_hit.point.y+.01 if floor_hit.wall else ground.y-14.
	else:
		ground.y=maxf(.01,ground.y) if e.kind!=2 else .01
	if severed:
		obj.hide()
		seq=seq.right(1)
	corpses.append({"unit":e.generation,"skin":{"key":e.key,"loss":e.loss,"plate":e.get("plate",0)},"wounds":e.get("wounds"),"frame":-1,"sprite":obj,"prefix":prefix,"seq":seq,"start":e.node.position,"pos":ground,"age":-.44 if severed else 0.,"severed":severed,"px":px,"rate":.112 if e.kind==4 else .081})
	tick_dead(0.)
	beep("SLOP" if extreme and not severed else r[6])
	if e.kind==4:
		invuln=1.2
		if not severed:shot_fx.explosion(ground+Vector3.UP*2.)
		beep("boom")

func tick_dead(dt:float)->void:
	for d in corpses:
		if d.age>1.65:continue
		d.age+=dt
		if d.age<0.:continue
		if d.severed:
			d.sprite.visible=true
			d.sprite.transparency=1.-smoothstep(.0,.18,d.age)
		var frame:=mini(d.seq.length()-1,int(d.age/d.rate))
		var k:String=d.prefix+d.seq[frame]+"0"
		var n:Sprite3D=d.sprite
		if d.frame!=frame:
			d.frame=frame
			n.texture=Doom.lib.bank[k][0]
			if d.prefix=="CYMA" or d.prefix in h.parts.Forge.SKINS:n.texture=h.parts.get_frame(k,d.skin.loss,n.texture,d.skin.plate>0)
			if d.wounds!=null:n.texture=d.wounds.paint(d.skin,k,false,n.texture,h.parts)
			if frame==d.seq.length()-1:d.wounds=null
		n.position=d.pos if d.severed else d.start.lerp(d.pos,smoothstep(0.,.43,d.age))
		var tex:=n.texture
		n.position.y+=(tex.get_height()*.5+1.)*d.px
		n.offset.x=Doom.lib.bank[k][2]

func doom_attack(a:Dictionary,p:Vector3,v:Vector3,dist:float)->void:
	var id:String=a.key
	if id in ["POSS","SPOS","CPOS"]:
		var stop:=cast_segment(p,p+v*34.,false)
		var aim:Vector3=h.player.position+Vector3.UP*1.1
		var foot:=Geometry3D.get_closest_point_to_segment(aim,p,stop.point)
		var near:=foot.distance_to(aim)<(.96 if id=="SPOS" else .62)
		if near:hostile(10 if id=="SPOS" else (8 if id=="CPOS" else 5),p)
		trace(p,foot if near else stop.point,Color("ffbb57"),.009)
		if stop.wall and not near:shot_fx.impact(stop.point,v)
		beep("SHOTGN" if id=="SPOS" else "PISTOL")
		return
	if a.loss and id=="BSPI":
		if a.close48 and dist<2.4 and absf(p.y-h.eye.global_position.y)<1.9 and not cast_segment(p,h.eye.global_position,false).wall:
			saw.melee(self,a,21,p)
			beep("CLAW")
		elif not a.close48:
			var flight:=clampf(dist/10.,.57,1.52)
			var landing:Vector3=a.aim-Vector3.UP*.78
			var lob:Vector3=(landing-p)/flight+Vector3.UP*8.*flight
			saw.launch(self,a,{"mesh":shot_fx.sprite("BAL2A0",p,.031),"v":lob,"time":flight+.19,"damage":17,"lob":true,"splash":"BAL2"})
			beep("FIRSHT")
		return
	if a.loss and id=="CYBR":
		if a.get("spent56",false):return
		var stopped:=false
		if a.close48 and dist<3.1 and absf(a.node.position.y-h.player.position.y)<1.28 and not cast_segment(p,h.eye.global_position,false).wall:stopped=saw.melee(self,a,32,p)
		if not stopped:field.shock(a.node.position)
		beep("SGTATK")
		return
	if a.loss==3:
		if absf(p.y-h.eye.global_position.y)>1.9 and not a.close48:
			# A vertical target can still be threatened from the floor.
			var mouth:Vector3=a.node.position+Vector3.UP*1.62*float(a.size)
			saw.launch(self,a,{"mesh":shot_fx.sprite("BAL1A0",mouth,.018),"v":(a.aim-mouth).normalized()*6.6,"time":4.3,"damage":8,"seeker":false,"splash":"BAL1"})
			beep("FIRSHT")
		elif a.close48 and dist<2.8 and not cast_segment(p,h.eye.global_position,false).wall:
			saw.melee(self,a,24 if id=="FATT" else 19,p)
			beep("CLAW")
		return
	if id in ["SARG","BOSS","BOS2","SKEL","TROO"] and a.close48 and dist<2.56 and absf(p.y-h.eye.global_position.y)<1.9 and not cast_segment(p,h.eye.global_position,false).wall:
		beep("SGTATK" if id=="SARG" else "CLAW")
		saw.melee(self,a,21 if a.kind==3 else 13,p)
		return
	if id=="SARG" or a.close48 or (id=="BSPI" and not Pursuit.Approach.port(self,a,p,a.aim)):return
	var lump:String={"HEAD":"BAL2A0","BOSS":"BAL7A1A5","BOS2":"BAL7A1A5","CYBR":"MISLA1","FATT":"FATBA1","SKEL":"MISLA1","BSPI":"APLSA0"}.get(id,"BAL1A0")
	var splash:String={"HEAD":"BAL2","BOSS":"BAL7","BOS2":"BAL7","CYBR":"MISL","SKEL":"MISL","BSPI":"APBX"}.get(id,"BAL1")
	var count:=1
	if id in ["HEAD","FATT","BSPI"]:count=3
	var ports:Array=[]
	if h.parts.paired(id):
		for port:int in [1,2]:
			if not a.loss&port:ports.append(port)
		if ports.size()==1:count=1
		elif id=="SKEL":count=2
	if id in ["BSPI","CYBR"]:ports.append(1)
	if id=="CYBR":count=3+Pursuit.phase(a)*2
	var speed:float={"CYBR":11.9,"BSPI":13.6,"SKEL":9.1,"HEAD":8.35}.get(id,7.9)
	beep({"CYBR":"RLAUNC","SKEL":"SKEATK","BSPI":"PLASMA","FATT":"MANATK"}.get(id,"FIRSHT"))
	for j in range(count):
		var dir:=v.rotated(Vector3.UP,(j-(count-1)*.5)*(.23 if id=="FATT" else .16))
		var source:=p
		if not ports.is_empty():
			source=h.parts.socket(a,ports[j%ports.size()])
			if cast_segment(p,source,false).wall:continue
			dir=(a.aim-source).normalized().rotated(Vector3.UP,(j-(count-1)*.5)*(.16 if id=="FATT" else .058))
		var projectile:Sprite3D=shot_fx.sprite(lump,source,.027 if id=="CYBR" else .022)
		saw.launch(self,a,{"mesh":projectile,"v":dir*speed,"time":3.4,"damage":[12,8,9,15,16][a.kind],"seeker":id=="SKEL","splash":splash},count)

func begin_bfg()->bool:
	if not Doom.active or ended!=0 or moves.active() or bfg_time>=0. or wait_fire>.12:return false
	if not slot_unlocked(5) or bfg_cells<=0:
		say(Lex.t("combat.29") if slot_unlocked(5) else Lex.t("combat.30"),1.3)
		return false
	bfg_time=0.
	arms.bfg_time=0.
	wait_fire=1.08
	bfg_cells-=1
	reload_fx=0.
	beep("BFG")
	return true

func tick_bfg(dt:float)->void:
	var old:=bfg_time
	bfg_time+=dt
	if old<.54 and bfg_time>=.54:
		var dir:Vector3=-h.eye.global_basis.z
		var p:Vector3=h.eye.global_position+dir*.001
		sticky.append({"pos":p,"v":dir*26.,"fuse":1.1,"mesh":shot_fx.sprite("BFS1A0",p,.029),"attached":-1,"offset":Vector3.ZERO,"bfg":true})
		kick=1.45
		muzzle57.begin(self,5,true)
		muzzle57.attach(self,sticky.back())
		h.flash_world.pulse(muzzle57.at,dir,Color("53ff73"),90.,.28)
	if bfg_time>=1.:
		bfg_time=-1.
		arms.last_gear=-2
	arms.bfg_time=bfg_time

func bfg_burst(p:Vector3,direct:int)->void:
	splatter53.wave54(p,h.eye.global_basis.z,Color("8affed"),5.8)
	h.flash_world.pulse(p,Vector3.DOWN,Color("68fce1"),47.,.23)
	shot_fx.anim("BFE1","ABCDEF",p,.056,.55)
	beep("RXPLOD")
	for e in h.enemies:
		if not e.alive:continue
		var t:Vector3=e.node.position+Vector3.UP*e.size
		var d:=p.distance_to(t)
		if e.id!=direct and (d>17. or cast_segment(p,t,false).wall):continue
		shot_fx.anim("BFE2","ABCD",t,.034,.39)
		trace(p,t,Color("71f943"),.027)
		damage(e.id,1280 if direct==e.id else maxi(285,860-int(d*34.)),"bfg",p if direct==e.id else exposure(e,p))

func finish_remains49(e:Dictionary,amount:int)->void:
	# Flying sections already account for all pixels. Do not materialise a
	# complete death frame over a disassembled or frozen actor. Preserve boss grace.
	if not moves.action49 and e.frozen<=0. and moves.plan.get("weapon54",0)==0:
		fallen(e,amount,true)
		return
	if e.get("loss",0) and e.key!="HUNT":
		beep("SLOP")
		return
	beep(Doom.ROSTER[e.key][6])
	if e.kind==4:
		invuln=1.2
		beep("boom")

# A held menu click or trigger must return to neutral before firing.
var menu_release62:=false
func guard_menu62(lmb:bool,rmb:bool,rt:float,lt:float)->int:
	var state62:=read_triggers(lmb,rmb,rt,lt)
	if menu_release62:
		if state62==0:menu_release62=false
		return 0
	return state62
