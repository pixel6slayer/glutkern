extends RefCounted
## Pure page descriptions. All interaction is dispatched by menu.gd.
const L=preload("res://i18n/lex.gd")
const Track=preload("res://itinerary.gd")
const Inv=preload("res://ui62/inventory.gd")
const Lab=preload("res://ui62/laboratory.gd")
const Options=preload("res://ui62/options.gd")
var p:Control
var h:Node
var c:Node
var b:RefCounted
var rows:Array[Dictionary]=[]
var tabs:Array=[]
var title:=""
var heading:=""
var summary:=""
var actions:=[]
var lineup:=[]
var style:="list"

func l(key:String)->String:return L.t("lab60."+key)
func yes(on:bool)->String:return l("on" if on else "off")
func add(id:String,label:String,value:="",note:="",art:Variant="",edit:=false,locked:=false,arg:Variant=null)->Dictionary:
	var item:={"id":id,"label":label,"value":value,"note":note,"art":art,"edit":edit,"locked":locked,"arg":arg,
		"details":[],"hint":"","small":"","status":"","focus":false}
	rows.append(item)
	return item

func mode_name(i:int)->String:
	return [L.t("ui62.classic"),L.t("menu.campaign").capitalize(),L.t("ui62.endless"),"DOOM II",L.t("rail.title").capitalize()][i]

func current()->int:
	if h.rail46.active:return 4
	if h.second.active:return 3
	if h.endless.enabled:return 2
	return int(h.story.enabled)
func where()->String:
	if h.rail46.active:return h.rail46.caption()
	if h.second.active:return h.second.label()
	if h.lab.active:return L.t("map.lab")
	if h.endless.enabled:return "%02d    /    "%h.endless.depth+h.endless.label()
	return h.fixed.caption(h.practice) if h.fixed.active else L.t("sector."+str(h.stage_id))

func build(owner:Control)->void:
	p=owner
	h=p.h
	c=h.fight
	b=h.bench
	rows.clear()
	tabs=[]
	actions=[]
	lineup=[]
	summary=""
	heading=""
	style="list"
	title="Glutkern"
	match p.page:
		"boot","files":archive()
		"review":
			title=L.t("menu.endless")
			heading=where()
			add("reward",L.t("ui62.back_to_rewards"),"",L.t("ui62.your_three_offers_are_unchanged"),"back")
			add("kit",L.t("kit.title"),"",L.t("ui62.check_your_build_before_choosing"),"case")
			add("abandon",L.t("ui62.end_run"),"",L.t("ui62.discard_this_run_and_all"),"quit")
		"home":home()
		"modes","slots":modes()
		"extras":extras()
		"depot":depot()
		"maps":maps()
		"doom":second()
		"settings":Options.new().populate(self)
		"lab":Lab.new().populate(self)
		"kit","draft":Inv.new().populate(self)
		"dead":
			style="home"
			title=L.t("hud.00" if h.endless.enabled else "hud.01")
			heading=where()
			summary=L.t("hud.02")%[h.endless.depth-1,c.kills] if h.endless.enabled else L.t("title.03")%[c.kills,c.finishes,c.saws]
			add("retry",l("again") if b.active else (L.t("menu.run_new") if h.endless.enabled else L.t("ui62.try_again")),"",summary,"retry")
			add("after",l("open") if b.active else L.t("ui62.open_menu"),"",heading,"back")
			if b.active and b.has_method("from_menu"):add("trial_exit",L.t("a2.exit"),"",heading,"back")
	if p.scope=="review" and p.page=="kit":
		heading=L.t("ui62.preview_choose_a_reward")
		actions=[]
		for item in rows:
			item.id="info"
			item.hint=""
	if tabs.size()>1:actions.append(["tabs",L.t("ui62.tabs")])

func home()->void:
	style="home"
	var pause:bool=h.playing and not h.victory
	var dead:bool=c.ended<0
	title=L.t("title.02") if h.victory else (L.t("ui62.pause") if pause and not dead else "Glutkern")
	heading=mode_name(current())+"    /    "+where()
	summary=L.t("title.03")%[c.kills,c.finishes,c.saws] if h.victory else ""
	var live:bool=(h.playing if h.endless.enabled else (h.in_progress() or not h.checkpoint.is_empty())) and not h.victory
	if dead:
		add("retry",L.t("ui62.try_again") if not h.endless.enabled else L.t("menu.run_new"),"",where(),"retry")
	elif live:
		add("play",L.t("menu.continue"),"",L.t("ui62.return_to_combat") if pause else L.t("ui62.resume_at_your_latest_checkpoint"),"play")
	if not h.practice and not (dead and h.endless.enabled):
		add("new",L.t("ui62.new_run") if h.endless.enabled else L.t("ui62.new_game"),mode_name(current()),L.t("ui62.start_the_selected_mode_from"),"new")
	if h.restart.allowed():add("restart",L.t("ui62.restart_stage"),"",L.t("ui62.restore_your_state_at_the"),"retry")
	if pause and not h.lab.active and not dead:
		add("kit",L.t("kit.title"),"",L.t("ui62.inspect_your_weapons_gear_runes"),"case")
	if h.practice:
		add("leave",L.t("ui62.return_to_main_menu"),"",L.t("ui62.your_suspended_profile_will_be"),"back")
		if not h.rail46.active:add("doom" if h.second.active else "maps",L.t("menu.change_map"),"",L.t("ui62.play_individual_maps"),"map")
	else:
		add("modes",L.t("ui62.play_modes"),"05",L.t("ui62.classic_campaign_endless_doom_ii"),"modes")
		add("slots",L.t("ui62.saved_games"),"",L.t("ui62.check_your_saves_and_the"),"save")
		if Doom.ii:add("lab",l("open"),"",L.t("ui62.choose_enemies_and_test_immediately"),"target")
	add("settings",L.t("menu.settings"),"",L.t("ui62.game_video_audio_controls_and"),"settings")
	add("extras",L.t("ui62.maps_extras") if not h.practice else L.t("ui62.extras"),"",L.t("ui62.map_selection_test_tools_and"),"map")
	if not h.compact_ui:add("quit",L.t("menu.end"),"",L.t("ui62.close_glutkern"),"quit")
	actions.append(["lang","English" if L.language=="de" else "Deutsch"])

func modes()->void:
	var slots:bool=p.page=="slots"
	title=L.t("ui62.saved_games") if slots else L.t("ui62.play_modes")
	style="modes"
	heading=L.t("ui62.active")+"    /    "+mode_name(current())
	var info:=[
		L.t("ui62.40_stages_with_a_full"),
		L.t("ui62.explore_five_biomes_and_collect"),
		L.t("ui62.changing_arenas_a_choice_of"),
		L.t("ui62.campaign_and_individual_maps_from"),
		L.t("ui62.defend_the_train_and_choose")]
	for i in (4 if slots else 5):
		var act:bool=current()==i
		var value:String=L.t("ui62.active") if act else ""
		if slots:
			if i==2 and not act:continue
			if i==3:value=p.doom_slot()
			elif act:value=L.t("ui62.active")
			else:value=p.profile(i)
		var item:=add("mode",mode_name(i),value,info[i],["classic","case","loop","disk","rail"][i],false,i==3 and not Doom.ii,i)
		item.small=info[i] if not slots else (where() if act else L.t("ui62.independent_checkpoint"))
		item.focus=act
		item.hint=L.t("ui62.select")
	if not slots:add("extras",L.t("ui62.maps_extras"),"",L.t("ui62.pick_a_map_or_open"),"map")

func extras()->void:
	title=L.t("ui62.maps_extras")
	heading=where()
	if not h.practice or (not h.second.active and not h.rail46.active):
		add("maps",L.t("ui62.glutkern_single_maps"),"115",L.t("map.full"),"map")
		add("glory",L.t("map.lab"),"",L.t("ui62.preview_finishers_body_parts_and"),"target")
	if not h.practice and Doom.ii:add("doom","DOOM II","32",L.t("ui62.campaign_save_and_individual_maps"),"disk")
	if p.depot_available():
		add("depot",L.t("a2.title"),L.t("a2.test"),L.t("a2.note"),"target")
	add("film",L.t("menu.movie"),"",L.t("ui62.choose_a_scene_watch_it"),"film")
	if not h.compact_ui:add("files",L.t("ui62.switch_wad"),"DOOM2.WAD",L.t("ui62.select_an_archive_and_reload"),"folder")
	add("credits",L.t("ui62.credits"),"7.1",L.t("title.01"),"core").details=[[L.t("ui62.music_technology"),"Glutkern   /   Godot 4.8",true,"core"],[L.t("ui62.game_data"),"DOOM2.WAD   /   id Software",true,"disk"]]

func depot()->void:
	title=L.t("a2.title")
	heading="Inferno City    /    07    •    "+L.t("a2.test")
	var variant:="B" if p.depot_mixed else "A"
	var objective:=L.t("a2.b") if p.depot_mixed else L.t("a2.a")
	var rows2:=[[L.t("a2.variant"),variant,true,"map"],[l("seed"),"%06d"%p.depot_seed,true,"settings"]]
	add("trial_run",l("start"),"Start" if h.pad else "F5",objective,"play").details=rows2
	add("variant",L.t("a2.variant"),variant,objective,"map",true).details=rows2
	add("trial_seed",l("seed"),"%06d"%p.depot_seed,L.t("a2.seed"),"settings",true).details=rows2
	add("course3",L.t("a3.title"),"A3",L.t("a3.note"),"target")
	add("night5",L.t("a5.title"),"A5",L.t("a5.note"),"play")
	add("info",L.t("a2.controls"),"",L.t("a2.pad") if h.pad else L.t("a2.keys"),"target")

func maps()->void:
	title=L.t("ui62.single_maps")
	heading=L.t("map.full")
	for i in Track.Atlas.CATALOG.size():tabs.append(L.t("region."+str(i)))
	for i in 23:
		var code:int=p.tab*100+i
		var family:=L.t("family.%d.%d"%[p.tab,i/3]) if i<21 else Track.tag(code)
		var item:=add("map",Track.title(code),Track.tag(code),L.t("ui62.free_play_with_a_full"),"map" if i<21 else "target",false,false,code)
		item.small=family
		item.status=tabs[p.tab]+"   /   "+family
		item.hint=L.t("ui62.play_map")
		item.focus=h.practice and h.fixed.layout==code

func second()->void:
	title="DOOM II"
	tabs=[L.t("menu.campaign"),"MAP 01 – 16","MAP 17 – 32"]
	heading=L.t("ui62.hell_on_earth_independent_save")
	if p.tab==0:
		var saved:Dictionary=h.second.saved
		add("dresume",L.t("menu.continue"),p.doom_slot(),L.t("doom.hint"),"save",false,saved.is_empty() or saved.get("done",false))
		add("dnew",L.t("ui62.new_campaign"),"MAP 01",L.t("ui62.begin_with_independent_gear_and"),"new")
		add("dlist",L.t("ui62.single_map"),"32",L.t("map.full"),"map")
	else:
		for n in range(1+(p.tab-1)*16,1+p.tab*16):
			add("dmap",h.second.map_title(n),"MAP%02d"%n,L.t("map.full"),"map",false,false,n).hint=L.t("ui62.play_map")

func archive()->void:
	if p.page=="boot":
		style="home"
		title="Glutkern"
		heading=L.t("load.title")
		summary=L.t("load.hint")
		add("files",L.t("load.open"),"DOOM2.WAD",L.t("load.drop"),"folder")
		add("native",L.t("ui62.file_picker"),"",L.t("load.hint"),"disk")
		add("lang",L.t("menu.language"),"",L.t("menu.switch"),"settings")
		add("quit",L.t("menu.end"),"","","quit")
		return
	title=L.t("ui62.select_wad")
	heading=p.path
	if p.path!="":
		add("parent","..","",p.path,"back")
		for entry in p.entries:
			add("file" if entry.file else "dir",entry.name,"WAD" if entry.file else "",entry.path,"disk" if entry.file else "folder",false,false,entry.path)
	else:
		for f in p.entries:add("dir",f.name,"",f.path,"folder",false,false,f.path)
	add("native",L.t("ui62.file_picker"),"",L.t("load.drop"),"disk")
	actions.append(["hidden",L.t("ui62.hidden")+" · "+yes(p.hidden_files)])
