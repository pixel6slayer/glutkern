extends RefCounted
## Only regular kills. The finisher renderer owns a separate cache, RNG and clock.
const Fracture=preload("res://fracture.gd")
const Book=preload("res://finish_book.gd")
var pieces:=Fracture.new()
var h:Node
var limit:=24
var recent:Dictionary={}
var counts:Dictionary={}
var peak:=0
var serial:=0
var mist:=0.
func setup(world:Node,fx:Node)->void:
	h=world
	pieces.setup(h,fx)
	limit=12 if h.web_build else 24
func reset()->void:
	pieces.clear()
	recent={}
	mist=0.
func advance(dt:float)->void:
	mist=maxf(0.,mist-dt)
	if not pieces.parts.is_empty():pieces.tick(dt)
func split(e:Dictionary,source:String)->bool:
	if not Book.BOOK.has(e.key):return false
	var at:Vector3=e.node.global_position
	var gap:float=h.eye.global_position.distance_to(at)
	var ice:bool=e.get("frozen",0.)>0.
	var cut:=""
	var force:=1.
	match ("shatter" if ice else source):
		"shatter":cut="burst"
		"crown":cut="skull"
		"bolt":cut="neck" if e.key!="HEAD" else "split"
		"buck":
			if gap>8. and e.hp> -12 and not e.loss:return false
			cut="waist" if e.key!="HEAD" else "diag"
		"double":
			cut="cross" if gap<5.4 else "waist"
			force=1.28
		"rocket","bomb","barrel","bfg":
			cut="burst" if source in ["rocket","bfg"] or e.kind==3 else "cross"
			force=1.21
		"plasma","heat":cut="core" if source=="plasma" else "cross"
		"ballista":cut="core"
		"blade","disc50":cut="waist"
		"punch":
			if e.key=="HEAD":cut="shock_orb"
			elif e.key in ["FATT","BSPI","CYBR","CYMA","SPID"]:cut="shock_hull"
			elif e.key in ["SARG","BOSS","BOS2"]:cut="shock_spine"
			else:cut="shock_chest"
			force=1.29
			if e.has("hit52"):
				var strike52:Dictionary=e.hit52
				if strike52.style==4:
					cut="diag"
					force=1.36
				elif strike52.style==2:
					cut=["diag","waist","cross"][strike52.step]
					force=1.18
				elif strike52.style==3:
					cut="burst" if not strike52.splash else cut
					force=1.47
		_:
			if (not e.loss or e.key=="HUNT") and e.hp> -11:return false
			cut="diag" if serial%2 else "split"
	serial+=1
	var plan:Dictionary=h.parts.prepare(e.key,0,e.loss,e.get("plate",0)>0)
	if ice:
		var frame:String=e.get("frame_id","")
		if e.key=="HUNT" and h.bank.has(frame) and (frame.begins_with("PILT") if e.loss else frame.left(4) in ["HUNT","HSHD"]):
			plan.pose=frame
		elif frame.begins_with(e.key) and h.bank.has(frame) and e.key!="HUNT":
			# A final hit can also destroy a hardpoint during this tick.
			if not e.loss or e.key in preload("res://actors41.gd").IDS or e.key in h.parts.Forge.SKINS or e.key in ["SPID","BSPI","CYMA"] or (frame.ends_with("1") and h.parts.OPEN.has(frame.left(5))):
				plan.pose=frame
	var ref:Vector2=Vector2(Fracture.REF[e.key])
	var middle:Vector2=ref*Vector2(.5,.51)
	if e.key=="BSPI":middle.y+=6.
	if cut!="neck":plan.focus=middle
	plan.cut=cut
	# Compute masks from the actual pose with the lost parts already removed.
	plan.personal=e.has("wounds") and e.wounds.damaged()
	var uid:String=pieces.cache_id(plan)
	var src:Image=null if pieces.cache.has(uid) else h.parts.source(plan,h.bank)
	if plan.personal:
		var entry:Array=h.bank[plan.pose]
		var base:Texture2D=h.parts.get_frame(plan.pose,e.loss,entry[0],plan.plated)
		src=e.wounds.pixels(e.wounds.paint(e,plan.pose,entry[1],base,h.parts))
	var cells:Array=pieces.template(plan,src)
	if cells.size()<2:return false
	var basis:Basis=h.player.global_basis.orthonormalized()
	var px:float=1.89*e.size/float(h.bank[e.key+"A1"][0].get_height())
	var y:float=at.y+e.size*(1.15 if e.key=="BSPI" else .979)
	var centre:=Vector3(at.x,y,at.z)
	var floor_ray:Dictionary=h.fight.cast_segment(at+Vector3.UP*.32,at+Vector3.DOWN*14.,false)
	var ground:Vector3=floor_ray.point if floor_ray.wall else at
	if ice:
		var slot:Array=h.bank[plan.pose]
		centre+=basis.x*float(slot[2])*px
		centre.y=at.y+(cells[0].dims.y*.5+float(slot[3])+(0. if e.key in ["HEAD","PAIN","SKUL","DRON","CANT","HUNT","REGN"] else 4.5))*px
	var mirror:float=-1. if h.bank[plan.pose][1] else 1.
	var side:float=1. if serial%2==0 else -1.
	var shoot:Vector3=-h.eye.global_basis.z
	var mass:=clampf(1.19/e.size,.64,1.22)
	var qty:=cells.size()
	# Retire old bodies first. A full wave can never evict a finisher fragment.
	while pieces.parts.size()+qty>limit:
		var old:Dictionary=pieces.parts.pop_front()
		old.obj.hide()
		old.obj.queue_free()
	for cell:Dictionary in cells:
		var idx:int=cell.part
		var offset:Vector2=(cell.mid-cell.dims*.5)*px
		offset.x*=mirror
		var pos:Vector3=centre+basis.x*offset.x-Vector3.UP*offset.y
		var n:=pieces.sprite(cell.tex,pos,px)
		n.global_basis=basis
		n.flip_h=mirror<0.
		n.layers=e.sprite.layers
		if ice:pieces.frost_piece(n,cell,e.sprite)
		var outward:=Vector2(offset.x,-offset.y).normalized()
		var dir:=signf(outward.x) if absf(outward.x)>.12 else side
		var v:=Vector3(dir*1.72,1.1+outward.y,-1.62)
		var rot:=Vector3(-1.6,.57,-dir*2.7)
		var large:=false
		match cut:
			"neck":
				large=idx==0
				v=Vector3(-side*.27,.42,-1.61) if large else Vector3(side*1.86,3.54,-2.62)
				rot=Vector3(-3.2,.35,side*.4) if large else Vector3(-2.2,1.1,-side*7.2)
			"waist":
				large=idx==0
				if source in ["blade","disc50"]:v=Vector3(-side*2.32 if large else side*2.32,.19 if large else 1.94,-1.2)
				else:v=Vector3(-side*.72,.41,-1.15) if large else Vector3(side*1.86,2.38,-4.32)
				rot=Vector3(-2.28,.6,-side*(1.35 if large else 3.64))
			"core":
				large=idx==0
				if large:v=Vector3(.32*side,.38,-1.12)
				else:v=Vector3(dir*2.15,3.72,-1.34)
			"cross","burst":
				v=Vector3(outward.x*3.48,1.97+outward.y*2.46,-1.73+.61*(idx%3))
				rot=Vector3(-2.38+idx*.33,.56*idx,-dir*(3.25+.49*idx))
			"shock_chest","shock_spine","shock_hull","shock_orb":
				# Launch shoulders sideways, lift the crown, leave heavy bases low.
				var grounded:=idx==0 and cut!="shock_orb"
				large=grounded
				var impulse:=3.6 if cut=="shock_hull" else 2.85
				v=Vector3(dir*.42,.36,-1.7) if grounded else Vector3(outward.x*impulse,2.1+outward.y*2.7,-3.3-.43*(idx%3))
				rot=Vector3(-1.9,.4,side*.8) if grounded else Vector3(-3.7+idx*.52,dir*3.1,-dir*(5.+idx*.73))
		if not ice and source=="punch" and e.has("hit52") and e.hit52.style==2:
			var sweep:float=[-1.,1.,-.24][e.hit52.step]
			v.x+=sweep*1.36
			rot.z-=sweep*2.35
		if source=="double":v.z-=1.52
		var radius:=minf(cell.tex.get_height()*px*.35,.27)
		var life:=.78+float(idx%3)*.06
		if h.web_build:life-=.12
		pieces.parts.append({"obj":n,"age":0.,"life":life,"vel":basis*v*mass*force+shoot*.33,"spin":rot,"base":basis,"floor":ground.y+radius,"radius":radius,"contact":centre-pos,"ink":plan.blood,"fall":false,"large":large,"pixel":px,"quiet":true})
	if not ice:pieces.pool(ground,plan.blood,.027*e.size)
	if not ice and mist==0.:
		pieces.blood(centre,shoot*.72,plan.blood,4 if h.web_build else 8,.83)
		mist=.072
	recent={"key":e.key,"loss":e.loss,"uid":uid,"pose":plan.pose,"count":qty,"cut":cut,"source":source}
	counts[source]=counts.get(source,0)+1
	peak=maxi(peak,pieces.parts.size())
	return true
