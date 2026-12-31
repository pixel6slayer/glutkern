extends RefCounted
## Presentation only. Stable equipped id, independent of L2, scope, wind-up,
## cooldown, shield and trigger. Empty means bare. No snapshot or save state.
## The caller supplies the name of its primary attachment: an empty A9 key
## can mean *either* that attachment *or* a gun without any attachments.
static func equipped(modules:RefCounted,slot:int,primary:StringName)->StringName:
	if modules==null:return &""
	var choice:String=modules.key(slot)
	if modules.options.has(slot) and choice in modules.options[slot]:
		return primary if choice.is_empty() else StringName(choice)
	# A3 courses can defer the options table until the first marker.
	# Follow the same primary availability as combat before that point.
	if slot==1 and modules.in_course and choice.is_empty() and not modules.options.has(slot):
		var fight:Node=modules.c
		if is_instance_valid(fight) and fight.slot_unlocked(slot) and (not fight.h.story.on() or fight.h.story.mod(slot)):
			return primary
	return &""
