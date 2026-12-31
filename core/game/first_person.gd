extends Node3D
## Shared by the 6.2 hangar and the opt-in physics test. No mode or save state.
var air_jump:=true
var floor_grace:=.14
var footing:=preload("res://footing.gd").new()
const WALK_SPEED := 6.35
const SLOW_SPEED := 2.8
var player: CharacterBody3D
var eye: Camera3D

func setup_first_person(start:Vector3,far_plane:float) -> void:
	player=CharacterBody3D.new()
	player.floor_snap_length=0.25
	player.floor_max_angle=deg_to_rad(52.0)
	player.position=start
	add_child(player)
	var capsule:=CapsuleShape3D.new()
	capsule.height=1.69
	capsule.radius=0.29
	var shape:=CollisionShape3D.new()
	shape.position.y=0.87
	shape.shape=capsule
	player.add_child(shape)
	footing.setup(player,shape)
	eye=Camera3D.new()
	eye.position.y=1.61
	eye.fov=75.0
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.near=0.045
	eye.far=far_plane
	player.add_child(eye)
	eye.current=true

func walk_first_person(dt:float,d:Vector3,speed:float,accel:float,jump_pressed:bool)->void:
	player.velocity.x=move_toward(player.velocity.x,d.x*speed,dt*accel)
	player.velocity.z=move_toward(player.velocity.z,d.z*speed,dt*accel)
	if player.is_on_floor():
		air_jump=true
		floor_grace=.105
	else:floor_grace=maxf(floor_grace-dt,0.)
	if jump_pressed and (floor_grace>0. or air_jump):
		if floor_grace<=0.:air_jump=false
		floor_grace=0.
		player.velocity.y=5.45
	else:
		player.velocity.y=maxf(player.velocity.y-13.0*dt,-17.5)
	footing.remember()
	footing.move(dt)
