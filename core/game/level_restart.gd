extends RefCounted
## An explicit rollback to entry is separate from death retries and from
## generating the next encounter. No persistent run data in endless mode.
var h:Node
var entry:Dictionary={}
var pending:Dictionary={}
var restoring:=false
var button:Button
var shade:ColorRect
var cancel:Button
var confirm:Button
var subtitle:Label

func capture(world:Node)->void:
	h=world
	if restoring:return
	var c:Node=h.fight
	entry={"layout":h.map_layout(),"coins":h.endless.coins,"stage":h.stage_id,"data":h.checkpoint.duplicate(true),"ids":h.story.ids.duplicate(),
		"badges":h.badges,"legacy":c.arsenal.legacy.duplicate(),"ice":c.ice_selected,
		"bonus":h.endless.bonus if h.endless.enabled else ""}
	if not pending.is_empty() and pending.stage==h.stage_id and not h.practice and not h.endless.enabled:
		for key in ["ids","legacy","ice"]:entry[key]=pending[key]
	pending={}

func read(world:Node,cfg:ConfigFile)->void:
	var stage:int=clampi(int(cfg.get_value("run","map",0)),0,world.NAMES.size()-1)
	# The 3.1 file already holds the entry inventory, but campaign pickups
	# were persisted immediately. For legacy profiles derive entry IDs from
	# the map of origin. Keep the normal continue state completely intact.
	var ids:Array=world.story.ids.duplicate()
	if world.story.enabled and not world.fixed.active:
		for key in world.story.PLAN[stage]:ids.erase(key)
	var saved:Variant=cfg.get_value("run","entry",{})
	pending={"stage":stage,"ids":ids,"legacy":[false,false],"ice":false}
	if saved is Dictionary and saved.get("stage",-1)==stage and saved.get("layout",-1)==world.map_layout():
		if saved.get("ids") is Array:
			pending.ids=ids.filter(func(k):return k in saved.ids)
		if saved.get("legacy") is Array and saved.legacy.size()==2:
			pending.legacy=[bool(saved.legacy[0]),bool(saved.legacy[1])]
		pending.ice=bool(saved.get("ice",false))

func save(cfg:ConfigFile)->void:
	var start:Dictionary=h.held_state.entry if h.practice else entry
	if start.is_empty():return
	cfg.set_value("run","entry",{"layout":start.layout,"stage":start.stage,"ids":start.ids,"legacy":start.legacy,"ice":start.ice})

func allowed()->bool:
	return is_instance_valid(h) and h.playing and not h.victory and not h.lab.active and not h.stage_switching and not restoring and not entry.is_empty() and entry.stage==h.stage_id and entry.layout==h.map_layout() and not (h.endless.enabled and (h.endless.choosing or h.endless.busy or h.endless.dead or h.fight.ended<0))

func ask()->void:
	if not h.inspect_open or not allowed():return
	h.start_confirm=false
	h.endless.switch_guard=-1
	subtitle.text=h.fixed.caption(h.practice) if h.fixed.active else h.endless.region()+("   /   "+h.endless.label() if h.endless.enabled else "")
	if h.rail46.active:subtitle.text=h.rail46.caption()
	if h.second.active:subtitle.text=h.second.label()
	h.menu.hide()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.hide()
	shade.show()
	cancel.grab_focus()

func dismiss()->void:
	shade.hide()
	h.menu.show()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.show()
	h.update_labels()
	if button.is_visible_in_tree():button.grab_focus()

func apply()->void:
	if not shade.visible or not h.inspect_open or not allowed():return
	restoring=true
	shade.hide()
	h.menu.show()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.show()
	h.checkpoint=entry.data.duplicate(true)
	if h.endless.enabled:
		h.endless.coins=entry.coins
		h.story.ids.assign(entry.ids) # trusted in-memory run, keep acquisition order
	else:h.story.restore({"ids":entry.ids})
	h.badges=entry.badges
	h.fight.arsenal.legacy.assign(entry.legacy)
	h.fight.ice_selected=entry.ice
	h.pad_look_filtered=Vector2.ZERO
	h.change_stage(entry.stage)
	if h.endless.enabled:
		h.endless.bonus=entry.bonus
		h.endless.apply_entry(entry.stage)
	restoring=false
	h.save_run()
	h.set_menu(false)

func install(world:Node,parent:Control)->void:
	h=world
	button=h.make_button("@restart.button",Color("4b2c21"))
	parent.add_child(button)
	button.pressed.connect(ask)
	button.hide()
	shade=ColorRect.new()
	shade.color=Color("050910dc")
	h.title.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",h.skin(Color("111c24"),Color("e79347"),28))
	center.add_child(panel)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",14)
	panel.add_child(col)
	subtitle=line(col,"",19,Color("ffb363"))
	line(col,"@restart.ask",34,Color("fff0d3"))
	line(col,"@restart.warn",19,Color("cedce4"))
	var row:=HBoxContainer.new()
	col.add_child(row)
	row.add_theme_constant_override("separation",12)
	cancel=h.make_button("@restart.cancel",Color("23394a"))
	confirm=h.make_button("@restart.confirm",Color("a73821"))
	row.add_child(cancel)
	row.add_child(confirm)
	cancel.custom_minimum_size.y=76 if h.touch_enabled else 54
	confirm.custom_minimum_size.y=cancel.custom_minimum_size.y
	cancel.pressed.connect(dismiss)
	confirm.pressed.connect(apply)
	shade.hide()

func line(col:Control,value:String,sz:int,tint:Color)->Label:
	var label:Label=h.label(value,sz,tint)
	label.add_theme_font_override("font",h.FACE)
	col.add_child(label)
	return label
