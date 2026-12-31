extends Label
## Measured intervals between real rendered frames. Unaffected by Engine.time_scale.
var last:=0
var peak:=0
var count:=0
var total:=0
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_theme_color_override("font_color",Color("ffdc93"))
	add_theme_color_override("font_outline_color",Color("080b10"))
	add_theme_constant_override("outline_size",5)
	add_theme_font_size_override("font_size",16)
	position=Vector2(22,77)
	visibility_changed.connect(reset)
	reset()
func reset():
	last=0
	peak=0
	count=0
	total=0
	set_process(visible)
func _process(_dt):
	var t:=Time.get_ticks_usec()
	var interval:=t-last
	last=t
	if interval>1000000 or interval<=0:return
	peak=maxi(interval,peak)
	count+=1
	total+=interval
	if total>350000:
		text="%d FPS   %.1f ms   ↑ %.1f ms"%[roundi(1000000.*count/total),.001*total/count,.001*peak]
		peak=0
		count=0
		total=0
