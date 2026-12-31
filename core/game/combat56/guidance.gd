extends RefCounted
## A correction has a time, angular and near-field budget. Breaking the
## forward cone, reaching cover or entering the terminal segment is final.
# tab barbs, seconds, degrees/s, total degrees, release radius, view cosine
const BEND=[1,.62,32.,15.,3.55,.65]
const CHASE=[2,1.12,66.,47.,3.18,.32]
const AXE=[2,.91,72.,41.,3.34,.40]
const DRIFT=[1,.56,22.,10.,4.2,.73]
const SPELLS={
	"SKEL":{"":CHASE},
	"HUNT":{"salvo":CHASE,"riposte":BEND},
	"WARD":{"duel":AXE,"fan":BEND},
	"CYMA":{"spit":BEND},
	"WHIP":{"scythe":DRIFT},
	"GRGL":{"spit":BEND},
	"PROW":{"spit":BEND},
	"PAIN":{"hatch":DRIFT},
	"CANT":{"spear":CHASE,"hymn":BEND},
	"VIGI":{"lance":BEND},
	"REGN":{"flare":CHASE},
	"BOSS":{"":BEND},"BOS2":{"":DRIFT},"HEAD":{"":DRIFT},
	"CYBR":{"":BEND},"DRON":{"spark":BEND}
}

static func launch(e:Dictionary,shot:Dictionary,total:int)->int:
	if shot.get("lob",false) or not SPELLS.has(e.key):return 0
	var row:Array=SPELLS[e.key].get(e.spell,[])
	if row.is_empty():return 0
	# Keep fan lanes apart. The wings of the Hunter's salvo pursue and
	# the fast centre travels straight. Other fans bend only at the core.
	if e.key=="HUNT" and e.spell=="salvo":
		if e.lane48==2:return 0
	elif total>1 and e.key!="SKEL" and e.lane48!=total/2:return 0
	shot.guide56=row
	shot.left56=row[1]
	shot.arc56=deg_to_rad(row[3])
	shot.sight56=0.
	return row[0]

static func guide(c:Node,shot:Dictionary,p:Vector3,dt:float)->void:
	if shot.get("left56",0.)<=0. or shot.get("rebound",false):return
	var row:Array=shot.guide56
	var delta:Vector3=c.h.player.position+Vector3.UP*1.04-p
	var v:Vector3=shot.v
	var distance:=delta.length()
	var axis:=v.normalized()
	var aim:=delta.normalized()
	if distance<=row[4] or axis.dot(aim)<row[5]:
		shot.left56=0.
		return
	shot.sight56-=dt
	if shot.sight56<=0.:
		shot.sight56=.074
		if c.cast_segment(p,p+delta,false).wall:
			shot.left56=0.
			return
	var angle:=axis.angle_to(aim)
	var span:=minf(dt,minf(shot.left56,(distance-row[4])/maxf(.01,v.length())))
	var step:=minf(shot.arc56,minf(angle,deg_to_rad(row[2])*span))
	if step>.00001:
		shot.v=axis.slerp(aim,step/angle).normalized()*v.length()
		shot.arc56-=step
	shot.left56=0. if shot.arc56<.00001 else maxf(0.,shot.left56-dt)
