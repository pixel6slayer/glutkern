extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Pixel coordinates refer to the unscaled front projection in the player's IWAD.
## Each entry has 4 routes: head, centre, flank / low, and airborne / dash.
## A route gives the HUD name, motion, fracture plane, focus X/Y, handedness,
## contact and last frame in hundredths of a second. Poses are never exported.
const BOOK={
"PROW":["Prowler", "A", "red", [23, 0, 42, 0, 41, 12, 36, 16, 27, 16, 23, 12], [47, 16, 60, 16, 62, 48, 54, 49, 46, 40], [["SCHÄDELGRIFF", "pluck", "neck", 32, 16, 1, 39, 79], ["SCHATTENRISS", "cross", "cross", 32, 30, -1, 46, 89], ["KRALLENSCHNITT", "sweep", "waist", 54, 41, 1, 43, 85], ["VERSIEGELT", "slam", "split", 32, 21, -1, 48, 92]]],
"GRGL":["Gargoyle", "A", "red", [13, 0, 32, 0, 31, 8, 26, 12, 17, 12, 13, 8], [31, 12, 44, 12, 46, 37, 38, 38, 30, 29], [["HORNBRUCH", "crush", "neck", 22, 12, 1, 39, 79], ["KRALLENSTICH", "combo", "core", 22, 26, -1, 46, 89], ["FLUGVERBOT", "rip", "arm", 38, 30, 1, 43, 85], ["STEINREGEN", "drop", "burst", 22, 17, -1, 48, 92]]],
"WHIP":["Whiplash", "A", "red", [17, 0, 36, 0, 35, 12, 30, 16, 21, 16, 17, 12], [35, 16, 48, 16, 50, 44, 42, 45, 34, 36], [["GENICKZUG", "hook", "neck", 26, 16, 1, 39, 79], ["SCHLANGENBISS", "stab", "core", 26, 30, -1, 46, 89], ["PEITSCHENRISS", "rip", "arm", 42, 37, 1, 43, 85], ["RÜCKGRAT", "drop", "split", 26, 21, -1, 48, 92]]],
"MEZB":["Mechazombie", "A", "red", [13, 0, 32, 0, 31, 8, 26, 12, 17, 12, 13, 8], [30, 12, 43, 12, 45, 43, 37, 44, 29, 35], [["VISIERSPALT", "cut", "neck", 22, 12, 1, 39, 79], ["KURZSCHLUSS", "charge", "core", 22, 26, -1, 46, 89], ["LAUFBRUCH", "return", "arm", 37, 36, 1, 43, 85], ["STAMPFER", "slam", "waist", 22, 17, -1, 48, 92]]],
"DRON":["Maykr Drone", "A", "red", [31, 0, 50, 0, 49, 16, 44, 20, 35, 20, 31, 16], [47, 20, 60, 20, 62, 45, 54, 46, 46, 37], [["AUSGEKNIPST", "pluck", "neck", 40, 20, 1, 39, 79], ["BRENNLINSE", "charge", "core", 40, 34, -1, 46, 89], ["SCHULTERBRUCH", "rip", "arm", 54, 38, 1, 43, 85], ["FLIMMERSTURZ", "drop", "split", 40, 25, -1, 48, 92]]],
"CANT":["Blood Maykr", "A", "red", [31, 0, 50, 0, 49, 18, 44, 22, 35, 22, 31, 18], [50, 22, 63, 22, 65, 50, 57, 51, 49, 42], [["STUMMES LIED", "crush", "neck", 40, 22, 1, 39, 79], ["DURCHSCHLAG", "combo", "core", 40, 36, -1, 46, 89], ["SCHWINGE", "cross", "cross", 57, 43, 1, 43, 85], ["ABGESANG", "slam", "waist", 40, 27, -1, 48, 92]]],
"VIGI":["Sphärenhüter", "A", "green", [40, 0, 60, 0, 60, 14, 54, 18, 44, 18, 40, 13], [62, 15, 77, 15, 87, 30, 79, 49, 63, 36], [["POLARBRUCH", "pluck", "neck", 50, 15, 1, 39, 79], ["KEHRSEITE", "charge", "core", 50, 36, -1, 46, 89], ["ZAHNKRANZ", "sweep", "waist", 56, 41, 1, 44, 86], ["KOMET", "drop", "burst", 50, 18, -1, 48, 92]]],
"REGN":["Aurelia", "A", "red", [39, 0, 59, 0, 59, 15, 53, 19, 43, 19, 39, 14], [61, 16, 76, 16, 86, 31, 78, 50, 62, 37], [["BLINDE SONNE", "crush", "neck", 49, 16, 1, 39, 79], ["KERNBRUCH", "combo", "core", 49, 37, -1, 46, 89], ["SONNENFINSTERNIS", "rip", "arm", 68, 42, 1, 44, 86], ["ENTTHRONT", "slam", "split", 49, 19, -1, 48, 92]]],

"PAIN":["Pain Elemental", "A", "red", [19, 0, 57, 0, 57, 27, 42, 31, 32, 31, 19, 26], [50, 28, 65, 28, 75, 43, 67, 62, 51, 49], [["AUGENLICHT", "pluck", "skull", 38, 28, 1, 39, 79], ["HUNGERLOCH", "charge", "core", 38, 28, -1, 46, 89], ["ZANGENGRIFF", "cross", "cross", 44, 32, 1, 44, 86], ["SCHLUNDSTURZ", "drop", "split", 38, 31, -1, 48, 92]]],
"SKUL":["Lost Soul", "A", "red", [11, 0, 33, 0, 33, 23, 26, 27, 16, 27, 11, 22], [34, 24, 49, 24, 59, 39, 51, 58, 35, 45], [["GLUTKERN", "crush", "skull", 22, 24, 1, 39, 79], ["SCHÄDELBRUCH", "combo", "core", 22, 23, -1, 46, 89], ["KEHRFEUER", "sweep", "waist", 28, 26, 1, 44, 86], ["FUNKENREGEN", "drop", "burst", 22, 27, -1, 48, 92]]],
"WARD":["Marauder", "A", "red", [12, 0, 31, 0, 30, 8, 25, 12, 16, 12, 12, 8], [28, 12, 41, 12, 43, 40, 35, 41, 27, 32], [["HELMBRUCH", "pluck", "neck", 21, 12, 1, 39, 79], ["GEGENSCHLAG", "combo", "core", 21, 26, -1, 46, 89], ["PARADE", "cross", "cross", 35, 33, 1, 43, 85], ["SPALTSCHLAG", "slam", "split", 21, 17, -1, 48, 92]]],
"HUNT":["Doom Hunter", "A", "red", [32, 0, 51, 0, 50, 16, 45, 20, 36, 20, 32, 16], [61, 20, 74, 20, 76, 59, 68, 60, 60, 51], [["FUNKENFLUG", "hook", "neck", 41, 20, 1, 39, 79], ["ÜBERLAST", "charge", "core", 41, 34, -1, 46, 89], ["TRENNFUGE", "sweep", "waist", 68, 52, 1, 43, 85], ["STURZFLUG", "drop", "burst", 41, 25, -1, 48, 92]]],
"IRON":["Armored Baron", "A", "green", [40, 0, 60, 0, 60, 14, 54, 18, 44, 18, 40, 13], [62, 15, 77, 15, 87, 30, 79, 49, 63, 36], [["NIETENZUG", "crush", "neck", 50, 15, 1, 39, 79], ["SCHMIEDEFEUER", "charge", "core", 50, 36, -1, 46, 89], ["GELENKBRUCH", "rip", "arm", 69, 41, 1, 44, 86], ["AMBOSS", "slam", "split", 50, 18, -1, 48, 92]]],

"VILE":["Arch-vile","Q","red",[10,0,29,0,29,14,24,17,14,17,9,10],[0,11,11,15,12,44,0,48],[
 ["EXORZISMUS","pluck","neck",19,12,1,39,81],
 ["ASCHENSIEGEL","charge","core",19,30,1,48,88],
 ["BANNBRUCH","cross","cross",14,29,-1,43,83],
 ["STUMMER CHOR","drop","diag",19,19,1,45,87]]],
"CYMA":["Cyber-Mancubus","G","green",[31,0,56,0,55,18,47,21,35,18],[0,13,16,15,22,32,20,50,0,51],[
 ["VISIERBRUCH","crush","neck",43,12,1,45,85],
 ["DRUCKABFALL","charge","core",43,30,-1,54,94],
 ["RÜCKSCHLAG","return","arm",11,38,-1,47,89],
 ["HARTMETALL","drop","burst",42,22,1,48,94]]],
"SPID":["Spider Mastermind","G","red",[61,0,129,0,137,19,117,43,84,45,63,30],[22,15,63,28,52,55,4,106,0,85],[
 ["SYNAPSENSCHNITT","cut","neck",97,31,1,47,91],
 ["KURZSCHLUSS","charge","core",97,55,1,53,98],
 ["GELENKBRUCH","rip","arm",49,41,-1,47,87],
 ["HIRNSPALTER","slam","split",97,15,1,48,97]]],
"TROO":["Imp","A","red",[15,0,27,0,27,9,24,16,17,16,15,10],[0,9,10,12,12,20,10,38,0,38],[
 ["HALSMOND","cut","neck",21,15,1,36,73],
 ["RIPPENBRECHER","combo","core",21,23,-1,43,76],
 ["SCHULTERHEBEL","rip","arm",9,18,-1,41,75],
 ["FALLBEIL","drop","split",21,10,1,38,72]]],
"POSS":["Zombieman","A","red",[9,0,22,0,22,7,18,12,12,12,9,8],[0,8,7,8,9,18,17,22,14,30,0,28],[
 ["ABSCHLAG","hook","neck",15,10,1,32,66],
 ["SCHROTSTOSS","shot","core",15,17,1,34,69],
 ["QUERSCHNITT","sweep","waist",16,29,-1,36,73],
 ["KREUZHIEB","cross","cross",15,14,-1,42,76]]],
"SPOS":["Shotgun Guy","A","red",[9,0,22,0,22,8,18,12,12,12,10,8],[0,7,7,8,9,15,14,21,11,28,0,27],[
 ["KEHLSCHNITT","cut","neck",15,11,-1,31,67],
 ["DOPPELHAKEN","combo","neck",15,8,1,43,76],
 ["ENTWAFFNET","rip","arm",8,19,-1,42,78],
 ["SCHROT VON OBEN","slam","burst",15,18,1,38,73]]],
"CPOS":["Chaingunner","A","red",[15,0,30,0,29,9,26,14,19,14,15,9],[0,12,14,10,15,22,19,31,15,42,0,42],[
 ["SCHÄDELKLEMME","crush","skull",22,7,1,41,76],
 ["DURCHSTICH","stab","core",22,21,1,39,76],
 ["GURTBRAND","return","arm",11,31,-1,48,84],
 ["TRENNMESSER","drop","diag",19,12,-1,39,76]]],
"SARG":["Pinky","F","red",[11,10,32,10,32,33,28,41,17,41,12,34],[12,31,32,31,31,43,14,43],[
 ["OBERKIEFER","hook","neck",22,17,-1,36,75],
 ["RACHENKNALL","shot","burst",22,27,1,35,73],
 ["UNTERKIEFER","rip","arm",22,36,1,43,82],
 ["SPALTZAHN","drop","split",22,15,1,42,80]]],
"HEAD":["Cacodemon","A","blue",[27,26,31,24,36,26,38,29,35,33,28,33,25,30],[3,40,16,46,32,49,47,45,58,39,56,66,8,66],[
 ["AUGENRAUB","pluck","neck",31,29,1,43,83],
 ["KUGELBLITZ","charge","burst",32,40,1,47,83],
 ["GEBISSBRUCH","sweep","arm",31,46,-1,38,78],
 ["ZWEI HÄLFTEN","cross","cross",31,30,1,45,82]]],
"SKEL":["Revenant","K","red",[17,0,30,0,30,11,26,15,20,15,17,10],[33,7,45,7,46,20,35,23,31,17],[
 ["KNOCHENSÄGE","cut","neck",24,14,-1,35,73],
 ["BRUSTBEIN","stab","core",25,30,-1,39,76],
 ["ROHRKREPIERER","return","arm",39,15,1,48,86],
 ["WIRBELSÄULE","drop","split",24,16,-1,40,78]]],
"FATT":["Mancubus","G","red",[36,0,55,0,54,13,51,20,41,20,36,14],[0,17,15,18,21,30,22,49,0,51],[
 ["FLEISCHHAKEN","hook","neck",45,17,1,41,83],
 ["KESSELDRUCK","charge","burst",45,35,1,53,92],
 ["ROHRBRUCH","return","arm",12,40,-1,50,91],
 ["SCHLACHTHIEB","drop","diag",45,20,1,43,82]]],
"BSPI":["Arachnotron","A","blue",[27,0,73,0,70,16,63,23,36,23,28,16],[0,8,21,8,34,25,30,32,19,26,14,55,0,55],[
 ["HIRNSCHNITT","cut","neck",50,22,1,37,77],
 ["KURZSCHLUSS","return","core",51,27,1,48,85],
 ["STELZENBRUCH","rip","arm",24,22,-1,45,83],
 ["GEHÄUSEBRUCH","slam","split",50,11,-1,40,78]]],
"BOS2":["Hell Knight","A","green",[5,0,33,0,30,8,25,9,23,16,14,16,11,9,6,9],[26,16,41,14,41,37,25,41,22,30,31,26],[
 ["HORNGRIFF","pluck","neck",17,10,-1,46,83],
 ["BRUSTSPALTER","cross","cross",18,26,-1,47,84],
 ["KLAUENRISS","rip","arm",33,28,1,46,82],
 ["RAMMSTOSS","slam","burst",18,18,-1,40,78]]],
"BOSS":["Baron of Hell","A","green",[5,0,33,0,30,8,25,9,23,16,14,16,11,9,6,9],[26,16,41,14,41,37,25,41,22,30,31,26],[
 ["HÖLLENSICHEL","cut","neck",18,15,1,40,80],
 ["BARRIEREBRUCH","combo","core",19,25,1,50,88],
 ["KLAUENBRAND","return","arm",33,28,1,52,91],
 ["SPALTKRONE","drop","split",18,8,-1,45,85]]],
"CYBR":["Cyberdemon","A","red",[13,0,68,0,64,15,53,13,49,19,36,19,32,13,14,15],[61,30,82,24,82,79,63,78,58,55],[
 ["TITANENFALL","cross","skull",43,12,-1,54,98],
 ["REAKTORBRUCH","charge","burst",42,45,1,56,99],
 ["RAKETENRÜCKSTOSS","return","arm",69,53,1,55,98],
 ["STAHLSCHNEISE","drop","diag",41,23,-1,52,96]]]
}
const TECHNIQUES=["cut","hook","combo","shot","slam","sweep","stab","drop","rip","pluck","crush","return","charge","cross"]
const SLOTS=["KOPF","FRONTAL","FLANKE","LUFT"]
const BLOOD={"red":["42020b","880410","c20612","fa2922","ffc18a"],"green":["102609","28540e","468c15","98ee2f","e0ffc3"],"blue":["080942","0e268b","1b65e3","2ecaff","c0fdff"]}

static func plan(id:String,route:int)->Dictionary:
	var b:Array=BOOK[id]
	var r:Array=b[5][route]
	return {"id":id,"slot":route,"title":Lex.t("finish.%s.%d"%[id,route]),"act":r[1],"cut":r[2],"focus":Vector2(r[3],r[4]),"sign":float(r[5]),"hit":r[6]*.01,"end":r[7]*.01,"pose":id+b[1]+"1","blood":b[2]}

static func choose(id:String,aim_height:float,flank:bool,aerial:bool,last:int)->int:
	if aerial:return 3
	if flank or aim_height<.34:return 2
	var head_line:float={"SARG":.72,"HEAD":.54,"BSPI":.64}.get(id,.78)
	if aim_height>=head_line:return 0
	# Keep deliberate head, flank and aerial inputs predictable. Repeated centre
	# attacks change technique without randomising controls or requiring a menu.
	if last==1:return 2 if id in ["SKEL","FATT","BOSS","CYBR","SARG"] else 0
	return 1
