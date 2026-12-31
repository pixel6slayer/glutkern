extends RefCounted
const SKINS={
"s":"FLAT5_4 BRICK12 CEMENT2 BRWINDOW","a":"FLAT5_4 STUCCO1 WOODMET1 PANBOOK","o":"FLOOR0_3 MODWALL4 CEIL3_3 COMPTALL","m":"FLOOR4_8 PANEL4 CEIL3_5 PANCASE1","b":"FLOOR5_1 CEMENT7 PIPEWAL1 BRICKLIT","r":"FLOOR5_4 BRICK6 METAL2 LITE3","f":"FLAT5_5 SPACEW3 SHAWN2 SPCDOOR2","t":"FLOOR0_1 MODWALL3 CEIL5_1 COMPWERD","u":"FLOOR4_6 BRICK10 CEMENT4 TEKLITE","p":"FLOOR5_2 BROWNGRN PIPEWAL2 PIPE2","h":"FLAT5_4 STONE2 BRONZE1 PANBORD1","w":"CRATOP1 BIGBRIK2 METAL7 CRATELIT"}
const DEBRIS=["POL5","FCAN","TRE1","POL2","ELEC","POL1","TRE2"]
const SIGNS={"s":"TRANSIT","a":"BLOCK","o":"ARC","m":"MART","b":"BYPASS","r":"DEPOT","f":"FLIGHT","t":"GATES","u":"METRO","p":"WORKS","h":"HALL","w":"FREIGHT"}
func wall(m,r,i):
	var tile:String=r.skin[3]
	m.sign_at(SIGNS[r.key]+"-"+str(i+1),0,3.54,.48,5.51)
	match r.key:
		"m","a","o","h":
			for j in [-1,1]:
				m.part(j*1.72,1.31,.53,2.77,2.62,.76,"WOODMET2")
				m.panel(j*1.72,1.44,.95,2.53,2.19,["PANBOOK","PANCASE2","PANEL6","COMPSTA1"][(i+j+3)%4])
			m.part(0,.61,1.56,6.,1.16,.54,"WOOD5")
			m.part(0,1.26,1.56,6.21,.13,.86,"SHAWN2")
		"u","r","t":
			m.part(0,.55,.69,4.7,.28,1.11,"METAL4")
			for j in 4:m.part(j*1.15-1.72,1.04,.42,1.06,1.1,.22,"PANBLUE" if i%2 else "PANRED")
		_:
			m.panel(0,1.84,.22,4.91,3.61,"BIGDOOR1" if i==0 else tile)
			for s in m.SIDES:m.part(s*2.56,1.95,.38,.26,3.9,.45,"SUPPORT3")
func landmark(m,r):
	match r.key:
		"s","b":
			car(m,0.,0.,1.18)
			for i in range(-3,4):
				m.part(i*2.32,.024,3.31,1.36,.026,.13,"lane")
			m.part(-3.43,2.62,-.91,.16,5.24,.15,"METAL7")
			m.part(-2.09,5.18,-.91,2.83,.24,.24,"METAL7")
			for j in [0,1,2]:m.part(-.91,4.81-.35*j,-.92,.34,.29,.29,"red" if j==0 else "ink")
		"f":
			m.corner(m.loc,Vector3(10.27,2.5,3.64),"SHAWN2",m.heading)
			m.part(0,2.69,0,10.36,.7,2.62,"SPACEW2")
			m.part(2.04,1.18,2.92,4.51,.39,3.22,"SILVER2",0,.32)
			for j in 8:m.part(j-3.63,2.02,1.87,.56,.45,.17,"ink")
			m.part(-4.42,4.32,.2,1.44,4.82,.44,"PANRED",.43)
			m.hoop(m.pos(5.14,1.64,0),1.78,.41,.69,"METAL6",m.rot*Basis(m.U,PI*.5))
			m.stand(4.4,0,1.98,"FCAN","ABC",.061)
		"r","u":
			var len:=minf(14.,(r.half*m.rot.x).length()*1.34)
			for k in m.SIDES:
				m.part(0,.044,k*1.09,len+4,.082,.14,"METAL3")
				m.corner(m.pos(k*(len*.25+1.05),0,0),Vector3(len*.5-2.1,2.96,2.93),"METAL4",m.heading)
				for s in m.SIDES:
					m.part(k*(len*.25+1.05),1.18,s*1.47,len*.5-2.1,.39,.11,"PANRED")
					for i in 3:m.part(k*(1.71+i*1.45),2.16,s*1.48,1.21,.88,.14,"ink")
			m.brick(m.pos(0,3.1,0),Vector3(len+.24,.32,3.18),"SHAWN2",m.rot,true)
			m.sign_at("LINE-"+str(m.a.index),0,3.24,1.62,3.16)
		"t","m","h":
			m.corner(m.loc,Vector3(6.,1.17,2.),"PANEL6",m.heading)
			for j in [-2,0,2]:
				m.part(j,1.72,0,1.25,1.05,.34,"ink")
				m.panel(j,1.72,.23,1.13,.91,"COMPSTA2",.45)
			m.sign_at("CHECK-IN" if r.key=="t" else "INFO",0,3.,0,4.1)
		"o","a":
			m.corner(m.loc,Vector3(5.,1.,1.97),"WOOD3",m.heading)
			for j in [-1,1]:
				m.part(j,1.47,0,1.34,.9,.57,"ink")
				m.panel(j,1.48,.33,1.17,.73,"COMPSTA1",.45)
				m.part(j,.47,1.53,.81,.81,.79,"PANEL9")
		_:
			for j in 3:
				m.corner(m.pos((j-1)*2.12,0,0),Vector3(2.,2.05*(1+j%2),2.),["CRATE1","CRATE2","CRATELIT"][j],m.heading)
func car(m,x,d,scale):
	m.corner(m.pos(x,0,d),Vector3(4.16,1.04,1.9)*scale,"METAL5",m.heading)
	m.part(x-.28,1.27*scale,d,2.21*scale,.72*scale,1.8*scale,"MODWALL2",-.06)
	for side in m.SIDES:
		for j in m.SIDES:
			m.part(x+j*1.37*scale,.43,d+side*.96*scale,.77,.82,.16,"ink",.18)
			m.part(x+j*1.37*scale,.43,d+side*1.05*scale,.39,.39,.07,"METAL6")
			m.part(x-.28+j*.51*scale,1.29*scale,d+side*.94*scale,.91*scale,.52,.06,"ink")
		m.part(x+2.09*scale,.76,d+side*.63,.12,.21,.49,"hot")
func cover(m,r,side):
	if side>0:car(m,0,0,1.)
	else:
		m.corner(m.loc,Vector3(2.47,1.6,2.),"CEMENT4",.23)
		m.part(0,1.7,0,2.38,.29,1.73,"CEMENT5",-.16)
func far_side(t,p,n,h,w,b,i):
	t.span(p+Vector3.UP*(h*.5-6.),Vector3(w,h+12,9),"ink",b)
	t.span(p+Vector3.UP*h,Vector3(w+.6,1.,10.),"rust",b)
	for j in range(3,int(h),4):
		t.span(p-n*4.63+Vector3.UP*j,Vector3(w,.52,.44),"metal",b)
		for k in 4:
			if t.rng.randf()<.46:t.span(p-n*4.68+Vector3.UP*(j+1.32)+b.x*(k-1.5)*w*.22,Vector3(w*.142,1.39,.31),"gold" if k%2 else "blood",b)
	if i%4==0:
		t.strut(p+Vector3.UP*h,p+Vector3.UP*(h+6.),.19,"metal")
		t.span(p+Vector3.UP*(h+6.),Vector3(.32,.33,.32),"blood")
