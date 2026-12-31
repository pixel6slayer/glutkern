extends RefCounted
const L=preload("res://i18n/lex.gd")
const Loot=preload("res://i18n/rewards.gd")
var v:RefCounted
var b:RefCounted
var m:RefCounted
var d:Dictionary
var p:Control
func l(key:String)->String:return v.l(key)
func difficulty(i:int)->String:return L.t(["menu.easy","menu.normal","menu.hard"][i])
func describe(a:Dictionary,live:=false)->String:
	var count:int=b.live_count() if live else m.count(a)
	var noun:=L.t("ui62.enemy") if count==1 else l("tab1")
	return l("map"+str(a.map))+"    /    %d "%count+noun+"    /    "+difficulty(a.level)+L.t("ui62.d_hp_d")%[a.hp,a.armor]+l("armor")
func gear(a:Dictionary)->String:
	return L.t("weapon."+str(a.gun))+"    ·    "+Loot.name_for(m.Kit.TREE[a.slot0][0])+"    ·    "+Loot.name_for(m.Kit.TREE[a.slot1][0])
func setting(key:String,note:String,value:="",loop:=false)->void:
	var name62:=l(key)
	var toggle:bool=m.spec[key][0]==0 and m.spec[key][1]==1
	var val:String=value if value!="" else (v.yes(d[key]) if toggle else str(d[key]))
	v.add("config",name62,val,note,"settings",true,false,[key,toggle or loop])
func populate(view:RefCounted)->void:
	v=view
	b=v.b
	m=b.cfg
	d=m.draft
	p=v.p
	v.title=l("open")
	v.tabs=[l("tab1"),L.t("ui62.arena"),L.t("ui62.loadout"),L.t("ui62.conditions"),l("tab6"),L.t("ui62.advanced")]
	if b.active:v.tabs.push_front(l("tab7"))
	var i:int=p.tab-int(b.active)
	var live:=i==-1
	var shown:Dictionary=d
	if live:
		# Never edit the snapshot used for deterministic replay.
		shown=b.base.duplicate()
		shown.hp=v.c.hp
		shown.armor=v.c.armor
		shown.gun=v.c.current_slot()
		shown.slot0=v.c.kit50.slots[0]
		shown.slot1=v.c.kit50.slots[1]
	v.heading=describe(shown,live)
	v.summary=gear(shown)
	match i:
		-1,0:catalog(live)
		1:
			v.style="arena"
			for j in 3:
				var active:bool=j==d.map
				var row:Dictionary=v.add("arena",l("map"+str(j)),L.t("ui62.selected") if active else "",l("info"+str(j)),["target","classic","modes"][j],false,false,j)
				row.focus=active
				row.hint=L.t("ui62.select_arena")
		2:
			var titles:=[L.t("ui62.weapons"),l("tab3"),L.t("ui62.shield"),"Equipment",L.t("ui62.player_upgrades")]
			var labels:=[L.t("weapon."+str(d.gun)),Loot.name_for(m.Kit.TREE[d.slot0][0]),l(["off","owned","equipped"][d.saw]),L.t("gear.ice" if d.ice else "gear.frag") if d.i or d.g else l("off"),str(d.life)+" / "+str(d.shield)]
			for j in 5:
				var r:Dictionary=v.add("draft",titles[j],labels[j],L.t("ui62.free_configuration_changes_apply_when"),["case","target","core","settings","save"][j],false,false,j)
				r.details=[[l("gun"),labels[0],true,"case"],[l("slot0")+"    /    "+l("slot1"),labels[1]+"   /   "+Loot.name_for(m.Kit.TREE[d.slot1][0]),true,"target"],[l("rune"),Loot.name_for("z"+str(d.rune)) if d.rune>=0 and d.saw else l("none"),true,"core"]]
		3:
			setting("level",L.t("ui62.sets_the_test_difficulty"),difficulty(d.level),true)
			for key in ["hp","armor","life","shield"]:setting(key,L.t("ui62.starting_values_are_constrained_by"))
			setting("god",L.t("ui62.prevents_death_during_the_test"))
			setting("infinite",L.t("ui62.automatically_replenishes_unlocked_ammo"))
			setting("charge",L.t("ui62.automatically_refills_melee_equipment_and"))
			setting("aid",L.t("ui62.allows_fodder_reinforcements_during_combat"))
			v.add("draft",L.t("ui62.ammo_supplies"),"",L.t("ui62.set_starting_supplies_and_caps"),"case",false,false,4)
			v.add("draft",L.t("ui62.melee_charges"),"",L.t("ui62.set_charges_for_each_weapon"),"target",false,false,1)
			setting("spent",L.t("ui62.availability_of_the_rescue_at"),l("spentOut" if d.spent else "available"),true)
			for j in 2:v.add("crit",l("crit"+str(j)),"",L.t("ui62.resets_armor_and_invulnerability"),"target",false,false,j)
		4:
			v.add("save",l("save"),"%d / %d"%[m.custom.size(),m.MAX_NAMES],L.t("ui62.choose_a_name_reuse_an"),"save")
			for key in m.custom:preset(key,m.custom[key],key)
			for j in 4:preset(l("preset"+str(j)),m.preset(j),j)
		5:
			setting("seed",L.t("ui62.the_same_seed_and_setup"),"%06d"%d.seed)
			var explanations:=[L.t("ui62.enemy_health_and_armor"),L.t("ui62.current_enemy_ai_state"),L.t("ui62.time_until_the_next_attack"),L.t("ui62.highlights_attacks_you_can_parry"),L.t("ui62.shows_destructible_weak_points"),L.t("ui62.shows_combat_hit_zones")]
			for j in m.DIAG.size():
				var id:String=m.DIAG[j]
				v.add("diag",l(id),v.yes(m.debug[id]),explanations[j],"target",true,false,id)
			v.add("diagreset",L.t("ui62.disable_overlays"),"",L.t("ui62.hide_all_diagnostic_overlays"),"back")
	if b.active:v.actions.append(["again",l("again")])

func catalog(live:bool)->void:
	v.style="actors"
	var active:int=b.live_count() if live else m.count(d)
	var name62:=l("group"+str(p.group))
	v.add("group",l("group"),name62,L.t("ui62.left_and_right_change_category"),"modes",true)
	for group in m.GROUPS:
		for key:String in group:
			var n:int=b.live_count(key) if live else d[key]
			if n:v.lineup.append([b.actor_name(key),n,b.portrait(key),key])
			if key not in m.GROUPS[p.group]:continue
			var r:Dictionary=v.add("live" if live else "enemy",b.actor_name(key),str(n),name62,b.portrait(key),true,false,key)
			r.focus=n>0
			r.small=name62
			r.status=("%d / %d"%[active,m.LIMIT])
			r.hint=L.t("ui62.add")
	v.add("clearLive" if live else "clear",l("liveClear" if live else "wipe"),str(active),L.t("ui62.remove_all_enemies_from_this"),"quit",false,active==0)
	if live:
		v.add("capture",l("saveLive"),"",L.t("ui62.copy_surviving_enemies_to_the"),"save")
	else:v.actions.append(["solo",L.t("ui62.start_duel")])
	v.actions.append(["group",L.t("ui62.category")])

func preset(title:String,a:Dictionary,id:Variant)->void:
	var custom:bool=id is String
	var item:Dictionary=v.add("preset",title,L.t("ui62.custom") if custom else L.t("ui62.built_in"),describe(a),"save",false,false,id)
	item.hint=L.t("ui62.load_edit")
	item.details=[[L.t("ui62.loadout"),gear(a),true,"case"],[l("seed"),str(a.seed),true,"settings"]]
	var labels:=PackedStringArray()
	for group in m.GROUPS:
		for key in group:
			if a[key]:labels.append("%dx "%a[key]+b.actor_name(key))
	item.details.append([l("tab1"),"   ·   ".join(labels) if labels.size()<=3 else L.t("ui62.load_roster")%labels.size(),true,"target"])
	if custom:item.small=L.t("ui62.load_edit_and_save_with")
