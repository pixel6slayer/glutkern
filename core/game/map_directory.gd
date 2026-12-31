extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## One screen per biome. Reuse the same 23 controls so the GUI focus path
## stays valid on controller, mouse and touch when changing districts.
const Index=preload("res://itinerary.gd")
var h:Node
var shade:ColorRect
var zone:=-1
var last_slot:=0
var tabs:Array[Button]=[]
var families:Array[Label]=[]
var maps:Array[Button]=[]
var footer:Array[Button]=[]
var grid:Array=[]
var amber:=Color("ffb664")
var ice:=Color("9dd0d9")

func row(col:Control,height:int)->HBoxContainer:
	var line:=HBoxContainer.new()
	line.add_theme_constant_override("separation",8)
	line.custom_minimum_size.y=height
	col.add_child(line)
	return line

func text(parent:Control,value:String,size:int,ink:Color)->Label:
	var label:Label=h.label(value,size,ink)
	label.add_theme_font_override("font",h.FACE)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical=Control.SIZE_FILL
	parent.add_child(label)
	return label

func button(parent:Control,value:String,tint:String)->Button:
	var b:Button=h.make_button(value,Color(tint))
	parent.add_child(b)
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_stylebox_override("focus",h.skin(Color.TRANSPARENT,Color("ffe499"),1))
	b.get_theme_stylebox("focus").set_border_width_all(3)
	return b

func install(host:Node)->void:
	h=host
	shade=ColorRect.new()
	shade.color=Color("050910fc")
	h.title.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	var center:=CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	panel.add_theme_stylebox_override("panel",h.skin(Color("0b161f"),Color("875238"),20))
	var col:=VBoxContainer.new()
	col.custom_minimum_size.x=1120
	col.add_theme_constant_override("separation",8)
	panel.add_child(col)
	var heading:=row(col,46)
	text(heading,"@menu.levels",31,amber).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text(heading,"@map.full",17,ice)
	var bar:=row(col,52)
	for i in Index.Atlas.CATALOG.size():
		var tab:=button(bar,"@region."+str(i),"1b2e3c")
		tab.pressed.connect(show_zone.bind(i))
		tabs.append(tab)
	grid.append(tabs)
	col.add_child(HSeparator.new())
	for i in 7:
		var line:=row(col,51)
		var family:=text(line,"",18,ice)
		family.custom_minimum_size.x=212
		families.append(family)
		var controls:Array=[]
		for j in 3:
			var b:=button(line,"","152633" if i%2==0 else "10202c")
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(launch.bind(3*i+j))
			maps.append(b)
			controls.append(b)
		grid.append(controls)
	col.add_child(HSeparator.new())
	var bosses:=row(col,54)
	for k in [21,22]:
		var b:=button(bosses,"","51251d" if k==22 else "3e2e1f")
		b.pressed.connect(launch.bind(k))
		maps.append(b)
	grid.append([maps[21],maps[22]])
	var foot:=row(col,50)
	footer.append(button(foot,"@menu.back","24303b"))
	footer.append(button(foot,"@map.lab","24303b"))
	footer[0].pressed.connect(close)
	footer[1].pressed.connect(laboratory)
	grid.append(footer)
	for y in grid.size():
		var line:Array=grid[y]
		for x in line.size():
			var b:Button=line[x]
			b.focus_neighbor_left=b.get_path_to(line[maxi(0,x-1)])
			b.focus_neighbor_right=b.get_path_to(line[mini(line.size()-1,x+1)])
			b.focus_neighbor_top=neighbor(b,maxi(0,y-1),x,line.size())
			b.focus_neighbor_bottom=neighbor(b,mini(y+1,grid.size()-1),x,line.size())

func neighbor(b:Button,y:int,x:int,total:int)->NodePath:
	var target:Array=grid[y]
	return b.get_path_to(target[roundi(float(x)*(target.size()-1)/(total-1))])

func opened()->bool:return is_instance_valid(shade) and shade.visible

func show_zone(id:int)->void:
	zone=id
	for j in tabs.size():
		var style:StyleBoxFlat=h.skin(Color("70331f") if j==id else Color("1b2e3c"),amber if j==id else Color("3d5060"),9)
		tabs[j].add_theme_stylebox_override("normal",style)
	for k in 7:families[k].text=Lex.t("family.%d.%d"%[zone,k]).to_upper().replace("ß","SS")
	for n in maps.size():
		var code:=zone*100+n
		maps[n].text=Index.tag(code)+"   /   "+Index.title(code)

func open()->void:
	if h.endless.enabled or not h.inspect_open or h.stage_switching:return
	h.start_confirm=false
	if zone<0:zone=h.fixed.zone if h.fixed.active else 0
	show_zone(zone)
	h.menu.hide()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.hide()
	shade.show()
	maps[last_slot].grab_focus()

func close()->void:
	shade.hide()
	h.menu.show()
	if is_instance_valid(h.hardware.panel):h.hardware.panel.show()
	h.update_labels()
	h.mission_btn.grab_focus()

func launch(slot:int)->void:
	if not opened():return
	last_slot=slot
	var code:=zone*100+slot
	close()
	h.practice_layout(code)

func laboratory()->void:
	if not opened():return
	close()
	h.practice_map(h.NAMES.size())
