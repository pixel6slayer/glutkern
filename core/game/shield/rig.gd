extends TextureRect
## Only the v2 left-hand plates. A common grip anchor absorbs the difference
## in their source crops. The glove between release and catch is the same
## left hand Glutkern draws when reaching for a ledge.
const Layout=preload("res://visual55/hands.gd")
const IDLE=preload("res://shield/shield_fp_idle.png")
const GUARD=preload("res://shield/shield_fp_block.png")
const PARRY=preload("res://shield/shield_fp_parry.png")
const STEEL=preload("res://shield/steel.gdshader")
const HAND=preload("res://bluedsteel.gdshader")
const Exposure=preload("res://exposure.gd")
var steel:=ShaderMaterial.new()
var glove:=ShaderMaterial.new()
var pose:="hidden"

func setup()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_NEAREST
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_SCALE
	steel.shader=STEEL
	glove.shader=HAND
	hide()

func lay(pic:Texture2D,grip:Vector2,at:Vector2,span:Vector2,angle:float)->void:
	texture=pic
	size=span.round()
	pivot_offset=(grip*size).round()
	position=(at-pivot_offset).round()
	rotation=angle
	flip_h=false
	show()

func keep_left55(view:Vector2)->void:
	var right:=Layout.edge(self,get_transform(),1.)
	position.x-=ceilf(maxf(0.,right-view.x*.5+12.*Layout.unit(view)))

func render(c:Node,view:Vector2)->void:
	var g=c.saw
	var f=g.flight
	pose="hidden"
	hide()
	if g.equip<=0. or c.ended<0 or c.moves.active() or c.melee.active() or c.h.ledge.active or c.h.transit.active or (c.bfg_time>=0. and not c.bfg_selected):return
	var u:=Layout.unit(view)
	var ground:=Layout.anchor(view,-1.)
	var limit:=Layout.span(view)-32.
	var bob:=minf(1.,c.h.player.velocity.length()*.13)
	var clock:float=c.h.clock
	var sway:=Vector2(sin(clock*7.7)*6.*bob,cos(clock*15.4)*3.2*bob+2.6*sin(clock*2.9))
	var pull:=1.-smoothstep(.0,1.,g.equip)
	var raise:=smoothstep(.01,.99,g.lift)
	var spark:=smoothstep(.072,.23,g.flash)
	var bump:=sin(PI*smoothstep(.0,.16,g.impact))
	var grab:=smoothstep(.04,.315,f.catch_time)
	var overshoot:=sin(PI*smoothstep(.0,.37,f.catch_time))
	var wind:=0.
	if f.phase==f.WIND:wind=1.-f.timer/f.DRAW
	if g.away and (f.phase!=f.WIND or wind>.76):
		if f.phase==f.BITE:return
		var reach=c.screen.ledge_hand
		var grip:Texture2D=c.moves.hands.grip
		if grip==null:return
		if reach.frames.is_empty():reach.make(grip)
		var extend:=smoothstep(.68,1.,wind) if f.phase==f.WIND else (1.-.33*smoothstep(.01,.23,f.traveled/f.SPEED))
		if f.phase==f.BACK:
			extend=.62+.21*smoothstep(.0,.24,f.timer)
			extend*=smoothstep(.2,2.4,f.disc.global_position.distance_to(f.hand(c)))
		var index:=1 if f.phase==f.WIND else (3 if f.phase==f.BACK else 0)
		var pic:Texture2D=reach.frames[index]
		pose="reach"
		material=glove
		self_modulate=Color(.86,.85,.61)
		glove.set_shader_parameter("hot",Color(Exposure.WARM[Doom.zone]))
		glove.set_shader_parameter("cold",Color(.35,1.,1.))
		glove.set_shader_parameter("pulse",.18)
		var wrist:=Vector2(-165.+251.*extend,28.-260.*extend+pull*290.)
		wrist.x=minf(wrist.x,limit-161.)
		lay(pic,reach.PIVOT/pic.get_size(),ground+(wrist+sway)*u,pic.get_size()*2.49*u,.28-.086*extend)
		keep_left55(view)
		return
	var high:=maxf(raise,maxf(grab,spark))
	var lift:=Vector2(-67.,-69.).lerp(Vector2(-101.,-189.),high)
	# Offset the rim in the resting pose. Ease into the existing high guard
	# and the unarmed throw, retaining the original right-hand transform.
	lift+=Vector2(-14.,-11.)*high*(1.-smoothstep(.0,.76,wind))
	lift+=Vector2(46.,-38.)*spark+Vector2(-28.,15.)*bump
	lift+=Vector2(-52.*grab+66.*overshoot,-46.*grab+20.*overshoot)
	lift+=Vector2(-91.,226.)*pull+Vector2(-124.,70.)*smoothstep(.0,.84,wind)
	lift+=sway+Vector2(4.,8.)*float(c.kick)
	var span:=Vector2(536.,442.).lerp(Vector2(532.,519.),high)
	span*=1.+.062*spark+.085*grab-.031*bump
	var tilt:=lerpf(-.10,.048,high)+.09*bump-.115*spark-.31*grab+.158*overshoot-.25*pull-.36*wind
	pose="idle"
	var face:Texture2D=IDLE
	var point:=Vector2(.336,.574)
	if high>.35:
		pose="catch" if grab>.2 else "block"
		face=GUARD
		point=Vector2(.349,.562)
	if spark>.29:
		pose="parry"
		face=PARRY
		point=Vector2(.318,.535)
	if f.phase==f.WIND:pose="wind"
	# Use a single continuous envelope across the plate swaps. Retreat
	# slightly in depth before moving sideways on narrow viewports.
	var raised:=smoothstep(.0,.35,high)
	var radius:=lerpf(290.,321.,raised)+50.*smoothstep(.0,.29,spark)+30.*grab
	var excess:=maxf(0.,lift.x+radius-limit)
	var scale_back:=minf(.19*raised,excess*.0012)
	span*=1.-scale_back
	lift.x-=excess-radius*scale_back
	material=steel
	self_modulate=Color.WHITE
	steel.set_shader_parameter("hot",Color(Exposure.WARM[Doom.zone]))
	steel.set_shader_parameter("cold",Color(Exposure.COLD[Doom.zone]))
	steel.set_shader_parameter("glint",bump+.39*(1.-smoothstep(.0,.14,c.arms.shot_age)))
	steel.set_shader_parameter("response",Vector3(.17,1.52,.62)*spark+Vector3(.26,1.,1.21)*grab)
	lay(face,point,ground+lift*u,span*u,tilt)
	keep_left55(view)
