extends RefCounted
const Gear52=preload("res://combat50/loadout.gd")
const Lex=preload("res://i18n/lex.gd")
## Shared progression. PLAN and WAVES retain the 4.0 map IDs for old fixtures.
const Loot=preload("res://i18n/rewards.gd")
const Itinerary=preload("res://itinerary.gd")
const FILE="user://glutkern29-kampagne.cfg"
const CAPS=[70,85,100]
const LOADS=[[10,34,56,7],[12,41,68,9],[14,48,80,10]]
const GUNS=["weapon.0","weapon.1","weapon.2","weapon.3","weapon.4","weapon.5","weapon.6","weapon.7"]
const MODS=["mod.0","mod.1","mod.2","mod.3","mod.4","mod.5","mod.6","mod.7","mod.8","mod.9","mod.10"]
# Each permanent pickup has a stable ID. A missed one stays missed.
const PLAN={
 0:["m0"], 1:["w1","h1","i1"], 2:["m1","w4","a1"], 3:["m4","w2","r1","s0"],
 4:["m2","f2"], 6:["w3","m6","h2"], 7:["m3","w6","a2","f3"], 8:["w5","m7","r2"], 9:["m5"], 5:[]}
const WAVES={
 0:[["POSS","TROO"],["TROO","POSS","POSS"]],
 1:[["TROO","POSS","POSS"],["POSS","SPOS","TROO"],["TROO","POSS","SPOS","POSS"]],
 2:[["SPOS","TROO","POSS"],["TROO","POSS","SPOS","TROO"],["SPOS","CPOS","POSS","TROO"]],
 3:[["HEAD","POSS","TROO","SPOS"],["SARG","TROO","HEAD","POSS"],["HEAD","SARG","TROO","SPOS","POSS"]],
 4:[["SARG","TROO","POSS","TROO"],["SKEL","HEAD","TROO","POSS"],["BSPI","SPOS","HEAD","TROO","POSS"]],
 6:[["SKEL","POSS","BSPI","TROO","HEAD"],["BOS2","SARG","TROO","HEAD","POSS"],["FATT","HEAD","SKEL","TROO","SPOS"]],
 7:[["BSPI","POSS","SKEL","HEAD","TROO"],["FATT","SKEL","TROO","HEAD","POSS"],["BOSS","BOS2","SPOS","HEAD","POSS","TROO"]],
 8:[["FATT","SPOS","SKEL","POSS","BSPI","HEAD"],["BSPI","TROO","BOS2","SKEL","HEAD","POSS"],["BOSS","FATT","CPOS","BSPI","TROO","SPOS"]],
 9:[["SARG","HEAD","BSPI","TROO","SKEL","SPOS"],["FATT","BOSS","SPOS","TROO","SKEL","HEAD"],["BOSS","BSPI","FATT","SKEL","TROO","POSS"]],
 5:[["FATT","HEAD","SKEL","TROO","SPOS"],["BOSS","BOS2","HEAD","SPOS","TROO","POSS"],["CYBR","HEAD","CPOS"]]}
# Normal HP are per species in all modes. Depth and wave never enter the table.
const HP={"WHIP":260,"PROW":178,"GRGL":72,"MEZB":115,"DRON":140,"CANT":355,"VIGI":1180,"REGN":2130,"PAIN":355,"SKUL":30,"WARD":540,"HUNT":575,"IRON":740,"POSS":48,"SPOS":57,"CPOS":92,"TROO":92,"HEAD":240,"SARG":280,
	"SKEL":365,"BSPI":385,"BOS2":430,"FATT":620,"BOSS":690,"CYBR":2500,"VILE":850,"CYMA":950,"SPID":2450}
const KIND={"WHIP":3,"PROW":1,"GRGL":2,"MEZB":0,"DRON":1,"CANT":2,"VIGI":3,"REGN":4,"PAIN":2,"SKUL":2,"WARD":3,"HUNT":3,"IRON":3,"POSS":1,"SPOS":1,"CPOS":1,"TROO":0,"HEAD":2,"SARG":3,"SKEL":3,"BSPI":3,"BOS2":3,"BOSS":3,"FATT":3,"CYBR":4,"VILE":3,"CYMA":3,"SPID":4}
var badges:=preload("res://i18n/badges.gd").new()
var h:Node
var enabled:=false
var ids: Array=[]
var items:Array[Dictionary]=[]
var notices:Array[Dictionary]=[]
func on()->bool:return not h.second.single if h.second.active else enabled and not h.practice
# A missed chip cannot skip a tier. IDs identify the pickup, not its effect.
func flame_level()->int:return 1+int("f2" in ids)+int("f3" in ids) if on() else 3
func flame_cooldown()->float:return 9. if flame_level()==3 else 10.
const PERKS=["p1","p2","p3","g1","g2","g3","i2","i3","u1","u2","u3"]
func rank(prefix:String)->int:
	if not h.endless.enabled:
		if not h.fixed.active and not h.second.active:return 0
		if not on():return 2 if prefix in TRAIN else (3 if prefix in ["p","g","i","u"] else 0)
	for n in [3,2,1]:
		if prefix+str(n) in ids:return n
	return 0
func pickup_range()->float:return [1.64,2.35,3.10,4.0][rank("u")]
func has_frag()->bool:return not on() or (not h.endless.enabled and not h.fixed.active and not h.second.active) or "g1" in ids
func has_punch()->bool:return not on() or (not h.endless.enabled and not h.fixed.active and not h.second.active) or "p1" in ids
func has_ice()->bool:return not on() or "i1" in ids
func full()->bool:return (h.fixed.active or h.second.active) and not on()
func weapon(i:int)->bool:return i==0 or (full() and i>0 and i<GUNS.size()) or "w%d"%i in ids
func mod(i:int)->bool:return (full() and i>=0 and i<MODS.size()) or "m%d"%i in ids
func level(k:int)->int:
	if full():return 2
	var s:="hra"[k]
	return int(s+"1" in ids)+int(s+"2" in ids)
func life()->int:return CAPS[level(0)] if on() else 100
func shield()->int:return CAPS[level(1)] if on() else 100
func cap(i:int)->int:return LOADS[level(2) if on() else 2][i]
# Stable mod IDs. The blade keeps m5 for old campaign profiles.
const MOD_OWNER=[0,1,2,3,4,6,2,3,1,7,7]
const TRAIN=["t0", "t1", "t2", "t3", "t4", "t6", "x0", "x1", "x2", "x3", "x4", "x5", "x6", "x7", "t7", "x8", "x9", "x10"]
func tune(slot:int)->int:return rank("t"+str(slot))
func mastery(i:int)->int:return rank("x"+str(i))
func owner(key:String)->int:
	var i:=int(key.substr(1,key.length()-2 if key[0] in ["t","x"] else key.length()-1))
	return MOD_OWNER[i] if key[0] in ["m","x"] else i
func supply(i:int)->bool:return weapon(i) or (i==1 and weapon(7)) or (i==2 and weapon(6))
func pattern(w:int)->String:
	var line:=""
	var waves:Array=h.endless.waves if h.endless.enabled else (h.fixed.waves if h.fixed.active else WAVES[h.stage_id])
	for key in waves[w-1]:line+=str(KIND[key])
	return line
func data()->Dictionary:
	var weapons:=[0]
	var mods:=[]
	for i in range(1,GUNS.size()):
		if weapon(i):weapons.append(i)
	for i in MOD_OWNER.size():
		if mod(i):mods.append(i)
	return {"melee52":true,"ids":ids.duplicate(),"weapons":weapons,"mods":mods,"health":level(0),"armor":level(1),"ammo":level(2)}
func restore(d:Variant)->void:
	ids.clear()
	if d is Dictionary and d.get("ids") is Array:
		# Rebuild from the unique, known IDs rather than applying bonuses again.
		var kept:Array=d.ids
		if h.endless.enabled and not d.get("melee52",false):kept=Gear52.migrate_ids(kept)
		for key in kept:
			if key is String and key not in ids and (Itinerary.FINDS.any(func(row):return key in row) or (h.endless.enabled and key in Gear52.KEYS)):ids.append(key)
		Gear52.normalize(ids)
func status()->String:
	return Lex.t("reward.status")%[life(),shield(),level(2)]+"\n"+Lex.t("reward.loads")%LOADS[level(2)]
func reset()->void:
	for item in items:
		if is_instance_valid(item.obj):item.obj.queue_free()
	items.clear()
	notices.clear()
func prepare(c:Node)->void:
	if not on():return
	if not has_ice():c.ice_selected=false
	elif not has_frag():c.ice_selected=true
	if not has_punch():c.rage=0
	for i in [2,3]:
		c.arsenal.legacy[i-2]=mod(i+4) and (not mod(i) or c.arsenal.legacy[i-2])
	c.hp=clampi(c.hp,1,life())
	c.armor=clampi(c.armor,0,shield())
	for i in 4:c.ammo[i]=clampi(c.ammo[i],0,cap(i)) if supply(i) else 0
	if c.chaingun_selected and weapon(7):c.gear=1
	elif not weapon(c.gear):c.gear=0
	if not weapon(c.last_slot):c.last_slot=0
# Physical legacy chips can be collected out of order. Show the effective tier.
func offer_id(key:String)->String:
	if key in ids:return key
	if key[0]=="f":return "f"+str(mini(3,flame_level()+1))
	var axis:="hra".find(key[0])
	if axis>=0:return key[0]+str(mini(2,level(axis)+1))
	return key

func name_of(key:String)->String:
	return Loot.name_for(offer_id(key))

func pickup_label(key:String)->String:
	var id:=offer_id(key)
	return (Loot.subject(id)+"   /   " if id[0] in ["m","t","x"] else "")+Loot.heading(id)

func retranslate()->void:
	for item in items:item.label=pickup_label(item.key)
	for msg in notices:
		if not msg.has("ui_id"):continue
		msg.title=Loot.heading(msg.ui_id)
		msg.detail=Loot.notice(msg.ui_id,msg.extra,msg.amount,h.pad,h.touch_active())

func eligible(key:String)->bool:
	match key[0]:
		"m":return weapon(owner(key))
		"t","x":
			var base:=weapon(owner(key)) and (key[0]=="t" or mod(int(key.substr(1,key.length()-2))))
			return base and rank(key.left(-1))+1==int(key[-1])
		"g","i","p","u":return rank(key[0])+1==int(key[1])
		# 4.0 could store only the later physical chip if its first one
		# was missed. The earlier chip must still occupy the remaining tier.
		"f":return key=="f2" or "f2" in ids
		"h","r","a":return key[1]=="1" or key[0]+"1" in ids
	return true

func acquire(key:String)->bool:
	if not on() or key in ids:return false
	if h.endless.enabled:
		if not h.endless.pool().any(func(row):return key in row):return false
		if key[0]=="f" and int(key[1])!=flame_level()+1:return false
		if not h.endless.busy or key not in h.endless.offers:return false
	elif h.second.active:
		if key not in h.second.finds() or not eligible(key):return false
	elif h.fixed.active:
		if key not in h.fixed.available(ids) or not eligible(key):return false
	elif not key in PLAN[h.stage_id] and not (key=="w6" and mod(5) and h.stage_id in [9,5]):return false
	var c:Node=h.fight
	var i:=int(key[1])
	var k:="hra".find(key[0])
	var ui_id:=offer_id(key)
	var extra:=""
	var amount:=0
	var tint:=Color("ffbb57")
	ids.append(key)
	if k>=0:
		tint=Color("69ffd7")
	elif key=="s0":
		c.saw.owned=true
		tint=Color("78ffe2")
	elif key[0] in ["z","b"]:
		tint=Color("78eaff" if key[0]=="z" else "ffc071")
	elif key[0] in ["t","x"]:
		tint=Color("ffbf68" if key[0]=="t" else "96fcff")
	elif key in PERKS:
		tint=Color("82ecff" if key[0]=="i" else "ffc864")
	elif key[0]=="f":
		tint=Color("ff8742")
	elif key=="i1":
		tint=Color("82ecff")
	elif key[0]=="w":
		var a:int=c.POOL9[i]
		var initial:int=c.ammo[a]
		c.ammo[a]=mini(cap(a),c.ammo[a]+[0,24,32,5,4,0,32,24][i])
		c.equip_slot(i)
		amount=c.ammo[a]-initial
	else:
		var slot:=owner(key)
		tint=Color("80e7ff")
		if slot in [2,3] and not mod(i+4 if i<6 else i-4):c.arsenal.legacy[slot-2]=i>=6
		if not weapon(slot):extra="missing"
		elif slot in [2,3] and mod(slot) and mod(slot+4):extra="switch"
	if key in ["m1","w1","w7","m8","m9","m10"]:
		c.modules9.refresh()
		if key[0]=="m" and c.modules9.can_cycle(owner(key)):extra="switch"
	c.kit50.acquired(c,key)
	var title:=Loot.heading(ui_id)
	var detail:=Loot.notice(ui_id,extra,amount,h.pad,h.touch_active())
	c.beep("WPNUP" if key[0]=="w" else "ITEMUP")
	notices.append({"ui_id":ui_id,"extra":extra,"amount":amount,"title":title,"detail":detail,"color":tint,"life":4.5 if key=="s0" else 3.35 if k>=0 else 2.45})
	h.save_run()
	return true
func place(c:Node)->void:
	var s:int=h.stage_id
	var start:Vector3=h.Arena.start(s)
	if h.endless.enabled:
		var course:RefCounted=h.endless.route
		c.drop(course.stock,2,1)
		if h.endless.coin_map:c.drop(start+Vector3(-3.85,0,-5.15),3,1)
		c.drop(course.landing,1,25)
		c.drop(start+Vector3(0,0,-3.7),2,1)
		c.drop(start+Vector3(1.4,0,-6.7),0,26)
	var route:=0
	var side:=1. if s in [1,3,7] else -1.
	var placements:Array=[] if h.endless.enabled else (h.fixed.available(ids) if h.fixed.active else PLAN[s].duplicate())
	# Catch-up only for a save beyond the new pickup. New campaigns keep
	# a missed weapon missed unless the old blade has already been found.
	if not h.endless.enabled and s in [9,5] and mod(5) and not weapon(6):placements.append("w6")
	if h.second.active:placements=h.second.finds()
	for key:String in placements:
		var up:=key[0] in ["h","r","a"]
		var gear:=key[0] in ["i","f","g","u","p"]
		var spot:=start+Vector3(side*4.25,0,-4.55) if up else start+Vector3(.88 if route==0 else -.88,0,-(10.65 if s==0 else 4.65)-4.25*route)
		if h.fixed.active:
			# Straddle the forward line. The reserve socket is off to the left.
			var item_index:int=h.fixed.FINDS[h.fixed.step].find(key)
			spot=start+[Vector3(-.75,0,-2.65),Vector3(.75,0,-5.15),Vector3(-3.3,0,-4.55)][item_index if item_index>=0 else 2]
		elif gear:spot=start+Vector3(-.72,0,-10.65)
		elif not up:route+=1
		if h.second.active:spot=h.arch.armory(placements.find(key))
		if key in ids or (h.fixed.active and not eligible(key)):continue
		if key=="s0" and not h.second.active:spot=start+(Vector3(.0,0,-6.38) if h.fixed.active else Vector3(1.02,0,-2.36))
		var tint:=Color("6effc7") if up else (Color("7ddaff") if key[0]=="m" else Color("ffb448"))
		if gear:tint=Color("82ecff" if key[0]=="i" else "ff712e")
		var icon: String=["MEDIA0","ARM1A0","BPAKA0"]["hra".find(key[0])] if up else c.SLOT_PICS[owner(key) if not gear else 0]
		if gear:icon="PSTRA0" if key[0]=="p" else "BPAKA0"
		var obj:=Node3D.new()
		h.add_child(obj)
		obj.position=spot
		var gun:=Doom.billboard(obj,Vector3.UP*.74,icon,.031)
		if not up and not gear and owner(key) in [1,6]:gun.texture=c.slot_art(owner(key))
		if key[0] in ["f","i","g"]:
			var art:String={"f":key,"i":"i1","g":"frag"}[key[0]]
			gun.texture=c.gear_fx.icons[art]
		if key=="s0":
			gun.texture=preload("res://shield/shield_pickup_angle.png")
			tint=Color("67ffda")
		elif key[0]!="w":gun.texture=badges.get_icon(c,offer_id(key))
		gun.pixel_size=(1.15 if up else 1.36)/maxf(gun.texture.get_width(),gun.texture.get_height())
		gun.modulate=Color.WHITE.lerp(tint,.45 if key[0]=="m" else .09)
		var ring:=MeshInstance3D.new()
		var shape:=TorusMesh.new()
		shape.inner_radius=.65
		shape.outer_radius=.72
		shape.rings=18
		shape.ring_segments=4
		ring.mesh=shape
		ring.material_override=c.fx_material(tint*1.35)
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.add_child(ring)
		ring.position.y=.07
		var label:=pickup_label(key)
		items.append({"key":key,"p":spot,"obj":obj,"gun":gun,"label":label,"tint":tint,"seen":false})
	if h.second.active:return
	if h.fixed.active:
		# Keep the arena's own flanking caches. A guaranteed starting pack
		# supplies only owned guns. The BFG has its own separate core.
		h.arch.supplies(c,true)
		c.drop(start+Vector3(-2.2,0,-1.65),2,1)
		c.drop(start+Vector3(3.35,0,-1.25),0,26 if h.fixed.zone<2 else 32)
		if h.fixed.step>=2:c.drop(start+Vector3(3.75,0,-3.15),1,20 if h.fixed.zone<2 else 30)
		return
	# Normal resources sit apart from capacity upgrades. The first cache on the
	# approach, flank supplies and an elevated cache give distinct routes.
	var f:Vector3=h.Arena.factor(s)
	c.drop(start+Vector3(-side*3.35,0,-3.3),0,26)
	c.drop(start+Vector3(0,0,-(6.45 if s==0 else (7.85 if route<2 else 12.35))),2,1)
	c.drop(start+Vector3(-side*4.55,0,-7.),1,25 if s<3 else 37)
	if s==4:
		h.arch.supplies(c,true)
		return
	c.drop(h.Arena.LANDINGS[s]*f,2,1)
	if s<6:
		c.drop(Vector3(-3.7,0,3.8)*f,2,1)
		c.drop(Vector3(3.55,0,-6.8)*f,0,28)
		c.drop(Vector3(-3.5,0,-10.7)*f,2,1)
		if s>=2:c.drop(Vector3(3.66,0,4.7)*f,2,1)
		if s>=3:c.drop(Vector3(-2.2,0,-8.7)*f,1,35)
		if s==5:c.drop(Vector3(4.,0,-11.)*f,2,1)
	else:
		for x:float in [h.Arena.rail(s,false),h.Arena.rail(s,true)]:
			c.drop(Vector3(x*.7,0,14.),0 if x>0 else 2,26)
			c.drop(Vector3(x,h.Arena.mid(s),-1.7),1 if x<0 else 2,40)
			c.drop(Vector3(x*.72,0,-6.8),2 if x>0 else 0,28)
			c.drop(Vector3(x*.65,h.Arena.HEIGHT[s],h.Arena.TOP[s]+1.7),2 if x<0 else 0,28)
func tick(dt:float)->void:
	if not on():return
	for msg in notices:msg.life-=dt
	while not notices.is_empty() and notices[0].life<=0.:notices.pop_front()
	for j in range(items.size()-1,-1,-1):
		var d:=items[j]
		d.gun.position.y=.92+.075*sin(h.clock*3.+j)
		var dist:float=h.player.position.distance_to(d.p)
		d.seen=dist>1.17 and dist<16. and not h.eye.is_position_behind(d.gun.global_position) and not h.fight.cast_segment(h.eye.global_position,d.gun.global_position,false).wall
		if dist>1.51 or h.fight.cast_segment(h.eye.global_position,d.gun.global_position,false).wall:continue
		if acquire(d.key):
			d.obj.queue_free()
			items.remove_at(j)
