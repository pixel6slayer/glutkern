extends RefCounted
const SKINS={
"z":"FLOOR4_5 TEKGREN2 METAL4 TEKLITE","d":"FLOOR5_1 METAL5 GRAY4 BIGDOOR4","c":"FLOOR0_7 PIPEWAL1 METAL6 COMPTALL","k":"FLOOR4_6 CEMENT4 CEIL3_3 TEKGREN4","o":"FLAT14 COMPSPAN CEIL5_1 COMPWERD","g":"RROCK03 METAL7 BRONZE3 PIPE2","v":"CRATOP1 TEKBRON1 METAL1 CRATWIDE","x":"FLOOR5_2 CEMENT2 GRAY1 BIGDOOR3","p":"FLOOR4_1 PIPEWAL2 CEIL4_2 PIPES","m":"FLOOR1_6 STONE4 CEIL5_2 DOORRED2"}
const DEBRIS=["ELEC","POL5","FCAN","COLU","POL2","POL1","POL6"]
const MARK={"z":"FUEL","d":"BAY","c":"IMPLANT","k":"UNIT","o":"OPS","g":"CAST","v":"CARGO","x":"RANGE","p":"VALVE","m":"SILO"}
func wall(m,r,i):
	m.sign_at(MARK[r.key]+"-0"+str(i+1),0,3.8,.47,5.1)
	if r.key=="k":
		for j in 3:
			m.part(0,.31+j*.95,.96,4.7,.22,1.67,"TEKGREN2")
			m.part(-1.54,.48+j*.95,.96,1.24,.15,1.35,"SHAWN2")
		for j in m.SIDES:m.part(2.28*j,1.41,1.66,.08,2.95,.11,"METAL1")
	elif r.key in ["p","g","z","m"]:
		for side in m.SIDES:
			for j in 2:
				m.tube(side*(.87+j*1.35),2.18,.79,.43,4.26,"METAL3")
				for k in [1,3]:m.tube(side*(.87+j*1.35),k,.79,.54,.27,"BRONZE3")
		m.hoop(m.pos(0,1.75,1.36),1.01,.22,.21,"SUPPORT3",m.rot)
		for j in 3:m.spin(m.part(0,1.75,1.39,.24,1.85,.13,"rust",j*1.047),m.Z,.96)
	elif r.key in ["c","o"]:
		m.part(0,1.03,1.,5.42,1.97,1.64,"METAL3")
		for j in [-1,0,1]:m.panel(j*1.61,1.24,1.86,1.56,1.36,"COMPSTA2" if j else "COMPSTA1",.46)
		m.panel(0,2.74,.44,4.3,1.47,"COMPBLUE",.31)
	else:
		m.panel(0,1.79,.31,5.,3.55,"BIGDOOR2" if i%2 else "BIGDOOR4")
		for j in m.SIDES:m.part(j*2.7,1.97,.41,.42,3.97,.67,"SUPPORT3")
func landmark(m,r):
	match r.key:
		"z":
			m.corner(m.loc,Vector3(3.21,1.44,3.26),"METAL4",m.heading)
			m.tube(0,4.14,0,.98,5.74,"SHAWN2")
			for i in 6:m.tube(0,7.05+i*.18,0,.89-.132*i,.22,"PANRED")
			for y in [2.,5.,6.83]:m.tube(0,y,0,1.04,.23,"rust")
			for j in m.SIDES:m.part(1.11*j,2.02,0,.47,2.,1.43,"TEKGREN3",-.28*j)
			m.a.plant.carrier("belt",r.p+m.X*5.77+m.U*.105,m.Z*1.21,Vector2(2.44,11.))
		"d","x":
			m.corner(m.loc,Vector3(6.6,1.75,3.06),"TEKGREN4",m.heading)
			m.part(.57,2.23,0,3.67,1.08,2.11,"TEKGREN1")
			m.part(2.99,2.61,0,4.3,.41,.49,"METAL7",.09)
			for j in 6:
				m.part(j-2.5,.79,1.58,.83,1.3,.25,"ink")
				m.part(j-2.5,.79,1.8,.49,.5,.21,"METAL6")
			if r.key=="d":
				for i in m.SIDES:
					m.part(i*2.19,5.56,0,2.81,.69,1.42,"TEKGREN1",.19*i)
					m.spin(m.part(i*2.21,6.17,0,.19,.16,3.79,"METAL3"),m.U,3.1)
					m.strut(m.pos(i*2.19,5.76,0),m.pos(i*2.19,8.33,0),.093,"rust")
				m.part(0,5.5,0,2.64,1.51,2.5,"METAL1")
				m.part(0,5.54,1.28,1.13,.14,.08,"red")
				m.part(0,8.28,0,7.42,.25,.73,"SUPPORT3")
		"c":
			m.corner(m.loc,Vector3(4.44,1.05,2.34),"METAL4",m.heading)
			m.part(0,1.11,0,4.68,.22,2.46,"SHAWN2")
			m.stand(0,1.23,0,"POL5","A",.047)
			for j in m.SIDES:
				m.strut(m.pos(j*2.32,1.,-.7),m.pos(j*1.79,4.,-.87),.45,"METAL5")
				m.strut(m.pos(j*1.79,4.,-.87),m.pos(j*.63,2.18,.14),.29,"SHAWN2")
				m.part(.59*j,2.13,.13,.34,.54,.34,"red")
				m.panel(j*1.4,.74,1.2,1.18,.45,"COMPSTA1",.51)
		"g","p":
			m.corner(m.loc,Vector3(5.76,1.13,4.33),"METAL2",m.heading)
			m.tube(0,3.88,0,1.81,5.55,"METAL3",12)
			for i in [1.32,2.17,5.44,6.21]:m.tube(0,i,0,2.03,.31,"BRONZE2")
			for i in [-1,0,1]:
				m.panel(i*1.07,1.66,2.21,.84,1.8,"FIRELAVA" if r.key=="g" else "PIPE4",1.58)
				m.part(i*1.12,.29,2.53,.84,.29,.88,"fire38" if r.key=="g" else "steam38")
			if r.key=="g":
				m.light(m.pos(0,2.,2.86),Color("ff6a1a"),8.7,11.)
				m.water(r.p-m.U*6.,r.half.x*2+9.,r.half.z*2+9.,"LAVA1",1.)
		"o","k":
			m.corner(m.loc,Vector3(5.7,1.12,2.47),"METAL6",m.heading)
			m.part(0,1.2,0,5.84,.22,2.55,"rim")
			for j in 3:m.panel(1.91*(j-1),1.73,-.69,1.79,1.06,"COMPSTA1",.32)
			m.hoop(m.pos(0,3.19,0),1.41,.086,.14,"arc38",m.rot)
			m.spin(m.part(0,3.19,0,.03,2.62,.08,"arc38"),m.Z,1.5)
		_:
			for j in 3:
				m.corner(m.pos(j*2.31-2.31,0,0),Vector3(2.29,2.22*(2 if j==1 else 1),2.22),"CRATWIDE" if j else "CRATELIT",m.heading)
			m.a.plant.carrier("belt",r.p+m.X*5.82+m.U*.14,-m.Z*1.49,Vector2(3.1,10.))
func cover(m,r,side):
	m.corner(m.loc,Vector3(2.96,2.61 if side<0 else 1.53,2.73),"CRATE1" if side<0 else "CRATE2",m.heading)
	m.part(0,1.02,1.39,2.92,.17,.08,"lane")
func far_side(t,p,n,h,w,b,i):
	t.span(p,Vector3(w,h,12), "metal",b)
	t.span(p+Vector3.UP*h*.5,Vector3(w+1.9,1.31,12),"rust",b)
	for k in 3:
		var q:Vector3=p+b.x*float(k-1)*3.
		t.span(q+Vector3.UP*h*.57,Vector3(1.97,h*.39,1.97),"ink",b)
		t.span(q+Vector3.UP*h*.76,Vector3(2.16,.47,2.16),"blood",b)
	t.span(p+Vector3.UP*9.,Vector3(w*2.6,.68,2.),"rust",b)
	t.catenary(p+Vector3.UP*14.,p+Vector3.UP*10.+b.x*17.,3.,.12)
