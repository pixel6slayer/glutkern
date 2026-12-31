extends RefCounted
const Map=preload("res://second/map.gd")
const LIGHT=[13,35,138,139]
const CRUSH=[49,73,77,141]
const STAIRS=[7,8,100,127]
const LOWER=[19,23,36,37,38,45,60,70,71,83,102]
const RAISE=[5,15,18,20,22,30,47,59,67,68,91,94,119,131,140]
var m
var activated:Dictionary={}
var keys:=0
var jobs:Dictionary={}
var buttons:Dictionary={}
var modified:Dictionary={}
var secrets:Dictionary={}
var bosses:Dictionary={}
var found:=0
var next_map:=-1
var warp:Dictionary={}
var hurt:=0.
var close_timer:=30.
var delays:Dictionary={}
var clock:=0.
var unknown:Dictionary={}

func setup(data):
	m=data
	for j in m.triggers:
		var w=m.lines[j]
		for k in targets(w):
			if w.act not in Map.WARP and w.act not in LIGHT:m.sectors[k].dynamic=true
			if w.act in STAIRS:
				for x in stair_chain(k):m.sectors[x].dynamic=true
	for s in m.sectors:
		if s.tag in [666,667] or s.act==10:s.dynamic=true

func targets(w)->Array:
	if w.act in Map.MANUAL:return [w.q] if w.q>=0 else []
	return m.tags.get(w.tag,[]) if w.tag else []

func stair_chain(k:int)->Array:
	var chain:=[k]
	while true:
		var s=m.sectors[k]
		var more:=false
		for j in s.walls:
			var w=m.lines[j]
			if w.s==k and w.q>=0 and m.sectors[w.q].tile==s.tile and not chain.has(w.q):
				chain.append(w.q)
				k=w.q
				more=true
				break
		if not more:break
	return chain

func adjacent(s)->Dictionary:
	var low:float=s.f
	var high:=-32768.
	var upper:=32768.
	var near:=32768.
	var lower:float=s.c
	for i in s.near:
		var q=m.sectors[i]
		low=minf(q.f,low)
		high=maxf(high,q.f)
		if q.f>s.f:near=minf(near,q.f)
		upper=minf(upper,q.c)
		lower=minf(lower,q.c)
	return {"low":low,"high":high if high>-32768 else s.f,"upper":upper if upper<32768 else s.c,"next":near if near<32768 else s.f,"lower":lower}

func shortest(s)->float:
	var amount:=32768.
	for j in s.walls:
		var w=m.lines[j]
		if w.q<0:continue
		for k in [w.r,w.l]:
			var tex=m.sides[k].lo
			if tex=="-":continue
			if m.archive!=null and m.archive.defs.has(tex):amount=minf(amount,m.archive.defs[tex][1])
	return amount if amount<32768 else 24.

func start(s,axis:String,goal:float,speed:float,hold:float=-1.,loop:=false,crush:=false,reverse:=false)->bool:
	if jobs.has(s.id):
		var old=jobs[s.id]
		if reverse and old.axis=="c" and not old.crush and old.goal<s.c:
			old.goal=goal
			old.wait=0.
			old.hold=hold
			old.home=s.f
			return true
		return false
	if is_equal_approx(goal,s[axis]) and not loop:return false
	jobs[s.id]={"axis":axis,"goal":goal,"speed":speed,"hold":hold,"wait":0.,"loop":loop,"crush":crush,"home":s[axis],"copy":-1}
	m.revision+=1
	return true

func operate(k:int,a:int,source:int=-1)->bool:
	var s=m.sectors[k]
	if a in [89,74]:
		if jobs.has(k) and jobs[k].loop and jobs[k].crush==(a==74):
			jobs.erase(k)
			m.revision+=1
			return true
		return false
	var d:=adjacent(s)
	if a in LIGHT:
		s.light=35 if a in [35,139] else 255
		modified[k]=true
		return true
	if a in Map.DOORS:
		var speed:=280. if a>=99 and a!=103 else 84.
		if a in [3,16,42,110,116]:return start(s,"c",s.f,speed,30. if a==16 else -1.)
		var wait:=4.3 if a in [1,4,26,27,28,63,90,105,114,117] else -1.
		return start(s,"c",maxf(s.f,d.upper-4.),speed,wait,false,false,a in Map.MANUAL)
	if a in Map.LIFTS or a==87:
		var ok:=start(s,"f",d.low,245. if a in [120,123] else (36. if a==87 else 136.),3.,a==87)
		if ok and a==87:jobs[k].home=maxf(s.f,d.high)
		return ok
	if a in CRUSH:return start(s,"c",s.f+8.,70. if a==77 else 35.,0.,true,true)
	if a in STAIRS:
		var inc:=16. if a in [100,127] else 8.
		var dest:float=s.f
		var ok:=false
		for x in stair_chain(k):
			dest+=inc
			if start(m.sectors[x],"f",dest,135. if inc==16 else 14.):ok=true
		return ok
	var goal:float=s.f
	if a in LOWER:
		goal=d.low if a in [23,37,38,60] else d.high
		if a in [36,70,71] and goal!=s.f:goal+=8
		goal=minf(s.f,goal)
	elif a in RAISE:
		goal=d.next
		if a in [5,91,94]:goal=d.lower-(8. if a==94 else 0.)
		if a in [15,59]:goal=s.f+24.
		if a==67:goal=s.f+32.
		if a==140:goal=s.f+512.
		if a==30:goal=s.f+shortest(s)
		goal=clampf(goal,s.f,s.c)
	else:
		unknown[a]=true
		return false
	var moved:=start(s,"f",goal,145. if a in [36,70,71,131] else 39.,-1.,false,a==94)
	if moved and a in [37,15,20,22,47,59,67,68]:
		if a==37:
			for n in s.near:
				if m.sectors[n].f==goal:source=n
		jobs[k].copy=source
	return moved

func boss(tag:int)->void:
	if bosses.has(tag):return
	bosses[tag]=true
	for k in m.tags.get(tag,[]):
		operate(k,2 if m.id==32 else (38 if tag==666 else 30))
	m.revision+=1

# The modern capsule is narrower than the gaps between the three bars.
# Keep the original locks authoritative even when crossing in a single dash.
func blocked_passage(w)->bool:
	if m.id==19 and (w.act in Map.EXITS or (w.s==15 and w.q==11) or (w.s==11 and w.q==15)):
		return not (13 in activated and (12 in activated or 14 in activated))
	if m.id==21 and w.act in Map.WARP and w.tag==3:
		return not ((41 in activated or 43 in activated) and (44 in activated or 45 in activated) and (58 in activated or 59 in activated))
	return false

func trigger(j:int,mode:String,front:=true,monster:=false)->bool:
	var w=m.lines[j]
	var a:int=w.act
	if not a or a==48 or w.used or delays.get(j,0.)>clock:return false
	if monster and a not in Map.WARP:return false
	if not monster and blocked_passage(w):return false
	if a in Map.MANUAL or a in Map.USE:
		if mode!="use" or not front:return false
	elif a in [46,47]:
		if mode!="shot":return false
	elif mode!="walk":return false
	if Map.LOCK.has(a) and not (keys&Map.LOCK[a]):return false
	var ok:=false
	if a in Map.EXITS:
		if m.id==7 and (not bosses.has(666) or not bosses.has(667)):return false
		if m.id==32 and not bosses.has(666):return false
		next_map=Map.next(m.id,a in [51,124])
		ok=true
	elif a in Map.WARP:
		if not front or (a in [125,126] and not monster) or not m.tele.has(w.tag):return false
		warp=m.tele[w.tag]
		ok=true
	else:
		for k in targets(w):
			if operate(k,a,w.s):ok=true
	if ok:
		if a not in Map.WARP and a not in LIGHT:
			for k in targets(w):activated[k]=true
		w.used=a not in Map.REPEAT
		if mode!="walk":
			delays[j]=clock+.65
			w.on=-1. if w.used else 1.
			buttons[j]=true
			modified[w.s]=true
		m.revision+=1
	return ok

func settle_pedestal():
	# Monster Condo. A dash to the central control can outrun the
	# lowering outer plinths. Finish lowering when they settle.
	if m.id!=27 or not m.tags.has(32):return
	for k in m.tags[32]:
		if not k in activated or k in jobs:continue
		var s=m.sectors[k]
		var dest:float=adjacent(s).high+8.
		if dest<s.f and not s.near.any(func(i):return i in jobs):start(s,"f",dest,145.)

func step(dt:float,occupants:Array=[]):
	clock+=dt
	if close_timer>0.:
		close_timer-=dt
		if close_timer<=0.:
			for s in m.sectors:
				if s.act==10:operate(s.id,3)
	for j in buttons.keys():
		var w=m.lines[j]
		if w.on<0.:buttons.erase(j)
		else:
			w.on=maxf(0.,w.on-dt)
			if not w.on:
				buttons.erase(j)
				modified[w.s]=true
	for k in jobs.keys():
		var s=m.sectors[k]
		var job=jobs[k]
		if job.wait>0.:
			job.wait-=dt
			continue
		var axis:String=job.axis
		var y:float=s[axis]
		var val:=move_toward(y,job.goal,dt*job.speed)
		var stalled:=false
		for o in occupants:
			if o.s!=k:continue
			if (axis=="c" and val<y and o.y+o.height>val) or (axis=="f" and val>y and val+o.height>s.c):
				if job.crush:
					o.crushed=true
					if o.player:stalled=true
				else:
					stalled=true
					if axis=="c":
						job.goal=adjacent(s).upper-4.
						job.hold=4.
						job.home=s.f
					else:job.wait=.15
				continue
			if axis=="f" and absf(o.y-y)<3. and o.body.velocity.y<=.1:
				o.body.position.y+=(val-y)*Map.Y
				o.y=val
		if stalled:continue
		s[axis]=val
		modified[k]=true
		if val!=job.goal:continue
		m.revision+=1
		if job.hold>=0.:
			job.wait=job.hold
			job.goal=job.home
			job.home=val
			if not job.loop:job.hold=-1.
		else:
			if job.copy>=0:
				s.tile=m.sectors[job.copy].tile
				s.act=m.sectors[job.copy].act
			jobs.erase(k)
	if m.id==27:settle_pedestal()
