extends RefCounted
## A recipe is data only. No nodes, checkpoint entries, transient damage or RNG
## objects may enter the preset file. Arithmetic always runs on validated ints.
const Kit=preload("res://combat50/loadout.gd")
const SPECIAL=["BBRN","KEEN"]
const GROUPS=[
	["POSS","SPOS","TROO","CPOS","GRGL","DRON","MEZB","SKUL"],
	["SARG","HEAD","SKEL","FATT","BSPI","BOS2","PAIN","PROW","WHIP","CANT"],
	["BOSS","IRON"],
	["CYMA","HUNT","WARD","VILE","VIGI","CYBR","SPID","REGN"],SPECIAL]
const LIMIT=32
const FILE="user://glutkern-combat60.json"
const MAX_NAMES=40
const PAIRS={"hp":"life","armor":"shield","a0":"cap0","a1":"cap1","a2":"cap2","a3":"cap3","a4":"cap4"}
const DIAG=["vital","mind","phase","green","weak","zones"]
const LISTS=[{"WARD":1},{"BOS2":1,"POSS":2},{"SARG":1,"CPOS":1,"TROO":2,"SPOS":1},{"CYBR":1,"POSS":2}]
var spec:Dictionary={}
var custom:Dictionary={}
var draft:Dictionary={}
var debug:Dictionary={}

func _init()->void:
	# Minimum, maximum, default. Entries have a stable ID independent of locale.
	spec={"map":[0,2,0],"level":[0,2,1],"seed":[1,999999,6001],
		"aid":[0,1,0],"god":[0,1,0],"infinite":[0,1,0],"charge":[0,1,0],
		"life":[1,300,100],"hp":[1,300,100],"shield":[0,300,100],"armor":[0,300,50],
		"spent":[0,1,0],"u":[0,3,0],"gun":[0,7,0],"slot0":[1,4,1],"slot1":[1,4,4],
		"saw":[0,2,2],"rune":[-1,3,-1],
		"z0":[0,3,0],"z1":[0,3,0],"z2":[0,3,0],"z3":[0,3,0],
		"p":[1,3,1],"f":[1,3,1],"i":[0,3,1],"g":[0,3,1],
		"ice":[0,1,0],"alt2":[0,1,0],"alt3":[0,1,0],"alt1":[0,1,0],"alt7":[0,1,0]}
	for group in GROUPS:
		for key in group:spec[key]=[0,LIMIT,0]
	for k in DIAG:debug[k]=false
	for w in range(1,5):
		spec["b"+str(w)]=[0,Kit.TREE[w].size()-1,0]
		spec["c"+str(w)]=[0,int(Kit.CAP[w]),int(Kit.CAP[w])]
	for j in 5:
		for tag in ["cap","a"]:
			spec[tag+str(j)]=[0,[99,300,400,99,2][j],[14,48,80,10,2][j]]
	for j in 8:
		if j>0:spec["w"+str(j)]=[0,1,1]
		if j!=5:spec["t"+str(j)]=[0,2,0]
	for j in 11:
		spec["m"+str(j)]=[0,1,1]
		spec["x"+str(j)]=[0,2,0]
	draft=preset(0)

func clean(data:Dictionary)->Dictionary:
	var d:Dictionary={}
	for k in spec:
		var s:Array=spec[k]
		var v:Variant=data.get(k,s[2])
		d[k]=clampi(int(v),s[0],s[1]) if (v is int or v is float) and is_finite(v) else s[2]
	var room:=LIMIT
	for group in GROUPS:
		for key in group:
			d[key]=mini(room,d[key])
			room-=d[key]
	for p in PAIRS:d[p]=mini(d[p],d[PAIRS[p]])
	if d.slot1==d.slot0:d.slot1=4 if d.slot0!=4 else 1
	if d.gun and not d["w"+str(d.gun)]:d.gun=0
	if not d.i:d.ice=0
	elif not d.g:d.ice=1
	if not preload("res://brink59/life.gd").active(d.hp,d.life):d.spent=0
	for i in [1,7]:
		if not d["m"+str(8 if i==1 else 10)]:d["alt"+str(i)]=0
		elif not d["m"+str(1 if i==1 else 9)]:d["alt"+str(i)]=1
	for j in [2,3]:
		if not d["m"+str(j+4)]:d["alt"+str(j)]=0
		elif not d["m"+str(j)]:d["alt"+str(j)]=1
	return d

func count(d:Dictionary)->int:
	var total:=0
	for group in GROUPS:
		for key in group:total+=d[key]
	return total

func preset(i:int)->Dictionary:
	var d:Dictionary=LISTS[i].duplicate()
	if i==1:d.merge({"hp":12,"armor":0,"slot0":4,"slot1":2})
	if i==2:d.merge({"map":2,"gun":1,"saw":1})
	if i==3:d.merge({"map":1,"gun":3,"aid":1,"rune":0})
	return clean(d)

func adjust(key:String,by:int,loop:bool)->void:
	if key=="b1":
		# Fill gaps first. An arbitrary pre-A4 preset remains exact until edited.
		var path:Array=Kit.GAUNTLET.duplicate()
		if by<0:path.reverse()
		for i in absi(by):
			for id in path:
				if Kit.gauntlet_owned(id,draft.b1,draft.p)==(by<0):
					draft["p" if id[0]=="p" else "b1"]+=signi(by)
					break
		draft=clean(draft)
		return
	var s:Array=spec[key]
	var n:int=draft[key]+by
	if key=="slot0" or key=="slot1":
		var other:="slot1" if key=="slot0" else "slot0"
		n=wrapi(n,1,5)
		if n==draft[other]:draft[other]=draft[key]
	if key=="gun":
		n=wrapi(n,0,8)
		while n!=0 and not draft["w"+str(n)]:n=wrapi(n+signi(by),0,8)
	if s[1]==LIMIT:n=mini(n,LIMIT-count(draft)+draft[key])
	if key=="spent" and n==1 and not preload("res://brink59/life.gd").active(draft.hp,draft.life):draft.hp=1
	draft[key]=wrapi(n,s[0],s[1]+1) if loop else clampi(n,s[0],s[1])
	draft=clean(draft)

func saved9(data:Dictionary)->Dictionary:
	# User recipes saved before A9 must keep the original enabled list.
	var packet:=data.duplicate()
	for k in ["w7","m8","m9","m10"]:
		if not packet.has(k):packet[k]=0
	return clean(packet)

func read_file()->void:
	for path in [FILE,FILE+".bak"]:
		if not FileAccess.file_exists(path):continue
		var f:=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()>1048576:continue
		var decoder:=JSON.new()
		var valid:=decoder.parse(f.get_as_text())==OK
		var data:Variant=decoder.data if valid else null
		f.close()
		if not (data is Dictionary and data.get("schema")==60 and data.get("items") is Dictionary):continue
		custom.clear()
		for k:String in data.items:
			if custom.size()>=MAX_NAMES:break
			if k.strip_edges().is_empty() or k.length()>24 or not data.items[k] is Dictionary:continue
			custom[k]=saved9(data.items[k])
		if data.get("last") is Dictionary:draft=saved9(data.last)
		return

func write_file()->bool:
	var path:=ProjectSettings.globalize_path(FILE)
	var f:=FileAccess.open(path+".new",FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify({"schema":60,"items":custom,"last":draft}))
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok:return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".bak")!=OK:return false
	if DirAccess.rename_absolute(path+".new",path)==OK:return true
	if FileAccess.file_exists(path+".bak"):DirAccess.rename_absolute(path+".bak",path)
	return false

func save_named(title:String,remove:=false)->bool:
	title=title.strip_edges().left(24)
	if title.is_empty() or (custom.size()>=MAX_NAMES and title not in custom):return false
	var old:=custom.duplicate()
	if remove:custom.erase(title)
	else:custom[title]=clean(draft)
	if write_file():return true
	custom=old
	return false
