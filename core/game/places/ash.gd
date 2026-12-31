extends RefCounted
const SKINS={
"l":"RROCK03 ROCKRED3 RROCK01 FIRELAV2","c":"DEM1_5 MARBLE2 DEM1_6 MARBFAC3","n":"FLAT5_7 SKSPINE1 RROCK14 SK_LEFT","p":"FLOOR7_2 STONE6 FLAT5_8 SP_DUDE2","t":"SFLR6_1 SKINLOW SKSPINE2 SKINFACE","a":"RROCK12 METAL7 SFLR7_1 BRONZE4","f":"FLAT5_4 GSTONE1 DEM1_4 GSTGARG","m":"RROCK04 SKINMET1 SKINSYMB SP_FACE1","b":"RROCK17 GSTVINE2 GRNROCK BROVINE2","s":"DEM1_1 MARBLE1 DEM1_3 MARBFACE"}
const DEBRIS=["CBRA","POL2","TRE1","SMIT","COL4","SKUL","CEYE","POL1","TRED","TGRN"]
func wall(m,r,i):
	if r.key in ["p","m"]:
		m.panel(0,2.1,.13,4.24,4.2,["SP_DUDE1","SP_DUDE5","SP_FACE2"][i],.26)
		for j in range(-4,5):m.part(j*.57,2.26,.55,.09,4.47,.12,"METAL1")
		for y in [.31,4.32]:m.part(0,y,.55,5.21,.26,.44,"METAL7")
		if r.key=="m":
			for j in 2:
				m.hoop(m.pos(2.69*(1 if j else -1),4.77,.67),1.2,.43,.83,"BRONZE3",m.rot,12)
				for k in 3:m.spin(m.part(2.69*(1 if j else -1),4.77,.99,.23,2.38,.42,"METAL5",k*1.047),m.Z,.71*(1 if j else -1))
	elif r.key in ["c","f","s"]:
		m.panel(0,2.47,.33,3.83,4.96,"MARBFAC4" if i==1 else "GSTLION",.15)
		m.hoop(m.pos(0,4.85,.54),2.21,.62,1.31,"MARBGRAY",m.rot,9,PI)
		for j in m.SIDES:
			m.part(2.21*j,2.42,.51,.69,4.89,1.28,"MARBLE3")
			m.stand(j*1.43,0,1.06,"CBRA")
	elif r.key in ["t","n"]:
		for j in range(-3,4):
			m.part(j*1.11,2.43,.55,.79,5.7,1.03,"SKSPINE1",.29)
			m.part(j*1.11-.9,5.49,1.18,.72,1.94,.97,"SKSPINE2",-.48)
	else:
		for j in range(-2,3):
			var ht=3.+1.8*cos(float(j+i))
			m.part(j*1.36,ht*.46,.49,1.67,ht,1.39,r.skin[1],j*.086)
		m.stand(.21,0,1.34,"TRE2" if r.key=="b" else "TRED","A" if r.key=="b" else "ABCD",.058)
func landmark(m,r):
	match r.key:
		"t","n":
			# The nave fits between the vertebrae. The ribs vault the path.
			var dx:float=r.half.x*.81
			for i in range(-2,3):
				var mid=r.p+m.Z*(r.half.z*.335*i)
				for s in m.SIDES:
					var v=mid+m.X*s*dx
					# Leave the whole side entrance open. Keep the hanging ribs
					# on a transverse lintel instead of running through the eye.
					var threshold:bool=m.X*s in r.ports and absf(mid.z-r.p.z)<7.44
					if threshold:
						m.strut(v+m.U*5.34,v+m.U*6.,1.22,"SKSPINE2")
						if i==0:
							var reach:float=minf(r.half.z*.67, maxf(7.5,r.half.z*.335))
							m.strut(v-m.Z*reach+m.U*5.86,v+m.Z*reach+m.U*5.86,1.08,"SKSPINE1")
					else:m.strut(v-m.U,v+m.U*6.,1.22,"SKSPINE2")
					m.strut(v+m.U*6.,v-m.X*s*dx*.32+m.U*10.,1.12,"SKSPINE1")
					m.strut(v-m.X*s*dx*.32+m.U*10.,mid+m.U*11.46,.86,"SKINLOW")
				m.brick(mid+m.U*11.43,Vector3(3.43,2.15,r.half.z*.44),"SKSPINE1")
			m.corner(m.loc,Vector3(5.23,2.43,3.18),"SKSPINE2",m.heading)
			m.panel(0,2.36,1.61,4.62,4.66,"SKINFACE",.11)
			for j in m.SIDES:m.part(j*2.52,3.42,0,.64,4.71,.89,"SKSPINE1",-.34*j)
		"a":
			m.corner(m.loc,Vector3(6.11,2.05,3.88),"METAL4",m.heading)
			m.hoop(m.pos(0,3.2,1.83),2.24,.86,2.13,"BRONZE3",m.rot,10)
			m.panel(0,3.21,1.45,3.91,3.65,"METAL7")
			m.part(0,3.38,1.53,3.18,.28,.09,"district",-.19)
			for j in m.SIDES:
				m.part(j*3.,2.52,0,1.72,4.,3.55,"TEKGREN2",-.28*j)
				m.part(j*3.,2.8,1.88,.41,3.31,.27,"BRONZE2",-.28*j)
		"c","s","f":
			m.corner(m.loc,Vector3(6.28,1.35,3.11),"MARBGRAY",m.heading)
			for i in range(-3,4):
				var h=8.21-absf(i)*1.28
				m.tube(i*.86,h*.5,0,.36,h,"MARBLE3")
				m.tube(i*.86,h-.35,0,.38,.38,"BRONZE2")
			m.hoop(m.pos(0,4.89,.71),2.2,.22,.38,"district",m.rot,12)
			m.panel(0,4.43,.95,2.21,3.31,"MARBFAC2",.45)
			m.stand(0,1.35,1.3,"CEYE","ABC",.044)
			for s in m.SIDES:m.stand(2.59*s,1.36,.91,"TGRN","ABCD",.046)
			m.light(m.pos(0,2.67,2.4),Color("67edb9"),5.,11.)
		"m","p":
			m.corner(m.loc,Vector3(5.3,1.57,3.12),"METAL7",m.heading)
			for i in m.SIDES:
				m.strut(m.pos(i*2.46,0,.82),m.pos(i*2.14,8.,0),.81,"STONE5")
				for j in 11:m.hoop(m.pos(i*1.89,2.+j*.64,0),.36,.12,.17,"rust",m.rot*Basis(m.U,1.3*(j%2)),5)
			m.part(0,8.04,0,5.74,.81,1.63,"BRONZE4")
			m.panel(0,4.55,.33,3.12,3.53,"SP_DUDE7" if r.key=="p" else "FIRELAV3",.67)
			m.light(m.pos(0,3.,1.6),Color("ff5213"),6.6,9.)
		_:
			for i in range(-2,3):
				var h=1.3+float((i+2)*7%5)
				m.corner(m.pos(i*1.3,0,.36*cos(i)),Vector3(1.6,h,2.55),r.skin[1],m.heading+.14*i)
				m.part(i*1.33,h,.15,1.53,1.05,2.52,r.skin[1],i*.31)
			if r.key=="b":
				m.stand(0,0,1.86,"TRE1","A",.094)
				m.water(r.p-m.U*4.,r.half.x*2.+4.,r.half.z*2.+4.,"NUKAGE1",.26)
			else:
				m.panel(0,1.31,1.96,2.34,2.62,"FIRELAVA",1.24)
				m.light(m.pos(0,1.53,2.),Color("ff4a19"),7.2,9.)
func cover(m,r,side):
	m.corner(m.loc,Vector3(2.95,2.11,2.7),r.skin[1],m.heading)
	m.part(0,2.09,0,2.98,.54,2.77,"ROCK4" if r.key in ["l","b"] else "MARBGRAY",.15*side)
	m.stand(0,2.42,0,"POL2" if side<0 else "CBRA")
func far_side(t,p,n,h,w,b,i):
	var u=Vector3.UP
	var q=p-u*10.
	for j in 4:t.span(q+u*(h*(j*.24-.1)),Vector3(w*(1.71-.38*j),h*.39,w*(1.81-.38*j)),"rock" if i%4 else "ink",b*Basis(Vector3.BACK,.08*(j-1)))
	if not i%4:
		for j in [-1,1]:
			t.strut(q+u*h*.69,q+u*h+b.x*w*j*.57,1.2,"rust")
		t.span(q+u*h*.57+n*-.68*w,Vector3(.68,6.,.4),"blood",b)
