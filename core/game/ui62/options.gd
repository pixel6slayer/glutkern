extends RefCounted
const L=preload("res://i18n/lex.gd")
const PREF="user://glutkern62-ui.cfg"
var v:RefCounted
var h:Node
var a:RefCounted
func line(id:String,title:String,value:String,info:String,locked:=false,arg:=0)->Dictionary:
	return v.add(id,title,value,info,"settings",true,locked,arg)
static func master(amount:int)->void:
	AudioServer.set_bus_volume_linear(0,amount*.01)
static func restore()->int:
	var conf:=ConfigFile.new()
	var volume:=100
	if conf.load(PREF)==OK:volume=clampi(int(conf.get_value("audio","volume",100)),0,100)
	master(volume)
	return volume
func populate(view:RefCounted)->void:
	v=view
	h=v.h
	a=h.hardware
	v.title=L.t("menu.settings")
	v.tabs=[L.t("ui62.game"),L.t("ui62.graphics"),"HDR",L.t("ui62.audio"),L.t("ui62.controls"),L.t("ui62.language")]
	v.heading=L.t("ui62.changes_take_effect_immediately")
	var hd:Node=a.hdr_driver
	match v.p.tab:
		0:
			line("level",v.l("level"),h.diff_button.text,L.t("ui62.endless_uses_a_fixed_difficulty") if h.endless.enabled else L.t("ui62.adjusts_the_difficulty_of_the"),h.endless.enabled)
			if not h.compact_ui:line("screen",L.t("ui62.fullscreen"),v.yes(DisplayServer.window_get_mode()>=DisplayServer.WINDOW_MODE_FULLSCREEN),L.t("ui62.switch_between_windowed_and_fullscreen"))
			if is_instance_valid(h.god_button) and not h.endless.enabled:line("god",v.l("god"),v.yes(h.god_mode),L.t("ui62.prevents_death_in_the_current"))
			v.add("info",L.t("ui62.progress"),v.mode_name(v.current()),v.where(),"save")
		1,2:
			if not is_instance_valid(hd):
				v.add("info",L.t("ui62.device_profile"),L.t("settings.na"),L.t("ui62.this_renderer_handles_output_automatically"),"settings",false,true)
			elif v.p.tab==1:
				line("quality",L.t("ui62.quality_preset"),L.t("graphics.quality."+str(a.index)),L.t("ui62.sets_resolution_lighting_and_effect")).status=a.target.text
				line("cap",L.t("ui62.frame_rate"),L.t("settings.system") if a.cap==0 else "%d FPS"%a.CAPS[a.cap],L.t("ui62.limits_frames_per_second_system"))
				line("width",L.t("ui62.3d_resolution"),L.t("graphics.profil") if a.width==0 else str(a.width)+" px",L.t("ui62.left_and_right_cycle_widths")).status=a.target.text
				var help:=[L.t("ui62.larger_shadow_atlases_give_finer"),L.t("ui62.ssr_reflects_visible_scenery_on"),L.t("ui62.sets_the_number_of_local"),L.t("ui62.adds_illuminated_fog_and_shafts"),L.t("ui62.smooths_jagged_edges_higher_msaa")]
				for i in a.KEYS.size():
					var off:bool=a.rows[i].disabled
					line("graphic",L.t("graphics.label."+str(i)),L.t("settings.na") if off else a.choice_name(a.NAMES[i][a.choices[i]]),help[i]+("   /   Forward+" if off else ""),off,i)
				line("meter",L.t("ui62.frame_times"),v.yes(a.meter),L.t("ui62.displays_frame_times_during_gameplay"))
				v.add("reset",L.t("settings.reset"),"",L.t("ui62.restore_device_defaults_for_graphics"),"retry")
			else:
				v.heading=hd._last_status
				line("hdr","HDR",L.t("ui62.auto") if hd._wanted else v.l("off"),L.t("ui62.requests_hdr_on_compatible_systems")).status=a.status.text
				line("presetHDR",L.t("ui62.hdr_preset"),L.t("hdr.style."+str(hd.preset)),L.t("ui62.natural_softens_highlights_vivid_and")).status=a.status.text
		3:
			line("volume",L.t("ui62.master_volume"),str(v.p.volume)+" %",L.t("ui62.controls_effects_and_music_together"))
			line("music",L.t("ui62.music"),v.l("off"),"7.1 TEST · SFX")
		4:
			line("sens",L.t("ui62.look_sensitivity"),"%d %%"%roundi(h.aim_sens*100),L.t("ui62.adjusts_mouse_stick_and_touch"))
			if a.deck:
				line("gyro","Gyro",h.deck_gyro.status_label(),L.t("ui62.use_motion_controls_to_aim"))
				line("gain",L.t("ui62.gyro_sensitivity"),h.deck_gyro_gain.text,L.t("ui62.scales_motion_input"))
				line("axes",L.t("ui62.gyro_axes"),h.deck_gyro_axes.text,L.t("ui62.invert_horizontal_or_vertical_gyro"))
				v.add("cal",L.t("menu.cal"),"",L.t("menu.calibrate"),"target")
			var item:Dictionary=v.add("info","Controller",h.pad59.left+" / "+h.pad59.right,L.t("ui62.d_pad_down_opens_inventory"),"case")
			for i in range(9,13):item.details.append(["%02d"%(i-8),h.pad59.help("title.%02d"%i),true,""])
			item=v.add("info",L.t("ui62.mouse_keyboard"),"K   /   ESC",L.t("ui62.k_opens_inventory_esc_pauses"),"case")
			for i in [13,14,15,16,19]:item.details.append(["",h.pad59.help("title."+str(i)),true,""])
			v.add("info","Touch","",L.t("ui62.tap_a_row_use_and"),"case")
		5:line("lang",L.t("ui62.language"),"Deutsch" if L.language=="de" else "English",L.t("ui62.changes_the_language_immediately_and"))
func change(view:Control,item:Dictionary,by:int)->void:
	h=view.h
	a=h.hardware
	var hd:Node=a.hdr_driver
	var step:=signi(by)
	match item.id:
		"quality":a.index=posmod(a.index+step,3)
		"width":a.width=a.WIDTHS[posmod(a.WIDTHS.find(a.width)+step,a.WIDTHS.size())]
		"cap":a.cap=posmod(a.cap+step,4)
		"graphic":a.choices[item.arg]=posmod(a.choices[item.arg]+step,a.NAMES[item.arg].size())
		"hdr":
			hd.set_hdr_requested(not hd._wanted)
			a.conf.set_value("video","hdr",hd._wanted)
		"presetHDR":
			hd.set_preset(posmod(hd.preset+step,3))
			a.conf.set_value("video","hdr_style",hd.preset)
		"meter":a.meter=not a.meter
		"reset":a.reset_defaults()
		"cal":h.deck_gyro.recalibrate()
		"gyro":h.deck_gyro.toggle()
		"axes":h.deck_gyro_axes.pressed.emit()
		"gain":
			h.deck_gyro.gain_idx=posmod(h.deck_gyro.gain_idx+step,h.deck_gyro.GAIN.size())
			h.deck_gyro.prefs()
		"level":
			h.difficulty=posmod(h.difficulty+step,3)
			if h.second.active:h.second.write()
			else:h.save_run()
		"music":
			if step<0:h.fight.score.level=posmod(h.fight.score.level-50,125)
			h.fight.score.next_volume()
			h.save_run()
		"volume":
			view.volume=clampi(view.volume+step*5,0,100)
			master(view.volume)
			var cfg:=ConfigFile.new()
			cfg.set_value("audio","volume",view.volume)
			if cfg.save(PREF)!=OK:view.notify(L.t("menu.save_error"))
		"sens":
			h.aim_sens=clampf(h.aim_sens+step*.25,.5,1.75)
			h.save_run()
		"god":h.set_god_mode(not h.god_mode)
		"screen":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()>=DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:return
	if item.id in ["quality","width","cap","graphic","hdr","presetHDR","meter"]:a.commit()
	h.update_deck_gyro_labels()
	h.update_labels()
