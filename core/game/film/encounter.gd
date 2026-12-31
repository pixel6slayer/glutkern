extends "res://combat.gd"
## Only the initial roster, pickups and destination belong to this set.
## Damage, movement, monster AI, inventory and weapons are the game systems.
var staged:=true
var held_primary:=false
var held_secondary:=false
func gate_held_controls()->void:
	held_primary=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or h.pad_axis(JOY_AXIS_TRIGGER_RIGHT)>.31
	held_secondary=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or h.pad_axis(JOY_AXIS_TRIGGER_LEFT)>.31

func read_triggers(lmb:bool,rmb:bool,rt:float,lt:float)->int:
	if not lmb and rt<=.31:held_primary=false
	if not rmb and lt<=.31:held_secondary=false
	return super.read_triggers(lmb and not held_primary,rmb and not held_secondary,0. if held_primary else rt,0. if held_secondary else lt)

func spawn(i:int,n_wave:int,ally:String="",at:Vector3=Vector3.INF)->void:
	if not staged or not ally.is_empty():
		super.spawn(i,n_wave,ally,at)
		return
	var cast:Array=h.script_data.get("combatants",[])
	if i>=cast.size():
		h.enemies[i].alive=false
		h.enemies[i].remains=false
		h.enemies[i].node.hide()
		return
	var a:Dictionary=cast[i]
	super.spawn(i,1,a.type,h.vec(a.p))
	h.arch.names[a.id]=h.enemies[i].node

func spawn_supply()->void:
	for item in h.script_data.get("pickups",[]):
		drop(h.vec(item[0]),item[1],item[2])

func open_exit()->void:
	# Leave the host campaign entirely out of the lab's completion path.
	if h.door_open:return
	h.door_open=true
	beep("arrive")
	say(Lex.t("film.encounter.00"),1.)
