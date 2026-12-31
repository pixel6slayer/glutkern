extends Node
## Central translation dictionary. IDs never enter run data, map geometry or actor keys.
const PAIRS = preload("res://i18n/pairs.gd").DATA
const FILE := "user://glutkern-language.cfg"
const LOCALES := ["de", "en"]
const DEFAULT_LANGUAGE := "en"
static var language := DEFAULT_LANGUAGE
static var misses := {}
static var persisted := true

# Godot creates the non-native file picker and its popups from English msgids.
func _enter_tree() -> void:
	var picker:=Translation.new()
	picker.locale="de"
	for id:String in PAIRS:
		if id.begins_with("picker."):picker.add_message(PAIRS[id][1],PAIRS[id][0])
	TranslationServer.add_translation(picker)
	restore()

static func restore() -> void:
	var cfg := ConfigFile.new()
	var requested := DEFAULT_LANGUAGE
	if cfg.load(FILE) == OK:
		requested = str(cfg.get_value("ui", "language", DEFAULT_LANGUAGE))
	if OS.has_feature("web"):
		var ui = JavaScriptBridge.get_interface("GlutLanguage")
		if ui != null:
			if ui.explicit and str(ui.locale) in LOCALES: requested = str(ui.locale)
			elif requested in LOCALES and requested != str(ui.locale): ui.setLocale(requested)
	set_language(requested, false)

static func set_language(code:String, remember:=true) -> void:
	language = code if code in LOCALES else DEFAULT_LANGUAGE
	TranslationServer.set_locale(language)
	if not remember or code not in LOCALES: return
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "language", language)
	persisted = cfg.save(FILE) == OK
	if OS.has_feature("web"):
		var ui = JavaScriptBridge.get_interface("GlutLanguage")
		if ui != null: persisted = bool(ui.setLocale(language)) or persisted

static func cycle() -> void:
	set_language("en" if language == "de" else "de")

static func t(id:String) -> String:
	if not PAIRS.has(id):
		if not misses.has(id): push_error("Glutkern i18n: " + id)
		misses[id] = true
		return "[" + id + "]"
	return PAIRS[id][int(language == "en")]

## Use @id for labels that survive a language change. Dynamic widgets are refreshed
## by their owners. No translated text is used as input to the dictionary.
static func put(widget:Control, value:String) -> void:
	if value.begins_with("@"):
		var id := value.substr(1)
		widget.set_meta("ui_key", id)
		widget.set("text", t(id))
	else:
		widget.set("text", value)

static func refresh(node:Node) -> void:
	if node.has_meta("ui_key"): node.set("text", t(node.get_meta("ui_key")))
	if node.has_meta("tip_key"): node.set("tooltip_text", t(node.get_meta("tip_key")))
	for child in node.get_children(): refresh(child)
	if node is CanvasItem: node.queue_redraw()

static func decimal(value:String) -> String:
	return value.replace(".", ",") if language == "de" else value
