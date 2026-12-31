extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## The 4.0 arena number is a builder slot. Progress is an encounter index;
## direct play addresses the original biome + layout without entering a run.
const Atlas=preload("res://biomes.gd")
const FAMILIES=[
	["Straßenschlucht","Straßenbahndepot","Häuserblock","Hochhausruine","Flughafen","Verkehrsknoten","Industrie"],
	["Raketenmontage","Drohnenhangars","Cybernetik","Kasernen","Kommandozentren","Stahlgießereien","Verladeterminals"],
	["Biolabore","Quarantäne","Reaktoren","Raumhangars","Außenanlagen","Trümmerfelder","Überwucherung"],
	["Lavaebenen","Kulttempel","Nekropolen","Gefängnisse","Schlachtfelder","Festungen","Seelenfabriken"],
	["Sonnenhäfen","Heliostaten","Tonarchive","Astraler Garten","Weltenringe","Schleusen","Kronentempel"]]
# Never sort these rows. An encounter has a stable place in the save.
const ROUTE=[
	0,3,7,21,11,12,17,22,
	109,100,104,121,106,116,120,122,
	201,204,208,221,210,212,216,222,
	300,304,306,321,312,317,318,322,
	400,404,407,421,409,413,420,422]
const FINDS=[
	["m0"],["w1","g1"],["m1","h1","s0"],["p1","t01"],["w4","u1"],["m4","a1"],["w2","r1"],["m2","x01"],
	["i1","t11"],["t41","x11"],["f2","g2"],["w3","w7"],["m3","x41"],["t21","p2"],["m6","i2"],["x21","m8"],
	["w6","u2"],["m5","t31"],["t61","x31"],["m7","m9"],["x61","t02"],["h2","x51"],["t12","x71"],["g3","m10"],
	["a2","t42"],["x02","i3"],["f3","x12"],["x42","t71"],["t22","r2"],["t32","t72"],["x32","p3"],["t62","x81"],
	["x62","x82"],["u3","x91"],["x52","x92"],["x22","x101"],["w5","x102"],["x72"],[],[]]
# The first three stages teach the shotgun, sticky and precision. Later
# squads leave harvest targets and an open summon slot for a Pain Elemental.
const PACKS=[
	["POSS TROO POSS","TROO SPOS POSS TROO","CPOS TROO SPOS POSS","HEAD SPOS TROO POSS","SARG HEAD MEZB SPOS","SKEL SARG CPOS POSS","BSPI SKEL SPOS TROO","FATT SARG TROO POSS"],
	["SARG SKEL MEZB TROO","BSPI GRGL CPOS SPOS","FATT SARG TROO POSS","HUNT SKEL POSS SPOS","BOS2 HEAD TROO CPOS","PAIN SKEL SPOS POSS","FATT BSPI SARG POSS TROO","BOSS HEAD TROO SPOS"],
	["BSPI GRGL SKEL TROO POSS","PAIN SARG CPOS POSS","FATT HEAD PROW POSS SPOS","HUNT SKEL SARG POSS TROO","BSPI BOS2 SPOS TROO HEAD","SKEL FATT SKEL POSS TROO","WARD SARG HEAD CPOS POSS","BOSS BSPI HEAD TROO POSS"],
	["WHIP FATT SPOS GRGL POSS","PAIN SKEL SARG POSS TROO","BOSS PROW CPOS TROO POSS","WARD HEAD SKEL TROO SPOS","BOS2 BSPI WHIP SARG POSS TROO","IRON SARG HEAD CPOS POSS","SKEL SKEL BOSS HEAD TROO SPOS","FATT BSPI BOSS SARG TROO POSS"],
	["DRON BSPI SKEL TROO POSS","CANT SARG HEAD CPOS POSS","HUNT DRON FATT TROO SPOS","DRON CANT BOS2 SKEL POSS TROO","DRON IRON BSPI SARG POSS TROO","PAIN CANT SKEL SPOS TROO","WARD DRON FATT HEAD POSS TROO","CANT BOSS BSPI DRON TROO SPOS"]]
const FORMATIONS=[[0,1],[1,2],[0,2,3],[],[2,3,4],[3,4,5],[4,5,6],[]]
var active:=false
var step:=0
var layout:=0
var zone:=0
var leg:=0
var waves:Array=[]
var boss:bool:
	get:return leg in [3,7]
var last:bool:
	get:return step==ROUTE.size()-1

static func valid(code:int)->bool:
	return code>=0 and code/100<Atlas.CATALOG.size() and code%100<=22

static func title(code:int)->String:
	return Lex.t("arena.%d.%d"%[code/100,code%100])

static func tag(code:int)->String:
	var n:=code%100
	return [Lex.t("map.mid"),Lex.t("map.end")][n-21] if n>=21 else "ABC"[n%3]

func region()->String:return Lex.t("region."+str(zone))
func label()->String:return tag(layout)+"   ·   "+title(layout)
func caption(single:bool)->String:
	return (Lex.t("menu.levels") if single else "%02d / 40"%(step+1))+"    "+region()+"    /    "+label()

func select(index:int,campaign:bool,direct:int=-1)->void:
	active=true
	step=clampi(index,0,ROUTE.size()-1)
	layout=ROUTE[step] if direct<0 else direct
	zone=layout/100
	leg=step%8
	if direct>=0:
		# Off-route maps use the encounter band of their district, never RNG.
		var local:=layout%100
		leg=ROUTE.find(layout)%8 if layout in ROUTE else [0,1,2,4,5,6,6][local/3]
		step=zone*8+leg
	if boss:
		waves=Atlas.CATALOG[zone]["mid" if leg==3 else "end"][3].duplicate(true)
		return
	waves=[]
	var plan:Array=FORMATIONS[leg].duplicate()
	if not campaign and zone==0:
		plan=[leg%4,3+leg%3,7 if leg>=4 else 6]
	elif zone>0:
		if plan.size()==2:plan.append(leg+3)
		if zone>=2 or leg==6:plan.append(7)
	for row:int in plan:waves.append(Array(PACKS[zone][row].split(" ")))

func music(sheet:Array)->int:
	if boss:return sheet[2 if leg==3 else 3]
	if leg==6:
		for id in preload("res://silence.gd").ACTIVE:
			if id not in sheet[1] and id!=sheet[2] and id!=sheet[3]:return id
		return sheet[1][0]
	return sheet[1][leg-int(leg>3)]

func available(ids:Array)->Array:
	# Two main lane sockets and one side socket for a missed earlier token.
	# A skipped pickup is never granted by the map switch itself.
	var keys:Array=FINDS[step].duplicate()
	# The saw has a dedicated forward socket. It must not displace
	# a missed 4.7 pickup when loading an existing campaign.
	for j in step:
		for key:String in FINDS[j]:
			if key!="s0" and key not in ids:
				keys.append(key)
				break
		if keys.size()>FINDS[step].size():break
	if step>2 and "s0" not in ids:keys.append("s0")
	return keys
