extends RefCounted
## Spotlights retain their independently masked shadows. Local flashes
## overlap in world space, even after the next muzzle has changed direction.
const CAP=[12,5,2,2]
var entries:Array[Dictionary]=[]
var room:Node
var subject:=Color.BLACK
var active:=0

func setup(parent:Node3D)->void:
	room=parent.get_parent()
	if not room or not ("eye" in room) or not ("hardware" in room):room=null
	for i in CAP[0]:
		var light:=OmniLight3D.new()
		light.name="Afterglow"+str(i)
		light.visible=false
		light.light_cull_mask=1
		light.shadow_caster_mask=5
		light.light_indirect_energy=0.
		light.light_volumetric_fog_energy=.37
		light.omni_attenuation=1.61
		light.shadow_bias=.046
		light.shadow_normal_bias=.17
		light.shadow_blur=.35
		parent.add_child(light)
		light.top_level=true
		entries.append({"lamp":light,"time":0.,"length":0.,"power":0.,"tint":Color.BLACK,"reach2":1.})

func level()->int:
	if room.web_mobile_render_trim or room.compact_ui:return 3
	return room.hardware.index

func emit(at:Vector3,tint:Color,power:float,span:float,shadows:bool)->void:
	if not room or not at.is_finite() or not room.eye:return
	var profile:=level()
	var dist:=at.distance_squared_to(room.eye.global_position)
	if dist>1296. or (profile>=2 and dist>256.):return
	if dist>121. and room.eye.is_position_behind(at):return
	var n:int=CAP[profile]
	var major:=power>=18. and profile<2
	var pick:=0
	if not major:
		var min_cost:=INF
		for i in range(1 if profile<2 else 0,n):
			var other:=entries[i]
			if other.time>0. and other.lamp.global_position.distance_squared_to(at)<.25:
				pick=i
				break
			var cost:float=other.time*other.power
			if cost<min_cost:
				min_cost=cost
				pick=i
	var item:=entries[pick]
	var l:OmniLight3D=item.lamp
	# Only the strongest channel can request a dynamic shadow map.
	var rich:=profile==0
	item.power=clampf(power*(.435 if rich else .34),1.35,19. if rich else 16.)
	item.time=clampf(span*(1.87 if rich else 1.52),.085,.45 if rich else .38)
	item.length=item.time
	item.tint=tint
	l.light_energy=item.power
	l.light_color=tint
	l.light_volumetric_fog_energy=.58 if rich else .37
	l.omni_range=clampf(2.6+power*.094,2.9,8.7)*(1.13 if rich else 1.)
	item.reach2=l.omni_range*l.omni_range
	l.global_position=at
	l.shadow_enabled=major and shadows and dist<225. and (profile==0 or power>=25.) and not room.web_build
	l.visible=true
	active=maxi(active,n)

func sample(at:Vector3)->Color:
	var tone:=Color(0.,0.,0.,0.)
	for i in active:
		var row:=entries[i]
		if row.time<=0.:continue
		var l:OmniLight3D=row.lamp
		var weight:float=1.-l.global_position.distance_squared_to(at)/row.reach2
		if weight<=0.:continue
		# Figure shaders are unshaded to preserve their palette. Reject spill
		# through walls from the primary shadow caster, including around corners.
		if i==0 and l.shadow_enabled and at.distance_squared_to(l.global_position)>.08:
			if not room.footing.ray(l.global_position,at).is_empty():continue
		tone+=row.tint*(weight*weight*l.light_energy*.073)
	return Color(minf(.83,tone.r),minf(.76,tone.g),minf(.87,tone.b),0.)

func tick(dt:float,shadows:bool)->void:
	if active==0:return
	var n:int=CAP[level()]
	var any:=false
	for i in active:
		var row:=entries[i]
		if row.time<=0.:continue
		var lamp:OmniLight3D=row.lamp
		row.time=maxf(0.,row.time-dt) if i<n else 0.
		if row.time<=0.:
			lamp.visible=false
			lamp.shadow_enabled=false
			continue
		any=true
		if not shadows:lamp.shadow_enabled=false
		var left:float=row.time/row.length
		lamp.light_energy=row.power*left*left*(.72+.28*left)
	if not any:active=0

func clear()->void:
	for row in entries:
		row.time=0.
		row.lamp.visible=false
		row.lamp.shadow_enabled=false
	active=0
