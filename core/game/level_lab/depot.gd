extends "res://combat60/arena.gd"
## Inferno City • Hall 07. All coordinates in Hangar world units, Y up.
## No sector exit, map registration, custom AI or progression callbacks.
const WEST:=Vector3(-8,4,-3)
const EAST:=Vector3(8,4,-3)
const EXIT:=Vector3(0,0,-22)
const SIGN:=Vector3(0,5.7,-24.68)
const BAR:=Vector3(0,7.06,-3)
const PIT:=-1.85
const STOPS:=[WEST,EAST,EXIT]
const FLAT:=Vector3(1,0,1)
var lamps:Array[MeshInstance3D]=[]
var resets:=0

func _init()->void:
	entry=Vector3(0,.04,20)
	sites.assign([Vector3(0,.02,-10),Vector3(-19,.02,1),Vector3(8,4.02,-5),
		Vector3(-8,4.02,0),Vector3(14,.02,9),Vector3(0,.02,7),
		Vector3(-15,.02,-13),Vector3(14,.02,-21)])

func build_shell()->void:
	mat("paint07",Color("ee762b"))
	mat("glass07",Color("122435"),"",Color("458294"),.35)
	mat("exit07",Color("85ffd5"),"",Color("41ffc2"),2.8)
	mat("bed07",Color("39444d"))
	mat("fire07",Color("fe5730"),"",Color("ff4822"),1.4)
	# A continuous subfloor, two open inspection pits, two end aprons.
	box(Vector3(0,PIT-.3,0),Vector3(44,.6,50),"bed07",true)
	for s in [-1,1]:
		box(Vector3(0,PIT*.5,19*s),Vector3(44,-PIT,12),"deck",true)
		box(Vector3(16.5*s,PIT*.5,0),Vector3(11,-PIT,26),"walk",true)
		box(Vector3(22.5*s,5,0),Vector3(1,15,51),"wall",true)
		box(Vector3(0,5,25.5*s),Vector3(44,15,1),"dark",true)
		for end in [-1,1]:
			incline(s*8.,end*13.,end*7.,0.,PIT,6.,"hazard")
			for rail_x in [-1.,1.]:
				var x:float=s*8.+rail_x*1.52
				box(Vector3(x,.015,end*19.),Vector3(.155,.03,12.),"trim")
			for i in 12:
				box(Vector3(s*8.,.01,end*(13.5+i)),Vector3(4.5,.015,.15),"ink")
		for lip in [5.,11.]:
			box(Vector3(lip*s,-.17,0),Vector3(.025,.32,26),"hot")
			for i in range(-12,13,2):
				box(Vector3((lip+(-.24 if lip==5. else .24))*s,.015,i),Vector3(.36,.025,.79),"paint07",false,-.38*s)
		for i in range(-6,7,3):
			box(Vector3(s*8.,PIT+.01,i),Vector3(2,.022,.1),"cool")
	box(Vector3(0,PIT*.5,0),Vector3(10,-PIT,26),"walk",true)
	box(Vector3(0,13,0),Vector3(44,1,50),"ink",true)
	# Both ramps carry the player and ground enemies. The pits run underneath
	# the tram and platform. Aprons below the ramps are deliberately solid.
	incline(-14.,2.,14.,4.,0.,6.,"hot",true)
	incline(14.,-6.,-18.,4.,0.,6.,"cool",true)
	for s in [-1,1]:
		var z:= -2. if s<0 else -2.5
		var depth:=8. if s<0 else 7.
		box(Vector3(14*s,2,z),Vector3(6,4,depth),"dark",true)
		box(Vector3(14*s,3.94,z),Vector3(6.02,.13,depth+.02),"trim")
		# Ledges beside the main lane break opposing sight lines at staggered Z.
		var step:=Vector3(3.75*s,1.025,2. if s<0 else -4.)
		box(step,Vector3(2.5,2.05,4.),"rust",true)
		box(step+Vector3.UP*.94,Vector3(2.54,.14,4.04),"hot" if s<0 else "cool")
		for j in [-1,1]:
			box(step+Vector3(j*1.06,0,0),Vector3(.18,1.9,4.02),"ink")
	tram()
	# Raised maintenance gantry with a free, full-height tunnel below.
	box(Vector3(8,3.76,-3),Vector3(6,.48,8),"walk",true)
	for s in [-1,1]:
		box(Vector3(8,3.67,-3+4*s),Vector3(6.1,.38,.12),"hazard")
		box(Vector3(8+s*3.,3.91,-3),Vector3(.06,.14,8.04),"cool")
		for i in 3:
			beam(Vector3(10.98,1.9+i*.42,-3+s*3.6),Vector3(8.+i,3.55,-3+s*3.6),.16,.16,"trim")
	for i in STOPS.size():station(i)
	# Last gold chevrons are 0.6 units before the lip. Jump here, not
	# in the centre of the checkpoint. Both directions use the same cue.
	for side in [-1,1]:
		for z in [-1.,1.]:
			box(Vector3(5.62*side,4.034,-3+z*.44),Vector3(.14,.04,1.08),"hot",false,side*z*.53)
	shell_detail()

func incline(x:float,top:float,bottom:float,high:float,low:float,width:float,stripe:String,fill:=false)->void:
	var angle:=atan((high-low)/(bottom-top))
	var length:=Vector2(bottom-top,high-low).length()
	var mid:=Vector3(x,(high+low)*.5,(bottom+top)*.5)
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,angle)
	var thick:=5. if fill else .25
	box(mid-normal*thick*.5,Vector3(width,thick,length),"walk",true).rotation.x=angle
	for s in [-1,1]:
		box(mid+Vector3.RIGHT*s*(width*.5-.19)+normal*.018,Vector3(.25,.03,length),stripe).rotation.x=angle

func tram()->void:
	box(Vector3(-8,2.2,0),Vector3(6,3.6,12),"paint07",true)
	for s in [-1,1]:
		for i in [-4.6,-2.3,0.,2.3,4.6]:
			box(Vector3(-8+3.01*s,2.7,i),Vector3(.045,1.55,2.06),"glass07")
			box(Vector3(-8+3.045*s,3.37,i),Vector3(.035,.075,1.74),"white")
		box(Vector3(-8+3.02*s,1.02,0),Vector3(.06,.51,12),"ink")
		box(Vector3(-8+3.035*s,3.92,0),Vector3(.055,.15,12),"hot")
		box(Vector3(-8,2.56,6.02*s),Vector3(5.45,1.78,.08),"glass07")
		box(Vector3(-8,3.59,6.04*s),Vector3(3.61,.55,.09),"ink")
		box(Vector3(-8,.63,6.08*s),Vector3(5.83,.41,.19),"trim")
		for side in [-1,1]:
			box(Vector3(-8+side*2.15,1.17,6.05*s),Vector3(.84,.24,.14),"white" if s==1 else "red")
			box(Vector3(-8+side*1.44,2.56,6.07*s),Vector3(.09,1.78,.08),"trim")
		for z in [-4.1,4.1]:
			box(Vector3(-8+s*1.52,.23,z),Vector3(.34,.44,2.6),"ink")
	letter("07   /   INFERNO",Vector3(-8,3.59,6.11),.008,Color("ffcb79"))

func shell_detail()->void:
	# Strip daylight behind a burning skyline. All trim on walls is non-solid.
	for s in [-1,1]:
		for z in range(-21,22,7):
			box(Vector3(s*21.94,8.3,z),Vector3(.12,4.6,6.42),"fire07")
			for k in 5:
				var tall:=.6+float(posmod(z*3+k*k+5*s,8))*.4
				box(Vector3(s*21.84,6.+tall*.5,z+1.22*k-2.44),Vector3(.11,tall,1.23),"ink")
			box(Vector3(s*21.76,6.,z+3.31),Vector3(.47,12,.44),"trim")
			box(Vector3(s*21.68,8.42,z),Vector3(.22,.13,6.55),"dark")
			box(Vector3(s*21.67,4.68,z),Vector3(.2,.14,3.8),"white")
		for z in [-18.,-10.,10.,18.]:
			box(Vector3(s*11,11.8,z),Vector3(22,.6,.54),"trim")
			box(Vector3(s*12,11.41,z),Vector3(7,.09,.28),"white")
		box(Vector3(s*18.,10.66,0),Vector3(.65,.5,46),"rust")
		for x in [-14,14]:
			box(Vector3(x,3.5,24.93*s),Vector3(10,7,.14),"concrete")
			for y in range(1,7):box(Vector3(x,y,24.84*s),Vector3(10,.12,.1),"trim")
	box(Vector3(0,10.43,7),Vector3(37,.84,1.12),"hazard")
	box(Vector3(-8,9.81,7),Vector3(3,.72,1.66),"paint07")
	for s in [-1,1]:
		beam(Vector3(-8+s*.84,9.46,7),Vector3(-8+s*.43,7.53,7),.08,.08,"ink")
	box(Vector3(-8,7.48,7),Vector3(1.46,.36,.33),"hot")
	for s in [-1,1]:
		box(Vector3(s*3.57,3.,-24.89),Vector3(.28,6,.22),"exit07")
		for z in [-19.,-16.,-13.]:
			box(Vector3(.57*s,.026,z),Vector3(1.35,.04,.17),"exit07",false,-s*.55)
	box(Vector3(0,3,-24.95),Vector3(7.,6.,.12),"bed07")
	box(Vector3(0,5.7,-24.83),Vector3(7.,1.5,.14),"ink")
	letter("↑   AUSGANG   /   EXIT   ↑",SIGN,.014,Color("86ffdf"))
	bulb(Vector3(0,4,-22),Color("68ffd7"),8.,8.)
	bulb(Vector3(-9,6,6),Color("ff8c35"),6.,11.)
	bulb(Vector3(11,7,-4),Color("57f5ff"),7.,12.)

func letter(caption:String,at:Vector3,px:float,color:Color)->void:
	var label:=Label3D.new()
	label.position=at
	label.text=caption
	label.font=preload("res://core52.tres")
	label.font_size=54
	label.pixel_size=px
	label.outline_size=5
	label.modulate=color
	add_child(label)

func station(i:int)->void:
	var mark:Vector3=STOPS[i]
	var tone:String=["hot","cool","exit07"][i]
	for s in [-1,1]:
		box(mark+Vector3(1.65*s,.026,0),Vector3(.14,.04,3.42),tone)
		box(mark+Vector3(0,.026,1.65*s),Vector3(3.42,.04,.14),tone)
	lamps.append(box(mark+Vector3(0,.02,0),Vector3(2.96,.03,.38),"red"))
	if i<2:
		var panel07:=Label3D.new()
		panel07.text=["01","02"][i]
		panel07.font=preload("res://core52.tres")
		panel07.font_size=72
		panel07.pixel_size=.022
		panel07.position=mark+Vector3(0,1.24,0)
		panel07.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		panel07.modulate=Color("ffbf59") if i==0 else Color("83f7ff")
		add_child(panel07)

func indicators(mask:int,enabled:bool,ready:bool)->void:
	for i in 2:
		var key:String="exit07" if mask&(1<<i) else (["hot","cool"][i] if enabled else "red")
		lamps[i].material_override=mats[key]
	lamps[2].material_override=mats["exit07" if ready else "red"]

func mount_rails(t:RefCounted)->void:
	t.arena_bar(BAR,Vector3.RIGHT,[WEST,EAST])

func finish_exposure(g:Node)->void:
	room_env.ambient_light_energy=.32
	ambient_fill.light_energy=.33
	if is_compat:return
	for s in [-1,1]:g.plane(Vector3(0,.027,19*s),41.,10.,.79,.4,.19)
	g.drift(false)

func within(p:Vector3)->bool:
	return p.is_finite() and absf(p.x)<22.05 and absf(p.z)<25.05 and p.y>=PIT-.35 and p.y<12.6

func check_ground(h:Node)->void:
	if within(h.player.position):return
	resets+=1
	h.reset_player()

# Only portal directions near the ramps. Keep the director's own movement
# in open combat. Both variants use this same local architectural hook.
func path_heading(pos:Vector3,dest:Vector3,desired:Vector3)->Vector3:
	var side:=signf(pos.x)
	var on_deck:=pos.y>3.74 and absf(pos.x)>=5. and absf(pos.x)<=17.
	var east:=side>0.
	var x:=14.*side
	var lip:=-6. if east else 2.
	var foot:=-19.5 if east else 15.5
	var on_ramp:=absf(x-pos.x)<3.05 and pos.y>.07 and (pos.z-lip)*side<0. and (pos.z-foot)*side>0.
	var goal:=dest
	if on_deck and (dest.y<3.65 or signf(dest.x)!=side):
		goal=Vector3(x,0,lip+side*1.7 if absf(pos.x-x)>1.5 else foot)
	elif on_ramp:
		goal=Vector3(x,0,lip+side*1.6 if dest.y>pos.y else foot)
	elif pos.y<-.07 and absf(absf(pos.x)-8.)<=3. and dest.y>-.1:
		# The ramp for the opposite deck lies beyond the end of the pit.
		# Pick that apron even if both targets project onto the same X/Z.
		var end:=(-signf(dest.x) if dest.y>3.74 and absf(dest.x)>=5. else (1. if dest.z>pos.z else -1.))
		goal=Vector3(8.*side,0,14.4*end)
	elif pos.y<.2 and dest.y>3.75 and absf(dest.x)>=5.:
		var s:=signf(dest.x)
		var z:=-19.5 if s>0 else 15.5
		if absf(pos.x-s*14.)<1.9 and (pos.z-z)*s<1.5:goal=Vector3(s*14.,0,-4. if s>0 else .5)
		elif absf(pos.z)<13. and absf(pos.x)<5.:goal=Vector3(0,0,z)
		elif (pos.z-z)*s>.55 and absf(pos.x-14.*s)>3.:
			# Clear the solid side of the ramp before turning across its foot.
			goal=Vector3(pos.x,0,z)
		else:goal=Vector3(s*14.,0,z)
	elif absf(pos.z)<13. and absf(dest.z)<13. and pos.y<.1 and dest.y<.2 and absf(pos.x-dest.x)>7. and absf(pos.x)>11.:
		var z:=15. if dest.z+pos.z>0 else -15.
		goal=Vector3(19.*side if absf(pos.x)>17. else pos.x,0,z)
	if goal==dest:return desired
	return ((goal-pos)*FLAT).normalized()
