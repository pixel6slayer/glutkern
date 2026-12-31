extends RefCounted
## Original indexed pixel cutwork. One sight rail shared by the muzzle,
## reciprocating bolt, rangefinder and fire plate. All coordinates in texels.
const PANELS=preload("res://hd2d_kit/textures/service_panels.png")
const CAST=preload("res://hd2d_kit02/textures/cast_flange.png")
const WIDTH=117
const HEIGHT=71
const TIP=Vector2(58.5,2.5)
const STEEL=0
const RED=1
const BRASS=2
const LIGHT=3
const FIRE=4
const COLORS=[
	["08090e","12121a","202029","302e33","434148","5f5958","817a71","a79f8f","d2c8af","fff2d6"],
	["130d10","240f12","401518","641c1b","88271f","b33b23","d25b31","e78146","ffb466","ffe5a8"],
	["0f0b0c","241619","412521","67402a","966035","bf8848","d6a461","ffcf7e","ffe6a9","fff8db"],
	["060d18","08182b","0d2540","0e4358","117383","1fa6a7","30d5d5","85f9ef","c4fff3","fcffed"],
	["411119","7a2016","b93215","ed4f13","ff7e23","ffb031","ffdc68","fff592","fffacf","ffffff"],
	["08090d","101017","1c1e23","2b2d32","3c4146","52585d","747c7e","999fa0","c6c7bf","eeeade"],
	["0f0b0d","231217","391b1b","562826","70332d","904337","ae5c49","ce8367","e9ae88","ffe2ba"],
	["09090d","14151b","27292b","383a3d","50504f","6e6c65","938e80","bab2a3","e2d7bf","fff5d5"],
	["0e0a09","231713","362313","5d3d1a","855d1d","aa7b1d","d7a135","efc558","ffe18a","fffaca"],
	["120e10","29130f","441d0c","622a0d","8e4518","c1641f","e48d38","ffb74b","ffdc86","fff5ce"]]
var marks:Image
var relief:Image
var canvas:Image
var table:=[]
var cache:={}
var emblem:Texture2D
var flashes:={}
var rotary:={}
var sign9:=1

func setup()->void:
	if marks!=null:return
	for ramp:Array in COLORS:
		var row:Array[Color]=[]
		for html:String in ramp:row.append(Color(html))
		table.append(row)
	# Same sources as the quay's lock case and rubbed ribs. Only the grain
	# drives wear. The authored enamel, light and silhouette stay local.
	marks=PANELS.get_image()
	relief=CAST.get_image()
	for im in [marks,relief]:
		if im.is_compressed():im.decompress()

func ink(x:int,y:int,m:int,v:int)->void:
	var px:=58+x*sign9
	if px>=0 and px<WIDTH and y>=0 and y<HEIGHT:
		canvas.set_pixel(px,y,table[m][clampi(v,0,9)])

func line(x:int,y:int,u:int,v:int,m:int,t:int)->void:
	var length:=maxi(1,maxi(absi(u-x),absi(v-y)))
	for i in length+1:
		var f:=float(i)/length
		ink(roundi(lerpf(x,u,f)),roundi(lerpf(y,v,f)),m,t)

func box(x:int,y:int,w:int,h:int,m:int,t:int)->void:
	for j in h:
		for i in w:ink(x+i,y+j,m,t)

func bolt(x:int,y:int,r:int)->void:
	for j in range(-r,r+1):
		for i in range(-r,r+1):
			var a:=i*i+j*j
			if a<=r*r:ink(x+i,y+j,STEEL,0 if a>=(r-1)*r+1 else 5-i*sign9-j*2)
	ink(x,y,STEEL,1)
	if r>1:
		ink(x-1,y-1,STEEL,8)
		ink(x+1,y+1,STEEL,1)

# Cross-sections are hand-authored silhouettes. The ramp runs across the
# section, cut-lines and edge glints follow perspective as it foreshortens.
func cut(nodes:Array,m:int,band:String,wear:=true)->void:
	for n in nodes.size()-1:
		var a:Array=nodes[n]
		var b:Array=nodes[n+1]
		for y in range(a[0],b[0]+int(n==nodes.size()-2)):
			var f:float=float(y-a[0])/(b[0]-a[0])
			var l:=roundi(lerpf(a[1],b[1],f))
			var r:=roundi(lerpf(a[2],b[2],f))
			for x in range(l,r+1):
				var t:=clampi(floori((x-l+.5)*band.length()/(r-l+1.)),0,band.length()-1)
				var val:=band.unicode_at(t)-48
				var hue:=m
				if wear and val in [2,3,4,5,6,7]:
					var tex:Image=marks if m==RED else relief
					var grain:=tex.get_pixel((58+sign9*x)&63,(y+8)&63).get_luminance()
					var seed:=posmod((x*43+y*373)*sign9+x*y*11,113)
					if grain<.12 or seed<6:val-=1
					if grain>.54 or seed>105:val+=1
					if m==RED and seed>106 and (t<3 or grain>.43):
						hue=STEEL
						val=7 if t<3 else 3
					if sign9==1 and m==RED:val-=1
				ink(x,y,hue,val)

# HC only. Keep the A9 rotary fittings, flash palette and wheel art isolated.
const IRON=5
const OXIDE=6
const ALLOY=7
const HAZARD=8
const GLASS=9
const SCOPE=1
const OPEN=2
const LENS=3
const PODS=4

# The receiver is angular. Flat lit planes carry clustered nicks along the
# edges rather than continuous speckle. All coordinates relative to x=58.
func flank(side:int)->void:
	sign9=side
	var sun:=int(side<0)
	cut([[10,6,19],[13,5,23],[25,4,27],[36,5,29],[46,7,33],[61,12,53],[70,15,58]],IRON,"0233222110012110",false)
	# Flat enamel brow with a deep return over the silver vent. A continuous
	# shoulder line, broken by two chips and an inset serial on the near side.
	cut([[9,6,19],[11,7,22],[24,11,26],[32,12,28],[33,13,27],[34,14,22],[41,17,20]],OXIDE,
		"0256665555544444332210" if sun else "0245554444443333322110",false)
	line(7,9,19,9,OXIDE,6+sun)
	line(9,10,19,10,OXIDE,7+sun)
	line(20,11,24,25,OXIDE,4)
	line(9,11,12,23,OXIDE,3)
	line(10,11,14,23,OXIDE,6)
	for i in 3:
		line(12+2*i,13,13+2*i,16,IRON,1)
		ink(13+2*i,17,OXIDE,6+sun)
	line(12,21,17,21,OXIDE,3)
	line(14,22,17,22,OXIDE,5+sun)
	line(14,24,21,24,OXIDE,2)
	line(15,25,20,25,OXIDE,4+sun)
	# Dark negative space behind the vent and the two machined bands.
	cut([[27,12,16],[31,12,21],[41,14,24],[63,22,39],[70,26,41]],IRON,"0012356432101210",false)
	for j in 2:
		var y:=34+j*9
		var d:=14+j*3
		line(d,y,d+8+j,y-4,IRON,0)
		line(d,y+1,d+8+j,y-3,ALLOY,3+sun)
		line(d,y+2,d+9+j,y-2,IRON,3)
		line(d,y+3,d+9+j,y-1,IRON,1)
	# Vented silver brace. Perspective increases the size of each slot.
	cut([[29,23,24],[33,20,29],[46,24,36],[50,24,41],[55,27,43],[70,37,51]],ALLOY,
		"014688766555554332130" if sun else "014655554444433221120",false)
	line(21,33,24,30,ALLOY,7)
	line(22,34,29,30+4,IRON,1)
	line(23,35,29,35,ALLOY,5+sun)
	for j in 5:
		var x:=23+j
		var y:=38+j*3
		line(x,y,x+6+j,y-2,ALLOY,5 if sun else 4)
		line(x,y-1,x+6+j,y-3,IRON,1)
		line(x+1,y-2,x+6+j,y-4,IRON,0)
	line(26,52,39,48,IRON,2)
	line(28,53,39,50,ALLOY,6)
	# Retain the A9 outside contour of the grip. A6 uses the supporting
	# points of the visible contour during the shield transition.
	cut([[47,42,44],[51,40,49],[62,47,56],[70,49,58]],IRON,"01653223210",false)
	line(43,48,48,52,ALLOY,5)
	line(44,50,48,53,IRON,2)
	line(48,52,53,60,IRON,4)
	line(46,53,50,59,IRON,1)
	line(49,54,51,57,ALLOY,6)
	line(52,59,55,66,IRON,3)
	line(55,66,56,69,ALLOY,4)
	# Magazine seam, rear grip and grey inset with a small service stencil.
	cut([[46,36,37],[52,27,44],[56,25,48],[70,32,58]],IRON,"01465422003232100",false)
	cut([[48,35,36],[53,28,43],[58,29,47],[64,34,50],[70,39,52]],ALLOY,"036764443223320",false)
	line(30,53,36,49,ALLOY,7+sun)
	line(36,49,42,53,ALLOY,5)
	line(31,54,38,63,IRON,1)
	line(33,54,38,51,IRON,2)
	for j in 3:
		line(35+j*2,55-j,38+j*2,59-j,IRON,2)
		line(36+j*2,55-j,39+j*2,59-j,ALLOY,5+sun)
	bolt(45,63,2)
	line(47,57,51,64,IRON,5)
	line(48,57,51,62,IRON,2)
	if sun:
		line(43,58,47,63,HAZARD,5)
		box(31,57,2,1,ALLOY,8)
	else:
		line(30,50,33,49,ALLOY,7)
		line(31,51,32,51,IRON,3)

	# Front casing steps down over the inner vent frame. Keep the wide
	# planes quiet and carry the highlights along the optical axis.
	cut([[11,17,19],[14,15,22],[24,18,25],[31,19,26],[38,21,28],[40,24,28]],OXIDE,
		"02655555444443310" if sun else "02444444333332210",false)
	line(15,14,22,37,OXIDE,6+sun)
	line(18,20,21,30,OXIDE,5)
	line(19,24,20,29,OXIDE,6+sun)
	line(20,12,24,27,OXIDE,3)
	line(17,11,20,11,ALLOY,5+sun)
	line(15,14,17,20,ALLOY,6 if sun else 5)
	line(19,30,25,30,OXIDE,3)
	line(21,31,24,31,OXIDE,6 if sun else 5)
	line(22,35,27,35,OXIDE,2)
	line(23,36,26,36,OXIDE,5)
	bolt(24,33,1)
	if sun:
		line(18,22,21,22,OXIDE,4)
		line(18,23,21,23,OXIDE,7)
		ink(19,24,ALLOY,6)
	else:
		box(21,24,2,1,OXIDE,2)
		ink(21,25,ALLOY,5)
	# Grey service cover below the two channels. Keep one plain panel.
	if side>0:
		cut([[50,35,36],[54,31,40],[61,37,48],[67,42,49]],ALLOY,"0244444332210",false)
		line(31,54,35,51,ALLOY,6)
		line(32,55,37,61,ALLOY,5)
		line(35,54,38,57,IRON,1)
		line(36,53,39,56,IRON,2)
		line(41,58,47,60,IRON,2)
		line(40,59,46,61,ALLOY,5)
		bolt(45,64,2)

func spine(slide:int)->void:
	sign9=1
	# Open, tapered post. The flash is centred inside the aperture.
	for s in [-1,1]:
		sign9=s
		line(4,0,6,9,IRON,0)
		line(3,0,5,9,IRON,2)
		line(2,1,4,9,IRON,0)
		line(4,1,5,5,ALLOY,4 if s<0 else 3)
		box(4,8,3,2,IRON,1)
	sign9=1
	box(-4,0,9,2,IRON,1)
	line(-3,0,3,0,ALLOY,4)
	box(-4,6,9,1,IRON,0)
	box(-3,7,7,1,ALLOY,5)
	cut([[9,-8,8],[12,-9,9],[25,-12,12],[30,-15,15],[41,-16,16],[58,-24,24],[70,-30,30]],IRON,"024521122333222111134310",false)
	for s in [-1,1]:
		sign9=s
		var sun:=int(s<0)
		line(6,10,11,27,ALLOY,5+sun)
		line(7,10,13,27,IRON,2)
		line(4,12,6,22,IRON,0)
		line(8,14,10,20,IRON,4+sun)
		cut([[25,7,12],[28,7,16],[33,10,19],[38,12,20],[40,14,18]],IRON,"025554322310",false)
		line(10,26,15,27,ALLOY,6+sun)
		line(10,28,16,29,IRON,1)
		line(12,30,17,31,ALLOY,5)
		line(14,31,18,32,ALLOY,6)
		line(12,35,18,36,IRON,0)
		# Cool rails and their fine brass pinstripe.
		cut([[37,10,15],[39,9,18],[62,17,27],[70,21,31]],ALLOY,
			"023577644332210" if sun else "022455433221110",false)
		line(15,38,25,64,IRON,0)
		line(16,39,24,60,ALLOY,6)
		line(17,39,25,60,HAZARD,4)
		line(14,40,17,48,ALLOY,8 if sun else 6)
		line(13,41,20,60,ALLOY,4)
		line(14,46,16,51,IRON,2)
		line(18,51,23,49,IRON,1)
		line(19,52,23,50,ALLOY,6)
	sign9=1
	box(-4,11,9,9,IRON,2)
	box(-2,11,5,8,IRON,1)
	box(-3,12,7,1,IRON,4)
	line(0,14,0,18,IRON,3)
	line(-5,17,-4,19,ALLOY,5)
	line(4,17,5,19,ALLOY,3)
	# Flat, notched rear mount remains visible on the two scopeless fits.
	cut([[20,-6,6],[24,-9,9],[28,-9,9],[33,-6,6],[47,-11,11],[70,-20,20]],IRON,"02563322111001122234310",false)
	line(-7,22,7,22,ALLOY,5)
	box(-5,21,11,4,IRON,1)
	box(-4,22,9,1,IRON,4)
	box(-3,25,7,1,IRON,5)
	for s in [-1,1]:
		sign9=s
		box(6,19,3,6,IRON,0)
		box(6,19,2,4,ALLOY,3)
		ink(6,19,ALLOY,7)
		line(6,27,3,31,ALLOY,6)
		line(6,28,3,32,IRON,1)
	sign9=1
	cut([[27+slide,-2,2],[31+slide,-4,4],[46+slide,-7,7],[55+slide,-8,8]],IRON,"0465443334210",false)
	for j in 3:
		var y:=34+slide+j*2
		var r:=3+(j>>1)
		box(-r,y,r*2+1,2,IRON,1)
		line(1-r,y+2,r-2,y+2,ALLOY,5)
	line(0,27+slide,0,30+slide,ALLOY,7)
	# Rear cover, bolted corners and a recessed black plate.
	for s in [-1,1]:
		sign9=s
		var sun:=int(s<0)
		cut([[43,8,11],[46,6,14],[54,9,17],[66,12,21],[70,14,22]],OXIDE,
			"0266544444333210" if sun else "0155444433222110",false)
		line(8,44,12,45,OXIDE,6+sun)
		line(12,45,14,51,OXIDE,6+sun)
		line(8,48,11,57,ALLOY,5+sun)
		box(11,49,3,5,IRON,2)
		line(11,49,13,49,ALLOY,6)
		line(11,52,11,50,ALLOY,5)
		bolt(15,58,2)
		line(14,62,19,61,OXIDE,2)
		line(14,63,18,62,OXIDE,5)
	sign9=1
	cut([[47,-6,6],[49,-8,8],[61,-11,11],[70,-15,15]],ALLOY,"0176421111111224410",false)
	box(-6,48,13,2,IRON,2)
	box(-5,47,11,2,IRON,4)
	box(-3,47,7,1,IRON,1)
	box(-5,46,11,1,IRON,1)
	box(-1,46,3,1,ALLOY,6)
	box(-7,52,15,1,ALLOY,5)
	cut([[55,-5,5],[58,-8,8],[70,-11,11]],IRON,"0353221111111223210",false)
	box(-3,55,7,2,IRON,0)
	line(-5,58,5,58,ALLOY,4)
	cut([[60,-8,8],[66,-10,10],[70,-12,12]],OXIDE,"02543332220",false)
	line(-8,60,8,60,OXIDE,5)
	box(-7,62,15,3,IRON,1)
	box(-6,63,13,1,ALLOY,4)
	bolt(7,68,1)
	bolt(-7,68,1)

func optic(zoom:bool,slide:int)->void:
	# Two feet on the rail, separated by the gap below the trapezoidal hood.
	var y:=(13 if zoom else 20)+(slide>>1)
	var w:=3 if zoom else 1
	for s in [-1,1]:
		sign9=s
		cut([[y+15,4,11],[y+21,3,10],[y+26,6,9],[y+30,9,13]],IRON,"016531012410",false)
		line(7,y+24,12,y+29,OXIDE,5)
		line(8,y+24,12,y+28,ALLOY,6)
		# The compressed side face of the receiver, keyed into the
		# rail and finished in a different metal than the top plate.
		if s<0:
			cut([[y-4,6,9],[y-2,7,14],[y+5,9,17],[y+12,11,19],[y+17,13,16]],OXIDE,"02444544333210",false)
			line(7,y-4,11,y-3,ALLOY,6)
			line(9,y-2,14,y,OXIDE,6)
			line(13,y,16,y+7,IRON,2)
			line(14,y,17,y+7,ALLOY,5)
			line(17,y+8,18,y+12,IRON,1)
			box(17,y+10,2,2,ALLOY,6)
		# Independent side clips, with a left-hand service latch.
		cut([[y+2,9+w,12+w],[y+5,9+w,15+w],[y+13,11+w,17+w],[y+17,10+w,15+w]],OXIDE,"0235444332210",false)
		line(11+w,y+3,13+w,y+4,OXIDE,7)
		box(13+w,y+8,4,6,IRON,1)
		box(13+w,y+9,4,2,ALLOY,5 if s<0 else 3)
		if s<0:
			box(14+w,y+6,3,2,IRON,2)
			box(15+w,y+7,2,1,ALLOY,6)
		else:bolt(14+w,y+6,1)
	sign9=1
	cut([[y,-8-w,8+w],[y+2,-11-w,11+w],[y+14,-14-w,14+w],[y+17,-13-w,13+w],[y+21,-8-w,8+w]],IRON,"0175432221111111112224310",false)
	cut([[y-3,-8-w,4+w],[y,-10-w,8+w]],IRON,"026444344433220",false)
	line(-8-w,y-3,4+w,y-3,ALLOY,5)
	line(-8-w,y-2,3+w,y-2,OXIDE,4)
	line(-8-w,y,8+w,y,ALLOY,6)
	line(-10-w,y+2,9+w,y+2,ALLOY,4)
	line(-5,y+1,3,y+1,IRON,2)
	line(-8-w,y+1,-2,y+1,ALLOY,8)
	line(2,y+1,8+w,y+1,IRON,1)
	for s in [-1,1]:
		sign9=s
		line(9+w,y+2,12+w,y+15,ALLOY,6 if s<0 else 4)
		line(8+w,y+3,10+w,y+15,IRON,0)
		line(12+w,y+16,8+w,y+19,IRON,0)
		line(11+w,y+16,8+w,y+18,ALLOY,5 if s<0 else 3)
	sign9=1
	box(-8-w,y+17,17+2*w,1,IRON,5)
	box(-7-w,y+18,15+2*w,1,IRON,2)
	# Amber low-power schematic. A lit reticle on the same display in ADS.
	var r:=5+w
	for j in 13:
		var b:=r+int(j>6)-int(j in [0,12])
		line(-b,y+3+j,b,y+3+j,GLASS,7 if j==0 else 4)
		if j>0 and j<12:
			line(-b+1,y+3+j,b-1,y+3+j,GLASS,2 if j>8 or j<3 else 1)
			ink(1-b,y+3+j,GLASS,3)
	if zoom:
		line(-r+2,y+9,-2,y+9,GLASS,7)
		line(2,y+9,r-2,y+9,GLASS,7)
		line(0,y+5,0,y+7,GLASS,6)
		line(0,y+11,0,y+14,GLASS,6)
	else:
		for s in [-1,1]:
			sign9=s
			line(1,y+6,2,y+6,GLASS,5)
			line(3,y+7,3,y+9,GLASS,5)
			line(2,y+10,2,y+11,GLASS,5)
			ink(2,y+12,GLASS,4)
			line(2,y+13,4,y+13,GLASS,5)
			ink(4,y+9,GLASS,6)
		sign9=1
	ink(0,y+9,GLASS,9)
	line(-1,y+13,1,y+13,GLASS,4)
	ink(-r+1,y+4,GLASS,8)
	line(-r+2,y+4,-r+1,y+5,GLASS,6)

func pod(side:int,opened:bool,remaining:int,phase:int)->void:
	sign9=side
	var sun:=int(side<0)
	# Housings are carried on both sides even before deployment.
	cut([[13,17,21],[16,15,27],[20,15,30],[33,19,33],[38,24,32],[41,27,29]],IRON,"014531232111233210",false)
	line(18,13,22,14,ALLOY,6+sun)
	line(22,14,26,17,ALLOY,5)
	line(26,18,29,26,ALLOY,5 if sun else 4)
	line(16,16,19,14,HAZARD,6+sun)
	line(17,17,20,15,HAZARD,4+sun)
	line(16,19,20,34,ALLOY,4+sun)
	line(17,18,21,34,IRON,1)
	line(28,19,32,34,ALLOY,5)
	line(27,21,30,32,HAZARD,6)
	line(28,21,31,32,HAZARD,4)
	line(28,38,31,35,ALLOY,4)
	line(22,34,26,38,HAZARD,5)
	if not opened:
		cut([[17,20,23],[19,18,25],[31,21,28],[34,24,29],[37,27,28]],IRON,"052122333232010",false)
		line(20,18,23,18,ALLOY,4)
		for j in 3:
			line(20+j,19+j,22+j,19+j,HAZARD,6 if j!=1 else 3)
			line(21+j,24+j*4,22+j,25+j*4,HAZARD,5 if sun else 4)
		line(24,22,26,32,IRON,0)
		line(25,23,27,30,IRON,3)
		bolt(25,33,1)
		return
	cut([[16,24,26],[19,24,30],[33,29,35],[39,31,34]],IRON,"01543210",false)
	line(27,18,31,33,HAZARD,6)
	for i in 3:
		var x:=22+i*2
		var y:=21+i*6
		box(x-3,y-3,7,6,IRON,0)
		box(x-2,y-2,5,4,IRON,3)
		box(x-2,y-2,5,1,ALLOY,6)
		var loaded:=2*i+int(side>0)<remaining
		box(x-1,y-1,3,2,FIRE if loaded else IRON,(7 if phase!=1 else 4) if loaded else 0)
		if loaded:ink(x,y-1,FIRE,9)
		else:line(x-1,y+1,x+1,y+1,IRON,4)

var heel:Image

func rear_panel()->Image:
	if heel!=null:return heel
	# 71 is the crop in the original weapon space. Canting the plane
	# uncovers the bottom-right of the grip. Draw that metal once.
	var face:=canvas
	heel=Image.create_empty(WIDTH,40,false,Image.FORMAT_RGBA8)
	canvas=heel
	canvas.fill(table[IRON][1])
	for s in [-1,1]:
		sign9=s
		cut([[0,12,22],[10,14,25],[18,23,32],[30,27,34]],OXIDE,"0133322210",false)
		cut([[0,22,32],[14,26,38],[24,27,42],[39,34,41]],IRON,"02343211100",false)
		cut([[0,31,53],[9,36,55],[14,38,57],[25,44,58],[39,47,58]],IRON,"01112233322110",false)
		cut([[0,38,52],[6,42,55],[12,45,57],[16,52,56]],ALLOY,"01344433210",false)
		line(39,0,45,6,ALLOY,5)
		line(49,0,54,10,IRON,1)
		line(33,0,39,9,IRON,4)
		line(39,9,42,14,IRON,3)
		line(34,2,40,11,IRON,1)
		line(35,0,43,9,IRON,2)
		line(24,0,27,7,ALLOY,5)
		line(25,2,27,4,IRON,1)
		line(25,7,33,6,IRON,0)
		line(26,8,33,7,IRON,3)
		line(36,12,47,20,IRON,0)
		line(36,13,46,21,IRON,4)
		line(49,9,53,14,IRON,1)
		bolt(46,8,2)
		for j in 3:
			line(39+j*4,15+j*3,40+j*4,18+j*3,IRON,1)
	sign9=1
	canvas=face
	return heel


# Action stays the A9 firing code for compatibility. Keep idle housings
# independent of firing effects, recoil and the six active rack indicators.
func frame(phase:int,mode:int,remaining:=6,fitted:StringName=&"")->Texture2D:
	setup()
	var fit:=mode
	if mode==0:
		if fitted==&"m1":fit=LENS
		elif fitted==&"micro":fit=PODS
	var k:=fit*10+phase+(remaining*100 if fit==OPEN else 0)
	if cache.has(k):return cache[k]
	canvas=Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	var slide:=[0,5,3,1][phase] as int
	flank(-1)
	flank(1)
	spine(slide)
	if fit==LENS or fit==SCOPE:optic(fit==SCOPE,slide)
	if fit==PODS or fit==OPEN:
		for s in [-1,1]:pod(s,fit==OPEN,remaining,phase)
	sign9=1
	cache[k]=ImageTexture.create_from_image(canvas)
	cache[k].set_meta(&"grip_pixels",rear_panel())
	return cache[k]


func icon()->Texture2D:
	if emblem:return emblem
	setup()
	sign9=1
	canvas=Image.create_empty(117,71,false,Image.FORMAT_RGBA8)
	box(-44,30,87,9,STEEL,0)
	box(-43,31,83,4,STEEL,6)
	for i in 4:box(-43+i*3,29,2,11,STEEL,2)
	cut([[24,-18,8],[29,-30,29],[38,-29,34],[43,-21,21]],RED,"027653444455551213255124310")
	for i in 5:box(-24+i*3,29,2,8,STEEL,1)
	box(-11,30,27,10,STEEL,1)
	box(-9,31,23,2,STEEL,6)
	box(3,34,10,2,BRASS,5)
	cut([[39,-6,14],[46,-7,12],[52,-11,7]],STEEL,"01654343225210")
	cut([[40,18,26],[54,26,31]],STEEL,"02355410")
	box(-6,19,19,6,STEEL,1)
	box(-8,18,4,8,LIGHT,6)
	box(-2,20,13,1,STEEL,6)
	bolt(18,33,3)
	canvas=canvas.get_region(canvas.get_used_rect())
	emblem=ImageTexture.create_from_image(canvas)
	return emblem

func flash(phase:int,mode:int)->Texture2D:
	setup()
	var k:=phase+mode*10
	if flashes.has(k):return flashes[k]
	var im:=Image.create_empty(55,43,false,Image.FORMAT_RGBA8)
	var ramp:Array=table[LIGHT if mode==1 else FIRE]
	for j in range(-34,9):
		for i in range(-27,28):
			var v:=Vector2(i,j)
			var t:=v.angle()
			var n:=posmod(i*193+j*271+i*j*21+phase*37,107)
			var r:=sqrt(i*i+maxi(0,j)*j+mini(0,j)*j*.44)
			var z:float=(10.+4.8*sin(5.*t+phase*1.3)+2.4*sin(11.*t))+n*.049
			if mode==1:z+=maxf(0.,6.-absf(i))*2.4
			if mode==2:z*=.72
			var heat:float=z*(1.-phase*.235)-r
			if heat>0.:
				var col:Color=ramp[clampi(roundi(heat*.73)+1,1,9)]
				col.a=.78 if heat<3. else .98
				im.set_pixel(i+27,j+34,col)
			elif j<0 and n%61==0 and heat>-7.:im.set_pixel(i+27,j+34,ramp[6])
	flashes[k]=ImageTexture.create_from_image(im)
	return flashes[k]


# Two opposed bearing carriers for the four-bank mod and an emitter pair for
# the frontal screen. Draw only the new fittings. WAD art stays in memory.
func sleeves(base:Texture2D,step:int,shield:bool,hot:bool)->Texture2D:
	setup()
	var k:=[base,step,shield,hot]
	if rotary.has(k):return rotary[k]
	# The headless texture backend may return its shared CPU image.
	var raw:Image=base.get_image().duplicate()
	if raw.is_compressed():raw.decompress()
	raw.convert(Image.FORMAT_RGBA8)
	canvas=Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	for s in [-1,1]:
		sign9=s
		if shield:
			cut([[26,46,48],[30,40,52],[41,37,56],[57,42,58],[67,51,58]],STEEL,"0276421235410")
			cut([[30,45,48],[43,41,46],[55,47,51]],LIGHT,"0379841",false)
			for i in 4:
				line(47+i,39+i*4,52+i,38+i*4,LIGHT,9 if hot else 5)
			bolt(52,59,3)
		else:
			var q:=(3-step)*4
			for i in 2:
				var x:=33+i*14-q
				var y:=12+i*9+q
				cut([[y,x-3,x+3],[y+3,x-6,x+6],[y+21,x-5,x+10],[y+26,x-2,x+10]],STEEL,"0168775433210")
				line(x-4,y+2,x+3,y+2,STEEL,1)
				for j in 3:
					line(x-5+j,y+6+j*5,x+6+j,y+6+j*5,STEEL,1)
					line(x-5+j,y+7+j*5,x+6+j,y+7+j*5,STEEL,7)
				if hot:line(x-3,y+2,x+3,y+2,FIRE,8)
			cut([[31+q,32-q,49-q],[39+q,29-q,58-q],[59,42,58],[70,48,58]],STEEL,"0156543332135410")
			for i in 3:
				line(38+i*3-q,36+i*3+q,46+i*3-q,35+i*3+q,BRASS,6)
				line(38+i*3-q,37+i*3+q,46+i*3-q,36+i*3+q,BRASS,2)
			bolt(48,52,3)
	sign9=1
	raw.blend_rect(canvas,Rect2i(0,0,WIDTH,HEIGHT),Vector2i.ZERO)
	rotary[k]=ImageTexture.create_from_image(raw)
	return rotary[k]
