extends RefCounted
const SKINS={
"h":"FLAT23 SHAWN2 CEIL4_2 LITEBLU4","p":"FLAT19 SILVER1 TLITE6_6 BRONZE4","o":"FLAT5_5 BRONZE1 CEIL1_3 SILVER3","g":"GRASS1 GRAYVINE GRASS2 GSTVINE1","r":"FLOOR4_6 SILVER3 CEIL4_1 COMPBLUE","v":"FLAT14 SILVER2 CEIL4_2 LITEBLU1","c":"DEM1_6 MARBGRAY CEIL3_5 BRONZE3","t":"GATE3 SHAWN3 CEIL5_1 DOORYEL2","l":"FLOOR0_7 SILVER2 CEIL3_4 COMPSTA1","b":"FLOOR7_1 STONE4 CEIL3_6 LITEBLU4"}
const DEBRIS=["CBRA","CAND","COLU","TBLU","SMBT","COL6","TLP2"]
func wall(m,r,i):
	if r.key in ["g","v","b"]:
		m.part(0,.29,.85,6.6,.59,1.52,"MARBGRAY")
		m.part(0,.61,.85,6.72,.1,1.62,"BRONZE2")
		if r.key=="g":
			for x in [-2.,0.,2.]:tree(m,x,.71,1.,.51)
		else:
			m.panel(0,2.77,.52,3.8,4.24,"FWATER1",.24)
			for s in m.SIDES:m.part(s*2.08,2.83,.56,.27,4.36,.96,"BRONZE2")
	elif r.key in ["o","c","l"]:
		for j in range(-4,5):
			var h=6.9-absf(j)*.87
			m.part(j*.66,h*.5,.57,.53,h,.85,"SILVER1")
			m.part(j*.66,h-.46,1.04,.61,.45,.18,"BRONZE2")
			m.part(j*.66,h*.48,1.03,.095,h*.58,.07,"district")
		if r.key=="l":m.panel(0,1.88,1.17,3.62,1.35,"COMPSTA2",.58)
	else:
		m.hoop(m.pos(0,3.54,.46),2.52,.41,.81,"SHAWN2",m.rot,12)
		m.hoop(m.pos(0,3.54,.71),2.17,.16,.35,"BRONZE3",m.rot,12)
		for s in m.SIDES:
			m.part(s*1.52,1.91,.73,.24,4.73,.34,"BRONZE2",-.48*s)
			m.part(s*.68,3.49,.91,.16,2.57,.14,"signal",.46*s)
		m.panel(0,3.97,.59,1.06,1.61,"LITEBLU4" if i%2 else "LITE5",.65)
func tree(m,x,y,z,f):
	m.strut(m.pos(x,y,z),m.pos(x+.55*f,y+4.5*f,z),.42*f,"WOOD3")
	for j in [-1,1]:
		m.strut(m.pos(x,y+2.55*f,z),m.pos(x+1.57*f*j,y+4.16*f,z),.27*f,"WOOD5")
		for n in 3:
			m.part(x+(1.78-n*.5)*j*f,y+(4.+n*.88)*f,z,2.78*f,1.18*f,1.54*f,"GRASS1" if n%2 else "GSTVINE2",j*.28)
			m.part(x+(1.59-n*.5)*j*f,y+(3.48+n*.88)*f,z+.73*f,2.38*f,.11*f,.12*f,"signal",j*.28)
func landmark(m,r):
	match r.key:
		"g","v","b":
			m.corner(m.loc,Vector3(6.11,.88,3.51),"MARBGRAY",m.heading)
			m.water(m.pos(0,.919,0),5.87,3.37,"FWATER1",.32)
			if r.key=="g":tree(m,0,.91,0,1.2)
			else:
				for x in m.SIDES:
					m.tube(1.71*x,3.32,0,.64,5.06,"SHAWN2")
					m.tube(1.71*x,5.71,0,.72,.47,"BRONZE2")
					m.part(x*1.32,4.21,.87,1.26,.39,1.94,"SHAWN3")
					m.panel(x*1.32,2.51,1.62,.92,3.15,"FWATER2",.7)
				m.hoop(m.pos(0,5.85,0),1.72,.23,.47,"BRONZE2",m.rot,12,PI)
			m.light(m.pos(0,2.44,2.1),Color("67ffd8"),4.3,9.)
		"o","l","c":
			m.corner(m.loc,Vector3(5.83,1.14,3.12),"SILVER3",m.heading)
			for j in range(-3,4):
				var h=7.21-absf(j)*1.41
				m.tube(j*.8,h*.5+1.,-.39,.34,h,"SHAWN2")
				m.tube(j*.8,h+.82,-.39,.37,.45,"BRONZE2")
				m.part(j*.8,h*.5+1.,.16,.11,h*.73,.13,"signal")
			m.panel(0,1.44,1.41,4.51,.59,"COMPSTA2" if r.key=="l" else "LITE5",.53)
			for s in m.SIDES:
				for j in 4:m.part(s*(2.11+j*.41),3.7+.74*j,.66,.28,4.71,.59,"BRONZE2" if not j else "SILVER2",s*-.54)
		_:
			m.corner(m.loc,Vector3(4.75,.71,3.67),"BRONZE2",m.heading)
			if r.key=="t":
				for h in [5.82,6.4]:
					m.hoop(r.p+m.U*h,h-.61,.31,1.21,"SHAWN2",m.rot*Basis(m.U,PI/2))
			for j in 4:
				m.hoop(m.pos(0,3.87,0),3.27-j*.51,.32 if not j else .16,.48,"SILVER1" if not j else ("district" if j%2 else "BRONZE2"),m.rot*Basis(m.U,j*.43),18)
			for j in m.SIDES:
				m.spin(m.part(0,3.87,0,.17,3.87,.43,"arc38" if j>0 else "BRONZE2",.785*j),m.Z,.62*j)
			m.light(m.pos(0,3.76,1.61),Color("ffd180"),5.,11.)
func cover(m,r,side):
	m.corner(m.loc,Vector3(2.42,1.62,2.31),"MARBGRAY",m.heading)
	m.tube(0,1.87,0,.94,.52,"BRONZE3")
	if r.key=="g":tree(m,0,2.17,0,.52)
	else:m.hoop(m.pos(0,3.,0),.91,.21,.37,"SHAWN2",m.rot,8)
func far_side(t,p,n,h,w,b,i):
	var u=Vector3.UP
	var q=p+u*(h*.59-18.)
	t.span(q,Vector3(w*1.76,1.7,w),"brass",b)
	for j in range(-2,3):
		var height=h*(.84-.29*absf(j))
		var v=q+b.x*float(j)*w*.32
		t.span(v+u*height*.43,Vector3(w*.26,height,w*.3),"metal",b)
		t.span(v+u*height*.91,Vector3(w*.27,1.1,w*.33),"brass",b)
		t.span(v+u*height*.57-n*w*.16,Vector3(w*.06,height*.54,.28),"neon",b)
		t.strut(v,q-u*17.,.86,"brass")
	if i%2:t.span(q+b.x*w,Vector3(w*3.1,.41,2.6),"metal",b)
