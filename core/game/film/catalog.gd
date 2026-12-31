extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Set-specific checks kept out of the general motion/time engine.
const T=preload("res://film/timeline.gd")
const UNITS=preload("res://progression.gd").KIND
const SETS=["street","outpost","orbit","breach","vault"]
const WARDROBE=preload("res://film/performer.gd").SUITS

static func code(n,permitted:Array)->bool:
	return T.number(n) and n==floor(n) and permitted.has(int(n))

static func inspect(entry)->String:
	if not entry is Dictionary:return Lex.t("film.catalog.00")
	for k in ["id","title","subtitle","set"]:
		if not T.text(entry.get(k)):return Lex.t("film.catalog.01")+k
	var error:=T.validate(entry)
	if error!="":return error
	if entry["set"] not in SETS or not code(entry.get("zone"),[0,1,2,3,4,5]):return Lex.t("film.catalog.02")
	if not T.v3(entry.get("player")) or not T.number(entry.get("yaw",0)) or not T.number(entry.get("pitch",0)):return Lex.t("film.catalog.03")
	if not entry.get("palette") is Array or entry.palette.size()!=3:return Lex.t("film.catalog.04")
	for c in entry.palette:
		if not T.text(c) or not c.is_valid_html_color():return Lex.t("film.catalog.05")
	for k in ["key","rim","fill"]:
		var f=entry.get(k)
		if not f is Array or f.size()!=3 or not T.v3(f[0]) or not T.v3(f[1]) or not T.number(f[2]):return Lex.t("film.catalog.06")+k
		if (T.vector(f[0])-T.vector(f[1])).cross(Vector3.UP).length_squared()<.00001:return Lex.t("film.catalog.07")+k
	if not entry.get("cast",[]) is Array or not entry.get("combatants",[]) is Array or not entry.get("pickups",[]) is Array:return Lex.t("film.catalog.08")
	var stage=entry.get("stage",0)
	if not code(stage,[0,5]):return Lex.t("film.catalog.09")
	var units:Array=entry.get("combatants",[])
	if units.size()>(3 if stage==0 else 6):return Lex.t("film.catalog.10")
	if not units.is_empty() and (entry["set"] not in ["breach","vault"] or not T.text(entry.get("callout"))):return Lex.t("film.catalog.11")
	for item in entry.get("pickups",[]):
		if not item is Array or item.size()!=3 or not T.v3(item[0]) or not code(item[1],[0,1,2,4]) or not T.number(item[2]):return Lex.t("film.catalog.12")
	var roles:Dictionary={}
	for k in ["cast","combatants"]:
		for a in entry.get(k,[]):
			if not a is Dictionary or not T.text(a.get("id")) or not T.v3(a.get("p")) or roles.has(a.id):return Lex.t("film.catalog.13")
			roles[a.id]=k
			if k=="combatants":
				if not UNITS.has(a.get("type")):return Lex.t("film.catalog.14")+a.id
			else:
				var skin=a.get("type","PLAY")
				if not T.text(skin) or (skin!="PLAY" and (not Doom.ROSTER.has(skin) or not Doom.lib.bank.has(skin+"A1"))):return Lex.t("film.catalog.15")+a.id
				if not WARDROBE.has(a.get("suit","jade")) or not T.number(a.get("height",1.82)) or not T.number(a.get("yaw",0)):return Lex.t("film.catalog.16")+a.id
	for e in entry.cues:
		if e.op=="say" and e.get("portrait","")!="" and not WARDROBE.has(e.portrait):return Lex.t("film.catalog.17")
		if e.op=="pose" and not roles.has(e.actor):return Lex.t("film.catalog.18")+e.actor
		if e.op=="pose":
			var modes:=["idle","walk","run","shoot","attack"] if roles[e.actor]=="combatants" else ["idle","walk","run","aim","fire","hurt","down","radio","point","float","nod"]
			if not modes.has(e.mode):return Lex.t("film.catalog.19")+e.mode
	return ""
