extends "res://architecture.gd"
const Lex=preload("res://i18n/lex.gd")
const Map=preload("res://second/map.gd")
const Op=preload("res://second/actions.gd")
const Builder=preload("res://second/mesh.gd")
const DECOR={10:"PLAYW",12:"PLAYW",15:"PLAYN",18:"POSSL",19:"SPOSL",21:"SARGN",22:"HEADL",24:"POL5A",25:"POL1A",26:"POL6A",27:"POL4A",28:"POL2A",29:"POL3A",30:"COL1A",31:"COL2A",32:"COL3A",33:"COL4A",34:"CANDA",35:"CBRAA",36:"COL5A",37:"COL6A",41:"CEYEA",42:"FSKUA",43:"TRE1A",44:"TBLUA",45:"TGRNA",46:"TREDA",47:"SMITA",48:"ELECA",49:"GOR1A",50:"GOR2A",51:"GOR3A",52:"GOR4A",53:"GOR5A",54:"TRE2A",55:"SMBTA",56:"SMGTA",57:"SMRTA",58:"",59:"GOR2A",60:"GOR4A",61:"GOR3A",62:"GOR5A",63:"GOR1A",70:"FCANA",73:"HDB1A",74:"HDB2A",75:"HDB3A",76:"HDB4A",77:"HDB5A",78:"HDB6A",79:"POB1A",80:"POB2A",81:"BRS1A",85:"TLMPA",86:"TLP2A",2035:"BAR1A"}
const RES={5:"BKEY",6:"YKEY",13:"RKEY",38:"RSKU",39:"YSKU",40:"BSKU",8:"BPAK",17:"CELP",82:"SGN2",2001:"SHOT",2002:"MGUN",2003:"LAUN",2004:"PLAS",2005:"CSAW",2006:"BFUG",2007:"CLIP",2008:"SHEL",2010:"ROCK",2011:"STIM",2012:"MEDI",2013:"SOUL",2014:"BON1",2015:"BON2",2018:"ARM1",2019:"ARM2",2022:"PINV",2023:"PSTR",2024:"PINS",2025:"SUIT",2026:"PMAP",2045:"PVIS",2046:"BROK",2047:"CELL",2048:"AMMO",2049:"SBOX",83:"MEGA"}
const AMMO={17:[2,36],82:[0,4],2001:[0,4],2002:[1,14],2003:[3,2],2004:[2,16],2007:[1,10],2008:[0,4],2010:[3,1],2046:[3,4],2047:[2,12],2048:[1,24],2049:[0,9]}
const COLORS={1:"BLAU",2:"GELB",4:"ROT"}
const TORCH={34:"ffbf82",35:"ffa556",41:"fa763e",42:"ff873e",44:"428eff",45:"67ff83",46:"ff521c",55:"549fff",56:"81fe70",57:"ff4530",70:"ff790d",85:"b4ebff",86:"8ccdf8"}
var h:Node
var m
var ops:=Op.new()
var builder:=Builder.new()
var dressing:=preload("res://second/relief44.gd").new()
var roster:=preload("res://second/roster.gd").new()
var guide:=preload("res://second/guide.gd").new()
var entry:Vector3
var yaw:float
var last:Vector2
var relic_pos:=Vector3(0,-900,0)
var items:Array=[]
# Sector motion changes only the Y coordinate. Horizontal buckets therefore
# remain valid during lift rides and when doors and stairs change height.
var goods:Dictionary={}
var halos:Dictionary={}
static func bin_key(pos:Vector3,width:float)->Vector2i:
	return Vector2i(floori(pos.x/width),floori(pos.z/width))
static func store_near(grid:Dictionary,pos:Vector3,width:float,value):
	var key=bin_key(pos,width)
	if not grid.has(key):grid[key]=[]
	grid[key].append(value)
static func around(grid:Dictionary,pos:Vector3,width:float)->Array:
	var key=bin_key(pos,width)
	var res:=[]
	for x in range(key.x-1,key.x+2):
		for z in range(key.y-1,key.y+2):
			var tile:=Vector2i(x,z)
			if grid.has(tile):res.append_array(grid[tile])
	return res
var anchors:Array=[]
var pulse_time:=0.
var damage_time:=0.
var suit:=0.
var hidden:=0.
var glint:=0.
var locked_time:=0.
var secret_count:=0
var sectors_lit:Array=[]
var spot_pool:Array=[]
var motes:Array=[]
var path_hint:=""
var dynamic_items:Array=[]
var objective:={}
var safe:Vector3
var seen:Dictionary={}
var calls:Dictionary={}
var shot_lines:Array=[]
var floor_traps:Dictionary={}
var clock43:=0.
var call_age:=0.
var min_y:=0.
var sites:Array=[]
var passable:Dictionary={}

func _ready():
	m.archive=Doom.lib
	chapter=0 if m.id<12 else (4 if m.id<=20 else 5)
	is_compat=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	set_meta("sky_far",maxf(300.,m.bounds.size.length()*Map.X+85.))
	entry=m.ground(m.start.p)+Vector3.UP*.021
	yaw=deg_to_rad(m.start.angle)-PI*.5
	last=m.start.p
	safe=entry
	ops.setup(m)
	for s in m.sectors:
		if s.act==9:secret_count+=1
		min_y=minf(min_y,s.f*Map.Y-3.)
	for j in m.triggers:
		var w=m.lines[j]
		if w.act in [46,47]:shot_lines.append(j)
		if w.act in Op.LOWER+Op.STAIRS+Op.RAISE or w.act in Map.LIFTS:
			for k in ops.targets(w):floor_traps[k]=true
	door=AnimatableBody3D.new()
	add_child(door)
	for pair in [["ink","172027"],["rust","643a2c"],["dark","19232d"],["lava","ff5531"],["arc_core","ffcc72"]]:
		mat(pair[0],Color(pair[1]),"",Color(pair[1]),1.2 if pair[0] in ["arc_core","lava"] else 0.)
	environment()
	builder.build(self,m)
	preload("res://second/retrofit.gd").build(self)
	roster.setup(self)
	for t in m.things:
		if t.flags&16 or not (t.flags & (1<<h.difficulty)) and t.type!=1:continue
		if RES.has(t.type):pickup(t)
		elif DECOR.has(t.type) and DECOR[t.type]!="":decor(t)
		else:roster.read(t)
	dressing.install(self)
	roster.layers44()
	lighting43()
	guide.setup(self)

func set_source(selection:int)->void:
	active_source=posmod(selection,3)
	warm_light.visible=active_source!=2
	opposite_light.visible=active_source==2
	pool.visible=active_source==0
	for l in sprite_lights:sprite_lights[l].visible=l.visible and not mobile_render_trim

# Same world-only colour pass as the three other modes. DisplayHDR
# supplies the verified output range, UI layers remain above the grade.
func grade43():
	var pigment:=CanvasLayer.new()
	pigment.layer=1
	add_child(pigment)
	var sheet:=ColorRect.new()
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pigment.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grade:=ShaderMaterial.new()
	grade.shader=preload("res://stock.gdshader")
	var cold:=Vector3(.74,.97,1.10)
	if m.id in [2,5,8,9,13,16,22,24,28]:cold=Vector3(.73,1.04,1.07)
	elif m.id in [6,7,10,12,15,20,23,26]:cold=Vector3(.85,.89,1.07)
	elif m.id>=21 and m.id<=30:cold=Vector3(.94,.77,1.07)
	grade.set_shader_parameter("blue",cold)
	sheet.material=grade
	room_env.fog_sky_affect=.055
	room_env.tonemap_white=5.5
	if not is_compat:
		room_env.volumetric_fog_ambient_inject=0.
		room_env.volumetric_fog_density=.0042 if m.id<21 else .0061
		room_env.volumetric_fog_sky_affect=.02
		room_env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
		room_env.glow_bloom=.014
		room_env.glow_hdr_scale=1.42
		room_env.ssao_radius=.72
		room_env.ssao_intensity=1.74
	preload("res://visual55/atmosphere.gd").bind(self,grade)
	DisplayHDR.track_environment(room_env,grade)
func lighting43():
	var sky:=Sky.new()
	var canvas:=ShaderMaterial.new()
	canvas.shader=preload("res://second/sky.gdshader")
	canvas.set_shader_parameter("panorama",Doom.wall("SKY1" if m.id<12 else ("SKY2" if m.id<=20 else "SKY3")))
	sky.sky_material=canvas
	room_env.sky=sky
	room_env.background_mode=Environment.BG_SKY
	room_env.fog_density=.0031 if m.id in [12,13,15,16,20,24,29,30] else .005
	room_env.fog_light_color=Color(["345161","763b29","57202a"][0 if m.id<=11 else (1 if m.id<=20 else 2)])
	room_env.ambient_light_color=Color(["c1d9e8","e1cbbe","e0b1ad"][0 if m.id<=11 else (1 if m.id<=20 else 2)])
	room_env.ambient_light_energy=.79
	room_env.glow_intensity=.62
	grade43()
	ambient_fill.light_energy=.34
	ambient_fill.rotation_degrees.y=29.*m.id
	for s in m.sectors:
		if s.roof=="F_SKY1" or s.c-s.f<54:continue
		var cell:Dictionary={}
		var area:=0.
		for i in s.cells:
			var c=m.leaves[i]
			if c.poly.size()<3:continue
			var size:float=c.p.distance_squared_to(c.poly[0])
			if size>area:
				area=size
				cell=c
		if cell.is_empty():continue
		var color:=builder.tone(s.tile)
		var upper:=builder.tone(s.roof)
		if color!=Color.BLACK or upper!=Color.BLACK or (area>5000 and s.light>=176):
			var floor_light:=color!=Color.BLACK
			if not floor_light:color=upper if upper!=Color.BLACK else Color("f6bb85" if m.id>11 else "88d9fd")
			builder.accents.append([Map.xyz(cell.p,s.f+19. if floor_light else s.c-18.),color,4.7,s.id])
	warm_light=spot(Color("ffb473"),24.,true)
	pool=spot(Color("80cfff"),18.,true)
	opposite_light=spot(Color("8bf7ff"),24.,true)
	for lamp in [warm_light,pool,opposite_light]:
		lamp.spot_range=15.
		lamp.spot_angle=53.
		lamp.rotation_degrees.x=-78.
		lamp.position=entry+Vector3.UP*3.
	configure_shadow_channels()
	for i in 12:bulb(entry,Color.BLACK,0.,6.)
	for j in 3:
		var dust:=CPUParticles3D.new()
		dust.amount=18
		dust.lifetime=2.2
		dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents=Vector3(.34,.18,.34)
		dust.gravity=Vector3(.1,.41,0)
		dust.initial_velocity_min=.04
		dust.initial_velocity_max=.34
		var spark:=BoxMesh.new()
		spark.size=Vector3(.025,.037,.025)
		spark.material=mats["arc_core"]
		dust.mesh=spark
		dust.emitting=false
		add_child(dust)
		motes.append(dust)
	dressing.weather()
	for a in builder.accents:store_near(halos,a[0],34.,a)
	refresh_lights(entry)

func refresh_lights(p:Vector3):
	var candidates:=[]
	for a in around(halos,p,34.):
		var d:float=p.distance_squared_to(a[0])
		if d<1156:candidates.append([d,a])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	var n:=0
	var limit:int=3 if h.web_mobile_render_trim else [11,7,4][h.hardware.index]
	var visible_motes:int=0 if h.web_mobile_render_trim else [3,2,0][h.hardware.index]
	for i in local_fills.size():
		var lamp=local_fills[i]
		lamp.visible=i<candidates.size() and i<limit
		if not lamp.visible:continue
		var at=candidates[i][1]
		var s=m.sectors[at[3]]
		lamp.position=at[0]
		lamp.light_color=at[1]
		lamp.light_energy=at[2]*clampf(s.light/181.,.18,1.3)
		if s.act in [1,2,3,4,8,12,13,17]:lamp.light_energy*=.78+.22*sin(clock43*(4. if s.act==8 else 17.)+s.id)
		if n<visible_motes and (at.size()>4 or (dressing.art.air in ["ember","spark"] and lamp.light_color.r>lamp.light_color.b*1.6)):
			if motes[n].position.distance_to(lamp.position)>2.:motes[n].restart()
			motes[n].position=lamp.position
			motes[n].emitting=true
			n+=1
	for i in range(n,motes.size()):motes[i].emitting=false
	for i in 3:
		var light:SpotLight3D=[warm_light,pool,opposite_light][i]
		var seed:Vector3=p
		if candidates.size()>i:seed=candidates[i][1][0]
		var s=m.sector(Map.xy(seed))
		seed.y=minf(s.c*Map.Y-.22,s.f*Map.Y+4.8)
		if candidates.size()<=i:seed=Map.xyz(m.leaves[m.locate(Map.xy(p))].p,0.)+Vector3.UP*seed.y
		light.position=seed
		light.light_energy=(13. if candidates.size()>i else (5. if i==0 else .5))*clampf(s.light/193.,.1,1.)
		light.rotation_degrees=Vector3(-70.,i*127.+m.id*11.,0.)
		if i<candidates.size():
			var fixture:Array=candidates[i][1]
			light.light_color=Color(fixture[1]).lerp(Color.WHITE,.19)
			if fixture.size()>4:
				light.position=fixture[0]
				light.rotation_degrees.x=-83.
				light.light_energy=9.7
		var copy=sprite_lights[light]
		copy.light_color=light.light_color
		copy.transform=light.transform
		copy.light_energy=light.light_energy

func decor(t):
	var id:String=DECOR[t.type]
	if not Doom.lib.directory.has(id+"0"):return
	var s=m.sectors[t.s]
	var hanging:bool=t.type in [49,50,51,52,53,59,60,61,62,63,73,74,75,76,77,78]
	var base:=Map.xyz(t.p,s.c if hanging else s.f)
	var n:=Doom.billboard(self,base,id+"0",.035)
	n.position.y+=n.texture.get_height()*.0175*(-1. if hanging else 1.)
	if t.type==2035:drums.append(n)
	if s.dynamic:dynamic_items.append([n,t.s,"c" if hanging else "f",n.position.y-base.y])
	var seq:="ABCD" if t.type in TORCH else ("AB" if t.type==2035 else "")
	while seq!="" and not Doom.lib.directory.has(id.left(4)+seq[-1]+"0"):seq=seq.left(-1)
	if seq.length()>1:props.append({"obj":n,"id":id.left(4),"seq":seq,"shift":props.size()})
	if t.type in TORCH:
		n.modulate=Color(1.35,1.22,1.13)
		builder.accents.append([n.position+Vector3.UP*.47,Color(TORCH[t.type]),4.6,t.s])

func pickup(t):
	var k:int=t.type
	var base:=Map.xyz(t.p,m.sectors[t.s].f)
	var tex:String=RES[k]+"A0"
	if not Doom.lib.directory.has(tex):return
	var n:=Doom.billboard(self,base+Vector3.UP*.46,tex,.034)
	if k in Map.KEY:
		var col:=Color({1:"4595ff",2:"ffe340",4:"ff3520"}[Map.KEY[k]])
		n.pixel_size=.054
		n.modulate=Color.WHITE*1.5
		builder.accents.append([base+Vector3.UP*.8,col,4.,t.s])
	var item:={"t":t,"n":n,"i":items.size()}
	items.append(item)
	store_near(goods,n.position,5.,item)
	if m.sectors[t.s].dynamic:dynamic_items.append([n,t.s,"f",.46])

func stock(c,k:int)->bool:
	if c.hp<=0 or c.ended<0:return false
	var p=h.story
	if k in Map.KEY:
		var bit:int=Map.KEY[k]
		ops.keys|=bit
		m.revision+=1
		c.say(Lex.t("pickup.00")+Lex.t("key."+str(bit)),1.3)
		return true
	# WAD Thing 2002 is always the rotary gun. Its original 14-round pickup
	# already supplies the shared pool, so never pay the armory stipend too.
	if k==2002 and h.second.active and not h.second.single and not p.weapon(7):
		p.ids.append("w7")
		c.ammo[1]=mini(p.cap(1),c.ammo[1]+AMMO[2002][1])
		c.modules9.refresh()
		c.equip_slot(7)
		c.say(Lex.t("weapon.7"),1.1)
		return true
	if k in AMMO:
		var slot:int=AMMO[k][0]
		if not p.supply(slot):
			if k in [82,2001,2002,2003,2004]:slot=0
			else:return false
		if c.ammo[slot]>=p.cap(slot):return false
		c.ammo[slot]=mini(p.cap(slot),c.ammo[slot]+(4 if slot!=AMMO[k][0] else AMMO[k][1]))
	elif k in [2011,2012,2013,2014]:
		if c.hp>=p.life():return false
		c.hp=mini(p.life(),c.hp+{2011:10,2012:25,2013:100,2014:2}[k])
	elif k in [2015,2018,2019]:
		if c.armor>=p.shield():return false
		c.armor=mini(p.shield(),c.armor+{2015:2,2018:50,2019:100}[k])
	elif k==2006:
		if not p.weapon(5) or c.bfg_cells>=2:return false
		c.bfg_cells+=1
	elif k==8:
		for i in 4:
			if p.supply(i):c.ammo[i]=mini(p.cap(i),c.ammo[i]+[5,18,24,3][i])
	elif k==83:
		c.hp=p.life()
		c.armor=p.shield()
	elif k==2022:
		c.protection57=25.
		c.invuln=maxf(c.invuln,25.)
	elif k==2025:suit=60.
	elif k==2024:
		hidden=45.
		c.say(Lex.t("pickup.01"),1.25)
	elif k==2023:
		c.hp=p.life()
		c.kit50.reward57(c,1.,true)
	elif k==2005:c.kit50.reward57(c,1.)
	elif k==2045:glint=50.
	elif k==2026:
		guide.survey=true
		c.say(Lex.t("pickup.02")%secret_count,1.25)
	return true

func armory(index:int)->Vector3:
	var d:=Vector2.RIGHT.rotated(deg_to_rad(m.start.angle))
	for radius in [51.,38.,28.,19.,11.]:
		var aim:Vector2=m.start.p+d.rotated([0.,.61,-.61][index%3])*(radius+6*(index/3))
		if within(m.ground(aim)) and absf(m.sector(aim).f-m.sectors[m.start.s].f)<21 and guide.clear(m.start.p,aim):return m.ground(aim)+Vector3.UP*.015
	return entry
func within(pos:Vector3)->bool:
	var p:=Map.xy(pos)
	var c=m.leaves[m.locate(p)]
	var s=m.sectors[c.s]
	return s.c-s.f>=49 and c.poly.size()>2 and Geometry2D.is_point_in_polygon(p,c.poly)
func reached(_p:Vector3)->bool:return false
func spawn_site(_id,_group,_at):return entry
func mount_rails(t):
	# Span broad low connections only. Never put a bar on a switch, exit or locked sill.
	var allowed:=[1,3,5,7,9,10,11,12,13,14,15,16,17,18,19,20,23,24,25,26,27,28,29,30]
	if m.id not in allowed:return
	for w in m.lines:
		if w.q<0 or w.flags&33 or w.act or w.v.length()<133:continue
		var s=m.sectors[w.s]
		var q=m.sectors[w.q]
		if s.dynamic or q.dynamic or s.act==9 or q.act==9:continue
		var gap:=absf(s.f-q.f)
		if gap<12 or gap>61 or minf(s.c,q.c)-maxf(s.f,q.f)<103:continue
		var p:Vector2=(w.a+w.b)*.5
		var d:Vector2=w.v.orthogonal().normalized()
		var pos:=Map.xyz(p,maxf(s.f,q.f))+Vector3.UP*2.7
		if pos.distance_to(entry)<4. or anchors.any(func(v):return v.distance_to(pos)<17.):continue
		if not within(m.ground(p+d*64.)) or not within(m.ground(p-d*64.)):continue
		if not guide.clear(p+d*64.,p-d*64.,true):continue
		anchors.append(pos)
		t.arena_bar(pos,Map.xyz(d,0.).normalized())
		if anchors.size()==3:break

func animate(dt:float):
	if h.inspect_open or h.fight.ended!=0:return
	clock43+=dt
	locked_time-=dt
	damage_time-=dt
	suit=maxf(0.,suit-dt)
	hidden=maxf(0.,hidden-dt)
	glint=maxf(0.,glint-dt)
	room_env.ambient_light_energy=1.48 if glint>0 else .79
	if not ops.jobs.is_empty() or ops.close_timer>0. or not ops.buttons.is_empty():
		var occ:=[]
		if not ops.jobs.is_empty():
			var p=h.player
			var foot:=Map.xy(p.position)
			var floor_id:int=m.sector(foot).id
			var player_contact:={"player":true,"s":floor_id,"y":p.position.y/Map.Y,"height":48.,"body":p}
			occ.append(player_contact)
			# Test the capsule rim as well as its centre at a closing door.
			# Only the centre can carry the body, once per simulation tick.
			for j in m.sectors[floor_id].walls:
				var seam=m.lines[j]
				if seam.q<0:continue
				var k:int=seam.q if seam.s==floor_id else seam.s
				if k not in ops.jobs or ops.jobs[k].axis!="c":continue
				if Geometry2D.get_closest_point_to_segment(foot,seam.a,seam.b).distance_squared_to(foot)<26.:
					occ.append({"player":true,"s":k,"y":player_contact.y,"height":48.,"body":p})
			for a in h.enemies:
				if a.alive:occ.append({"player":false,"s":m.sector(Map.xy(a.node.position)).id,"y":a.node.position.y/Map.Y,"height":h.crowd.height(a)/Map.Y,"body":a.node,"i":a.id})
		ops.step(dt,occ)
		for o in occ:
			if o.get("crushed",false) and damage_time<=0.:
				if o.player:
					h.fight.injury(9,Vector3.ZERO,false,true)
					damage_time=.48
				else:h.fight.damage(o.i,20,"crush")
		builder.sync(ops)
		for item in dynamic_items:
			if is_instance_valid(item[0]):item[0].position.y=m.sectors[item[1]][item[2]]*Map.Y+item[3]
	else:ops.clock+=dt
	builder.animate(clock43)
	pulse_time-=dt
	if pulse_time<0.:
		pulse_time=.18
		refresh_lights(h.player.position)
	var pos:Vector3=h.player.position+Vector3.UP*.65
	var span:float=h.story.pickup_range()
	var close:=around(goods,pos,5.)
	# Preserve reverse THING order when pickups share a spot across a tile.
	close.sort_custom(func(a,b):return a.i>b.i)
	for item in close:
		var t=item.t
		var n=item.n
		var radius:float=1.22 if t.type in Map.KEY else span
		if n.position.distance_squared_to(pos)>radius*radius:continue
		if not h.footing.ray(h.eye.global_position,n.position).is_empty():continue
		if stock(h.fight,t.type):
			h.fight.beep("GETPOW" if t.type in Map.KEY else "refill")
			goods[bin_key(n.position,5.)].erase(item)
			items.erase(item)
			n.queue_free()

func use(j:int,mode:String,front:=true)->bool:
	var w=m.lines[j]
	if mode=="use" and w.act in Map.LOCK and not ops.keys&Map.LOCK[w.act] and locked_time<=0.:
		h.fight.say(Lex.t("pickup.00")+Lex.t("key."+str(Map.LOCK[w.act])),1.)
		locked_time=1.5
	if not ops.trigger(j,mode,front):
		if guide.goal.get("j",-1)==j and not w.used and not ops.jobs.size() and ops.delays.get(j,0.)<=ops.clock and w.act not in Map.LOCK and w.act not in Map.EXITS and (mode!="walk" or w.act not in Map.USE and w.act not in Map.MANUAL):
			guide.skip[j]=true
			guide.change=-1
		return false
	if not guide.skip.is_empty():guide.skip.clear()
	if w.act in Op.LOWER+Op.RAISE+Op.STAIRS+Map.LIFTS:
		for k in ops.targets(w):passable[k]=true
	if mode!="walk":
		h.fight.beep("DOROPN" if w.act in Map.DOORS else ("PSTART" if w.act in Map.LIFTS else "SWTCHN"))
	elif w.act in Map.WARP:
		var dest=ops.warp
		var pos:=Map.xyz(dest.p,m.sectors[dest.s].f)+Vector3.UP*.03
		h.ledge.reset()
		h.footing.clear()
		h.player.position=pos
		h.player.rotation.y=deg_to_rad(dest.angle)-PI*.5
		h.player.velocity=Vector3.ZERO
		h.fight.beep("TELEPT")
		h.fight.shot_fx.anim("TFOG","ABCDEFGHIJ",pos+Vector3.UP,.039,.41)
		last=dest.p
	return true
func shot(a:Vector3,b:Vector3,amount:int):
	if b.distance_to(a)<.001:return
	roster.shot(a,b,amount)
	var p:=Map.xy(b)
	var start:=Map.xy(a)
	for j in shot_lines:
		var w=m.lines[j]
		if Geometry2D.get_closest_point_to_segment(p,w.a,w.b).distance_to(p)<3. or Geometry2D.segment_intersects_segment(start,p,w.a,w.b)!=null:use(j,"shot")
func check_ground(_host):
	var player=h.player
	var p:=Map.xy(player.position)
	var s=m.sector(p)
	var dir:=Map.xy(-player.basis.z).normalized()
	var best:=1e6
	var near:=-1
	var old:=last
	var stop:=false
	var crossings:=[]
	for j in m.around(p,70.+old.distance_to(p)):
		var w=m.lines[j]
		var d:float=w.v.cross(p-w.a)
		var e:float=w.v.cross(old-w.a)
		if not old.is_equal_approx(p) and (d>0.)!=(e>0.) and Geometry2D.segment_intersects_segment(old,p,w.a,w.b)!=null:
			if gate(w,e<=0.):stop=true
			if w.act:crossings.append([j,e<=0.])
		if w.used or w.act not in Map.MANUAL and w.act not in Map.USE:continue
		if d>0.1:continue
		var q:=Geometry2D.get_closest_point_to_segment(p,w.a,w.b)
		var diff:=q-p
		var dist:=diff.length()
		if dist>63. or dist>best or dir.dot(diff.normalized())<(.30 if w.act in Map.MANUAL else .68):continue
		if absf(m.sectors[w.s].f-player.position.y/Map.Y)>60. and w.act not in Map.LIFTS:continue
		if not h.footing.ray(h.eye.global_position,Map.xyz(q-diff.normalized()*1.5,h.eye.global_position.y/Map.Y)).is_empty():continue
		if w.act in Map.LIFTS and s.id in ops.jobs:continue
		if w.act in Map.EXITS and dist>30.:continue
		best=dist
		near=j
	if stop:
		player.position=Map.xyz(old,player.position.y/Map.Y)
		player.velocity.x=0.
		player.velocity.z=0.
		h.ledge.reset()
		return
	last=p
	for c in crossings:
		if use(c[0],"walk",c[1]) and m.lines[c[0]].act in Map.WARP:return
	if near>=0:use(near,"use")
	if s.act==9 and player.is_on_floor() and not ops.secrets.has(s.id):
		ops.secrets[s.id]=true
		h.fight.say(Lex.t("pickup.03")%ops.secrets.size(),1.7)
		h.fight.beep("GETPOW")
	if player.is_on_floor() and s.act in [4,5,7,16]:
		if damage_time<=0 and suit<=0.:
			damage_time=.95
			h.fight.injury(5 if s.act==7 else (10 if s.act==5 else 18),Vector3.ZERO,false,true)
	elif player.is_on_floor() and within(player.position):safe=player.position
	if player.position.y<min_y-4.:
		player.position=safe
		last=Map.xy(safe)
		player.velocity=Vector3.ZERO
	if ops.next_map>=0:h.second.finish(ops.next_map)
	guide.tick(p)
func gate(w,front:bool)->bool:
	if m.id==19 and ops.blocked_passage(w):return true
	if w.q<0 or w.q==w.s:return false
	var a=m.sectors[w.s if front else w.q]
	var b=m.sectors[w.q if front else w.s]
	if b.f-a.f<=24.1:return false
	if b.tag in [666,667] and m.id in [7,32] and not ops.bosses.has(b.tag):return true
	return floor_traps.has(b.id) and b.f==b.floor0 and not ops.jobs.has(b.id) and b.tag!=0 and not passable.has(b.id)
