extends RefCounted
## Only enemy rewards use this path. A parcel carries a gameplay value once.
## The detachable ribbons are strictly cosmetic, including at the pool limit.
const Art=preload("res://rewards58/glyphs.gd")
const Batch=preload("res://flow53/batch.gd")
enum { LIFE, PLATE, AMMO }
const GROUND=144
const AIR=48
const STEPS=12
const ICONS=[222,144,76,45]
const DUST=[340,184,76,33]
const FAR=[32.,26.,19.,14.]
const DENSITY=[1.,.88,.65,.49]
const MAX_FLIGHT=.34
const TONES=[Color("90d5ff"),Color("b1ff88"),Color("ffb64a")]

class Parcel extends RefCounted:
	var k:=0
	var gain:=0
	var count:=0
	var seed58:=0
	var age:=0.
	var at:=Vector3.ZERO
	var p:=Vector3.ZERO
	var paid:=0
	var direct_hit:=false
	var attached:Node3D
	var offset:=Vector3.ZERO
	var land:=PackedVector3Array()
	var floor_time:=PackedFloat32Array()
	var floor_arc:=PackedFloat32Array()
	func _init()->void:
		land.resize(STEPS)
		floor_time.resize(STEPS)
		floor_arc.resize(STEPS)

var ground:Array[Parcel]=[]
var free_ground:Array[Parcel]=[]
var air:Array[Parcel]=[]
var free_air:Array[Parcel]=[]
var icons:Array[MultiMesh]=[]
var lights:MultiMesh
var motes:MultiMesh
var drawn:=[0,0,0]
var rendered:=0
var sparks:=0
var glows:=0
var serial:=0
var flashes:=PackedFloat32Array([0.,0.,0.])
var flash_value:=[0,0,0]
var chime:=0.
var pulse:=[0.,0.,0.]
var level:=0
var axes:=Basis.IDENTITY
var lens:=Vector3.ZERO
var painted:=false
# Reused, coarse front-to-back bins. A crowd of old or off-screen drops
# must not starve the last few metres in front of the player.
var bins:=[[],[],[]]

func setup(room:Node)->void:
	for i in GROUND:free_ground.append(Parcel.new())
	for i in AIR:free_air.append(Parcel.new())
	for k in 3:
		var mesh:=Batch.create(room,["Vital58","Plate58","Rounds58"][k],ICONS[0],Art.glyph(k))
		var mat:StandardMaterial3D=mesh.mesh.material
		mat.albedo_color=Color(1.31,1.31,1.31,1.)
		mat.emission_enabled=true
		mat.emission=Color.WHITE
		mat.emission_texture=mat.albedo_texture
		mat.emission_energy_multiplier=1.28
		# Icons keep the same neutral vertex tint throughout the pool lifetime.
		for index in mesh.instance_count:mesh.set_instance_color(index,Color.WHITE)
		icons.append(mesh)
	lights=Batch.create(room,"LootGlow58",ICONS[0],Art.halo())
	var aura:StandardMaterial3D=lights.mesh.material
	aura.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	aura.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	aura.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	motes=Batch.create(room,"LootMotes58",DUST[0])
	clear()

func clear()->void:
	for bin in bins:bin.clear()
	for item in ground:
		item.attached=null
		free_ground.append(item)
	ground.clear()
	free_air.append_array(air)
	air.clear()
	serial=0
	flashes.fill(0.)
	flash_value.fill(0)
	pulse.fill(0.)
	chime=0.
	if lights:hide_batches()

func hide_batches()->void:
	rendered=0
	sparks=0
	glows=0
	drawn.fill(0)
	for mesh in icons:mesh.visible_instance_count=0
	lights.visible_instance_count=0
	motes.visible_instance_count=0
	painted=false

static func count_for(k:int,units:int)->int:
	# Ammo uses the sum of the actually released rounds, not the pack ID.
	return clampi(1+ceili(sqrt(float(units))*(.92 if k==AMMO else 1.53)),2,STEPS)

func pulse_once(c:Node,k:int,at:Vector3,energy:float)->void:
	if pulse[k]>0. or c.h.eye.global_position.distance_squared_to(at)>256.:return
	pulse[k]=.104
	c.h.flash_world.bank55.emit(at,Art.TONE[k],energy,.115,false)

func take_air(k:int,at:Vector3,n:int,paid:int)->Parcel:
	var a:Parcel=free_air.pop_back() if not free_air.is_empty() else air.pop_front()
	serial+=1
	a.seed58=serial
	a.k=k
	a.count=n
	a.age=0.
	a.at=at
	a.p=at
	a.gain=0
	a.direct_hit=false
	a.paid=paid
	air.append(a)
	return a

# Direct hits credit the real reservoir now. The last visible pixel never
# owns a deferred grant, even when interrupted by death or a room restart.
func stream(c:Node,at:Vector3,k:int,amount:int,paid:int)->void:
	if not at.is_finite() or amount<=0:return
	var a:=take_air(k,at,count_for(k,amount),paid)
	a.gain=amount
	a.direct_hit=true
	for j in a.count:a.land[j]=at
	pulse_once(c,k,at,6.6)

func direct(c:Node,at:Vector3,k:int,amount:int)->int:
	if c.hp<=0 or c.ended<0:return 0
	var before:int=c.hp if k==LIFE else c.armor
	if k==LIFE:c.hp=mini(c.h.story.life(),c.hp+amount)
	else:c.armor=mini(c.h.story.shield(),c.armor+amount)
	var paid:int=(c.hp if k==LIFE else c.armor)-before
	stream(c,at,k,amount,paid)
	return paid

static func pack(c:Node,n:int,write:bool)->int:
	var story:bool=c.h.story.on()
	var total:=0
	for i in range(4 if story else maxi(3,c.unlock)):
		if story and not c.h.story.supply(i):continue
		var units:int=([6,20,30,3][i] if story else [5,16,28,2][i])*n
		if write:
			units=clampi(c.h.story.cap(i)-c.ammo[i],0,units)
			c.ammo[i]+=units
		total+=units
	return total

func reward(c:Node,e:Dictionary,k:int,gain:int,instant:=false)->void:
	var at:Vector3=c.arsenal.centre(e)
	if not instant:
		scatter(c,at,k,gain)
	elif k==AMMO:
		stream(c,at,k,pack(c,gain,false),pack(c,gain,true))
	else:direct(c,at,k,gain)

func scatter(c:Node,at:Vector3,k:int,gain:int)->void:
	if not at.is_finite() or gain<=0:return
	var units:int=pack(c,gain,false) if k==AMMO else gain
	if free_ground.is_empty():
		# Coalesce into the nearest parcel of this kind. If it is a new
		# category, combine two older like parcels to make room. No clamp.
		var best:Parcel
		var d:=INF
		for row in ground:
			if row.k!=k:continue
			var r:=row.p.distance_squared_to(at)
			if r<d:
				d=r
				best=row
		if best:
			best.gain+=gain
			return
		var last:=ground.back() as Parcel
		for row in ground:
			if row!=last and row.k==last.k:
				row.gain+=last.gain
				last.attached=null
				free_ground.append(ground.pop_back())
				break
		if free_ground.is_empty():
			var first:Parcel=ground[0]
			for i in range(1,ground.size()):
				if ground[i].k==first.k:
					first.gain+=ground[i].gain
					ground[i].attached=null
					free_ground.append(ground.pop_at(i))
					break
	var item:Parcel=free_ground.pop_back()
	serial+=1
	item.seed58=serial
	item.k=k
	item.at=at
	item.age=0.
	item.gain=gain
	item.count=count_for(k,units)
	var foot=c.h.footing
	var floor_hit:Dictionary=foot.ray(at,at-Vector3.UP*64.)
	if floor_hit.is_empty() or floor_hit.normal.y<.56:
		# A flying enemy may die over a void. Find real support on the
		# visible side of the gap instead of burying a reward below the map.
		for i in range(1,6):
			var probe:=at.lerp(c.h.eye.global_position,i*.2)
			if not foot.ray(at,probe).is_empty():break
			floor_hit=foot.ray(probe,probe-Vector3.UP*18.)
			if not floor_hit.is_empty() and floor_hit.normal.y>=.56:break
	item.p=floor_hit.position+Vector3.UP*.135 if not floor_hit.is_empty() else at
	item.attached=null
	if not floor_hit.is_empty() and is_instance_valid(floor_hit.collider):
		item.attached=floor_hit.collider
		item.offset=item.p-item.attached.global_position
	for j in item.count:
		var angle:=j*2.39996+serial*1.41
		var offset:=Vector3(cos(angle),0,sin(angle))*(.14+.073*((j*5+serial)%7))
		var to:=item.p+offset
		var test:Dictionary=foot.ray(item.p+Vector3.UP*.12,to+Vector3.UP*.12)
		if not test.is_empty():to=item.p+offset*.05
		var hit:Dictionary=foot.ray(to+Vector3.UP*.33,to-Vector3.UP*.73)
		if not hit.is_empty() and hit.normal.y>.55:to=hit.position+Vector3.UP*.124
		else:to=item.p
		item.land[j]=to-item.p
		item.floor_time[j]=clampf(.27+sqrt(maxf(.0,at.y-to.y)*.083)+.022*(j%5),.34,1.35)
		item.floor_arc[j]=.22+.055*((serial+j*3)%6)
	ground.append(item)
	pulse_once(c,k,at,5.1)

static func place(item:Parcel,j:int)->Vector3:
	var rest:=item.p+item.land[j]
	# Even the longest scatter (1.35 s + .135 s bounce) has settled.
	if item.age>=1.5:return rest
	var t:=clampf(item.age/item.floor_time[j],0.,1.)
	if t>=1.:
		var bounce:=clampf((item.age-item.floor_time[j])/.135,0.,1.)
		return rest+Vector3.UP*(.27*bounce*(1.-bounce))
	var p:=item.at.lerp(rest,t)
	p.y=lerpf(item.at.y,rest.y,t*t)+item.floor_arc[j]*t*(1.-t)*3.
	return p

func claim(c:Node,item:Parcel)->bool:
	if c.hp<=0 or c.ended<0:return false
	var n:=0
	var used:=0
	match item.k:
		LIFE:
			n=clampi(c.h.story.life()-c.hp,0,item.gain)
			c.hp+=n
		PLATE:
			n=clampi(c.h.story.shield()-c.armor,0,item.gain)
			c.armor+=n
		AMMO:
			# Overflow groups are multiples of a normal backpack. Stop as
			# soon as all unlocked calibres are full. Preserve the other packs.
			while used<item.gain:
				var paid:=pack(c,1,true)
				if paid==0:break
				n+=paid
				used+=1
	if n<=0:return false
	item.gain-=used if item.k==AMMO else n
	var a:=take_air(item.k,item.p,mini(item.count,count_for(item.k,n)),n)
	for j in item.count:a.land[j]=place(item,j)
	pulse_once(c,item.k,item.p,4.7)
	item.count=mini(item.count,count_for(item.k,item.gain)) if item.k!=AMMO else item.count
	return item.gain<=0

func tick(c:Node,dt:float)->void:
	chime=maxf(0.,chime-dt)
	for k in 3:
		pulse[k]=maxf(0.,pulse[k]-dt)
		flashes[k]=maxf(0.,flashes[k]-dt)
		if flashes[k]<=0.:flash_value[k]=0
	if ground.is_empty() and air.is_empty():
		if painted:hide_batches()
		return
	level=c.splatter53.preset()
	var h:Node=c.h
	axes=h.eye.global_basis
	lens=h.eye.global_position
	var body:Vector3=h.player.global_position+Vector3.UP*.81
	var reach:float=h.story.pickup_range()
	var missing:=0
	if not ground.is_empty():
		missing=int(c.hp<h.story.life())+2*int(c.armor<h.story.shield())
		for i in 4:
			if c.ammo[i]<h.story.cap(i) and (h.story.supply(i) if h.story.on() else i<maxi(3,c.unlock)):
				missing|=4
				break
	rendered=0
	sparks=0
	glows=0
	drawn.fill(0)
	for i in range(air.size()-1,-1,-1):
		var a:=air[i]
		var age:=a.age
		a.age+=dt
		if age<.21 and a.age>=.21 and a.paid>0:
			flashes[a.k]=.34
			flash_value[a.k]+=a.paid
			if chime<=0.:
				chime=.105
				c.beep("refill")
			pulse_once(c,a.k,lens+axes*Vector3(0.,-.38,-.74),4.3)
		if a.age>=MAX_FLIGHT:
			free_air.append(air.pop_at(i))
			continue
		draw_flight(a)
	var frustum:=Vector2.ZERO
	if not ground.is_empty() and rendered<ICONS[level]:
		var viewport:Vector2=h.eye.get_viewport().get_visible_rect().size
		var ratio:=viewport.x/maxf(1.,viewport.y)
		var dy:=tan(deg_to_rad(h.eye.fov*.5))
		if h.eye.keep_aspect==Camera3D.KEEP_WIDTH:dy/=maxf(.1,ratio)
		frustum=Vector2(dy*ratio,dy)
	var waiting:=0
	var icon_limit:int=ICONS[level]
	var far_squared:float=FAR[level]*FAR[level]
	var range_squared:=reach*reach
	for i in range(ground.size()-1,-1,-1):
		var item:=ground[i]
		item.age+=dt
		if is_instance_valid(item.attached):item.p=item.attached.global_position+item.offset
		var dist:=body.distance_squared_to(item.p)
		if item.age>=.17 and dist<=range_squared and (missing&(1<<item.k)) and not c.cast_segment(lens,item.p,false).wall:
			if claim(c,item):
				item.attached=null
				free_ground.append(ground.pop_at(i))
				continue
			missing&=~(1<<item.k)
		if rendered>=icon_limit or dist>far_squared:continue
		if item.age>1.5:
			var gap:=item.p-lens
			var z:float=-gap.dot(axes.z)
			if z<-.64 or absf(gap.dot(axes.x))>z*frustum.x+1. or absf(gap.dot(axes.y))>z*frustum.y+1.:continue
		bins[0 if dist<=16. else (1 if dist<=81. else 2)].append(item)
		waiting+=1
	for band in 3:
		var density:float=DENSITY[level]*(.37 if band==2 else 1.)
		for item:Parcel in bins[band]:
			if rendered>=icon_limit:break
			# Reserve a glyph for each other visible drop before filling
			# clusters. The flying streams have already been submitted.
			waiting-=1
			var n:=maxi(1,mini(roundi(item.count*density),icon_limit-rendered-waiting))
			for j in n:
				var p:=place(item,j)
				var phase:=item.age*3.4+item.seed58+j*1.32
				var wobble:=sin(phase)
				p.y+=.016*wobble
				sprite(item.k,p,.185+.028*cos(phase),.13*wobble,false)
				if j%3==0 and band<2 and sparks<DUST[level]:
					pixel(p+axes.y*(.14+fposmod(phase*.12,.21))+axes.x*.066*sin(phase*1.5),item.k,.022)
		bins[band].clear()
	for k in 3:icons[k].visible_instance_count=drawn[k]
	lights.visible_instance_count=glows
	motes.visible_instance_count=sparks
	painted=true

func draw_flight(a:Parcel)->void:
	var n:=maxi(2,roundi(a.count*DENSITY[level]))
	var lane:=float(a.k-1)
	var sideways:=lane*(.37 if a.direct_hit else .065)
	for j in n:
		if rendered>=ICONS[level]:return
		var t:=clampf((a.age-.008*(j%6))/(.211+.014*((j+a.seed58)%7)),0.,1.)
		if t>=1.:continue
		var angle:=a.seed58*1.261+j*2.39996
		var spread:=.26+.066*((j*3+a.seed58)%6)
		var curve:=axes.x*(cos(angle)*spread+sideways)+axes.y*(.25+sin(angle)*spread*.82)
		var dest:=lens+axes*Vector3(.042*lane,-.093-.01*(j%3),-.184)
		var start:=a.land[j]
		# Fade lateral displacement in proportion to camera depth. A world
		# circle all the way to the near plane reads as an expanding blast.
		var u:=t*t
		var drift:=4.*t*(1.-t)*(1.-u)
		var pos:=start.lerp(dest,u)+curve*drift
		var z:=-(pos-lens).dot(axes.z)
		# Ease toward the bottom of the view before the last few centimetres.
		var pull:=smoothstep(.42,.99,t)
		var inset:=lens+(dest-lens)*(z/.184)-pos
		pos+=inset*pull
		var dir:=((dest-start)*2.*t+curve*(4.-8.*t-12.*u+16.*t*u)+inset*(3.*pull)).normalized()
		var size:=minf(.166,z*.068)*(1.-smoothstep(.71,1.,t))
		if size<.005:continue
		sprite(a.k,pos,size,.22*sin(angle+t*PI),true)
		pixel(pos-dir*size*.79,a.k,size*.23)
		if level<=1:pixel(pos-dir*size*1.24,a.k,size*.13)

func sprite(k:int,p:Vector3,size:float,angle:float,flying:bool)->void:
	var z:=-(p-lens).dot(axes.z)
	if z<.12:return
	size=minf(size,z*.092)
	var b:=axes.rotated(axes.z,angle).scaled_local(Vector3(size,size,1.))
	icons[k].set_instance_transform(drawn[k],Transform3D(b,p))
	drawn[k]+=1
	rendered+=1
	if level<2 or flying or (rendered%2)==0:
		var w:=size*(2.88 if flying else 2.45)
		lights.set_instance_transform(glows,Transform3D(axes.scaled_local(Vector3(w,w,1.)),p-axes.z*.018))
		lights.set_instance_color(glows,Art.TONE[k]*.79)
		glows+=1

func pixel(p:Vector3,k:int,size:float)->void:
	if sparks>=DUST[level] or (p-lens).dot(axes.z)>-.14:return
	motes.set_instance_transform(sparks,Transform3D(axes.scaled_local(Vector3(size,size,1.)),p))
	motes.set_instance_color(sparks,TONES[k])
	sparks+=1

func feedback(ui:Control)->void:
	for k in 3:
		if flashes[k]<=0.:continue
		var t:float=1.-flashes[k]/.34
		var col:Color=TONES[k]
		col.a=1.-smoothstep(.58,1.,t)
		var x:float=ui.size.x*.5+(k-1)*63.
		var y:float=ui.size.y*.73-19.*t
		ui.txt("+"+str(flash_value[k]),x,y,16,col,1)

