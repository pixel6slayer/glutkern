extends RefCounted
# Structural adjuncts. Reserve the complete footprint, not just the door
# centres. Long public buildings have a rear circulation path. Where a quay
# or an asteroid would be inappropriate, use the adjoining bay instead.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const OPEN=["moarthu","cdkovzm","hqliws","cpmfst","ocvrlh"]
const NAMES=[{"m":"MARKT","o":"ARCHIV","a":"WOHNEN","r":"GLEIS","t":"GATE","h":"AMT","u":"UMSTIEG"},{"c":"SCAN","d":"WERFT","k":"SPIND","o":"FUNK","v":"FRACHT","z":"BRENNER","m":"ZIEL"},{"h":"LUKE","q":"ISOLAT","l":"PROBEN","i":"NOTFALL","w":"NOTLUKE","s":"SCANNER"},{},{}]
static func choose(m,r:Dictionary)->Vector3:
	var z:int=m.z
	if not r.key in OPEN[z]:return Vector3.ZERO
	var a=m.a
	var walls:Array=[X,-X,-Z,Z]
	for j in 4:
		var out:Vector3=walls[(m.a.index+r.id+j)%4]
		if out in r.ports or (r.id==0 and out==Z):continue
		var across:Vector3=out.cross(U)
		var width:float=(r.half*across).length()
		if width<13.:continue
		var center:Vector3=r.p+r.half*out
		var deep:float=[7.8,9.3,10.4,8.2,11.2][z]-(1.4 if r.size%2 else 0.)
		var fit:Rect2=rect(center+out*deep*.5,across*(width-.8)+out*(deep*.5))
		var ok:=true
		for k in a.lots.size():
			if k!=r.id and fit.grow(1.34).intersects(a.lots[k]):ok=false
		for annex in a.wings:
			if annex.bounds.grow(1.34).intersects(fit):ok=false
		for e in a.links:
			var swept:Rect2=rect((e.a+e.b)*.5,(e.a-e.b)*.5+e.axis.cross(U)*7.3)
			if swept.intersects(fit):ok=false
		if not ok:continue
		var x:float=minf(width-4.9,12.7)
		var way:Array[Vector3]=[]
		for s in [-1,1]:
			var foot:Vector3=center+across*x*s
			way.append(foot-out*1.95)
			way.append(foot+out*(deep*.56))
		var wing={"id":r.id,"bounds":fit,"p":center,"x":x,"d":deep,"path":[way[0],way[1],way[3],way[2]],"out":out}
		a.wings.append(wing)
		r.wing=wing
		build(m,r,wing,width)
		return out
	return Vector3.ZERO
static func rect(p:Vector3,h:Vector3)->Rect2:
	var s:=Vector2(absf(h.x),absf(h.z))
	return Rect2(Vector2(p.x,p.z)-s,s*2.)
static func build(m,r:Dictionary,b:Dictionary,w:float)->void:
	m.frame(b.p,-b.out)
	var d:float=b.d
	var x:float=b.x
	var z:int=m.z
	var cl:float=[4.64,6.45,5.1,7.44,6.61][z]
	var tile:String=r.skin[1]
	var paving:String=["FLAT5_1","STEP1","CEIL3_3","RROCK15","FLAT23"][z]
	var jamb:float=2.76
	var sill:float=4.2
	var partition:=x-jamb
	m.brick(m.pos(0,-.42,-d*.5),Vector3(w*2.-1.,.84,d+.012),paving,m.rot,true)
	m.brick(m.pos(0,cl*.5,-d),Vector3(w*2.-.81,cl,.63),tile,m.rot,true)
	m.brick(m.pos(0,cl+.32,-d*.5),Vector3(w*2.-.7,.64,d+.65),r.skin[2],m.rot,true)
	# Two openings, a window onto the side route and load-bearing jambs.
	for s in m.SIDES:
		m.brick(m.pos((w-.74)*s,cl*.5,-d*.5),Vector3(.66,cl,d),tile,m.rot,true)
		var span:float=w-x-jamb
		m.brick(m.pos((w-span*.5)*s,cl*.5,-.35),Vector3(span,cl,.72),tile,m.rot,true)
		m.brick(m.pos((partition+1.98)*.5*s,sill*.5,-.35),Vector3(partition-1.98,sill,.72),tile,m.rot,true)
		m.part(x*s,sill,-.36,5.62,.39,1.63,m.edge)
		m.part(x*s,sill-.19,.49,4.76,.112,.14,"district")
		m.part(x*s,.032,-d*.5,.16,.03,d,"lane" if z<2 else "rim")
		for t in m.SIDES:m.part(x*s+jamb*t,2.,.13,.19,4.18,.54,m.edge)
		if z<=2:m.sign_at(NAMES[z][r.key],s*x,3.54,.35,3.46)
		else:m.hoop(m.pos(s*x,2.1,0),2.73,.46,.99,"BRONZE2" if z==4 else "MARBLE3",m.rot,10,PI)
	m.brick(m.pos(0,1.12,-.36),Vector3(3.96,2.24,.75),m.edge,m.rot,true)
	m.brick(m.pos(0,(cl+sill)*.5,-.36),Vector3(2.*w,cl-sill,.74),tile,m.rot,true)
	m.part(0,2.22,-.36,4.31,.1,1.11,"district")
	for i in 3:
		m.frame(b.p-b.out.cross(U)*x*(i-1)-b.out*(-d+.36),-b.out)
		m.b.wall(m,r,i)
	m.frame(b.p,-b.out)
	if z==0 and r.key in ["m","o","a","h"]:
		# Stockroom shelving and split countertop facing a display window.
		for s in m.SIDES:
			for j in 3:
				m.part(s*(2.33+j*1.38),1.46,-d+1.18,1.32,2.9,.76,"PANBOOK" if r.key!="m" else "PANCASE1")
			m.part(2.23*s,.64,-1.23,3.25,1.31,1.19,"WOODMET2")
	elif z==1:
		for j in 5:
			m.part(0,cl-.44,-1.2-j*1.1,1.72*x,.41,.42,"METAL1")
			if j%2==0:m.part(0,cl-.64,-1.2-j*1.1,1.5*x,.12,.19,"district")
	elif z==2:
		for s in m.SIDES:
			for i in range(-2,3):
				m.part(i*x*.5,cl-.38,-d*.5+s*2.,.61,.27,2.6,"rim" if i%2 else "SILVER3")
	elif z>=3:
		for i in range(-2,3):
			m.hoop(m.pos(i*x*.46,cl-3.13,-d*.48),3.12,.37,.44,tile,m.rot*Basis(U,PI*.5),8,PI)
	m.light(m.pos(0,cl*.63,-d*.54),m.a.trim_color,5.4,d+2.)
static func band(m,p:Vector3,d:Vector3,w:float,k:String,y:=.021):
	var along:=d.normalized()
	m.brick(p+d*.5+U*y,Vector3(w,.022,d.length()),k,Basis(along.cross(U),U,-along))
static func weave(m,r:Dictionary)->void:
	var z:int=m.z
	var a=m.a
	var p:Vector3=r.p
	var axis:Vector3=r.axis
	var normal:Vector3=axis.cross(U)
	var x:float=(r.half*normal).length()
	var d:float=(r.half*axis).length()
	var key:String=r.key
	var floor_mark:Vector3=p-axis*d
	var away:Vector3=axis
	if r.id<a.links.size():away=a.links[r.id].axis
	var path:Array=[[floor_mark,axis*d],[p,r.half*away]]
	if z==0 and key in ["s","b","a","r","u","t","f"]:
		var rail:=key in ["r","u"]
		for row in path:
			var f:Vector3=row[1].normalized()
			var n:=f.cross(U)
			var long:float=row[1].length()
			var start:Vector3=row[0]
			for s in m.SIDES:
				if rail:
					for k in m.SIDES:band(m,start+n*(3.92*s+.89*k),row[1],.15,"METAL3",.037)
					for i in int(long/1.35):band(m,start+n*(s*3.92-1.17)+i*1.35*f,n*2.34,.32,"WOOD3",.011)
				else:
					band(m,start+n*6.28*s,row[1],.24,"STEP2")
					band(m,start+n*.163*s,row[1],.115,"lane")
					for i in int(long/4.):band(m,start+n*3.36*s+f*(.65+i*4.),f*1.89,.165,"SHAWN3")
			if not rail:
				for i in range(-6,7):band(m,start+f*2.3+n*i*.81,f*2.34,.48,"CEMENT4",.046)
		if rail:
			for s in m.SIDES:
				band(m,floor_mark+normal*s*6.2,axis*2.*d,.51,"lane")
				for i in range(-1,2):
					var post:Vector3=p+normal*s*6.72+axis*d*.62*i
					m.strut(post+U*4.32,post+U*8.9,.19,"METAL3")
					m.brick(post+U*4.31,Vector3(1.78,.53,.27),"district")
		else:
			for s in m.SIDES:
				band(m,floor_mark+normal*s*8.45,axis*d*2.,3.55,"FLAT5_4",.013)
			if key in ["s","f"] and d>=17.:
				for j in [-1,1]:
					m.frame(p+normal*8.47*j+axis*d*.53,-normal*j)
					m.b.car(m,0,0,.92)
	elif z==1:
		for s in m.SIDES:
			band(m,floor_mark+normal*s*3.1,axis*2.*d,1.32,"STEP1")
			for i in range(-2,3):
				var plate:Vector3=p+normal*s*3.11+axis*d*(i*.36)
				band(m,plate-normal*.75-axis*.46,axis*1.04+normal*1.24,.32,"lane",.042)
		if key in ["d","z","g","p","v"]:
			m.hoop(p+U*.025,5.5,.28,.04,"lane",Basis(X,PI/2),24)
			for s in m.SIDES:
				var beam=p+U*(r.ceil-1.27)+normal*x*.62*s
				m.brick(beam,Vector3(.72,.72,2.*d),"SUPPORT3",Basis(normal,U,-axis))
				for side in m.SIDES:
					var v=beam+axis*(d-2.)*side
					m.strut(v,v+U*1.6,.41,m.edge)
					m.strut(v,v+normal*s*x*.37-U*1.6,.61,m.edge)
			var girder:Vector3=p+axis*d*.32+U*(r.ceil-1.98)
			m.strut(girder+normal*x*.67,girder-normal*x*.67,.91,"TEKBRON2")
			m.brick(girder+normal*3.-U*.49,Vector3(2.46,1.22,2.45),"rust")
			if r.lid:
				m.strut(girder+normal*3.,girder+normal*3.-U*2.88,.12,"ink")
				m.hoop(girder+normal*3.-U*3.44,.55,.19,.25,"BRONZE2",Basis(normal,U,-axis),8,PI*1.6)
	elif z==2:
		for row in path:
			var v:Vector3=row[1]
			var n:=v.normalized().cross(U)
			for s in m.SIDES:
				band(m,row[0]+n*2.35*s,v,.64,"SILVER3")
				band(m,row[0]+n*2.34*s,v,.089,"rim",.042)
				for k in int(v.length()/4.1):band(m,row[0]+n*3.32*s+v.normalized()*(k*4.1+1.),n*s*1.35,.49,"TEKWALL4")
		if key in ["q","l","i","r","h"]:
			for j in [-1,1]:
				var side:Vector3=p+axis*d*.52*j
				m.hoop(side+U*(r.ceil-4.45),4.3,.52,.86,"SHAWN2",Basis(normal,U,-axis),10,PI)
				for s in m.SIDES:
					var o:Vector3=side+U*(r.ceil-4.45)+normal*4.37*s
					m.strut(o,o+normal*x*.51*s-U*1.46,.63,"SILVER3")
					m.strut(o+normal*x*.51*s-U*1.46,o+normal*x*.51*s+U*4.45,.62,"SILVER1")
	elif z==3:
		for row in path:
			var v:Vector3=row[1]
			var edge:=v.normalized().cross(U)
			for s in m.SIDES:
				band(m,row[0]+edge*3.1*s,v,1.23,"SKSPINE2" if key in ["n","t"] else "ROCKRED2")
				for j in int(v.length()/3.):band(m,row[0]+edge*3.18*s+v.normalized()*(j*3.+1.47),edge*1.22*s,.24,"magma",.033)
		var size:=minf(d,x)*.324
		var bits:=7 if key in ["l","b","n","t"] else 10
		m.hoop(p+U*.026,size,.33,.041,"CRACKLE2",Basis(X,PI/2),bits)
		if key in ["c","s","f","p"]:
			for i in bits:
				var v:Vector3=Vector3(sin(TAU*i/bits),0,cos(TAU*i/bits))
				band(m,p-v*size*.73,v*size*1.46,.08,"magma",.056)
		if key in ["l","b","n","m"]:
			for s in m.SIDES:
				var root:Vector3=p+normal*x*.66*s-axis*d*.44
				m.stand_at(root,"TRED" if key!="b" else "TGRN",.061)
	elif z==4:
		var gold="BRONZE2"
		var size:=minf(x,d)*.51
		for s in m.SIDES:
			var hub:Vector3=p+axis*d*.43*s
			m.hoop(hub+U*.023,size*.79,.42,.045,gold,Basis(X,PI/2),16)
			m.hoop(hub+U*.037,size*.76,.11,.041,"district",Basis(X,PI/2),16)
			var basilica:bool=key in ["h","r","p","t","g"]
			if basilica:
				var spans:=Basis(normal,U,-axis)
				from_quay(m,hub,spans,size,1 if s>0 else 0,key=="g")
		for row in path:
			var v:Vector3=row[1]
			for s in m.SIDES:band(m,row[0]+v.normalized().cross(U)*s*2.14,v,.81,"MARBGRAY" if key!="g" else "RROCK18",.018)
static func from_quay(m,hub:Vector3,angle:Basis,rad:float,outer:int,garden:bool)->void:
	var span:=rad*.89+1.6
	for s in m.SIDES:
		var seat:Vector3=hub+angle.x*s*span
		var h:=span*(.88+.06*outer)
		m.corner(seat,Vector3(1.13,h,1.13),"MARBGRAY" if garden else "SHAWN3",0.)
		m.brick(seat+U*.51,Vector3(1.69,1.03,1.94),"BRONZE2",angle)
		m.strut(seat-angle.x*.49*s,seat+U*h-angle.x*.49*s,.126,"signal")
		m.brick(seat+U*h,Vector3(1.69,1.,1.94),"BRONZE3",angle)
		if garden:
			m.frame(seat+U*h,angle.z)
			m.b.tree(m,0.,0.,0.,.77)
	m.hoop(hub+U*span*(.88+.06*outer),span,.92,1.39,"MARBGRAY" if garden else "SHAWN2",angle,18,PI)
	m.hoop(hub+U*span*(.88+.06*outer),span-.45,.21,1.11,"district",angle,18,PI)
