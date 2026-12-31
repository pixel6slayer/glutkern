extends Node3D
## Short-lived world light, not a screen overlay. The room and sprite copies
## share a location and pulse; shadow rigs don't cast onto their own pixels.
const ROOM := 1
const SPRITES := 2
const RIGS := 4
var bank55:=preload("res://visual55/light_bank.gd").new()
var world: SpotLight3D
var figures: SpotLight3D
var ttl := 0.0
var life := 0.0
var peak := 0.0
var held := false
var shadows := true
var mobile_render_trim:=false

func _ready() -> void:
	bank55.setup(self)
	world = make_light(ROOM,ROOM | RIGS)
	figures = make_light(SPRITES,ROOM)

func make_light(receiver: int, casters: int) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_cull_mask=receiver
	l.shadow_caster_mask=casters
	l.light_size=0.0
	l.light_energy=0.0
	l.light_volumetric_fog_energy=.18 if receiver==ROOM else 0.
	l.light_indirect_energy=0.0
	l.shadow_enabled=true
	l.shadow_blur=0.22
	l.shadow_bias=0.045
	l.shadow_normal_bias=0.16
	l.spot_attenuation=1.63
	l.spot_range=8.4
	l.spot_angle=58.0
	l.spot_angle_attenuation=1.0
	l.visible=false
	add_child(l)
	return l

func fire(camera: Camera3D, body: CharacterBody3D, gear: int, mod: bool,at:=Vector3.INF) -> void:
	var basis_now := camera.global_basis
	var start := camera.global_position
	var origin := at if at.is_finite() else start - basis_now.z*.58 + basis_now.x*.28 - basis_now.y*.23
	# Don't let the emitting point jump beyond nearby cover.
	var q := PhysicsRayQueryParameters3D.create(start,origin,1,[body.get_rid()])
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		origin = start.lerp(Vector3(hit["position"]),0.55)
	var tone := Color("#ffad62") if gear==0 else (Color("#b0e6ff") if mod else Color("#ffcb8c"))
	if gear==2:tone=Color("619dff")
	if gear==3:tone=Color("ff7326")
	var power := (34.0 if mod else 52.0) if gear==0 else (48.0 if mod else 33.0)
	var span := 0.12 if gear==0 or mod else 0.102
	pulse(origin,-basis_now.z,tone,power,span)

func pulse(origin: Vector3, direction: Vector3, tone: Color, power: float, span: float) -> void:
	if not origin.is_finite() or not direction.is_finite():return
	var dir := direction.normalized()
	if dir.is_zero_approx(): return
	var up := Vector3.RIGHT if absf(dir.dot(Vector3.UP))>.985 else Vector3.UP
	bank55.emit(origin,tone,power,span,shadows)
	global_position=origin
	look_at(origin+dir,up)
	for l in ([world] if mobile_render_trim else [world,figures]):
		l.light_color=tone
		l.light_energy=power
		l.shadow_enabled=shadows
		l.visible=true
	ttl=span
	life=span
	peak=power

func set_mobile_render_trim(enabled:bool)->void:
	mobile_render_trim=enabled
	figures.visible=world.visible and not enabled
	figures.shadow_enabled=shadows and not enabled

func set_shadow_state(enabled: bool, rig_comparison: bool=false) -> void:
	shadows=enabled
	world.shadow_enabled=enabled
	figures.shadow_enabled=enabled and not mobile_render_trim
	figures.shadow_caster_mask=ROOM | (RIGS if rig_comparison else 0)

func stop() -> void:
	bank55.clear()
	ttl=0.0
	world.visible=false
	figures.visible=false

func step(dt: float) -> void:
	if not held:bank55.tick(dt,shadows)
	if held or ttl<=0.0: return
	ttl=maxf(0.0,ttl-dt)
	if ttl<=0.0:
		world.visible=false
		figures.visible=false
		return
	var t := ttl/life
	var intensity := peak*(t*t*0.86+t*0.14)
	world.light_energy=intensity
	figures.light_energy=intensity
