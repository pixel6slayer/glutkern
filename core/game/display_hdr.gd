extends CanvasLayer
const Lex=preload("res://i18n/lex.gd")
## Experimental physical HDR presentation. Internal render precision is not used as
## a capability signal, and the original SDR grade remains the fallback.
const PROFILE_HDR := Environment.TONE_MAPPER_REINHARDT
# Keep detail well above paper white through the 3D pass. The existing
# world-only canvas pass finishes the display curve, before HUD layer 3.
const PROFILE_WHITE := 16.0
const STYLES := ["Natürlich","Intensiv","Extrem"]
# shadow floor multiplier, fraction of extra output range, highlight response
const CURVES := [Vector3(.91,.55,1.05),Vector3(.60,.82,1.75),Vector3(.32,1.,3.1)]
var preset := 2
var _peak := 1.0
var _wanted := false
var _diagnostics := false
var _active := false
var _original_hdr_2d := false
var _original_request := false
var _managed := false
var _last_status := ""
var last_sample:=""
var trace:=false
var _timer := 0.0
var _status: Label
var _near_white: ColorRect
var _highlights: ColorRect
var _profiles: Array[Dictionary] = []

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	trace=args.has("--output-report")
	var mac_lab := OS.get_name()=="macOS"
	_wanted = (args.has("--glut-hdr") or mac_lab) and not args.has("--glut-sdr")
	_diagnostics = OS.get_name() in ["macOS","Linux"] and not OS.has_feature("web")
	set_process(_diagnostics)
	if not _diagnostics:
		return
	layer = 99
	_original_hdr_2d = get_window().use_hdr_2d
	_original_request = get_window().hdr_output_requested
	if args.has("--hdr-meter") and DisplayServer.get_name() != "headless":
		_make_badge()
	if get_window().has_signal("output_max_linear_value_changed"):
		get_window().connect("output_max_linear_value_changed",_range_changed)
	_sync()

func _range_changed(_value:Variant=null)->void:
	_sync.call_deferred()

func set_preset(index:int)->void:
	preset=clampi(index,0,STYLES.size()-1)
	if _active:_set_grade(true,true)

func set_hdr_requested(on: bool) -> void:
	if not _diagnostics:
		return
	_wanted = on
	_sync()

func _can_present() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility" and DisplayServer.has_feature(DisplayServer.FEATURE_HDR_OUTPUT)

func _sync() -> void:
	var w := get_window()
	var id:=w.get_window_id()
	var capable:=_can_present()
	var available:=capable and DisplayServer.window_is_hdr_output_supported(id)
	# Support may arrive asynchronously on Wayland. Request once per
	# supported interval, then wait for actual presentation before grading.
	if _wanted and available:
		if not _managed or not w.hdr_output_requested:
			w.hdr_output_requested=true
			_managed=true
	elif _managed:
		w.hdr_output_requested=_original_request
		_managed=false
	var enabled:=_managed and DisplayServer.window_is_hdr_output_enabled(id)
	var max_linear:=w.get_output_max_linear_value() if enabled else 1.0
	if not is_finite(max_linear):max_linear=1.0
	var active:=enabled and max_linear>1.001
	if trace:emit_report()
	var linear_canvas:=_original_hdr_2d or active
	if w.use_hdr_2d!=linear_canvas:w.use_hdr_2d=linear_canvas
	var changed:=not is_equal_approx(_peak,max_linear)
	_peak=max_linear
	_set_grade(active,changed)
	var status:=_status_text(active,_wanted,DisplayServer.get_name(),max_linear)
	if enabled and not active:status=Lex.t("hdr.status.00")
	elif _managed and not enabled:status=Lex.t("hdr.status.01")+DisplayServer.get_name()
	elif _wanted and OS.get_name()=="Linux" and DisplayServer.get_name()=="X11":
		status=Lex.t("hdr.status.02")
	if status != _last_status:
		_last_status = status
		print("GLUTKERN ", status)
		if _status != null:
			_status.text = status
	if _highlights != null:
		# Reference and highlight chips are UI, not part of the 3D grade; values
		# here use Godot Color's nonlinear representation of EDR scene values.
		var linear := minf(2.5, maxf(1.0, max_linear))
		_highlights.color = Color(linear, linear, linear).linear_to_srgb()

static func _status_text(active: bool, wanted: bool, backend: String, max_linear: float) -> String:
	if active:
		return Lex.decimal(Lex.t("hdr.status.03") % [backend, max_linear])
	return (Lex.t("hdr.status.04") if wanted else Lex.t("hdr.status.05")) + " · " + backend

func track_environment(environment: Environment, grade:ShaderMaterial=null) -> void:
	if not _diagnostics:
		return
	for i in range(_profiles.size()-1,-1,-1):
		var last:Variant=_profiles[i].env.get_ref()
		if last==environment:return
		if last==null:_profiles.remove_at(i)
	_profiles.append({"env": weakref(environment), "grade":weakref(grade) if grade!=null else null, "mode": environment.tonemap_mode, "white": environment.tonemap_white})
	if _active:
		_apply_profile(environment, _profiles.back(), true)

func _set_grade(active: bool,force:=false) -> void:
	if active == _active and not force:
		return
	_active = active
	for i in range(_profiles.size() - 1, -1, -1):
		var profile := _profiles[i]
		var environment: Environment = profile.env.get_ref()
		if environment == null:
			_profiles.remove_at(i)
		else:
			_apply_profile(environment, profile, active)

func _apply_profile(environment: Environment, profile: Dictionary, active: bool) -> void:
	if active!=_active:return
	var mode:int=PROFILE_HDR if active else profile.mode
	var white:float=PROFILE_WHITE if active else profile.white
	if environment.tonemap_mode!=mode:environment.tonemap_mode=mode
	if environment.tonemap_white!=white:environment.tonemap_white=white
	if profile.grade!=null:
		var grade:ShaderMaterial=profile.grade.get_ref()
		if grade!=null:
			grade.set_shader_parameter("hdr_peak",_peak if active else 1.0)
			grade.set_shader_parameter("hdr_curve",CURVES[preset])

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= .25:
		_timer = 0.0
		_sync()

func _make_badge() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(.035, .049, .066, .92)
	bg.content_margin_left = 8
	bg.content_margin_right = 8
	bg.content_margin_top = 4
	bg.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", bg)
	add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	_status = Label.new()
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.add_theme_font_size_override("font_size", 15)
	row.add_child(_status)
	_near_white = ColorRect.new()
	_near_white.color = Color.WHITE
	_near_white.custom_minimum_size = Vector2(15, 15)
	_near_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_near_white)
	_highlights = ColorRect.new()
	_highlights.color = Color.WHITE
	_highlights.custom_minimum_size = Vector2(15, 15)
	_highlights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_highlights)

# Only the compositor/window handshake establishes capability. The physical
# panel and tone mapping outside the game must be verified independently.
func output_report()->Dictionary:
	var w:=get_window()
	var id:=w.get_window_id()
	var feature:=DisplayServer.has_feature(DisplayServer.FEATURE_HDR_OUTPUT)
	var supported:=feature and DisplayServer.window_is_hdr_output_supported(id)
	var actual:=feature and DisplayServer.window_is_hdr_output_enabled(id)
	return {"backend":DisplayServer.get_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"driver":RenderingServer.get_current_rendering_driver_name(),"feature":feature,
		"supported":supported,"requested":w.hdr_output_requested,"preference":_wanted,"enabled":actual,
		"headroom":w.get_output_max_linear_value() if actual else 1.,
		"white_nits":DisplayServer.window_get_hdr_output_current_reference_luminance(id) if actual else 0.,
		"max_nits":DisplayServer.window_get_hdr_output_current_max_luminance(id) if actual else 0.,
		"graded":_active,"style":STYLES[preset],"size":str(w.size),"scale":w.scaling_3d_scale,
		"screen":w.current_screen,"version":Engine.get_version_info().string}
func emit_report()->void:
	var line:=JSON.stringify(output_report())
	if line!=last_sample:
		print("GLUTKERN_OUTPUT ",line)
		last_sample=line
