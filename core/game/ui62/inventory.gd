extends RefCounted
## Reads an active player OR a validated, detached lab recipe. Never acquire
## an item, mutate a cooldown, or run the progression adapter to build a view.
const L=preload("res://i18n/lex.gd")
const Loot=preload("res://i18n/rewards.gd")
var v:RefCounted
var c:Node
var h:Node
var s:RefCounted
var k:RefCounted
var edit:bool
var d:Dictionary
var lock:String

func icon(id:String)->Texture2D:return s.badges.get_icon(c,id)
func gun(i:int)->String:return L.t("weapon."+str(i))
func fist(w:int)->String:return Loot.name_for(k.TREE[w][0]) if w>0 else v.l("none")
func owned(on:bool,equipped:=false)->String:return v.l("equipped" if equipped else "owned") if on else lock
func rank(key:String)->int:return d[key] if edit else s.rank(key)
func grade(n:int,cap:int)->String:return "%d / %d"%[n,cap]+("   MAX" if n==cap else "")
func path(r:Dictionary,ids:Array,level:int)->void:
	for j in ids.size():
		var id:String=ids[j]
		r.details.append([Loot.name_for(id),Loot.effect(id),level>j,icon(id)])
func config(key:String,label:String,value:String,note:String,art:Variant,cycle:=false)->Dictionary:
	return v.add("config",label,value,note,art,true,false,[key,cycle])
func populate(view:RefCounted)->void:
	v=view
	h=v.h
	c=h.fight
	s=h.story
	k=c.kit50
	edit=v.p.page=="draft"
	d=h.bench.cfg.draft if edit else {}
	lock=L.t("kit.lock")
	v.title=L.t("kit.title") if not edit else L.t("ui62.test_loadout")
	v.tabs=[L.t("ui62.weapons"),v.l("tab3"),L.t("ui62.shield"),"Equipment",L.t("ui62.player_upgrades")]
	v.heading=L.t("ui62.test_setup_independent_of_saves") if edit else v.where()
	if not edit and h.bench.active:v.heading=L.t("ui62.live_current_test")
	v.style="kit"
	match v.p.tab:
		0:weapons()
		1:melee()
		2:runes()
		3:equipment()
		4:player()

func weapons()->void:
	var current:int=d.gun if edit else c.current_slot()
	if edit:config("gun",v.l("gun"),gun(current),L.t("ui62.only_enabled_weapons_can_be"),c.slot_art(current),true)
	for i in s.GUNS.size():
		var have:bool=(i==0 or bool(d["w"+str(i)])) if edit else c.slot_unlocked(i)
		var a:int=[0,1,2,3,0,4,2,1][i]
		var ammo:int=d["a"+str(a)] if edit else (c.bfg_cells if a==4 else c.ammo[a])
		var cap:int=d["cap"+str(a)] if edit else ((h.bench.base.cap4 if h.bench.active else 2) if a==4 else s.cap(a))
		var note:String=("%s    %d / %d"%[v.l("a"+str(a)),ammo,cap]) if have else L.t("ui62.weapon_not_yet_acquired")
		var art:Texture2D=c.slot_art(i)
		var r:Dictionary
		if edit and i>0:r=config("w"+str(i),gun(i),v.yes(have),note,art,true)
		else:r=v.add("weapon" if not edit else "info",gun(i),owned(have,current==i),note,art,false,not have,i)
		r.focus=have and current==i
		r.status=owned(have,current==i)
		r.hint=L.t("ui62.equip") if not edit and have and current!=i else ""
		if i!=5:
			var key:="t"+str(i)
			var n:=rank(key)
			r.small=v.l("tune")+"   "+grade(n,2) if have else ""
			path(r,[key+"1",key+"2"],n if have else 0)
			if edit:
				var tier:=config(key,v.l("tune")+"   /   "+gun(i),grade(n,2),note,icon(key+"1"))
				tier.details=r.details
		for j in s.MOD_OWNER.size():
			if s.MOD_OWNER[j]!=i:continue
			var key:="m"+str(j)
			var yes:bool=bool(d[key]) if edit else (s.mod(j) if s.on() else have)
			var alt:bool=(bool(d["alt"+str(i)]) if edit else c.arsenal.legacy[i-2]) if i in [2,3] else false
			var chosen:bool=have and yes and (j>=6)==alt
			if i in [1,7]:
				var id9:int=([1,8] if i==1 else [9,10])[d["alt"+str(i)]] if edit else c.modules9.mod_index(i)
				chosen=have and yes and j==id9
			var title:=Loot.name_for(key)
			var tier_key:="x"+str(j)
			var n:=rank(tier_key)
			var text:=Loot.effect(key)
			var modrow:Dictionary
			if edit:modrow=config(key,title,v.yes(yes),text,icon(key),true)
			else:modrow=v.add("info",title,grade(n,2) if yes else lock,text,icon(key),false,not yes)
			modrow.status=owned(yes,chosen)
			modrow.focus=chosen
			modrow.small=gun(i)+"   /   "+L.t("ui62.mod")+"   ·   "+modrow.status
			path(modrow,[tier_key+"1",tier_key+"2"],n if yes else 0)
			r.details.append([title,modrow.status+"    /    "+grade(n,2) if yes else lock,yes,icon(key)])
			if edit:
				var q:=config(tier_key,v.l("master")+"   /   "+title,grade(n,2),text,icon(tier_key+"1"))
				q.details=modrow.details
		if edit and i in [1,2,3,7]:
			var key:="alt"+str(i)
			var m:int=([1,8] if i==1 else [9,10])[d[key]] if i in [1,7] else i+4*d[key]
			config(key,v.l("mods"),Loot.name_for("m"+str(m)) if d["m"+str(m)] else v.l("off"),L.t("ui62.enable_both_mods_to_switch"),art,true)

func melee()->void:
	var pair:Array=[d.slot0,d.slot1] if edit else k.slots
	for slot in 2:
		var title:String=slot_name(slot)
		var w:int=pair[slot]
		var art:Variant=icon(k.TREE[w][0]) if w else "case"
		var note:=L.t("ui62.equipped_weapon_each_weapon_retains")
		if edit:config("slot"+str(slot),title,fist(w),note,art,true)
		else:
			var select:Dictionary=v.add("slot",title,"Glory Kill" if slot==0 and w==0 else fist(w),note,art,false,false,slot)
			select.focus=slot==v.p.socket
			select.hint=L.t("ui62.select_slot")
	if not edit:
		v.heading=L.t("ui62.target_slot")+"   /   "+slot_name(v.p.socket)
		v.actions.append(["socket",L.t("ui62.swap_slot")])
	for w in range(1,5):
		var key:String=k.TREE[w][0]
		var steps:Array=k.TREE[w].slice(1)
		var n:int=d["b"+str(w)] if edit else k.rank_for(c,w)
		var charges:int=d["c"+str(w)] if edit else floori(k.stock[w]+.00001)
		var badge:="%d / %d"%[charges,k.CAP[w]]
		var state:=slot_name(pair.find(w)) if w in pair else owned(n>=0)
		var r:Dictionary
		if edit:
			r=config("b"+str(w),fist(w),grade(n,steps.size()),Loot.effect(key),icon(key))
			config("c"+str(w),v.l("charges")+"   /   "+fist(w),badge,Loot.effect(key),icon(key))
		else:
			r=v.add("melee",fist(w),state,Loot.effect(key),icon(key),false,n<0,w)
			r.hint=L.t("ui62.equip")+"   /   "+slot_name(v.p.socket)
		r.focus=w in pair
		r.small=v.l("charges")+"   "+badge+"    ·    "+v.l("tier")+"   "+grade(n,steps.size()) if n>=0 else ""
		r.status=state+"    /    "+badge+" "+v.l("charges") if n>=0 else lock
		if w!=1:
			path(r,steps,n)
			continue
		var pn:int=d.p if edit else k.fist_rank(c)
		var total:=0
		for id in k.GAUNTLET:
			var learned:bool=k.gauntlet_owned(id,n,pn)
			total+=int(learned)
			r.details.append([Loot.name_for(id),L.t("a4."+id),learned,icon(id)])
		if edit:r.value=grade(total,k.GAUNTLET.size())
		r.small=v.l("charges")+"   "+badge+"    ·    "+v.l("tier")+"   "+grade(total,k.GAUNTLET.size())
		r.status=state+"    /    "+grade(total,k.GAUNTLET.size())+"    /    "+badge+" "+v.l("charges") if n>=0 else lock

func slot_name(slot:int)->String:
	var key:String=([h.pad59.word10(h.pad59.first10),h.pad59.melee()] if h.pad else h.pad59.keys10)[slot]
	return "Slot %d"%[slot+1]+("   /   "+key if not h.touch_active() else "")

func runes()->void:
	var saw:bool=bool(d.saw) if edit else c.saw.owned
	var rune:int=d.rune if edit else k.rune
	var note:=Loot.effect("s0")
	if edit:
		config("saw",v.l("saw"),v.l(["off","owned","equipped"][d.saw]),note,icon("s0"),true)
		config("rune",v.l("rune"),Loot.name_for("z"+str(rune)) if rune>=0 else v.l("none"),L.t("ui62.runes_require_the_shield_saw"),"core",true)
	else:
		var main:Dictionary=v.add("info",v.l("saw"),owned(saw,c.saw.active),note,icon("s0"),false,not saw)
		main.small=v.l("rune")+"   /   "+(Loot.name_for("z"+str(rune)) if rune>=0 else v.l("none"))
		main.status=main.small
	for i in 4:
		var key:="z"+str(i)
		var n:int=d[key] if edit else k.rune_rank(c,i)
		var known:bool=saw if edit else k.unlocked(c,key)
		var art:=icon(k.SIGILS[i][n])
		var r:Dictionary
		if edit:r=config(key,Loot.name_for(key),grade(n,3),Loot.effect(key),art)
		else:r=v.add("rune",Loot.name_for(key),grade(n,3) if known else lock,Loot.effect(key),art,false,not known,i)
		r.small=owned(known,rune==i and known)
		r.status=r.small+"   /   "+grade(n,3) if known else lock
		r.focus=known and rune==i
		r.hint=L.t("ui62.unequip") if rune==i else L.t("ui62.equip")
		path(r,k.SIGILS[i].slice(1),n if known else 0)

func equipment()->void:
	if edit:
		config("ice",v.l("ice"),L.t("gear.ice" if d.ice else "gear.frag") if d.g or d.i else v.l("off"),L.t("ui62.initial_choice_in_weapon_mode"),"case",true)
	for key:String in ["f","g","i"]:
		var id:=key+"1"
		var n:int=rank(key) if edit or key!="f" else s.flame_level()
		var have:bool=n>0 if edit else (s.has_frag() if key=="g" else (s.has_ice() if key=="i" else true))
		if have:n=maxi(1,n)
		var name62:=L.t("gear.flame") if key=="f" else Loot.name_for(id)
		var info:=L.t("ui62.ignites_enemies_burning_targets_drop") if key=="f" else Loot.effect(id)
		var art:=icon("f2" if key=="f" else id)
		var r:Dictionary
		if edit:r=config(key,name62,grade(n,3) if n else v.l("off"),info,art)
		else:
			r=v.add("info",name62,grade(n,3) if have else lock,info,art,false,not have)
			var selected:bool=have and (key=="f" or (key=="i")==c.ice_selected)
			r.focus=selected
			var left:float={"f":c.flame,"g":c.nade,"i":c.ice_cooldown}[key]
			r.small=owned(have,selected)+("    /    "+(L.decimal("%.1f s"%left) if left>0. else v.l("available")) if have else "")
			if key!="f" and c.saw.active and have:r.small=L.t("ui62.available_in_weapon_mode")
			r.status=r.small
		path(r,[key+"2",key+"3"],n-1)

func player()->void:
	if edit:
		for key:String in ["life","hp","shield","armor"]:config(key,v.l(key),str(d[key]),L.t("ui62.starting_values_cannot_exceed_their"),icon("h1" if key in ["hp","life"] else "r1"))
	else:
		for j in 3:
			var key:="hra"[j]
			var n:int=s.level(j)
			var label:String=[v.l("life"),v.l("shield"),L.t("ui62.ammo_capacity")][j]
			var detail:String=L.t("ui62.maximum_carried_for_each_ammo")
			var value:=grade(n,2)
			if j<2:
				var cap:int=s.life() if j==0 else s.shield()
				var actual:int=c.hp if j==0 else c.armor
				value="%d / %d"%[actual,cap]
				detail=L.t("ui62.current_maximum")+"   ·   "+value
				if s.on() and not h.bench.active:detail+="    (+%d)"%[cap-s.CAPS[0]]
			if h.bench.active and j==2:value=v.l("tab0")
			var r:Dictionary=v.add("info",label,value,detail,icon(key+"1"))
			if not h.bench.active and (s.on() or j==2):
				r.small=v.l("tier")+"   "+grade(n,2)
				path(r,[key+"1",key+"2"],n)
	var u:=rank("u")
	var radius:=L.decimal("%.2f m"%[1.64,2.35,3.10,4.0][u])
	var desc:=L.t("ui62.collects_loot_within_this_radius")+"   "+radius
	var range_row:Dictionary=config("u",v.l("u"),grade(u,3),desc,icon("u1")) if edit else v.add("info",v.l("u"),radius,desc,icon("u1"))
	range_row.small=v.l("tier")+"   "+grade(u,3)
	path(range_row,["u1","u2","u3"],u)
	for i in 5:
		var key:="a"+str(i)
		var capkey:="cap"+str(i)
		var art:=icon("+bfg" if i==4 else "+ammo")
		var info:=L.t("ui62.current_supply_and_maximum_capacity")
		if edit:
			config(key,v.l(key),str(d[key]),info,art)
			config(capkey,v.l(key)+"   /   "+v.l("max"),str(d[capkey]),info,art)
		else:
			var n:int=c.ammo[i] if i<4 else c.bfg_cells
			var cap:int=s.cap(i) if i<4 else (h.bench.base.cap4 if h.bench.active else 2)
			var r:Dictionary=v.add("info",v.l(key),"%d / %d"%[n,cap],info,art)
			if i<4 and s.on() and not h.bench.active:r.small="+%d"%[cap-s.LOADS[0][i]]
