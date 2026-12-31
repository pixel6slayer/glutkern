extends RefCounted
## The input pass, mouse, gyro, selector and music run on real frames.
## One combat delta for projectiles, enemies, weapons, player and traversal.
## The wheel replaces combat accents. Real-time aim and menus are independent.
const WHEEL=.15
const PARRY=0
const JAB=1
const FIST_END=2
const SWEEP=3
const SWEEP_END=4
const CRUSH=5
const DODGE=6
const SPEED=[.17,.49,.21,.14,.125,.11,.22]
const LENGTH=[.342,.126,.284,.324,.375,.396,.307]
const BURST61=.46
var span61:=-1.
var recovery61:=0.
var left:=PackedFloat64Array([0.,0.,0.,0.,0.,0.,0.])
var rate:=1.
var events:=0
# A stronger leading edge lives *inside* the existing real-time accent.
# It never multiplies dt a second time or restarts a defence effect.
var edge_left:=0.
var edge_span:=0.
var edge_rate:=1.

func clear()->void:
	left.fill(0.)
	edge_left=0.
	rate=1.
	span61=-1.
	recovery61=0.

func accent(index:int)->void:
	events+=1
	if recovery61>0.:return
	if span61<0.:span61=0.
	# There is one shared real-time budget. Refreshing a weaker beat never
	# restarts a stronger one or extends the continuous slowdown past the cap.
	left[index]=maxf(left[index],minf(LENGTH[index],BURST61-span61))

func contact(style:int,step:int,last:bool)->void:
	if style==4:accent(SWEEP_END if last else JAB)
	elif style==1:
		accent(FIST_END if last else JAB)
		if not last and step>0 and left[JAB]>0.:left[JAB]=minf(BURST61-span61,.126+.041*step)
	elif style==2:accent(SWEEP_END if step==2 else SWEEP)
	elif style==3:accent(CRUSH)

func strike8(style:int,step:int,last:bool)->void:
	var tooth:=style==4 and not last and step>0
	if tooth:
		accent(JAB)
		left[JAB]=minf(left[JAB],.037)
	else:contact(style,step,last)
	if recovery61>0. or span61<0.:return
	var speed:float=[1.,.092-.017*step if not last else .036,.044-.009*step,.018 if step==0 else .024,.042 if last else (.47 if tooth else .16)][style]
	if edge_left>0. and speed>edge_rate:return
	var peak:float=[0.,.079+.014*step if not last else .128,.118+.018*step,.174 if step==0 else .151,.113 if last else (.036 if tooth else .071)][style]
	edge_left=minf(peak,BURST61-span61)
	edge_span=peak
	edge_rate=speed

func advance(real:float,wheel:bool)->float:
	if wheel:
		clear()
		rate=WHEEL
		return real*rate
	recovery61=maxf(0.,recovery61-real)
	if span61>=0.:span61+=real
	var target:=1.
	var any_live:=false
	for i in left.size():
		if left[i]<=0.:continue
		# Ease out over the last third. Account for the last fractional
		# tick as well, so 30 and 120 Hz have the same integrated delay.
		var used:=minf(left[i],real)
		var tail:float=LENGTH[i]*.35
		var strength:=smoothstep(0.,tail,left[i]-.5*used)
		target=minf(target,1.-(1.-SPEED[i])*strength*used/maxf(real,.000001))
		left[i]=maxf(0.,left[i]-real)
		if left[i]>0.:any_live=true
	if edge_left>0.:
		var used:=minf(real,edge_left)
		var strength:=smoothstep(0.,edge_span*.4,edge_left-used*.5)
		target=minf(target,1.-(1.-edge_rate)*strength*used/maxf(real,.000001))
		edge_left=maxf(0.,edge_left-real)
		if edge_left>0.:any_live=true
	if span61>=0. and not any_live:
		if span61>=BURST61-.001:recovery61=.104
		span61=-1.
	rate=target
	return real*rate
