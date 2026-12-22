extends RefCounted

## Fin rays bend progressively under running and takeoff. The four muscles
## share a low travelling wave, the gill tips swing after the head turns.
var bends:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var roots:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO])
var tips:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO])
var strongest:=.0
var lag:=.0
var tremor:=.0
var struck:=-1
var hits:=0
var force:=.0
var side:=1.

func impact(hit:Dictionary):
	var key=String(hit.part)
	if not key.begins_with("Fan") and hit.tissue!=&"sail":return
	if key.begins_with("Tail"):return
	# At the low membrane the primary weight can still be on Spine.
	struck=clampi(key.right(1).to_int() if key.begins_with("Fan") else roundi((hit.rest.z+.29)*4.37),0,3)
	tremor=.416
	hits+=1
	force=clampf(float(hit.force)*.018,.117,.591)
	side=1. if hit.rest.x>=0. else -1.

func flex(rig,dt:float,phase:float,rear:float,leap:float,call:float,life:float,fall:float):
	var gait:float=rig.gait
	var breath:float=rig.breath
	tremor=maxf(.0,tremor-dt)
	var spring:=tremor/.416
	for k in 4:
		var flutter:=sin(phase-k*.457)*.114*gait+sin(breath*1.521-k*.769)*.042
		var forward:=.034+gait*.136-.171*rear+.242*leap-.046*call
		var strike:=force*sin((1.-spring)*12.473)*spring*spring/(1.+absf(float(struck-k))*1.746)
		var rot:=Vector3(forward+.037*sin(breath-k*.379)+.461*strike,flutter*.292,flutter+strike*side)*life
		rot+=Vector3(.32,.08*rig.flank,.71*rig.flank)*fall
		var vault=rig.attacker.entrance
		if vault and vault.active:rot.x+=1.121*vault.fold
		if rig.attacker.den and rig.attacker.den.calm:rot.x+=rig.attacker.den.fold
		if rig.attacker.fright and rig.attacker.state!=rig.attacker.DEAD:rot.x+=.817*rig.attacker.fright.shut
		bends[k]=rot
		strongest=maxf(strongest,rot.length())
		rig.pivot("Fan"+str(k),&"Spine",Basis.from_euler(rot))
	for k in 2:
		var g:float=-1. if k==0 else 1.
		var suffix:="L" if k==0 else "R"
		var beat:=phase*1.71+g*.368
		var sway:=sin(breath*2.445+g)*.121+gait*.099*cos(beat)
		var lift:=.182*rear+.139*call-.139*gait-.172*leap
		var root:=Vector3(.113*cos(breath),g*(lift+sway),.071*g*sin(breath)) * life
		root+=Vector3(.046,-.37*g,-.15*g)*fall
		var delay:=sin(breath*2.445+g-.941)*.129+.164*gait*cos(beat-1.024)
		var tail:Vector3=rig.brace.skull.offset
		var tip:=Vector3(.161*sin(breath-.978),g*(lift*.57+delay)-tail.y*.89,g*.112*cos(breath))*life
		tip+=Vector3(.212,-.19*g,-.35*g)*fall
		roots[k]=root
		tips[k]=tip
		lag=maxf(lag,tip.distance_to(root))
		rig.pivot("Gill"+suffix,&"Head",Basis.from_euler(root))
		rig.pivot("Tuft"+suffix,"Gill"+suffix,Basis.from_euler(tip))
