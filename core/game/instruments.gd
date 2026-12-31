extends RefCounted
## Pixel glyphs, geometry and charge thresholds shared by the HUD and touch hit areas.
const GEAR=["","FLAMME","FRAG","EIS","FAUST","ZWEIT"]
const KEYS=["","E","G","T","X","Q"]
const PALETTE=[Color("ffb454"),Color("ff7851"),Color("bafa86"),Color("76e9ff"),Color("ff5f54"),Color("7edcfc")]
const ICON=[
["0000000000110","0000000001111","0000000011011","0000000110110","0000001101100","0111101011000","1100110110000","1111111100000","1001110110000","1111111100000","0111110000000"],
["0000000100000","0000001100000","0000011100000","0000110110100","0010110011100","0011100001100","0111001001110","0110011100110","0111010101110","0011100011100","0001111111000"],
["0000111100000","0001100111100","0000111100110","0001111110010","0010010011000","0111111111100","0100010000100","0111111111100","0010010011000","0011111111000","0000111100000"],
["0001001001000","0000101010000","0100011100010","0010001000100","0111001011100","0001111111000","0111001011100","0010001000100","0100011100010","0000101010000","0001001001000"],
["0000110110000","0110110110110","0110110110110","0110110110110","0111111111110","1100001111110","0111100111110","0011111111100","0001111111000","0000111111000","0000111111000"],
["0000011100000","0000011100000","0000011100000","0011111111100","0011111111100","0011111111100","0000011100000","0000011100000","0000011100000"],
["0000011100000","0111111111110","0110001000110","0110001000110","0110001000110","0110001000110","0011001001100","0011101011100","0001111111000","0000111110000","0000001000000"]]
static func unit(view:Vector2)->float:return minf(view.y/720.,view.x/1250.)
static func center(view:Vector2,i:int)->Vector2:
	return Vector2(view.x*.5,view.y)+Vector2((i-3.)*107.,-59.)*unit(view)
static func alert(life:int,cap:int)->int:
	if life<=0 or 100*life>35*cap:return 0
	return 2 if 100*life<=20*cap else 1
static func read(c:Node,i:int)->Dictionary:
	if i==1 and c.get("rules6")!=null and c.h.story.flame_level()==0:return {"amount":0.,"state":0,"time":0,"key":""}
	if c.saw.active and i in [2,3]:return preload("res://shield/panel.gd").action(c,i)
	var h:Node=c.h
	var label:String=KEYS[i]
	if i in [1,4,5]:label=h.pad59.keys10[2 if i==1 else i-4]
	var pad:bool=h.pad
	if i>=4:
		var w:int=c.kit50.slots[i-4]
		var active:bool=w>0 and (c.kit50.stock[w]>=.99999 or (w==3 and c.kit50.riposte>0.))
		return {"amount":minf(1.,c.kit50.stock[w]),"state":2 if active else (0 if w==0 else 1),"time":0,"key":"" if h.touch_active() else ([h.pad59.first10,h.pad59.second10][i-4] if pad else label)}
	var fill:float=[0.,1.-c.flame/h.story.flame_cooldown(),1.-c.nade/8.,1.-c.ice_cooldown/14.][i]
	var remaining:float=[0.,c.flame,c.nade,c.ice_cooldown,0.][i]
	var ready:bool=remaining<=0.
	var state:=2 if ready else 1
	if (i==2 and not h.story.has_frag()) or (i==3 and not h.story.has_ice()):return {"amount":0.,"state":0,"time":0,"key":""}
	if pad:label=["",h.pad59.fire10,"←" if c.ice_selected and h.story.has_ice() else h.pad59.left,h.pad59.left if c.ice_selected else "←","R3"][i]
	if h.touch_active():label=""
	return {"amount":clampf(fill,0.,1.),"state":state,"time":ceili(remaining),"key":label}
