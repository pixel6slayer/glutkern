extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Stable pickup ID -> display keys (name, source, category), target rank, maximum, effect glyph.
## Eligibility, amounts, costs, input semantics and save IDs remain in their original systems.
const DATA={
	"z0": ["loot.z0.name", "kit.runes", "reward.ability", 0, 0, "area"],
	"z1": ["loot.z1.name", "kit.runes", "reward.ability", 0, 0, "cone"],
	"z2": ["loot.z2.name", "kit.runes", "reward.ability", 0, 0, "scope"],
	"z3": ["loot.z3.name", "kit.runes", "reward.ability", 0, 0, "damage"],
	"z01": ["loot.z01.name", "loot.z0.name", "reward.ability", 1, 3, "crack61"],
	"z02": ["loot.z02.name", "loot.z0.name", "reward.ability", 2, 3, "brand61"],
	"z03": ["loot.z03.name", "loot.z0.name", "reward.ability", 3, 3, "rift61"],
	"z11": ["loot.z11.name", "loot.z1.name", "reward.ability", 1, 3, "pair61"],
	"z12": ["loot.z12.name", "loot.z1.name", "reward.ability", 2, 3, "trio61"],
	"z13": ["loot.z13.name", "loot.z1.name", "reward.ability", 3, 3, "fan61"],
	"z21": ["loot.z21.name", "loot.z2.name", "reward.ability", 1, 3, "clip61"],
	"z22": ["loot.z22.name", "loot.z2.name", "reward.ability", 2, 3, "care61"],
	"z23": ["loot.z23.name", "loot.z2.name", "reward.ability", 3, 3, "burst61"],
	"z31": ["loot.z31.name", "loot.z3.name", "reward.ability", 1, 3, "coil61"],
	"z32": ["loot.z32.name", "loot.z3.name", "reward.ability", 2, 3, "nova61"],
	"z33": ["loot.z33.name", "loot.z3.name", "reward.ability", 3, 3, "bolt61"],
	"b11": ["loot.b11.name", "gear.punch", "reward.ability", 1, 6, "damage"],
	"b12": ["loot.b12.name", "gear.punch", "reward.ability", 3, 6, "speed"],
	"b13": ["loot.b13.name", "gear.punch", "reward.ability", 4, 6, "wing"],
	"b14": ["loot.b14.name", "gear.punch", "reward.ability", 6, 6, "punch"],
	"b20": ["loot.b20.name", "kit.paths", "reward.ability", 0, 0, "chain"],
	"b21": ["loot.b21.name", "loot.b20.name", "reward.ability", 1, 4, "clock"],
	"b22": ["loot.b22.name", "loot.b20.name", "reward.ability", 2, 4, "flame"],
	"b23": ["loot.b23.name", "loot.b20.name", "reward.ability", 3, 4, "break"],
	"b24": ["loot.b24.name", "loot.b20.name", "reward.ability", 4, 4, "firearmor"],
	"b40": ["gear.saw", "kit.paths", "reward.ability", 0, 0, "teeth"],
	"b41": ["loot.b41.name", "gear.saw", "reward.ability", 1, 4, "clock"],
	"b42": ["loot.b42.name", "gear.saw", "reward.ability", 2, 4, "teeth"],
	"b43": ["loot.b43.name", "gear.saw", "reward.ability", 3, 4, "area"],
	"b44": ["loot.b44.name", "gear.saw", "reward.ability", 4, 4, "ammo"],
	"b30": ["loot.b30.name", "kit.paths", "reward.ability", 0, 0, "stop"],
	"b31": ["loot.b31.name", "loot.b30.name", "reward.ability", 1, 3, "lifearea"],
	"b32": ["loot.b32.name", "loot.b30.name", "reward.ability", 2, 3, "area"],
	"b33": ["loot.b33.name", "loot.b30.name", "reward.ability", 3, 3, "cool"],
	"w7": ["weapon.7", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"m8": ["mod.8", "weapon.1", "reward.mod", 0, 0, "trio61"],
	"m9": ["mod.9", "weapon.7", "reward.mod", 0, 0, "fan61"],
	"m10": ["mod.10", "weapon.7", "reward.mod", 0, 0, "armor"],
	"t71": ["loot.t71.name", "weapon.7", "reward.grade", 1, 2, "speed"],
	"t72": ["loot.t72.name", "weapon.7", "reward.grade", 2, 2, "damage"],
	"x81": ["loot.x81.name", "mod.8", "reward.grade", 1, 2, "cool"],
	"x82": ["loot.x82.name", "mod.8", "reward.grade", 2, 2, "ammo"],
	"x91": ["loot.x91.name", "mod.9", "reward.grade", 1, 2, "speed"],
	"x92": ["loot.x92.name", "mod.9", "reward.grade", 2, 2, "cool"],
	"x101": ["loot.x101.name", "mod.10", "reward.grade", 1, 2, "cool"],
	"x102": ["loot.x102.name", "mod.10", "reward.grade", 2, 2, "stop"],
	"w1": ["weapon.1", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"w2": ["weapon.2", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"w3": ["weapon.3", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"w4": ["weapon.4", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"w5": ["weapon.5", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"w6": ["weapon.6", "reward.weapon", "reward.weapon", 0, 0, "open"],
	"m0": ["mod.0", "weapon.0", "reward.mod", 0, 0, "sticky"],
	"m1": ["mod.1", "weapon.1", "reward.mod", 0, 0, "scope"],
	"m2": ["mod.2", "weapon.2", "reward.mod", 0, 0, "blast"],
	"m3": ["mod.3", "weapon.3", "reward.mod", 0, 0, "lock"],
	"m4": ["mod.4", "weapon.4", "reward.mod", 0, 0, "hook"],
	"m5": ["mod.5", "weapon.6", "reward.mod", 0, 0, "blade"],
	"m6": ["mod.6", "weapon.2", "reward.mod", 0, 0, "chain"],
	"m7": ["mod.7", "weapon.3", "reward.mod", 0, 0, "remote"],
	"h1": ["loot.h1.name", "reward.capacity", "reward.capacity", 1, 2, "health"],
	"h2": ["loot.h2.name", "reward.capacity", "reward.capacity", 2, 2, "health"],
	"r1": ["loot.r1.name", "reward.capacity", "reward.capacity", 1, 2, "armor"],
	"r2": ["loot.r2.name", "reward.capacity", "reward.capacity", 2, 2, "armor"],
	"a1": ["loot.a1.name", "reward.capacity", "reward.capacity", 1, 2, "ammo"],
	"a2": ["loot.a2.name", "reward.capacity", "reward.capacity", 2, 2, "ammo"],
	"p1": ["gear.punch", "reward.ability", "reward.ability", 0, 0, "punch"],
	"p2": ["loot.p2.name", "gear.punch", "reward.ability", 2, 6, "damage"],
	"p3": ["loot.p3.name", "gear.punch", "reward.ability", 5, 6, "lifearea"],
	"s0": ["saw.name", "reward.perk", "reward.perk", 0, 0, "saw"],
	"g1": ["gear.frag", "reward.perk", "reward.perk", 1, 3, "blast"],
	"g2": ["loot.g2.name", "gear.frag", "reward.perk", 2, 3, "damage"],
	"g3": ["loot.g3.name", "gear.frag", "reward.perk", 3, 3, "area"],
	"i1": ["gear.ice", "reward.perk", "reward.perk", 1, 3, "freeze"],
	"i2": ["loot.i2.name", "gear.ice", "reward.perk", 2, 3, "area"],
	"i3": ["loot.i3.name", "gear.ice", "reward.perk", 3, 3, "clock"],
	"u1": ["loot.u1.name", "reward.pickup", "reward.perk", 1, 3, "magnet"],
	"u2": ["loot.u2.name", "reward.pickup", "reward.perk", 2, 3, "magnet"],
	"u3": ["loot.u3.name", "reward.pickup", "reward.perk", 3, 3, "magnet"],
	"f2": ["loot.f2.name", "gear.flame", "reward.perk", 2, 3, "cone"],
	"f3": ["loot.f3.name", "gear.flame", "reward.perk", 3, 3, "burntime"],
	"t01": ["loot.t01.name", "weapon.0", "reward.grade", 1, 2, "choke"],
	"t02": ["loot.t02.name", "weapon.0", "reward.grade", 2, 2, "icehit"],
	"t11": ["loot.t11.name", "weapon.1", "reward.grade", 1, 2, "speed"],
	"t12": ["loot.t12.name", "weapon.1", "reward.grade", 2, 2, "refund"],
	"t21": ["loot.t21.name", "weapon.2", "reward.grade", 1, 2, "speed"],
	"t22": ["loot.t22.name", "weapon.2", "reward.grade", 2, 2, "firehit"],
	"t31": ["loot.t31.name", "weapon.3", "reward.grade", 1, 2, "speed"],
	"t32": ["loot.t32.name", "weapon.3", "reward.grade", 2, 2, "area"],
	"t41": ["loot.t41.name", "weapon.4", "reward.grade", 1, 2, "cool"],
	"t42": ["loot.t42.name", "weapon.4", "reward.grade", 2, 2, "firearmor"],
	"t61": ["loot.t61.name", "weapon.6", "reward.grade", 1, 2, "saving"],
	"t62": ["loot.t62.name", "weapon.6", "reward.grade", 2, 2, "wing"],
	"x01": ["loot.x01.name", "mod.0", "reward.grade", 1, 2, "cool"],
	"x02": ["loot.x02.name", "mod.0", "reward.grade", 2, 2, "area"],
	"x11": ["loot.x11.name", "mod.1", "reward.grade", 1, 2, "cool"],
	"x12": ["loot.x12.name", "mod.1", "reward.grade", 2, 2, "break"],
	"x21": ["loot.x21.name", "mod.2", "reward.grade", 1, 2, "retain"],
	"x22": ["loot.x22.name", "mod.2", "reward.grade", 2, 2, "flame"],
	"x31": ["loot.x31.name", "mod.3", "reward.grade", 1, 2, "scope"],
	"x32": ["loot.x32.name", "mod.3", "reward.grade", 2, 2, "cool"],
	"x41": ["loot.x41.name", "mod.4", "reward.grade", 1, 2, "flame"],
	"x42": ["loot.x42.name", "mod.4", "reward.grade", 2, 2, "cool"],
	"x51": ["loot.x51.name", "mod.5", "reward.grade", 1, 2, "speed"],
	"x52": ["loot.x52.name", "mod.5", "reward.grade", 2, 2, "saving"],
	"x61": ["loot.x61.name", "mod.6", "reward.grade", 1, 2, "chain"],
	"x62": ["loot.x62.name", "mod.6", "reward.grade", 2, 2, "stop"],
	"x71": ["loot.x71.name", "mod.7", "reward.grade", 1, 2, "area"],
	"x72": ["loot.x72.name", "mod.7", "reward.grade", 2, 2, "flame"],
	"+bfg": ["loot.+bfg.name", "reward.supply", "reward.supply", 0, 0, "core"],
	"+hp": ["loot.+hp.name", "reward.supply", "reward.supply", 0, 0, "health"],
	"+armor": ["loot.+armor.name", "reward.supply", "reward.supply", 0, 0, "armor"],
	"+ammo": ["loot.+ammo.name", "reward.supply", "reward.supply", 0, 0, "ammo"],
	"+aid": ["loot.+aid.name", "reward.depot", "reward.depot", 0, 0, "armor"],
	"+medpack": ["loot.+medpack.name", "reward.depot", "reward.depot", 0, 0, "ammo"],
	"+armory": ["loot.+armory.name", "reward.depot", "reward.depot", 0, 0, "ammo"],
}

static func name_for(id:String)->String:
	return Lex.t(DATA[id][0])

static func effect(id:String)->String:
	return Lex.t("loot."+id+".effect")

static func from_rank(id:String)->String:
	var row:Array=DATA[id]
	return Lex.t("reward.level")%[row[3]-1,row[3],row[4]] if row[4] else ""

static func subject(id:String)->String:
	return Lex.t(DATA[id][1])

static func action(id:String)->String:
	var row:Array=DATA[id]
	if id.begins_with("+"):return Lex.t("reward.take")
	return Lex.t("reward.improve" if row[3]>1 or id=="b11" else "reward.unlock")

static func heading(id:String)->String:
	var row:Array=DATA[id]
	var t:=name_for(id)
	if (id[0]=="b" or id in ["p2","p3"]) and row[4]>0:t=Lex.t("kit.short"+("1" if id[0]=="p" else id[1]))+"   /   "+t
	if row[4]>0:t+="   /   "+Lex.t("reward.acquired")%[row[3],row[4]]
	return t

static func notice(id:String,extra:String,amount:int,pad:bool,touch:bool)->String:
	var text:=effect(id).replace("\n","   ")
	if id[0]=="w" and id!="w5":
		var kind:int=[0,1,2,3,0,2,2,1][int(id[1])]
		return Lex.t("reward.add")%[amount,Lex.t("ammo."+str(kind))] if amount>0 else Lex.t("reward.full")
	if id=="s0":return Lex.t("saw.switch")+"   /   "+("L3" if pad else (Lex.t("touch.SWAP48") if touch else "M"))
	if id=="i1":
		return Lex.t("gear.ice")+"   /   "+(Lex.t("reward.grenade") if pad else (Lex.t("touch.EIS") if touch else "T"))
	if id[0]=="m":
		var owner:=subject(id)
		if extra=="missing":return owner+"   /   "+Lex.t("reward.missing")
		if extra=="switch":return owner+"   /   "+Lex.t("reward.swap")+"   "+(Lex.t("reward.dpad") if pad else ("MOD ⇄" if touch else "Z"))
		return owner+"   /   "+text
	if id[0] in ["t","x"] or (id[0]=="z" and id.length()==3):text=subject(id)+"   /   "+text
	return text
