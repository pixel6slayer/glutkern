extends RefCounted
## Optional user-local pack: Hab4n / Ordealland 1.3.3. Six credited groups in the private candidate.
## A pose can alias its mirrored counterpart without duplicating GPU storage.
const IDS=["WARD","HUNT","WHIP","PROW","MEZB","GRGL","DRON","CANT"]
const ART53="res://third_party/hab4n/sprites.gks"
const SHA53="0f9f57f8af433a41311b98518c83b5d99ac3cac7133f4bbfe8f00264ad57ce06"
static func mount(view:RefCounted)->bool:
	var file:=preload("res://wardrobe52.gd").local_pack()
	var partial:=file==null
	if partial:
		if FileAccess.file_exists(ART53) and FileAccess.get_sha256(ART53)==SHA53:
			file=FileAccess.open(ART53,FileAccess.READ)
		if file==null:
			push_warning("ACTORS53 missing or invalid selected set, using IWAD")
			return preload("res://wardrobe52.gd").mount(view)
		if not preload("res://wardrobe52.gd").mount(view,true):return false
	var index:Dictionary=JSON.parse_string(file.get_line())
	var start:=file.get_position()
	if view.low_memory:view.actors_pack=file
	for name:String in index:
		var row:Array=index[name]
		file.seek(start+int(row[0]))
		var im:=Image.new()
		if im.load_png_from_buffer(file.get_buffer(row[1]))!=OK:return false
		im.convert(Image.FORMAT_RGBA8)
		var tex:=ImageTexture.create_from_image(im)
		var tag:="@41"+name
		view.textures[tag]=tex
		if not view.low_memory:view.images[tag]=im
		else:view.actor_ranges[tag]=Vector2i(start+int(row[0]),int(row[1]))
		view.offsets[tag]=Vector2(row[2],row[3])
		var id:String={"MARA":"WARD","HUNT":"PILT","HUN2":"HUNT","HUN1":"HSHD"}.get(name.left(4),name.left(4))
		for pos in range(4,name.length(),2):
			var k:=id+name.substr(pos,2)
			var dx:float=im.get_width()*.5-row[2]
			view.bank[k]=[tex,pos>4,-dx if pos>4 else dx,float(row[3])-im.get_height()]
			view.names[k]=tag
	# Single-angle pain, guard and death frames are authored without rotation.
	for k:String in view.bank.keys():
		if k.left(4) not in IDS or not k.ends_with("0"):continue
		for i in range(1,9):
			view.bank[k.left(5)+str(i)]=view.bank[k]
			view.names[k.left(5)+str(i)]=view.names[k]
	print("ACTORS53 Hab4n 808 + IWAD DRON/CANT" if partial else "ACTORS52 VERIFIED_LOCAL")
	return true

static func pose(e:Dictionary,fr:String,side:int,gait:float)->String:
	var key:String=e.key
	var wind:float=e.get("wind",0.)
	var t:=clampf(1.-wind/maxf(.01,e.get("cast_time",1.)),0.,1.)
	var pain:bool=e.get("pain",0.)>0. or e.get("stagger07",0.)>0.
	var spell:String=e.get("spell","")
	var firing:bool=e.get("firing",0.)>0.
	if firing and wind<=0. and e.get("end_pose56","")!="":spell=e.end_pose56
	var seq:=""
	match key:
		"WARD":
			if not pain:
				if e.get("evade",0.)>0.:fr="F"
				elif wind>0. or firing:seq={"duel":"HIJKL","riposte":"PQR","fan":"MNO"}.get(spell,"MNO")
				elif not e.get("loss",0) and e.get("guard41",0.)>0. and e.get("exposed",0.)<=0.:fr="G"
		"HUNT":
			if e.get("loss",0):
				key="PILT"
				fr="J" if pain else ("ABCD"[posmod(int(gait),4)])
				if not pain and (wind>0. or firing):seq="EFG" if spell=="riposte" else "EHI"
			elif not pain:
				if e.get("plate",0)>0:key="HSHD"
				if wind>0. or firing:seq={"riposte":"HIJ","salvo":"AIKL","fan":"ABEFEG"}.get(spell,"AE")
		"WHIP":
			if not pain:
				if wind>0. or firing:seq="IJKL" if spell=="lash" else ("MNO" if e.sequence%2 else "PQR")
				elif e.get("weave",false):fr="EFGH"[posmod(int(gait),4)]
		"PROW":
			if not pain and (wind>0. or firing):seq="HIJKL" if spell=="spray" else "EFG"
		"GRGL":
			if not pain:
				if wind>0. or firing:seq="EHIJ" if spell=="rake" else ("KLMNO" if e.flying else "EFG")
				elif e.flying:fr="KLMN"[posmod(int(gait),4)]
		"MEZB":
			if not pain and (wind>0. or firing):seq="EFGHHI" if spell=="jet" else "EFGHIJ"
		"CANT":
			if not pain and wind<=0.:fr="ABCD"[posmod(int(gait),4)]
	if seq!="":
		if e.get("press53",false) and wind>0.:
			# Keep the raised weapon into the drive. The cutting frame
			# coincides with contact. The final pose is used in recovery.
			t=preload("res://combat56/lunge.gd").pose_time(e)
		fr=seq[mini(int(t*seq.length()),seq.length()-1)]
		if key=="WARD" and spell=="duel" and wind>0. and e.get("press53",false):
			fr="H" if t<.24 else ("I" if t<.46 else ("J" if t<.87 else "K"))
	return key+fr+str(side)
