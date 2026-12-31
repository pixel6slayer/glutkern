extends RefCounted
const SKINS={
"l":"FLOOR0_7 SILVER2 CEIL4_2 COMPBLUE","q":"FLAT23 SPACEW2 CEIL3_3 SPCDOOR2","r":"FLAT14 TEKWALL4 CEIL5_1 LITEBLU4","h":"FLOOR5_3 SPACEW4 CEIL4_3 SPCDOOR3","a":"FLOOR4_8 SHAWN3 CEIL3_5 LITEBLU1","b":"RROCK09 ASHWALL6 RROCK10 ROCK1","w":"CEIL5_2 SPACEW3 METAL1 SPCDOOR4","f":"SLIME14 SKINMET2 SKSNAKE1 SKINLOW","s":"FLAT19 COMPBLUE FLAT14 COMPWERD","i":"FLAT22 SILVER1 TLITE6_5 COMPSTA1"}
const DEBRIS=["COLU","POL3","ELEC","TBLU","POL2","POL5","COLU"]
const MARK={"l":"BIO","q":"SEAL","r":"ION","h":"LOCK","a":"EVA","b":"ORE","w":"SOS","f":"BREACH","s":"ARRAY","i":"ICU"}
func wall(m,r,i):
	m.sign_at(MARK[r.key]+"/"+str(i+1),0,4.32,.56,4.35)
	if r.key in ["q","l","i"]:
		m.panel(0,1.98,.17,6.42,3.8,"COMPBLUE",.47)
		for j in m.SIDES:
			m.part(3.21*j,1.97,.41,.42,4.08,.61,"SHAWN2")
			m.part(2.84*j,1.97,.51,.12,3.45,.18,"cool")
		if r.key=="q":
			for j in 9:
				if i==1 and j>2 and j<6:continue
				m.part(.63*(j-4),1.86,.97,.12,3.76,.11,"METAL5")
			m.stand(.44,0,.81,"POL3","A",.041)
		elif r.key=="l":
			m.stand(0,.27,.54,"BOSS","ABCD",.031)
			for k in range(1,6):m.part(0,.65*k,.76,5.95,.043,.04,"arc38")
		else:
			m.part(0,.66,1.04,4.76,.93,1.64,"SILVER3")
			m.stand(.8,1.13,1.02,"POL5")
			m.panel(-1.41,1.84,.77,1.8,1.1,"COMPSTA2",.48)
	elif r.key=="f":
		for j in range(-4,5):
			m.strut(m.pos(j*.89,0,.64),m.pos(j*.68+1.,4.7,.3),.69,"SKSPINE2")
		m.stand(0,0,1.4,"CEYE","ABC",.061)
	elif r.key in ["a","s","r"]:
		m.hoop(m.pos(0,2.1,.54),1.92,.34,.45,"SHAWN3",m.rot)
		for j in 4:m.spin(m.part(0,2.1,.58,.21,3.5,.17,"LITEBLU1",j*.7854),m.Z,.46)
	else:
		m.panel(0,1.96,.29,5.75,3.81,"SPCDOOR2" if i%2 else "SPCDOOR4")
		for j in m.SIDES:m.part(j*3.,1.98,.42,.33,4.,.49,"SILVER3")
func landmark(m,r):
	match r.key:
		"l","q","i":
			m.corner(m.loc,Vector3(5.11,.85,3.3),"METAL4",m.heading)
			for i in m.SIDES:
				for y in [1.,5.22]:
					m.tube(i*1.35,y,0,1.12,.51,"SILVER1")
					m.tube(i*1.35,y+.16,0,1.16,.11,"arc38")
				m.panel(i*1.35,3.1,-.82,2.2,3.84,"COMPBLUE",.82)
				m.stand(i*1.35,1.24,0,"BOS2" if i>0 else "SKEL","ABCD",.036)
				for s in m.SIDES:m.part(i*1.35+s*.89,3.1,.46,.11,4.05,.17,"SHAWN2")
				for j in 5:m.part(i*1.35,1.48+j*.81,.944,1.91,.039,.037,"arc38")
			m.light(m.pos(0,2.4,1.37),Color("5ae8ff"),5.,9.)
		"r","s","a":
			m.corner(m.loc,Vector3(4.,1.34,3.23),"SPACEW3",m.heading)
			if r.key=="r":
				m.tube(0,4.,0,1.08,5.38,"LITEBLU4")
				for j in 6:m.tube(0,1.62+j*.94,0,1.32,.21,"SILVER3")
			else:
				m.part(0,3.11,0,.47,4.,.62,"METAL7")
				for i in m.SIDES:
					m.part(i*2.35,4.,0,4.2,2.87,.31,"COMPBLUE",i*.08)
					for j in 6:m.part(i*(.26+j*.83),4.,.25,.072,3.21,.1,"SHAWN3")
			for j in 3:m.hoop(m.pos(0,4.,0),2.08+j*.28,.14,.22,"arc38" if j==1 else "SHAWN2",m.rot*Basis(m.U,(j-1)*.52))
			m.light(m.pos(0,4.,2.),Color("9560ff"),6.6,10.)
		"b","f":
			for j in range(-1,2):
				m.corner(m.pos(j*1.81,0,.13*j),Vector3(2.,2.26+sin(2.2*j+1.)*1.45,3.3),r.skin[1],m.heading+j*.31)
				m.part(j*1.81,2.0,.07,2.24,2.46,2.4,"ROCK4" if r.key=="b" else "SKINFACE",.4*j)
			if r.key=="f":
				m.stand(0,3.74,0,"CEYE","ABC",.054)
				for j in 5:m.strut(m.pos(0,2.84,0),m.pos(j*2.61-5.22,0,2.32),.43,"SKSNAKE2")
		_:
			m.corner(m.loc,Vector3(6.76,1.96,2.92),"SPACEW2",m.heading)
			m.part(1.34,2.42,0,3.8,1.45,2.43,"SHAWN2",-.22)
			m.part(1.95,2.63,1.17,2.16,.59,.22,"COMPBLUE",-.2)
			for side in m.SIDES:
				m.part(-1.8,2.54,side*1.17,1.22,3.05,.21,"SILVER3",.39)
				m.hoop(m.pos(-3.23,1.,.72*side),.51,.19,1.42,"METAL5",m.rot*Basis(m.U,PI/2))
			m.part(0,1.26,2.19,3.67,.28,2.12,"SHAWN2",-.24,.16)
func cover(m,r,side):
	m.corner(m.loc,Vector3(2.53,1.79,2.3),"ROCK2" if r.key=="b" else "CRATELIT",m.heading)
	if r.key!="b":m.panel(0,1.,1.2,1.94,.76,"COMPSTA1",.29)
func far_side(t,p,n,h,w,b,i):
	var q=p+Vector3.UP*(h-39.)*1.34
	if i%4:
		for j in 3:t.span(q+b.x*float(j-1)*w*.41,Vector3(w*.67,w*.53,w*.67),"rock",b*Basis(Vector3.BACK,float(i+j)))
	else:
		t.span(q,Vector3(w*1.3,5.,6.),"metal",b)
		for j in [-1,1]:
			t.span(q+b.x*j*w*1.18,Vector3(w*1.31,7.,.34),"ink",b)
			t.span(q+b.x*j*w*1.18+Vector3.UP*3.48,Vector3(w*1.31,.17,.51),"neon",b)
