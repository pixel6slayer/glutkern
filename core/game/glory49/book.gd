extends RefCounted
## Only the chooser owns history. Reading a prompt or browsing the lab has no side effects.
const Lex=preload("res://i18n/lex.gd")
const Old=preload("res://finish_book.gd")
const COUNT=16
const FIRE=4
const BLADE=5
const RIM=6
const PRESS=7
const GUN=8
# Anatomy in the committed frontal frame. Positions are percentages from top left.
# rank, head, centre, vulnerable side, lower contact, successive slopes (degrees),
# shield stroke sequence A / B, finish target per weapon ID, first shield sweep.
# h head, c core, s flank, l lower. Opposite surviving flank selected on module loss.
const CAST={
"TROO":[0,50,18,49,42,26,34,52,65,[-24,32],"sh","lc","hschclc",-1],
"POSS":[0,38,12,39,34,22,32,45,58,[12,-28],"ch","sl","hcslchc",1],
"SPOS":[0,42,16,43,38,25,34,48,59,[-8,40],"hc","ls","cshchlc",-1],
"CPOS":[0,53,13,51,39,31,43,48,65,[36,-14],"sc","lh","chcslhc",1],
"GRGL":[0,48,20,51,41,23,31,50,62,[-39,18],"hs","cl","shchchl",-1],
"SKUL":[0,50,31,50,51,30,44,50,66,[9,-48],"lh","sc","chscclh",1],
"DRON":[0,50,18,51,37,29,39,48,60,[48,-21],"hc","sh","hshclch",-1],
"MEZB":[0,50,12,48,36,72,42,46,61,[-15,45],"ls","ch","schcshl",1],
"SARG":[1,50,32,49,51,28,47,51,68,[-34,11,45],"lhc","hsl","lchshcc",-1],
"HEAD":[1,49,42,50,60,24,49,51,74,[4,-47,39],"shl","lch","lshclhh",1],
"SKEL":[1,49,12,49,35,77,21,50,57,[23,-13,53],"shc","lcs","hcshlcs",1],
"FATT":[1,51,13,50,51,18,46,48,72,[-12,36,-46],"slc","hcs","cshschl",-1],
"BSPI":[1,49,39,51,56,25,53,49,74,[-5,49,-36],"hsl","lch","hsclhcs",1],
"BOS2":[1,43,11,47,37,76,38,49,60,[-37,27,-6],"shc","lsh","chschlc",-1],
"PAIN":[1,49,38,50,58,77,47,51,76,[32,-43,7],"hlc","csh","lchslch",-1],
"PROW":[1,47,14,49,35,74,43,48,61,[-49,29,12],"chs","slh","schchls",1],
"WHIP":[1,50,15,51,36,75,43,46,63,[16,-54,34],"sch","lhs","schlhcc",-1],
"CANT":[1,50,18,50,37,74,37,50,58,[44,-38,3],"shc","csl","hshcslc",1],
"IRON":[2,49,14,49,41,69,44,46,68,[-19,38,-46,8],"shlc","lcsh","shcslch",-1],
"CYMA":[3,50,16,50,44,16,51,49,72,[-18,34,-43,14,55],"schlc","lhscl","cshschc",1],
"HUNT":[3,49,13,51,32,74,39,50,60,[23,-11,48,-34,5],"lschc","shlch","lshcclh",-1],
"WARD":[3,50,13,48,36,70,43,48,64,[41,-33,12,-49,28],"shlch","lchsc","schshcl",1],
"VILE":[3,51,12,48,37,23,36,53,62,[-48,38,-19,52,-4],"hcslh","slhsc","hschlch",-1],
"VIGI":[3,50,16,50,42,74,40,52,67,[6,-39,45,-22,62],"shcsl","lshlc","chslhsc",1],
"CYBR":[4,51,12,50,41,80,47,53,64,[34,-26,8,-56,46,-7],"lshsch","shlcsc","shclsch",1],
"SPID":[4,50,23,50,49,28,47,50,67,[9,-46,44,-14,57,-31],"slshlc","hslchs","hcsllhc",-1],
"BOSS":[4,44,12,48,36,75,39,49,61,[-43,28,-9,49,-34,14],"hslcsh","lchscl","cshchls",1],
"REGN":[4,50,16,50,40,70,37,49,65,[55,-37,2,34,-50,17],"shclsh","hlshlc","hschsch",-1]
}

# These enemies also appear as ordinary wave members. Only the leading
# species of the designated encounter receives the extended opening there.
const DUAL=["BOSS","HUNT","CYMA","WARD","VILE"]
static func compact(h:Node,id:String)->bool:
	if id not in DUAL:return false
	if h.lab.active:return h.lab.quick49
	if h.endless.enabled:
		return h.endless.tour.leg not in [3,7] or h.endless.waves.is_empty() or h.endless.waves.back()[0]!=id
	if h.fixed.active:
		return not h.fixed.boss or h.fixed.waves.is_empty() or h.fixed.waves.back()[0]!=id
	if h.second.active:return id in ["BOSS","VILE"]
	return false

static func weapon(id:String,n:int)->int:
	if n>=GUN:return n-GUN
	if n>=0 and n<4 and Old.BOOK[id][5][n][1] in ["shot","slam"]:return 4
	return -1

static func available(c:Node,e:Dictionary,n:int)->bool:
	if e.key=="SKUL" or n<0 or n>=COUNT:return false
	if n==FIRE:return e.frozen<=0.
	if n==RIM or n==PRESS:
		return c.saw.ready() and c.saw.flight.phase==c.saw.flight.HAND
	var slot:=weapon(e.key,n)
	return slot<0 or (slot==c.current_slot() and c.slot_unlocked(slot))

static func label(id:String,n:int,base:Dictionary)->String:
	if n<4:return base.title
	if n==FIRE:return Lex.t("kinetic.ash")
	return Lex.t("gk.%s.%d"%[id,GUN+1 if n==GUN+7 else n])

static func gear(id:String,n:int,base:Dictionary)->String:
	var w:=weapon(id,n)
	if w>=0:return Lex.t("weapon."+str(w))
	if n==RIM or n==PRESS:return Lex.t("saw.name").to_upper()
	if n==FIRE:return Lex.t("gk.fire")
	if n==BLADE or base.act in ["cut","drop","sweep","cross","stab","return"]:return Lex.t("gk.edge")
	return Lex.t("gk.hand")

static func point(id:String,tag:String,loss:int)->Vector2:
	var row:Array=CAST[id]
	var k:=1+2*"hcsl".find(tag)
	var p:=Vector2(row[k],row[k+1])*.01
	if loss!=0 and tag=="s":
		if id in ["FATT","CYMA","SKEL","SPID"] and loss!=3:
			p.x=.73 if loss==1 else .27
		else:p=Vector2(row[3],row[4])*.01
	if id=="HUNT" and loss:p.y=minf(.69,p.y*1.22)
	return p

var history:Dictionary={}
var last:=-1
var serial:=0
func family(n:int)->int:return n if n>=FIRE else -2
func record(id:String,n:int)->void:
	var used:Array=history.get(id,[])
	used.push_front(n)
	if used.size()>12:used.pop_back()
	history[id]=used
	last=family(n)
	serial+=1

func choose(c:Node,e:Dictionary,preferred:int)->int:
	# Weighted least recently used, including the two distinct shield techniques.
	# Stable until a kill commits. Never advance level/drop RNG due to an animation.
	var gun:int=GUN+c.current_slot()
	var used:Array=history.get(e.key,[])
	var best:=-1
	var merit:=-9999
	var order:=[preferred,gun,RIM,BLADE,PRESS,FIRE,0,1,2,3]
	var start:=posmod(CAST.keys().find(e.key)+serial+int(e.loss),6)
	for i in order.size():
		var n:int=order[i]
		if not available(c,e,n):continue
		var ago:=used.find(n)
		var weight:=14 if n==preferred else (10 if n>=4 else 3)
		if n==gun:weight+=4
		if n in [RIM,PRESS]:weight+=3
		if n==BLADE and (e.frozen>0. or e.loss!=0 or (e.has("wounds") and e.wounds.damaged())):weight+=6
		if n==FIRE and e.fire>0.:weight+=30
		if n==preferred and preferred in [0,2,3]:weight+=4
		if last==family(n):weight-=8
		if ago==0:weight-=120
		elif ago>=1:weight-=maxi(0,39-5*ago)
		weight+=posmod(start+i,6)
		if weight>merit:
			merit=weight
			best=n
	return best
