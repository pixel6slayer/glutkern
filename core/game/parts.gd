extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Model-space sockets for the user's original front projections. Bit 1 is
## screen left in a face-on encounter. Split art is cached only in RAM.
const Book=preload("res://finish_book.gd")
const NAMES=["INTAKT","LINKS FEHLT","RECHTS FEHLT","BEIDE FEHLEN"]
const OPEN={
"CYBRA":[[60,39,75,38,83,77,66,79,61,64]],
"CYBRB":[[60,41,79,38,86,78,67,81,62,64]],
"CYBRC":[[61,39,80,40,83,74,64,76,61,62]],
"CYBRD":[[61,41,79,38,89,80,66,78,64,63]],
"CYBRE":[[67,31,86,30,87,68,61,62,61,45]],
"CYBRF":[[58,33,101,28,102,77,61,74,54,49]],
"CYBRG":[[79,24,124,28,125,62,95,58,81,42]],
"SKELB":[[6,7,17,5,21,17,14,20,7,17],[34,6,45,7,44,19,36,19,32,14]],
"SKELC":[[6,7,17,4,22,14,17,17,7,16],[32,6,44,7,45,18,36,16]],
"SKELE":[[9,7,24,7,20,20,9,20],[35,6,49,6,48,20,35,18]],
"SKELF":[[23,6,36,6,34,17,23,17],[45,3,61,6,61,16,46,16]],
"SKELJ":[[4,0,20,0,20,17,13,22,3,18],[34,0,49,0,49,19,35,21,32,13]],
"SKELK":[[3,7,16,7,17,17,11,23,1,20],[32,7,46,7,47,20,35,23,31,17]],
"FATTB":[[0,26,15,28,21,52,19,68,0,68],[88,28,88,70,42,70,43,56,65,41,71,35]],
"FATTC":[[0,24,13,31,19,42,42,47,44,60,8,56,0,52],[62,38,82,30,82,70,48,70,48,61]],
"FATTE":[[0,31,14,36,41,56,46,70,0,70],[68,36,85,27,88,29,88,70,64,70]],
"FATTF":[[0,31,18,41,34,60,36,70,0,70],[62,38,78,26,82,30,82,54,43,65,38,49]],
"FATTG":[[0,17,15,18,21,30,22,49,0,51],[70,16,87,16,87,49,64,49,63,29]],
"FATTH":[[0,17,17,19,23,32,23,53,0,53],[65,16,83,16,83,52,59,52,59,28]],
"FATTI":[[0,17,17,19,23,32,23,53,0,53],[65,16,84,16,84,52,59,52,59,28]]}
var images:Dictionary={}
var textures:Dictionary={}
var low_memory:=OS.has_feature("web")
var budget:=preload("res://budget_cache.gd").new()

func store(uid:String,im:Image)->Texture2D:
	var texture:=ImageTexture.create_from_image(im)
	images[uid]=im
	textures[uid]=texture
	if low_memory:
		for old:String in budget.add(uid,im.get_width()*im.get_height()*8,72,8*1024*1024):
			images.erase(old)
			textures.erase(old)
	return texture

func paired(key:String)->bool:return key in ["SKEL","FATT","CYMA","SPID"]
func applicable(key:String)->bool:return paired(key) or key in ["BSPI","CYBR"] or key in COMP
func states(key:String)->int:return 4 if paired(key) else (2 if applicable(key) else 1)
func label(key:String,mask:int)->String:
	if paired(key) or not mask:return Lex.t("part.state."+str(mask))
	if key in COMP:return Lex.t("part."+key)+Lex.t("damage.00")
	return Lex.t("damage.01") if key=="BSPI" else Lex.t("damage.02")
func hp(key:String)->Array:
	return {"GRGL":[31,0],"PROW":[52,0],"MEZB":[38,0],"WHIP":[58,0],"WARD":[98,0],"HUNT":[170,0],"IRON":[120,0],"SPID":[155,155],"CYMA":[106,106],"SKEL":[46,46],"FATT":[64,64],"BSPI":[58,0],"CYBR":[196,0]}.get(key,[0,0])

# A new upper gun, retaining the original lower grenade launcher. Re-centre
# each mirrored Doom patch using its own offset before drawing in source space.
const TURRET=[
"     244443332     ",
"   2477777654322   ",
"  265533334554332  ",
" 25533222223344332 ",
" 67522899982255342 ",
" 653289aaab9245342 ",
" 65329baaa99245342 ",
" 45328999982244332 ",
"  543223332253342  ",
"  236655555442232  ",
"   222355532222    ",
"      24332        ",
"     2465432       ",
"   24466554432     ",
"  2453333334422    ",
"  2332222222332    "]
const METAL=["100d11","1f181a","22181a","45383a","665249","928178","c9b6a3","e2d4bf","70423c","ff5923","ffca4c","fffed7"]
func arachnotron(pose:String,loss:int,base:Texture2D)->Texture2D:
	var uid:=pose+str(loss)
	if textures.has(uid):
		if low_memory:budget.touch(uid)
		return textures[uid]
	var info:Array=Doom.lib.bank[pose]
	var original:Image=Doom.lib.patch(Doom.lib.names[pose]) if low_memory else base.get_image()
	var im:=Image.create_empty(original.get_width(),original.get_height()+16,false,Image.FORMAT_RGBA8)
	im.blit_rect(original,Rect2i(Vector2i.ZERO,original.get_size()),Vector2i(0,16))
	var cx:=roundi(im.get_width()*.5+float(info[2])*(1. if info[1] else -1.))
	for y in range(16):
		for x in TURRET[y].length():
			var symbol:String=TURRET[y][x]
			if symbol==" " or (loss and y<13):continue
			var index:="0123456789ab".find(symbol)
			var col:=Color(METAL[index])
			if index>=9 and pose[4] in ["G","H"]:col=Color("f7ffff") if index>9 else Color("50eaff")
			if loss:col=Color(["200c0c","4b210d","c74312","7c2d0b"][(x*17+y*x)%4])
			im.set_pixel(clampi(cx+x-9,0,im.get_width()-1),y+1,col)
	return store(uid,im)

func prepare(id:String,route:int,loss:int,plated:bool=false)->Dictionary:
	var plan:=Book.plan(id,route)
	plan.loss=loss
	if id=="HUNT":plan.pose=("PILT" if loss else ("HSHD" if plated else "HUNT"))+"A1"
	plan.plated=plated
	if id=="BSPI":plan.focus.y+=16.
	if loss and id in preload("res://raiders41.gd").IDS and plan.cut=="arm":
		plan.title=Lex.t("damage.03")
		plan.act="sweep"
		plan.cut="waist"
		plan.focus=Vector2(Doom.lib.bank[plan.pose][0].get_size())*Vector2(.5,.54)
	if loss and id=="IRON" and route==2:
		plan.title=Lex.t("damage.04")
		plan.act="sweep"
		plan.cut="waist"
		plan.focus=Vector2(50,41)
	if id=="CYBR" and loss and route==2:
		plan.title=Lex.t("damage.05")
		plan.act="sweep"
		plan.cut="waist"
		plan.focus=Vector2(45,53)
		plan.hit=.47
	if route==2 and ((id=="SKEL" and loss&2) or (id in ["FATT","CYMA"] and loss&1)):
		plan.title=Lex.t("damage.06") if id=="SKEL" else Lex.t("damage.07")
		plan.act="cross" if id=="SKEL" else "sweep"
		plan.cut="cross" if id=="SKEL" else "waist"
		plan.focus=Vector2(24,28) if id=="SKEL" else Vector2(45,34)
		plan.hit=.39
		plan.end=.79
	return plan

const Forge=preload("res://iron40.gd")
const SOCKETS={"GRGL":Vector2(.31,1.35),"PROW":Vector2(.33,1.33),"MEZB":Vector2(-.35,1.12),"WHIP":Vector2(.37,1.08),"WARD":Vector2(-.31,1.1),"IRON":Vector2(.54,.91),"HUNT":Vector2(0.,.42)}
const COMP={"GRGL":"FLÜGELGELENK","PROW":"WARPKNOTEN","MEZB":"FLAMMENDÜSE","WHIP":"PEITSCHENSPULE","WARD":"SCHILDKERN","HUNT":"SCHLITTEN","IRON":"MORGENSTERN"}
const ElitePixels=preload("res://elite_skin39.gd")
func get_frame(pose:String,loss:int,base:Texture2D,plated:bool=false)->Texture2D:
	if pose.left(4) in preload("res://raiders41.gd").IDS:
		return socket_art(pose,loss)
	if pose.left(4) in Forge.SKINS:
		var id:=pose+str(loss)+str(plated)
		if textures.has(id):
			if low_memory:budget.touch(id)
			return textures[id]
		return store(id,Forge.render(pose,loss,plated))
	if pose.begins_with("CYMA") or pose.begins_with("SPID"):
		var code:=pose+str(loss)+str(plated)
		if textures.has(code):
			if low_memory:budget.touch(code)
			return textures[code]
		var skin:Image
		if pose.begins_with("CYMA"):
			var src:="FATT"+pose.substr(4)
			var step:bool=loss!=0 and pose[4] in "ABCDEF" and pose.ends_with("1")
			if step:src="FATTG1"
			get_frame(src,loss,base)
			skin=images[src+str(loss)].duplicate() if images.has(src+str(loss)) else Doom.lib.patch(Doom.lib.names[src]).duplicate()
			if step:
				# The hanging barrels in B/C/E/F cover both legs. Reconstruct
				# the lower body from the local firing pose before plating.
				var gait:Image=Doom.lib.patch(Doom.lib.names[pose])
				var phase:int="BCEF".find(pose[4])
				var lower:Image=skin.duplicate()
				var shift:int=[-2,-1,2,1][phase]
				skin.fill(Color.TRANSPARENT)
				skin.blit_rect(gait,Rect2i(0,0,gait.get_width(),20),Vector2i((87-gait.get_width())/2,0))
				skin.blit_rect(lower,Rect2i(0,20,87,31),Vector2i(0,20))
				for side in 2:
					var lift:=maxi(0,shift*(1 if side else -1))
					skin.blit_rect(lower,Rect2i(side*43,49,43,16),Vector2i(side*43,49-lift))
			ElitePixels.mancubus(skin,pose,plated)
		else:
			skin=Doom.lib.patch(Doom.lib.names[pose]).duplicate()
			ElitePixels.spider(skin,pose,loss)
		return store(code,skin)
	if pose.begins_with("BSPI"):return arachnotron(pose,loss,base)
	if loss==0 or not OPEN.has(pose.left(5)):return base
	var uid:=pose+str(loss)
	if textures.has(uid):
		if low_memory:budget.touch(uid)
		return textures[uid]
	var im:Image=Doom.lib.patch(Doom.lib.names[pose]).duplicate()
	for index in 2:
		if (loss&(1<<index))==0:continue
		var poly:=PackedVector2Array()
		var points:Array=OPEN[pose.left(5)][index]
		for j in range(0,points.size(),2):poly.append(Vector2(points[j],points[j+1]))
		# A ragged, shaded socket at the cut. Only colour existing opaque pixels.
		for y in im.get_height():
			for x in im.get_width():
				if im.get_pixel(x,y).a<.5:continue
				var at:=Vector2(x+.5,y+.5)
				if Geometry2D.is_point_in_polygon(at,poly):
					im.set_pixel(x,y,Color.TRANSPARENT)
				elif Geometry2D.is_point_in_polygon(at+Vector2(-1.6 if index==0 else 1.6,0),poly) or Geometry2D.is_point_in_polygon(at+Vector2.DOWN*1.6,poly):
					im.set_pixel(x,y,Color(["480605","b41507","85160a","f58c4d","390b04"][(x*17+y*43+x*y)%5]))
	return store(uid,im)

func source(plan:Dictionary,bank:Dictionary)->Image:
	if plan.id in preload("res://raiders41.gd").IDS:
		get_frame(plan.pose,plan.loss,bank[plan.pose][0])
		return images[plan.pose+str(plan.loss)]
	if plan.id in preload("res://actors41.gd").IDS:return Doom.lib.patch(Doom.lib.names[plan.pose])
	if plan.id in ["CYMA","SPID"] or plan.id in Forge.SKINS:
		get_frame(plan.pose,plan.loss,bank[plan.pose][0],plan.plated)
		return images[plan.pose+str(plan.loss)+str(plan.plated)]
	if not plan.loss and plan.id!="BSPI":return Doom.lib.patch(Doom.lib.names[plan.pose])
	get_frame(plan.pose,plan.loss,bank[plan.pose][0])
	return images[plan.pose+str(plan.loss)]

func socket(e:Dictionary,bit:int)->Vector3:
	var side:float=-1. if bit==1 else 1.
	if e.key in COMP:
		var loc:Vector2=SOCKETS[e.key]
		if e.key=="IRON" and e.wind>0.:loc=Vector2(.39,1.38)
		return e.node.position+(Vector3(cos(e.heading),0.,-sin(e.heading))*loc.x+Vector3.UP*loc.y)*e.size
	if e.key=="SPID":
		var lateral:=Vector3(cos(e.heading),0.,-sin(e.heading))
		return e.node.position+(lateral*.50*side+Vector3.UP*1.01)*e.size
	if e.key=="BSPI":
		return e.node.position+Vector3.UP*2.15*e.size
	if e.key=="CYBR":
		var muzzle:=Vector2(.59,.98)
		if e.wind>0. or e.firing>0.:muzzle=Vector2(.50,1.08)
		if e.pain>0. or e.stagger07>0.:muzzle=Vector2(.77,1.19)
		return e.node.position+(Vector3(cos(e.heading),0.,-sin(e.heading))*muzzle.x+Vector3.UP*muzzle.y)*e.size
	var width:=.34 if e.key=="SKEL" else .91
	var y:=1.68 if e.key=="SKEL" else (.54 if e.wind<=0. and e.firing<=0. and e.stagger07<=0. and e.pain<=0. else .80)
	var right:=Vector3(cos(e.heading),0.,-sin(e.heading))
	if e.key=="CYMA" and e.loss:y=.80
	return e.node.position+(right*width*side+Vector3.UP*y)*e.size

func module_radius(e:Dictionary)->Vector3:
	var radii:=Vector3(.208,.226,.208) if e.key=="SKEL" else Vector3(.478,.51,.478)
	if e.key in COMP:radii=Vector3(.206,.224,.206) if e.key!="HUNT" else Vector3(.69,.31,.69)
	if e.key=="SPID":radii=Vector3(.229,.235,.245)
	if e.key=="BSPI":radii=Vector3(.34,.258,.34)
	if e.key=="CYBR":radii=Vector3(.217,.294,.217)
	return radii

func hit(e:Dictionary,at:Vector3)->int:
	if not applicable(e.key):return 0
	if e.key=="IRON" and (e.plate<=0 or e.wind<=0. or e.spell!="hammer"):return 0
	if preload("res://combat56/duel.gd").blocked(e):return 0
	for bit in ([1,2] if paired(e.key) else [1]):
		if e.get("loss",0)&bit:continue
		var d:Vector3=(at-socket(e,bit))/e.size
		var radii:=module_radius(e)
		if (d/radii).length_squared()<=1.:return bit
	return 0

# Attach a small visible socket to the matching side of each rotated sprite.
# A broken module leaves a dark, irregular crater and cannot rearm on pose change.
func socket_art(pose:String,loss:int)->Texture2D:
	var uid:=pose+str(loss)
	if textures.has(uid):
		if low_memory:budget.touch(uid)
		return textures[uid]
	var key:=pose.left(4)
	var art:Image=Doom.lib.patch(Doom.lib.names[pose]).duplicate()
	if pose.ends_with("0"):return store(uid,art)
	var slot:Array=Doom.lib.bank[pose]
	var anchor:Vector2=SOCKETS[key]
	var px:float=Doom.lib.bank[key+"A1"][0].get_height()/1.89
	var a:=float(int(pose.right(1))-1)*PI*.25
	var lateral:float=anchor.x*cos(a)+.11*sin(a)
	var x0:=roundi(art.get_width()*.5+(lateral*px-slot[2])*(-1. if slot[1] else 1.))
	var y0:=roundi(art.get_height()+slot[3]+4.5-anchor.y*px)
	if cos(a)<-.18:return store(uid,art)
	var xy:=Vector2i(x0,y0)
	var best:=110
	for j in range(-7,8):
		for i in range(-9,10):
			var p:=Vector2i(x0+i,y0+j)
			if not Rect2i(Vector2i.ZERO,art.get_size()).has_point(p) or art.get_pixelv(p).a<.5:continue
			if i*i+j*j<best:
				best=i*i+j*j
				xy=p
	if best>=110:return store(uid,art)
	var palette:Array={"PROW":["23091e","5b2463","ae3aae","fcbafa"],"MEZB":["110c08","6f3a25","ed6321","fff475"],"WHIP":["2c0913","821013","ee4543","ffc3a0"],"GRGL":["30121c","6f2a24","be744b","ffe3ae"]}[key]
	for j in range(-5,6):
		for i in range(-5,6):
			var p:=xy+Vector2i(i,j)
			if not Rect2i(Vector2i.ZERO,art.get_size()).has_point(p):continue
			var d:=i*i+j*j
			if loss:
				if art.get_pixelv(p).a<.5 or d>21+posmod(i*j,6):continue
				art.set_pixelv(p,Color.TRANSPARENT if d<9 else Color(["24090a","6e1011","af2b1d","ea9067"][posmod(i*7+j,4)]))
			elif d<=13:
				art.set_pixelv(p,Color(palette[0 if d>=10 else (3 if d<3 else (2 if i+j<1 else 1))]))
	return store(uid,art)
