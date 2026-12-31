extends "res://ui62/menu.gd"
signal confirmed(path:String)
func _ready()->void:
	var parent:=get_parent()
	dialog=FileDialog.new()
	dialog.title=L.t("menu.reader")
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog=OS.get_name()=="macOS"
	dialog.add_filter("*.wad, *.WAD","DOOM II")
	add_child(dialog)
	parent.pick=dialog
	bind_host(parent,true)
	dialog.file_selected.connect(check)
	get_window().files_dropped.connect(func(files:PackedStringArray):
		if not files.is_empty():check(files[0]))
func check(file:String)->void:
	mount_file(file)
func _input(e:InputEvent)->void:
	if route(e):get_viewport().set_input_as_handled()
