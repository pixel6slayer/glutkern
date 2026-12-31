extends RefCounted
# Structural skyline close enough to give a room a profile at eye height.
# Frames sit on a roof, a blind wall, a support over a side gallery, or
# the rim of a wreck. No invisible traversable floor at the top of a vista.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
static func build(m,r:Dictionary)->void:
	var d:Vector3=r.axis
	var wings:Vector3=d.cross(U)
	var x:float=(wings*r.half).length()
	var length:float=(r.half*d).length()
	var split:float=(.29 if r.id%2 else .12)*length
	var station:Vector3=r.p+d*split
	var key:String=r.key
	var h:float=r.ceil
	var asym:int=m.a.index+r.id
	m.frame(station,-d)
	match m.z:
		0:
			if key in ["s","b","a","o"] and not r.lid:
				# Broken elevated railway, catenary and interrupted trusses,
				# or a glazed pedestrian connection between occupied floors.
				for sign1 in m.SIDES:
					if wings*sign1 in r.ports:continue
					var occupied:bool=key in ["a","o"]
					if not occupied and key=="b":continue
					var depth:float=x*(.49 if sign1<0 else .86)
					if occupied:depth=x+.1
					var middle:float=sign1*(x-depth*.5)
					var y:=6.66 if occupied else 6.14
					m.part(middle,y,0,depth,1.,4.34,"CEMENT4")
					m.part(middle,y-.48,1.94,depth,.13,.23,"rust")
					for j in 2:
						var rail:float=(j*2-1)*1.22
						m.part(middle,y+.61,rail,depth,.22,.21,"METAL4")
						m.strut(m.pos(x*sign1,y-2.53,rail),m.pos((x-3.8)*sign1,y-.32,rail),.54,"CEMENT7")
					if occupied:
						m.part(middle,y+2.,0,depth,3.2,3.81,"MODWALL2")
						m.part(middle,y+3.72,0,depth,.27,4.41,"METAL3")
						for j in int(depth/2.5):
							var px:float=sign1*(x-j*2.5-1.25)
							m.panel(px,y+2.04,1.95,2.2,2.26,"BRWINDOW",.38 if (j+asym)%3 else .07)
					else:
						for j in int(depth/1.26):
							m.part(sign1*(x-1.26*j-.62),y+.54,0,.39,.11,3.31,"WOOD5")
						for j in 4:
							var tip:Vector3=m.pos((x-depth)*sign1,y-.14,j-1.5)
							m.strut(tip,tip-d*.22-wings*sign1*(j*.38+1.23)-U*j*.34,.087,"rust")
					if not occupied and sign1>0:
						m.part(middle,y-.88,1.8,5.6,1.18,.27,"TEKGREN1")
						m.sign_at("EVAC-07",middle,y-.86,2.,4.9)
			elif r.lid and key in ["t","r","u","m","h"]:
				var air:bool=key=="t"
				var text:String="DEPARTURES" if air else ("METRO" if key in ["u","r"] else "ATRIUM")
				var y:=minf(7.31,h-1.52)
				m.part(0,y,0,10.48,2.3,.51,"METAL3")
				for s in m.SIDES:
					m.part(s*4.38,(y+h)*.5,0,.14,h-y,.15,"METAL4")
					m.part(s*4.76,y,0,.29,1.83,.56,"district")
				m.sign_at(text,0,y+.34,.31,6.17)
				for k in range(-4,5):m.part(k*.89,y-.55,.28,.67,.22,.12,"red" if k==1 else "lane")
		1:
			if key in ["d","z","v"] and not r.lid:
				# The suspended yoke needs a ground connection on the apron.
				m.frame(r.fixture,(r.p-r.fixture).normalized())
				for s in m.SIDES:
					m.strut(m.pos(s*3.47,8.47,0),m.pos(s*2.76,0.,-.76),.35,"METAL6")
					m.strut(m.pos(s*3.43,8.26,0),m.pos(s*2.38,6.67,0),.26,"TEKGREN2")
				m.part(0,8.51,0,7.44,.36,.91,"METAL7")
			elif r.lid and key in ["g","c","z","v","p"]:
				# A return rail to the next processing line. Moulds hang at
				# different stations, clear of the active gantry underneath.
				var y:float=maxf(7.44,h-2.12)
				m.part(0,y,0,x*2.,.57,.96,"METAL6")
				m.part(0,y,.49,x*2.,.14,.11,"lane")
				for j in range(-2,3):
					var pos:float=x*.354*j
					m.part(pos,(y+h)*.5,0,.45,h-y+.14,.45,"METAL7")
					if (j+asym)%3==0:continue
					m.part(pos,y-.38,0,1.43,.58,1.18,"TEKBRON2")
					m.part(pos,y-1.07,0,.19,1.14,.2,"METAL1")
					if key in ["g","p"]:
						m.part(pos,y-1.69,0,1.6,.94,1.3,"METAL5")
						m.panel(pos,y-1.65,.68,1.11,.58,"FIRELAV2",.89)
					elif key=="c":
						m.hoop(m.pos(pos,y-1.46,0),.66,.16,.8,"SHAWN2",m.rot,8)
						m.part(pos,y-1.42,0,.84,.64,.78,"SKINLOW")
					else:m.part(pos,y-1.47,0,1.59,1.13,1.42,"CRATELIT" if j%2 else "CRATE2")
		2:
			if r.lid and key in ["l","i","q","r","f"]:
				# Surgical head / cooling duct. Cables go to the ceiling.
				var y:=maxf(6.34,h-3.)
				var radius:=3.6 if key=="r" else 2.45
				m.tube(0,(h+y)*.5,0,radius*.7,h-y,"METAL3")
				m.tube(0,y+.74,0,radius,1.16,"SHAWN2")
				m.tube(0,y+.21,0,radius+.09,.15,"arc38")
				m.tube(0,y+.05,0,radius*.71,.35,"SILVER1")
				m.part(0,y,.0,radius,.14,radius,"signal")
				for s in m.SIDES:
					var bound:Vector3=m.pos(x*s,h-.45,0)
					var elbow:Vector3=m.pos(s*radius*1.72,y+1.94,0)
					m.strut(bound,elbow,.84,"PIPEWAL2")
					m.strut(elbow,m.pos(s*radius*.84,y+.73,0),.86,"SKINMET2" if key=="f" else "METAL3")
			elif key in ["a","b","w","s"] and not r.lid:
				# Split docking flanges and the fractured underside of the
				# exposed deck are seen in the jump across the gap.
				for s in m.SIDES:
					for j in range(-2,3):
						var wx:float=(x-2.54-j*.27)*s
						var f:float=length*j*.39-split
						var depth:float=3.1+1.31*posmod(j*3+asym,4)
						var material:String="ROCK4" if key=="b" else "METAL5"
						m.part(wx,-depth*.47-1.,-f,4.76,depth,length*.41,material,j*.153*s,.24*j)
						if key!="b":m.part(wx,-1.47,-f,4.81,.22,length*.4,"arc38",j*.153*s,.24*j)
		3:
			if r.lid and key in ["p","m","f","c","s"]:
				# A suspended nave. Individual links alternate planes.
				for s in m.SIDES:
					var top:float=h-1.1
					var hang:float=top-(5 if s>0 else 4)*.79
					var xx:float=x*.48*s
					m.part(xx,h-.44,0,2.25,1.42,1.85,"STONE6")
					for j in (5 if s>0 else 4):
						m.hoop(m.pos(xx,top-j*.79,0),.5,.18,.26,"BRONZE3",m.rot*Basis(U,1.39*(j%2)),6)
					if key in ["p","m"]:
						for k in [-1,0,1]:
							m.part(xx+k*.74,hang-1.22,.78,.13,2.67,.11,"METAL1")
						for k in [0.,-2.44]:m.part(xx,hang+k,0,2.41,.33,1.87,"METAL4")
						m.panel(xx,hang-1.17,.23,1.92,2.35,"SP_DUDE1",.29)
					else:
						m.part(xx,hang-.86,0,2.64,1.84,.77,"MARBLE3")
						m.panel(xx,hang-.83,.42,2.22,1.77,"MARBFAC3",.23)
						m.hoop(m.pos(xx,hang-.82,.13),1.81,.17,.19,"district",m.rot,10)
		4:
			if r.lid and key in ["o","c","l","t","p","v"]:
				# The instrument is seated in an oculus, like a mechanical iris.
				var y:float=h-3.62
				m.tube(0,y+1.04,0,3.61,.62,"BRONZE2")
				m.tube(0,y+1.02,0,3.24,.28,"district")
				for j in 10:
					var ray:=Vector3(sin(TAU*j/10.),0,cos(TAU*j/10.))
					var end:Vector3=station+U*(h-.26)+ray*minf(9.5,minf(x,length)*.74)
					m.strut(station+U*(y+1.)+ray*3.59,end,.58,"SHAWN3")
					m.strut(station+U*(y+1.)+ray*3.2,station+U*(y-.74)+ray*.66,.32,"BRONZE2")
				m.brick(station+U*y,Vector3(1.47,3.1,1.47),"signal",Basis(Z,.42)*Basis(X,.55))
