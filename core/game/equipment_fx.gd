extends RefCounted
# Small native-size pixel frames shared by the world, pickups and draft.
# All moving elements use the existing bounded transient list.
var fx:Node3D
var icons:Dictionary={}
var waves:Dictionary={}
var chips:Array[Texture2D]=[]
const STEEL=["00000000","14151c","353648","6b7783","cad6cf","704029","ff581c","ffb62e","fff6b8"]
const RIME=["00000000","102337","1d3e61","536d89","bbddef","2064b0","249be1","72eeff","f4ffff"]

func tile(rows:Array,palette:Array)->Texture2D:
	var im:=Image.create_empty(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():im.set_pixel(x,y,Color(palette[int(rows[y][x])]))
	return ImageTexture.create_from_image(im)

func setup(cache:Node3D)->void:
	fx=cache
	make_fire()
	icons.frag=tile([
	"00000111111100000","00001444323311000","00001332211123100","00001111111013100",
	"00013433432101210","00143768767310121","01331656665121011","01221222212121000",
	"01343433433221000","01221221221211000","01476778767651000","01221221221211000",
	"01332332332221000","00121221221110000","00011111111100000"],STEEL)
	icons.i1=tile([
	"00000001110000000","00000013431000000","00000147773100000","00001433833210000",
	"00013677877631000","00136765856763100","01477875857876210","01366877877865210",
	"01255888888855210","01366877877866210","01276775857775210","00136765856763100",
	"00012677877621000","00001233833210000","00000127772100000","00000012321000000","00000001110000000"],RIME)
	chips.append(tile(["080","787","676","565","050"],STEEL))
	chips.append(tile(["00080","00780","04760","08760","47650","76520","65000","50000"],RIME))
	for cold in [false,true]:
		var seq:Array[Texture2D]=[]
		for i in 6:seq.append(front(float(i)/5.,cold))
		waves[cold]=seq

func front(t:float,cold:bool)->Texture2D:
	var im:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	var ramp:=RIME if cold else STEEL
	var radius:=8.+21.*(1.-pow(1.-t,2.))
	for y in 64:
		for x in 64:
			var p:=Vector2(x-31.5,y-31.5)
			var theta:=p.angle()
			var ridge:=pow(absf(cos(theta*6.)),9.)
			var grain:=float(posmod(x*y+7*x+13*y,17))*.055
			var edge:=radius+(ridge*7.-4. if cold else 1.6*sin(theta*9.+t)+sin(theta*13.))
			var d:=edge-p.length()-grain*2.
			var level:=0
			if d>0. and d<3.6-2.*t:level=8 if d<1.3 else 6
			elif cold and d>0. and ridge>.62+t*.29 and d<14.-t*9.:level=7 if ridge>.89 else 5
			elif d>0. and d<7.-5.*t and grain>.63:level=5
			elif p.length()<10.-14.*t:level=8
			if level!=0:im.set_pixel(x,y,Color(ramp[level]))
	return ImageTexture.create_from_image(im)

func launch(pos:Vector3,cold:bool)->Sprite3D:
	var s:Sprite3D=fx.sprite("ember",pos,.018)
	s.texture=icons.i1 if cold else icons.frag
	fx.local_light(s,Color("53cbff" if cold else "ff813c"),3.2,2.35)
	return s

func animate(s:Sprite3D,frames:Array,duration:float,v:Vector3,growth:float,light:Color,power:float,radius:float)->void:
	s.texture=frames[0]
	fx.transient(s,duration,v,growth)
	var e:Dictionary=fx.entries.back()
	e.frames=frames
	if power>0.:
		e.light=fx.local_light(s,light,power,radius)
		e.flux=power

func burst(p:Vector3,cold:bool)->void:
	var s:Sprite3D=fx.sprite("ember",p,.056 if cold else .049)
	animate(s,waves[cold],.42 if cold else .31,Vector3.UP*.45,.45,Color("59cfff" if cold else "ff8936"),22. if cold else 15.,6.)
	scatter(p,cold,16,7.)

func scatter(p:Vector3,cold:bool,count:int,speed:float)->void:
	for i in count:
		var s:Sprite3D=fx.sprite("ember",p,fx.rnd.randf_range(.013,.029))
		s.texture=chips[int(cold)]
		var angle:float=i*2.4+fx.rnd.randf_range(-.25,.25)
		var v:=Vector3(cos(angle),fx.rnd.randf_range(-.18,1.1),sin(angle))
		fx.transient(s,fx.rnd.randf_range(.24,.54),v*speed*fx.rnd.randf_range(.4,1.),-.38)
		fx.entries.back().gravity=13.

# Layered, tapering hot cores and a torn red edge. Precompute once instead
# of sampling noise or creating materials per jet particle.
var tongues:Array[Texture2D]=[]
func make_fire()->void:
	var heat:=["440f21","98201a","df3816","ff651a","ff9e1d","ffd65a","fff2aa","fffee3"]
	for i in 8:
		var im:=Image.create_empty(32,40,false,Image.FORMAT_RGBA8)
		for y in 40:
			var h:=1.-y/39.
			for x in 32:
				var p:=x-15.5+h*(3.*sin(h*8.+i*.72)+2.*cos(h*14.-i))
				var flicker:=sin(p*.62+h*4.+i*.65)*.17+sin(p*1.07+h*7.-i*.43)*.13
				var edge:=absf(p)/15.+pow(h,1.9)+pow((1.-h),9.)+flicker*h
				edge+=sin(x*1.7+y*.73+i)*.047
				if edge<.97:
					var v:=clampi(floori((1.03-edge)*11.),0,7)
					im.set_pixel(x,y,Color(heat[v],.68 if v<2 else .96))
		tongues.append(ImageTexture.create_from_image(im))
	for tier in [2,3]:
		var im:=Image.create_empty(24,28,false,Image.FORMAT_RGBA8)
		im.blit_rect(tile(["0011111111111100","0124432443244310","0123322332233210","0111111111111110","0126762676267610","0125552555255510","0011111111111100"],STEEL).get_image(),Rect2i(0,0,16,7),Vector2i(4,21))
		var flame:=tongues[1].get_image()
		flame.resize(17,21,Image.INTERPOLATE_NEAREST)
		im.blit_rect(flame,Rect2i(0,0,17,21),Vector2i(4,1))
		for k in tier:im.fill_rect(Rect2i(13-2*tier+k*4,25,2,2),Color("fff09b"))
		icons["f%d"%tier]=ImageTexture.create_from_image(im)

func jet(c:Node,origin:Vector3,forward:Vector3,reach:float,wide:bool)->void:
	var right:Vector3=c.h.eye.global_basis.x
	var up:Vector3=c.h.eye.global_basis.y
	var muzzle:=origin+forward*.42-right*.24-up*.15
	if c.cast_segment(origin,muzzle,false).wall:return
	var fan:=.82 if wide else .65
	for i in 17:
		var side:=float((i+2)%5-2)*.5
		var axis:Vector3=(forward+right*(side*fan+.06)+up*(.07+.12*sin(2.4*i))).normalized()
		var path:float=c.cast_segment(muzzle,muzzle+axis*reach,false).travel
		if path<.16:continue
		var speed:=13.6-i*.54
		var life:=minf(path/speed,.55)
		var spr:Sprite3D=fx.sprite("ember",muzzle,.005+.001*(i%3),Color(1.13,1.,.96,.79))
		var seq:Array=tongues.slice(i%8)+tongues.slice(0,i%8)
		animate(spr,seq,life,axis*speed,6.*life/.55,Color("ff6820"),13. if i==0 else 0.,4.7)
		if i>=13:continue
		var spark:Sprite3D=fx.sprite("ember",muzzle,.009,Color(1.4,1.2,1.))
		spark.texture=chips[0]
		fx.transient(spark,life,axis*speed*.92+up*fx.rnd.randf_range(.15,2.),.44)
