extends RefCounted
# Combat save slots 0..3 retain the old meaning. Slot 4 contains real,
# independent reservoirs. Transient targets, queued inputs and combos never save.
const Loot=preload("res://i18n/rewards.gd")
# One visible progression. Keep the two legacy ID families for lossless
# sparse campaign saves and old lab recipes, never two resource pools.
const GAUNTLET=["b11","p2","b12","b13","p3","b14"]
const ROWS=["z0","z1","z2","z3","p1","b20","b30","b40"]
const TREE=[[],["p1","b11","b12","b13","b14"],["b20","b21","b22","b23","b24"],["b30","b31","b32","b33"],["b40","b41","b42","b43","b44"]]
const SIGILS=[["z0","z01","z02","z03"],["z1","z11","z12","z13"],["z2","z21","z22","z23"],["z3","z31","z32","z33"]]
const KEYS=["z0","z1","z2","z3","p1","b11","b12","b13","b14","b20","b21","b22","b23","b24","b30","b31","b32","b33","b40","b41","b42","b43","b44","z01","z02","z03","z11","z12","z13","z21","z22","z23","z31","z32","z33"]
const UNLOCK=[3,7,12,17,4,4,7,10,16,6,8,12,14,18,9,13,17,19,1,4,8,12,16,5,8,11,9,12,15,14,17,20,19,21,24]
const TINT=[Color("ffb64f"),Color("ffe495"),Color("ff834d"),Color("79dcff"),Color("7edcfc"),Color("ffa565"),Color("dfafff"),Color("ffcc55")]
const CAP=[0.,3.,3.,1.,2.]
const REFILL=[0.,6.,12.,22.,8.]
const RIPOSTE_WINDOW=3.
const ENCORE_WINDOW=4.
const RIPOSTE_LOCK=7.
const DUELIST_TIME=3.
var runes:=preload("res://combat50/sigils.gd").new()
var menu:=preload("res://combat50/panel.gd").new()
var rune:=-1
# Acquisition belongs to this run. An empty socket is a valid player choice.
var rune_seen10:=false
var assigned10:=false
var first_entry10:Dictionary={}
# path is the weapon driving the current animation. The equipped pair,
# preferred counter recipient and transient input are independent.
var path:=0
var slots:=[0,0]
var last57:=0
var glow57:=[0.,0.,0.,0.,0.]
var ranks57:=[0,0,0,0,0]
var tier:=0
var gain:=0.
var loot_flash:=0.
var riposte:=0.
var limit:=0.
var duel:=0.
var encore:=0.
var empty:=0.
var stock:=[0.,0.,0.,0.,0.]
var heritage:=[0,0,0,0,0]
var high:=0
var known:=0
var at_entry:Dictionary={}

static func pool(ids:Array)->Array:
	var out:=[]
	if "s0" in ids:
		for track in SIGILS:
			for key in track:
				if key not in ids:
					out.append(key)
					break
	if "p1" in ids:
		for key in GAUNTLET:
			if key not in ids:
				out.append(key)
				break
		for w in [2,3]:
			for key in TREE[w]:
				if key not in ids:
					out.append(key)
					break
	for key in TREE[4].slice(1):
		if key not in ids:
			out.append(key)
			break
	return out

static func migrate_ids(old:Array)->Array:
	# A 5.1 build with the second tier already has its signature effect.
	var ids:=old.duplicate()
	for w in range(1,4):
		var upto:=-1
		if "b%d2"%w in old:upto=[0,3,4,3][w]
		elif "b%d1"%w in old:upto=[0,1,2,2][w]
		if upto>=0:
			if "p1" not in ids:ids.append("p1")
			for i in upto+1:
				if TREE[w][i] not in ids:ids.append(TREE[w][i])
	return ids

func chapter(c:Node)->int:
	var h:Node=c.h
	if h.second.active:return h.second.number if h.second.number<=30 else 15
	return h.fixed.step+1

func unlocked(c:Node,key:String)->bool:
	if key in ["p2","p3"]:return fist_rank(c)>=int(key[1])
	var i:=KEYS.find(key)
	if i<0:return false
	var h:Node=c.h
	if key[0]=="z":
		if not c.saw.owned:return false
		if h.bench.active or h.endless.enabled:
			for needed in SIGILS[int(key[1])]:
				if needed not in h.story.ids:return false
				if key==needed:return true
			return false
		return not h.story.on() or maxi(high,chapter(c))>=UNLOCK[i]
	if h.bench.active:return key in h.story.ids
	if key=="b40":return true
	if i>=4 and not key.begins_with("b4") and not h.story.has_punch():return false
	if key=="p1":return true
	if h.endless.enabled:
		for needed in TREE[int(key[1])]:
			if needed!="b40" and needed not in h.story.ids:return false
			if key==needed:return true
		return false
	if not h.story.on():return true
	if not h.fixed.active and not h.second.active:return key=="p1" or (key.begins_with("b4") and h.stage_id+1>=int(key[2])*2)
	return maxi(high,chapter(c))>=UNLOCK[i] or (heritage[int(key[1])]>=int(key[2]) and heritage[int(key[1])]>0)

func row(_c:Node,i:int)->String:return ROWS[i]

func branch(i:int)->Array:
	return SIGILS[i] if i<4 else TREE[i-3]

func rune_rank(c:Node,n:int)->int:
	if n<0 or n>=4:return 0
	for j in [3,2,1]:
		if unlocked(c,SIGILS[n][j]):return j
	return 0

static func gauntlet_owned(id:String,tier_b:int,tier_p:int)->bool:
	return tier_b>=0 and (tier_p>=int(id[1]) if id[0]=="p" else tier_b>=int(id[2]))

static func normalize(ids:Array)->void:
	# A legacy upgrade implies its prerequisites, never an extra charge.
	if "p3" in ids and "p2" not in ids:ids.append("p2")
	if "p1" not in ids and ("p2" in ids or ids.any(func(k):return k in TREE[1])):ids.append("p1")
	for i in [4,3,2]:
		if TREE[1][i] in ids and TREE[1][i-1] not in ids:ids.append(TREE[1][i-1])

func fist_rank(c:Node)->int:
	if not unlocked(c,"p1"):return 0
	if c.h.bench.active:return 3 if "p3" in c.h.story.ids else (2 if "p2" in c.h.story.ids else 1)
	return maxi(1,c.h.story.rank("p"))

func rank_for(c:Node,w:int)->int:
	if w<=0:return 0
	var result:=-1
	for key in TREE[w]:
		if not unlocked(c,key):break
		result+=1
	return result

func select(c:Node,i:int,slot:=0)->bool:
	if i<0 or i>=ROWS.size() or not unlocked(c,ROWS[i]):return false
	if i<4:
		rune_seen10=true
		rune=i if rune!=i else -1
		runes.pending=-1
		runes.empty=0.
	else:
		if c.melee.active() or c.moves.active() or slot not in [0,1]:return false
		var weapon:=i-3
		if slots[1-slot]==weapon:
			slots[1-slot]=slots[slot]
		assigned10=true
		slots[slot]=weapon
		c.melee.reset_chain()
		path=primary10()
		empty=0.
	refresh(c)
	return true

func primary10()->int:
	return slots[0] if slots[0]>0 else slots[1]

func refresh(c:Node)->void:
	if rune>=0 and not unlocked(c,ROWS[rune]):rune=-1
	if rune>=0:rune_seen10=true
	if not rune_seen10 and c.h.story.on() and not c.h.bench.active and c.saw.owned:
		for i in 4:
			if unlocked(c,ROWS[i]):
				rune_seen10=true
				rune=i
				break
	for w in range(1,5):
		if not unlocked(c,TREE[w][0]):continue
		if not (known & (1<<w)):
			known|=1<<w
			stock[w]=1. if c.h.story.on() else CAP[w]
	for w in range(1,5):ranks57[w]=rank_for(c,w)
	# A lone, previously automatic [saw, empty] can move without losing
	# a choice. Keep every valid pair, including a deliberate reversed pair.
	for i in 2:
		if slots[i] not in [1,2,3,4] or ranks57[slots[i]]<0:slots[i]=0
	if slots[1]==slots[0]:slots[1]=0
	if ranks57[4]>=0 and not assigned10 and not c.h.bench.active and slots[1]==0:
		if slots[0]==4 and ranks57[1]<0:slots[0]=0
		if slots[0]==0:slots[1]=4
	for i in 2:
		if slots[i]!=0:continue
		for option in [1,4,2,3]:
			if option not in slots and ranks57[option]>=0:
				slots[i]=option
				break
	if not last57 in slots:last57=0
	if path<=0 or path not in slots:path=primary10()
	tier=maxi(0,int(ranks57[path]))
	project(c)

func number(v:Variant,top:float)->float:
	if (v is int or v is float) and is_finite(float(v)):return clampf(float(v),0.,top)
	return 0.

func reset(c:Node)->void:
	menu.opened=false
	loot_flash=0.
	c.melee.reset_chain()
	riposte=0.
	limit=0.
	encore=0.
	duel=0.
	gain=0.
	empty=0.
	known=0
	high=0
	heritage=[0,0,0,0,0]
	stock=[0.,0.,0.,0.,0.]
	runes.reset()
	var ck:Dictionary=c.h.checkpoint
	var data:Variant=ck.get("combat50",[])
	var valid:bool=data is Array and data.size() in [4,5] and data[0] is int and data[1] is int
	rune=clampi(data[0],-1,3) if valid else -1
	path=clampi(data[1],0,4) if valid else 0
	if valid:
		runes.left=number(data[2],5.4)
		runes.duration=number(data[3],5.4)
	var saved:Dictionary=data[4] if valid and data.size()==5 and data[4] is Dictionary else {}
	slots=[path,0]
	assigned10=saved.get("assigned10",false)==true
	last57=0
	glow57.fill(0.)
	if saved.get("v",0)==57:
		var pair:Variant=saved.get("slots",[])
		if pair is Array and pair.size()==2:
			for i in 2:slots[i]=int(number(pair[i],4.))
		last57=int(number(saved.get("last",0),4.))
		if not assigned10 and slots==[4,0] and not c.h.bench.active:slots=[0,4]
	var legacy:bool=saved.get("v",0) not in [52,55,57]
	var prior:=number(ck.get("rage",0),2.)*.5
	if not legacy:
		var bank:Variant=saved.get("stock",[])
		var old:Variant=saved.get("legacy",[])
		if bank is Array and bank.size() in [4,5]:
			known=int(number(saved.get("known",0),30.))&(30 if bank.size()==5 else 14)
			for i in range(1,bank.size()):stock[i]=number(bank[i],CAP[i])
		if old is Array and old.size() in [4,5]:
			for i in range(1,old.size()):heritage[i]=int(number(old[i],TREE[i].size()-1))
		high=int(number(saved.get("high",0),40.))
		limit=number(saved.get("lock",0),RIPOSTE_LOCK)
		riposte=minf(limit,number(saved.get("bonus",0),RIPOSTE_WINDOW))
		encore=number(saved.get("four",0),ENCORE_WINDOW)
		duel=number(saved.get("duel",0),DUELIST_TIME)
	elif valid and c.h.story.on() and not c.h.endless.enabled and c.h.story.has_punch():
		var n:=chapter(c)
		heritage=[0,3 if n>=10 else int(n>=4),4 if n>=14 else (2 if n>=6 else 0),3 if n>=19 else (2 if n>=9 else 0),0]
	# An older checkpoint may have no selection because its owner removed
	# a rune. Infer prior ownership from permanent IDs or the previous chapter.
	rune_seen10=rune>=0 or saved.get("rune_seen10",false)==true
	if not saved.has("rune_seen10") and not rune_seen10 and c.h.story.on():
		if c.h.endless.enabled:
			rune_seen10=c.h.story.ids.any(func(id):return id in ROWS.slice(0,4))
		elif not ck.is_empty() and c.saw.owned:
			rune_seen10=(high if saved.has("high") else chapter(c))>=UNLOCK[0]
	var reached:=high
	if not c.h.endless.enabled and c.h.story.on():high=maxi(high,chapter(c))
	refresh(c)
	if not legacy and high>reached:
		# Newly earned passives use the standard translated pickup notices.
		# Reading an old save must not dump a backlog of historical rewards.
		for i in range(5,KEYS.size()):
			if UNLOCK[i]!=high or not unlocked(c,KEYS[i]):continue
			var key:String=KEYS[i]
			var w:=int(key[1])
			if key[0]!="z" and heritage[w]>=int(key[2]) and heritage[w]>0:continue
			c.h.story.notices.append({"ui_id":key,"extra":"","amount":0,"title":Loot.heading(key),
				"detail":Loot.notice(key,"",0,c.h.pad,c.h.touch_active()),"color":TINT[w if key[0]=="z" else w+3],"life":4.2})
	if legacy and ck.has("rage") and path in [1,2,3]:
		stock[path]=prior
		project(c)
	at_entry=state()[4]
	# If the first map has no checkpoint yet, never save live health or
	# resources merely because the player changed a slot in the inventory.
	first_entry10={}
	if ck.is_empty() and c.h.story.on() and not c.h.bench.active:
		first_entry10={"hp":c.hp,"armor":c.armor,"ammo":c.ammo.duplicate(),"gear":c.gear,"rage":c.rage,
			"kills":c.kills,"saws":c.saws,"finishes":c.finishes,"elapsed":c.elapsed}

func state()->Array:
	return [rune,path,runes.left,runes.duration,{"v":57,"rune_seen10":rune_seen10 or rune>=0,"assigned10":assigned10,"slots":slots.duplicate(),"last":last57,"stock":stock.duplicate(),"known":known,"high":high,"legacy":heritage.duplicate(),"lock":limit,"bonus":riposte,"four":encore,"duel":duel}]

func acquired(c:Node,key:String)->void:
	var seen:=rune_seen10
	if not seen and c.h.endless.enabled and c.saw.owned and key in ROWS.slice(0,4) and unlocked(c,key):
		rune=ROWS.find(key)
	refresh(c)
	if not seen and rune_seen10 and not c.h.endless.enabled:
		menu.remember10(c)

func project(c:Node)->void:
	# Legacy HUD/save field. The floating reservoir is authoritative.
	c.rage=mini(2,floori(stock[path]*2.+.00001)) if path>0 else 0

func use57(c:Node,w:int)->bool:
	if w<1 or w not in slots or not unlocked(c,ROWS[w+3]):return false
	if path!=w:
		c.melee.reset_chain()
		path=w
		tier=ranks57[w]
		empty=0.
	project(c)
	return true

func level57(w:int)->int:return tier if w==path else ranks57[w]

func duration(w:=-1)->float:
	if w<0:w=path
	if w==4 and level57(w)>=1:return 6.
	return REFILL[w]-(5. if w==2 and level57(w)>=1 else 0.)

func count()->int:return floori(stock[path]+.00001)
func bonus()->bool:return path==3 and tier>=3 and riposte>0.
func usable()->bool:return path>0 and (count()>0 or bonus())

func add(c:Node,n:float,w:=-1)->void:
	if w<0:w=path
	if w<=0:return
	var before:=floori(stock[w]+.00001)
	stock[w]=minf(CAP[w],stock[w]+n)
	if floori(stock[w]+.00001)>before:
		glow57[w]=.53
		if w==path:gain=.45
		c.beep("fx50_charge")
	project(c)

func recipient57(preferred:int)->int:
	var first:int=preferred if preferred>0 and preferred in slots else primary10()
	if first>0 and stock[first]<CAP[first]-.00001:return first
	var other:int=slots[1] if first==slots[0] else slots[0]
	return other if other>0 and stock[other]<CAP[other]-.00001 else 0

# Pickups preserve their own charge amounts and never proc parry upgrades.
func reward57(c:Node,amount:float,weighted:=false)->void:
	var w:=recipient57(path)
	if w>0:add(c,amount*.25 if weighted and w==3 else amount,w)

func counter57(c:Node,shield:bool)->int:
	var first:int=last57 if last57>0 and last57 in slots else primary10()
	var w:=recipient57(first)
	if w<=0:
		# Riposte remains a timed skill, never an extra stored pip.
		if shield and first==3 and level57(3)>=3 and limit<=0.:
			riposte=RIPOSTE_WINDOW
			limit=RIPOSTE_LOCK
			c.beep("fx50_charge")
		return 0
	if shield and w==1:
		if level57(w)>=2:duel=DUELIST_TIME
		if level57(w)>=4:encore=ENCORE_WINDOW
	add(c,1.,w)
	return w

func parry(c:Node)->void:
	counter57(c,true)

func spend(c:Node,extra:bool)->void:
	if extra:riposte=0.
	else:stock[path]=maxf(0.,stock[path]-1.)
	project(c)

func tick(c:Node,dt:float)->void:
	gain=maxf(0.,gain-dt)
	loot_flash=maxf(0.,loot_flash-dt)
	empty=maxf(0.,empty-dt)
	riposte=maxf(0.,riposte-dt)
	limit=maxf(0.,limit-dt)
	encore=maxf(0.,encore-dt)
	for w in slots:
		if w<=0:continue
		glow57[w]=maxf(0.,glow57[w]-dt)
		if stock[w]>=CAP[w]:continue
		var boost:=minf(dt,duel) if w==1 else 0.
		var old:=floori(stock[w]+.00001)
		stock[w]=minf(CAP[w],stock[w]+(dt+boost)/duration(w))
		if floori(stock[w]+.00001)>old:glow57[w]=.27
	project(c)
	duel=maxf(0.,duel-dt)
	runes.tick(c,dt)
