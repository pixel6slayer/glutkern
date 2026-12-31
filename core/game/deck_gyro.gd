extends RefCounted
const Lex=preload("res://i18n/lex.gd")
## Experimental Linux-native Steam Deck IMU. The opt-in helper ingests only
## the Deck's physical motion sensor, independently of right-stick input.
const STALE_MSEC:=65
const RESUME_MSEC:=90
const NAME:="glutkern-deck-imu"
const GAIN:=[0.6,0.9,1.25,1.65,2.1]
const SETTINGS:="user://deck_gyro.cfg"
var enabled:=false
var gain_idx:=2
var invert_yaw:=false
var invert_pitch:=false
var helper:=""
var joy:=-1
var was_enabled:=false
var last_frame:=-1
var requested_at:=-1
var accepted_motion:=false
var was_allowed:=false
var pid:=-1
var udp:=PacketPeerUDP.new()
var token:=""
var state:=""
var via:=""
var seq:=-1
var seen_at:=-1000
var resume_at:=0
var omega:=Vector3.ZERO
var gravity:=Vector3.UP
var bias:=Vector3.ZERO
var calib_n:=0
var calib_sum:=Vector3.ZERO
var calib_started:=-1
var calibrated:=false

func setup()->void:
	if OS.get_name()!="Linux":return
	var next_to:=OS.get_executable_path().get_base_dir().path_join(NAME)
	if FileAccess.file_exists(next_to):helper=next_to
	var cf:=ConfigFile.new()
	if cf.load(SETTINGS)==OK:
		gain_idx=clampi(int(cf.get_value("gyro","gain",2)),0,GAIN.size()-1)
		invert_yaw=bool(cf.get_value("gyro","invert_yaw",false))
		invert_pitch=bool(cf.get_value("gyro","invert_pitch",false))

func prefs()->void:
	var cf:=ConfigFile.new()
	cf.set_value("gyro","gain",gain_idx)
	cf.set_value("gyro","invert_yaw",invert_yaw)
	cf.set_value("gyro","invert_pitch",invert_pitch)
	cf.save(SETTINGS)

func toggle()->void:
	if enabled:
		shutdown()
		return
	# Prefer motion exposed by the engine (SDL). Open the read-only
	# dedicated Deck sensor only if Steam has not exposed a usable IMU.
	enabled=true
	state="gyro.0"
	via=""
	seq=-1
	was_allowed=false
	recalibrate()
	for device in Input.get_connected_joypads():
		if not Input.has_joy_motion_sensors(device):continue
		if not Input.get_joy_name(device).to_lower().contains("steam") and Input.get_connected_joypads().size()>1:continue
		joy=device
		was_enabled=Input.is_joy_motion_sensors_enabled(joy)
		Input.set_joy_motion_sensors_enabled(joy,true)
		requested_at=Time.get_ticks_msec()
		return
	start_helper()

func disconnect_joy()->void:
	if joy>=0 and not was_enabled and joy in Input.get_connected_joypads():
		Input.set_joy_motion_sensors_enabled(joy,false)
	joy=-1
	accepted_motion=false

func start_helper()->void:
	disconnect_joy()
	recalibrate()
	if helper.is_empty():
		state="gyro.1"
		return
	if udp.bind(0,"127.0.0.1")!=OK:
		state="gyro.2"
		return
	token=Crypto.new().generate_random_bytes(16).hex_encode()
	pid=OS.create_process(helper,[str(udp.get_local_port()),token])
	if pid<0:
		udp.close()
		state="gyro.2"
		return
	state="gyro.0"
	via=""
	seq=-1

func shutdown()->void:
	disconnect_joy()
	last_frame=-1
	was_allowed=false
	if pid>0 and OS.is_process_running(pid):OS.kill(pid)
	pid=-1
	enabled=false
	udp.close()
	state=""
	via=""
	seen_at=-1000

func suspend()->void:
	# Drain previous frames even on platforms that resume with buffered input.
	if udp.is_bound():
		for i in mini(512,udp.get_available_packet_count()):udp.get_packet()
	seen_at=-1000
	omega=Vector3.ZERO
	resume_at=Time.get_ticks_msec()+RESUME_MSEC
	if not calibrated:
		calib_started=-1
		calib_sum=Vector3.ZERO
		calib_n=0

func recalibrate()->void:
	calibrated=false
	calib_started=-1
	calib_sum=Vector3.ZERO
	calib_n=0
	bias=Vector3.ZERO
	suspend()

func status_label()->String:
	if not enabled:return Lex.t(state) if not state.is_empty() else Lex.t("gyro.3")
	if not state.is_empty():return Lex.t(state)
	if Time.get_ticks_msec()-seen_at>STALE_MSEC:return Lex.t("gyro.4")
	if not calibrated:return Lex.t("gyro.5")
	return Lex.t("gyro.6")+via

func accept(msg:String,now:int)->bool:
	var parts:=msg.split(" ",false,10)
	if parts.size()<2 or parts[0]!=token:return false
	if parts[1] in ["MISSING","IMU_OFF","WAIT"] and parts.size()==2:
		if seen_at+STALE_MSEC<now:
			state={"MISSING":"gyro.7","IMU_OFF":"gyro.8","WAIT":"gyro.4"}[parts[1]]
			if calibrated:
				calibrated=false
				calib_started=-1
				calib_sum=Vector3.ZERO
				calib_n=0
		return false
	if parts.size()!=9 or parts[1] not in ["HID","EV"] or not parts[2].is_valid_int() or int(parts[2])<=seq:return false
	for i in range(3,9):
		if not parts[i].is_valid_float() or not is_finite(float(parts[i])):return false
	var w:=Vector3(float(parts[3]),float(parts[4]),float(parts[5]))
	var a:=Vector3(float(parts[6]),float(parts[7]),float(parts[8]))
	if w.length()>66. or a.length()>4.:return false
	seq=int(parts[2])
	record(w,a,parts[1],now)
	return true

func record(w:Vector3,a:Vector3,source:String,now:int)->void:
	var gap:=now-seen_at
	if via!=source or gap>350 and seen_at>=0:
		calibrated=false
		calib_started=-1
		calib_sum=Vector3.ZERO
		calib_n=0
		gravity=a.normalized() if a.length()>.72 else Vector3.UP
	omega=w
	if a.length()>.72 and a.length()<1.25:
		gravity=gravity.lerp(a.normalized(),.09).normalized()
	seen_at=now
	via=source
	state=""
	if not calibrated:
		if w.length()>.12 or a.length()<.72 or a.length()>1.25:
			calib_started=-1
			calib_sum=Vector3.ZERO
			calib_n=0
		else:
			if calib_started<0:calib_started=now
			calib_sum+=w
			calib_n+=1
			if calib_n>=24 and now-calib_started>=500:
				bias=calib_sum/float(calib_n)
				calibrated=true

func sample(dt:float,allow:bool)->Vector2:
	if not enabled:return Vector2.ZERO
	var now:=Time.get_ticks_msec()
	if (last_frame>=0 and now-last_frame>180) or (allow and not was_allowed):
		suspend()
	last_frame=now
	was_allowed=allow
	if joy>=0:
		if joy not in Input.get_connected_joypads():
			shutdown()
			state="gyro.9"
			return Vector2.ZERO
		var acc:=Input.get_joy_accelerometer(joy)/9.80665
		var rate:=Input.get_joy_gyroscope(joy)
		if acc.is_finite() and rate.is_finite() and acc.length()>.1 and acc.length()<4. and rate.length()<66.:
			# Some SDL backends report gravity rather than specific force.
			if absf(acc.y)>absf(acc.z):
				if acc.y<0.:acc=-acc
			elif acc.z<0.:acc=-acc
			accepted_motion=true
			record(rate,acc,"SDL",now)
			return angle_step(dt,allow,now)
		if (not accepted_motion and now-requested_at>1350) or (accepted_motion and seen_at>=0 and now-seen_at>1350):start_helper()
		return Vector2.ZERO
	if not udp.is_bound():return Vector2.ZERO
	if pid>0 and not OS.is_process_running(pid):
		shutdown()
		state="gyro.10"
		return Vector2.ZERO
	# Bound per-frame work; Linux queue is finite. Consume on paused frames
	# so opening menus or a finisher never adds delayed movement later.
	var count:=mini(512,udp.get_available_packet_count())
	if count>=80 or dt>.18:
		suspend()
		return Vector2.ZERO
	for _i in range(count):
		var raw:=udp.get_packet()
		if raw.size()<=256 and udp.get_packet_ip()=="127.0.0.1":
			accept(raw.get_string_from_ascii(),now)
	return angle_step(dt,allow,now)

func angle_step(dt:float,allow:bool,now:int)->Vector2:
	if not allow or not calibrated or now<resume_at or now-seen_at>STALE_MSEC:return Vector2.ZERO
	var w:=omega-bias
	# Project onto the device-relative vertical so aiming stays consistent
	# when the screen is tipped forward or back. Ignore roll about device X.
	var upright:=Vector2(gravity.y,gravity.z)
	upright=upright.normalized() if upright.length()>.25 else Vector2(1.,0.)
	var yaw:=w.y*upright.x+w.z*upright.y
	var pitch:=w.x
	var gain:float=GAIN[gain_idx]*clampf(dt,0.,.04)
	return Vector2(deadband(yaw)*(-1. if invert_yaw else 1.),
		deadband(pitch)*(-1. if invert_pitch else 1.))*gain

func deadband(v:float)->float:
	return signf(v)*maxf(0.,absf(v)-.015)
