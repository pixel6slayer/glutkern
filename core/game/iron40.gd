extends RefCounted
## Cutwork for the foundry guard, sled hunter and forge baron.
## Sprite coordinates remain in local IWAD pixels. Only the metal equipment
## and the exposed sockets are new. No finished IWAD frame is distributed.
const SKINS={"REGN":"VILE","VIGI":"BOS2","IRON":"BOSS"}
const METAL=["090709","181619","302c29","504a47","686361","847c75","afa499","d5c9ad","fff2d6"]
const COPPER=["120804","30170c","523221","754325","994d24","c17d3d","e99b46","ffcf6e","ffecaa"]
const RUST=["120708","300404","500a09","731913","942919","bb3615","ea540e","fe9920","ffed85"]
const ICE=["030b14","0c1a21","152d3c","284953","387282","4c91a0","6ac6c7","90ffff","edffff"]
const VISOR=[
"....0122210....",
"..01567665410..",
".0365642246320.",
"035420111024630",
"121057787750121",
".0201107011020.",
".0312214122130.",
"..04203330240..",
"...335171533...",
"....0217120....",
".....01110....."]
const GUARD=[
"......01..",
"....04630.",
"...465540.",
".047655231",
"3664321130",
"5657702410",
"354311110.",
"1450210...",
".02100...."]
const EDGE=[
"....700..........",
"...87630.....7...",
"..8755430...873..",
".875202230..7630.",
"87620104201267530",
"87510267434776520",
"87510774231266520",
"87520254212237520",
".875201320.87530.",
".87653120..7730..",
"..876420....60...",
"...8730..........",
"....70..........."]
const PYLON=[
"....00000....",
"..047757730..",
".04653145750.",
".74511011451.",
"0621057710420",
"0310588870210",
"0610578750160",
"0421076701250",
".25210001250.",
"..265454530..",
"...0122200..."]
const SKID=[
".........0000000........",
".......05677775340......",
"....046741232105730.....",
"..0576432222210014320...",
".0632154310115321015630.",
"062044205687742261001360",
"341162025343620277641020",
"422052160111061067761230",
"211042151666051053102130",
"012052051010161044301210",
".0364203566432043335520.",
"..01412000000144111200..",
"....021121222110010.....",
"......61767166410.......",
".......1655500.........."]
const RIB=[
"037750............",
".036654300........",
"..024675431.....00",
".13001346565444350",
"037641001223467520",
".25377753000124320",
"..1124567652100220",
".64100012346664210",
".3535541001223540.",
"..12235765410020..",
"....10013456530...",
".......0012440....",
"..........010....."]
static func stamp(im:Image,art:Array,x:int,y:int,pal:Array,side:int=1,hot:Array=[])->void:
	for j in art.size():
		var line:String=art[j]
		for i in line.length():
			var n:=line.unicode_at(i)-48
			if n<0:continue
			var pos:=Vector2i(x+i*side,y+j)
			if pos.x<0 or pos.y<0 or pos.x>=im.get_width() or pos.y>=im.get_height():continue
			im.set_pixelv(pos,Color((hot if n>=7 and not hot.is_empty() else pal)[n]))
static func shaft(img:Image,a:Vector2i,b:Vector2i,pal:Array,width:int=4)->void:
	var steps:=maxi(1,maxi(absi(a.x-b.x),absi(a.y-b.y)))
	for i in steps+1:
		var at:=Vector2(a).lerp(b,float(i)/steps).round()
		for j in width:
			var p:=Vector2i(at)+Vector2i(j-width/2,0)
			if p.x<0 or p.x>=img.get_width() or p.y<0 or p.y>=img.get_height():continue
			var shade:=0 if j==0 or j==width-1 else (6 if j==1 else 3)
			img.set_pixelv(p,Color(pal[shade if i%7 else maxi(0,shade-2)]))
static func render(pose:String,loss:int,plated:bool)->Image:
	var key:=pose.left(4)
	var src:Image=Doom.lib.patch(Doom.lib.names[pose])
	var dim:=src.get_size()
	var phase:=pose.unicode_at(4)-65
	var flip:bool=Doom.lib.bank[pose][1]
	var a:=float(maxi(0,pose.to_int()-1))*PI*.25*(-1 if flip else 1)
	var age:float=sin(phase*PI*.5)
	var f:=cos(a)
	var delta:=sin(a)
	var end:=pose.ends_with("0")
	var off:=30
	var out:=Image.create(dim.x+off*2,dim.y,false,Image.FORMAT_RGBA8)
	var cx:=off+roundi(dim.x*.5-Doom.lib.bank[pose][2]*(-1 if flip else 1))
	var attack:=pose[4] in ("JK" if key=="HUNT" else "EFG")
	var height:=dim.y
	var center:=cx+roundi(delta*6.)
	var y:=clampi(int(height*.19+age),8,19)
	if key in ["DRON","CANT","REGN","VIGI"]:
		return celestial(out,src,pose,cx,phase,delta,f,plated)
	if end:
		var fall:=phase-8
		out.blit_rect(src,Rect2i(Vector2i.ZERO,dim),Vector2i(off,0))
		if plated and fall<3:
			for side in [-1,1]:stamp(out,GUARD,cx+side*(9+fall*4),int(height*.22)+fall*7,COPPER,side)
		return out
	out.blit_rect(src,Rect2i(Vector2i.ZERO,dim),Vector2i(off,0))
	if not plated or loss:return out
	# Split steel pauldrons, overlapping chest lamellae, face grille and greaves.
	for s in [-1,1]:
		var shoulder:int=center+s*roundi(7.+absf(f)*6.)
		shaft(out,Vector2i(shoulder,y+10),Vector2i(shoulder+s*7,1),METAL,5)
		for j in 3:
			stamp(out,GUARD,shoulder-s*4,y-6+j*5,METAL,s,COPPER)
			stamp(out,RIB,center-8,y+5+j*5,METAL,1,COPPER)
		stamp(out,GUARD,center+s*5,height-25+int(age)*s,METAL,s,RUST)
		stamp(out,GUARD,center+s*6,height-19+int(age)*s,COPPER,s)
	stamp(out,PYLON,center-6,y+5,COPPER,1,RUST)
	if f>-.25:stamp(out,VISOR,center-7,y-10,METAL,1,RUST)
	var sx:=1 if f>0. else -1
	var x:=center+sx*(21 if not attack else 15)
	var py:=roundi(height*(.58 if not attack else (.32 if phase<6 else .61)))
	shaft(out,Vector2i(center+sx*8,y+23),Vector2i(x,py),COPPER,6)
	stamp(out,MACE,x-11,py-10,METAL,1,VERDIGRIS if attack and phase<6 else RUST)
	return out
const VERDIGRIS=["080e08","0b2412","12451b","067f36","09a043","27ce56","63f66c","4bff68","e2ffac"]
const MACE=[
"..........60...........",
"....40...0540...04.....",
"....05400567400450.....",
"....07545445445750.....",
".50.06433222334640.05..",
".07545324454423545750..",
"..043246677766423430...",
"...0324678888764230....",
"..045346788887643540...",
"0666532678888762356660.",
".04433246788764233440..",
"...0243256776523420....",
"...0534223443224350....",
"..075004322223400570...",
".0540..05534550..0450..",
".00....04654640....00..",
".......00.363.00.......",
".........05450.........",
"..........030.........."]

const PEARL=["090717","211925","403344","685564","a4887c","cbb297","ebdcbf","fff2d6","ffffee"]
const AZURE=["100426","281743","3d3269","47408e","5278b9","74bde2","96e6ff","aefffa","fffee5"]
const MASK=[
".....07660.......",
"..064557763240...",
".05676077704540..",
".03767057505220..",
"0576740250544310.",
"0213676116432200.",
".31023255112013..",
".65201788101265..",
"..351113511354...",
"...5630540455....",
"....56123145.....",
".....462244......",
"......3513.......",
".......31........"]
const QUILL=[
"....................67",
"..................0675",
"................056751",
"..............04676520",
"...........0146776420.",
".........01467665210..",
".......015776542102...",
"......046765430142....",
"....01467543104520....",
"...0367542104531......",
"..1466531045320.......",
".156532145421.........",
"04543045310...........",
"123202310.............",
".11021................"]
const AEGIS=[
"......1531......",
"....15677642....",
"..046665456430..",
".06754322345420.",
"047541000142320.",
"3521007880012430",
"5410178787100240",
"3531088888101430",
"0631078877032530",
".47520000024520.",
".1566743345530..",
"..04565455420...",
"...134555310....",
".....24520......",
"......32........"]
const KEEL=[
"001234301.",
".056775410",
"..14566210",
"...1432310",
"...2311520",
"....322430",
"....032521",
".....22342",
".....04321",
"......1420",
"......031.",
".......20."]
static func celestial(im:Image,src:Image,pose:String,cx:int,phase:int,delta:float,f:float,seal:bool)->Image:
	var key:=pose.left(4)
	var drone:=key=="DRON"
	var queen:=key=="REGN"
	var guard:=key=="VIGI"
	var cantor:=key=="CANT"
	var h:=src.get_height()
	var w:=src.get_width()
	var fall:=phase-(8 if drone or guard else 17) if pose.ends_with("0") else -1
	var cast:=phase>=(4 if drone or guard else 6) and phase<(7 if drone or guard else 16)
	var power:=RUST if cantor else (AZURE if not queen or not seal else COPPER)
	var bone:=COPPER if queen or guard else PEARL
	var sway:=roundi(sin(phase*1.76)*2.1)
	var helm:=clampi(int(h*.207)+sway,8,21)
	var hub:=cx+roundi(delta*5.)
	var crown:=helm-4 if fall<0 else roundi(h*.26)+fall*3
	var level:=int(h*.38) if fall<0 else int(h*.30)
	# Feather rows fan apart during the telegraph, then break away at death.
	if fall<4:
		for s:int in [-1,1]:
			var span:=roundi(7+absf(f)*6.)+(3 if cast else 0)+maxi(fall,0)*2
			var x:=cx+s*span-roundi(delta*4.)
			var tip:=level-15+sway-(4 if cast else 0)+maxi(fall,0)*4
			if guard:
				shaft(im,Vector2i(cx,level),Vector2i(x+6*s,tip+6),PEARL,7)
				stamp(im,GUARD,x,tip+8,bone,s)
				stamp(im,PYLON,x-6,tip+8,COPPER,1,power)
			else:
				for row in (4 if queen else (2 if cantor else 1)):
					var dx:=x+s*(5-row*3)
					stamp(im,QUILL,dx,tip+row*(8 if cast else 6),bone if row%2==0 else PEARL,s,power)
					if row==0:shaft(im,Vector2i(cx,level),Vector2i(dx+s*9,tip+8),COPPER,4)
				stamp(im,KEEL,x,level+9+sway,PEARL,s,power)
	if fall<0 and (queen or guard):
		var radius:=19 if queen else 15
		for i in 104:
			var deg:=TAU*i/104.
			var x:=cx+int(cos(deg)*radius*(.54+.46*absf(f)))
			var y:=helm+6+int(sin(deg)*radius)
			if y<0 or y>=h-1 or x<0 or x>=im.get_width():continue
			im.set_pixel(x,y,Color(COPPER[7 if i%13 else 4]))
			im.set_pixel(x,y+1,Color(power[5 if seal else 3]))
	# Keep the WAD gait, shoulder anatomy, highlights, blood and native fall.
	# In flight, tapered greaves replace the grounded shins.
	for y in h:
		for x in w:
			var col:=src.get_pixel(x,y)
			if col.a<.5:continue
			var edge:=absf((30+x-cx)/maxf(1.,h*.21))
			if not guard and fall<0 and y>h*.59 and (edge>1.16 or y>h*(.88-edge*.24)):continue
			if fall<0 and col.r>col.b*1.17:
				var light:=clampi(roundi(col.get_luminance()*9.),0,7)
				col=Color((COPPER if guard else (RUST if cantor and y>level else PEARL))[light])
			im.set_pixel(x+30,y,col)
	if fall>=4:return im
	if fall<0:
		for s:int in [-1,1]:
			var dx:=cx+roundi(s*int(guard)*5.+f*s*10.)
			stamp(im,GUARD,dx,level-7+sway,PEARL,s,power)
			if not guard:
				for i in (3 if queen else 2):
					stamp(im,KEEL,cx+s*i*4,roundi(h*.67)-i*3+sway,COPPER if i==1 else PEARL,s,power)
			if cast and not drone:stamp(im,PYLON,cx-6+s*19,level+5+sway,COPPER,1,power)
		if guard:
			for i in 4:stamp(im,RIB,hub-9,level+1+i*4,COPPER,1,power)
	if fall<2:
		if f>-.37:
			stamp(im,AEGIS,hub-8,level-3,PEARL if guard else COPPER,1,power)
			stamp(im,VISOR if drone else MASK,hub-7,crown-6,PEARL if not guard else COPPER,1,RUST if cast and not queen else power)
			if queen or cantor:
				for s in [-1,1]:stamp(im,GUARD,hub+3*s,crown-9,COPPER,s)
		else:stamp(im,AEGIS,cx-8,helm-3,bone,1,AZURE)
	return im
