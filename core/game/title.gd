extends Control
## The existing host keeps its button signals for script clients. Presentation
## and navigation are shared with the lab on CanvasLayer 36.
var root:Node
func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	mouse_behavior_recursive=MOUSE_BEHAVIOR_DISABLED
	modulate=Color.TRANSPARENT
