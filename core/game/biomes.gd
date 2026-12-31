extends RefCounted
## Layout IDs 0–22 remain the original city. Each new book owns a hundred.
## A card names its arena, layout and ordered waves. No health overrides.
const CITY_NAMES=["BOULEVARD","BARRIKADE","UNTERFÜHRUNG","ENDSTATION","ENTGLEISUNG","SCHWEBEBAHN","HINTERHÖFE","EINKAUFSZENTRUM","DACHSTRASSE","TREPPENHAUS","BAUSTELLE","ZWILLINGSTÜRME","WRACKGASSE","FLÜGELBRUCH","TERMINAL","AUTOBAHNKREUZ","U-BAHN-SCHACHT","BRÜCKENSTURZ","PRODUKTIONSHALLE","STAHLWERK","FABRIKRUINE"]
const CITY_POOL=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
const CATALOG=[
	{"name":"INFERNO CITY","maps":[[4,21]],
	 "mid":["GRÜNER STAHL",4,21,[["HEAD","TROO","POSS"],["CYMA","SPOS","TROO","POSS"]]],
	 "end":["DER BELAGERER",4,22,[["SARG","SARG","SPOS","POSS"],["CYBR","HEAD","POSS","TROO"]]]},
	{"name":"STAHLWERKE","maps":[[4,21]],
	 "mid":["PUMPENWACHE",4,121,[["SARG","BSPI","POSS","POSS"],["HUNT","MEZB","CPOS","TROO"]]],
	 "end":["DIE WEBERIN",4,122,[["SKEL","SARG","FATT","SPOS"],["SPID","TROO","POSS","SPOS"]]]},
	{"name":"DEIMOS","maps":[[4,21]],
	 "mid":["TOTENFUNK",4,221,[["HEAD","HEAD","SPOS","TROO"],["VILE","SPOS","TROO","POSS"]]],
	 "end":["BLUTCHOR",4,222,[["BOS2","HEAD","HEAD","TROO"],["BOSS","BOSS","SKEL","HEAD","POSS"]]]},
	{"name":"ASCHENKÜSTE","maps":[[4,21]],
	 "mid":["KESSELBRUCH",4,321,[["FATT","CPOS","TROO","POSS"],["WARD","GRGL","SARG","POSS"]]],
	 "end":["ASCHEFÜRST",4,322,[["FATT","BSPI","POSS","SPOS"],["CYBR","SKEL","BSPI","POSS"]]]}, 
	{"name":"URDAK","maps":[[4,21]],
	 "mid":["DAS ASTROLABIUM",4,421,[["DRON","TROO","POSS"],["VIGI","DRON","POSS","SPOS"]]],
	 "end":["THRON DER AURORA",4,422,[["CANT","DRON","TROO","POSS"],["REGN","DRON","POSS","SPOS"]]]}]
const BOOKS={4:preload("res://worlds/urdak.gd"),1:preload("res://worlds/steel.gd"),2:preload("res://worlds/deimos.gd"),3:preload("res://worlds/ash.gd")}
var cycle:=0
var zone:=-1
var leg:=7
var bag:Array=[]
var visit:Array=[]
var card:Array=[]
func draw(run:RefCounted)->int:
	leg=(leg+1)%8
	if leg==0:
		zone=(zone+1)%CATALOG.size()
		if zone==0:cycle+=1
		var district:Dictionary=CATALOG[zone]
		# Each plan has one ticket. Bosses are separate, fixed cards.
		var options:Array=run.mix(CITY_POOL if zone==0 else range(BOOKS[zone].MAPS.size()-2))
		visit=[]
		var last_family:=-1
		for k in 8:
			if k in [3,7]:
				visit.append(district.mid if k==3 else district.end)
				continue
			var pick:=0
			for i in options.size():
				if int(options[i])/3!=last_family:
					pick=i
					break
			var local:int=options.pop_at(pick)
			last_family=local/3
			var title:String=CITY_NAMES[local] if zone==0 else BOOKS[zone].MAPS[local][0]
			visit.append([title,4,zone*100+local,[]])
	card=visit[leg]
	run.layout=card[2]
	return card[1]

func boss_waves(run:RefCounted)->Array:
	var waves:Array=card[3].duplicate(true)
	var escort:=["SPOS","HEAD","SKEL","BSPI","BOS2"]
	for squad:Array in waves:
		for i in mini((5 if squad[0]=="VILE" else 6)-squad.size(),(run.depth-1)/8):
			squad.append(escort[mini(4,i+cycle-1)])
	# Later cycles add a breach wave but always end on the named encounter.
	if cycle>1:waves.push_front(run.mix(["SARG","HEAD","TROO","SKEL","POSS","BOSS" if cycle>2 else "FATT"]))
	return waves
