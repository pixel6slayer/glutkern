extends RefCounted
## One health policy shared by all arena modes. Only accepted damage reaches
## resolve(). Loot animations never call it or change the value of a kill.
const Inst=preload("res://instruments.gd")
const Book=preload("res://glory49/book.gd")
const Lex=preload("res://i18n/lex.gd")
const REGULAR=[2,4,6,8,10]
const STRONG=20
const FLASH=.93
var spent:=false
var exposed:=false
var flash:=0.
var rescues:=0

static func active(hp:int,cap:int)->bool:
	return Inst.alert(hp,cap)>0

func restore(c:Node,entry:Dictionary)->void:
	var bits:=int(entry.get("brink59",0))
	spent=active(c.hp,c.h.story.life()) and (bits&1)!=0
	exposed=spent and c.hp==1 and (bits&2)!=0
	flash=0.
	rescues=0

func save()->int:
	return int(spent)+2*int(exposed)

func healed(value:int,cap:int)->void:
	# A partial heal ends sudden death, but the charge stays spent in red.
	exposed=false
	if not active(value,cap):
		spent=false
		flash=0.

static func scaled(base:int,hp:int,cap:int)->int:
	if not active(hp,cap):return base
	return maxi(6,(base*5+1)/2)

static func regular(e:Dictionary)->int:
	var info:Array=Book.CAST.get(e.key,[])
	var rank:int=clampi(e.kind,0,4) if info.is_empty() else info[0]
	return REGULAR[rank]

static func payout(c:Node,at:Vector3,base:int,immediate:bool)->void:
	# Mutual kills can still leave loot, but never revive a dead player.
	var units:=scaled(base,c.hp,c.h.story.life())
	if immediate and c.hp>0 and c.ended>=0:c.loot58.direct(c,at,0,units)
	else:c.loot58.scatter(c,at,0,units)

func death(c:Node,e:Dictionary,source:String,executed:bool)->void:
	var m:Node=c.moves
	if executed and not m.plan.get("direct57",false):
		c.finish_reward(m.chain58.done,m.contact)
		if m.chain58.active():m.chain58.done+=1
		return
	# Existing melee perks are folded into one packet before scaling.
	var base:=regular(e)
	if executed and m.plan.get("reap57",false):base+=12
	if source=="punch":
		if c.melee.style==1 and c.kit50.fist_rank(c)==3:base+=6
		if c.melee.style==3 and c.melee.rank50>=1:base+=12
	payout(c,m.contact if executed else c.arsenal.centre(e),base,executed or source in ["punch","melee"])

static func reduced(raw:int,hp:int,cap:int)->int:
	if raw<=0:return 0
	if not active(hp,cap):return raw
	# Integer round-to-nearest, with a lower bound for single-point ticks.
	return maxi(1,(raw*7+5)/10)

func resolve(c:Node,hit:int,periodic:bool)->int:
	# Called after difficulty scaling, parry and contact immunity. An actual
	# next hit at the saved 1 HP cannot be bought off with fresh armour.
	if hit<=0 or c.hp<=0:return 0
	if exposed and c.hp==1:return 1
	var absorbed:int=mini(c.armor,hit)
	c.armor-=absorbed
	var raw:=hit-absorbed
	var loss:=reduced(raw,c.hp,c.h.story.life())
	if loss<c.hp or raw<STRONG or periodic or spent:return loss
	spent=true
	exposed=true
	flash=FLASH
	rescues+=1
	c.beep("fx59_heart")
	c.h.flash_world.bank55.emit(c.h.eye.global_position-c.h.eye.global_basis.z*.78,Color("ff4121"),8.2,.138,false)
	return c.hp-1

# Two short low impacts with a dry transient. Build once during setup.
static func heartbeat()->AudioStreamWAV:
	const RATE=22050
	var frames:=int(RATE*.52)
	var pcm:=PackedByteArray()
	pcm.resize(frames*2)
	for i in frames:
		var t:=float(i)/RATE
		var second:=t>=.194
		if second:t-=.194
		var env:=minf(1.,t*700.)*exp(-t*(23. if not second else 15.))
		var v:=sin(TAU*((72. if second else 94.)*t+1.5*(1.-exp(-t*40.))))
		v+=.24*sin(TAU*169.*t)+.19*exp(-t*120.)*sin(TAU*1220.*t)
		pcm.encode_s16(i*2,roundi(v*env*(20100. if second else 22400.)))
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=RATE
	sound.data=pcm
	return sound

func draw(ui:Object)->void:
	if flash<=0. or not spent:return
	var t:=FLASH-flash
	var beat:=maxf(0.,1.-absf(t-.045)*9.)+.8*maxf(0.,1.-absf(t-.239)*8.)
	var alpha:=1.-smoothstep(.59,FLASH,t)
	var z:=clampf(minf(ui.size.x/1280.,ui.size.y/800.),.75,1.35)
	var mid:=Vector2(ui.size.x*.5,ui.size.y*.32).round()
	var caption:=Lex.t("brink.last" if exposed else "brink.fight")
	var size:=roundi(19.*z)
	var half:=ceilf(ui.FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5+14.*z)
	ui.strip(mid.x-half-3.,mid.y-22.*z,2.*half,31.*z,Color(.11,.018,.02,.89*alpha))
	ui.txt(caption,mid.x,mid.y,size,Color(1.,.72+beat*.23,.49+beat*.33,alpha),1)
	for side:float in [-1.,1.]:
		for i in 6:
			var width:=z*(4.+(6.-i)*beat*2.7)
			var dx:float=side*(half+(12.+i*8.)*z+width*.5)
			var pos:=mid+Vector2(dx-width*.5,(-5.+[0.,-3.,-11.,3.,-1.,0.][i]*beat)*z)
			ui.draw_rect(Rect2(pos.round(),Vector2(width,3.*z).round()),Color(1.,.22+i*.056,.12,alpha*(1.-.104*i)))
