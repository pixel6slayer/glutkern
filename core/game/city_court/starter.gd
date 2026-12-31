extends "res://combat60/training.gd"
## Training normally grants the entire weapon workbench. Use the starting
## inventory of an unupgraded run, plus exactly one optional shield.
func configure(host:Node,recipe:Dictionary)->void:
	super(host,recipe)
	ids.clear()
	if cfg.saw:ids.append("s0")
func has_punch()->bool:return false
