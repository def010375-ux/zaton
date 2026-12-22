extends RefCounted

var sleeve=preload("res://cuff_test.gd").new()
var front=preload("res://sight_test.gd").new()
var walks:=[]
var runs:=[]
var errors:=[]
var largest:=.0
var step_count:=0
var previous:=.0
var left:=false
var freeze:=[]
var clocks:=0
var held:=0
var blocked:=0
var pressured:=0
var peak:=.0
var stops:=.0
var released:=.0

func snapshot(p):
	return [p.global_transform,p.gait.filtered,p.gait.cycle,p.gait.response,p.gait.trail,p.gait.beats,p.walk,p.arms.slots[p.weapon].transform]

func mean(samples:Array)->float:
	var x:=.0
	for e in samples:x+=e
	return x/maxi(samples.size(),1)

func finish(t):
	var rate:=mean(walks)
	var fast:=mean(runs)
	print("STRIDE walks ",walks.size()," ",rate," runs ",runs.size()," ",fast," steps ",step_count," aim ",held," worst ",largest," px, impulse ",peak," stop ",stops," against ",pressured," return ",released," issues ",errors.slice(0,7))
	if largest>.5 or held<69 or clocks!=14:errors.append("aim or pause")
	if walks.size()<8 or runs.size()<9 or rate<1.09 or rate>1.3 or fast<1.371 or fast>1.674:errors.append("pace")
	if peak<.021 or peak>.08 or stops<.014 or released>.007:errors.append("response")
	if pressured<42 or blocked or not sleeve.report():errors.append("wall")
	t.done(errors.is_empty(),"stride, stop, acceleration, stance and alignment")

func tick(t):
	var p=t.p
	var g=p.gait
	var n:=int(t.frame)-clocks
	if t.game.mode==t.game.PAUSE:
		clocks+=1
		if snapshot(p)!=freeze:errors.append("paused")
		if clocks==14:t.tap(KEY_ESCAPE)
		return
	var i:=floori((n-1)/430.)
	var f:=(n-1)%430+1
	if i>2:
		finish(t)
		return
	if n==1:
		seed(11362)
		for k in 5:t.game.world.gallery.illuminate(k,true)
		t.game.objective_t=.0
		t.game.line_t=.0
		if "clean" in t.trace_preset:t.game.hud.visible=false
	if f==1:
		t.tap(KEY_1+i)
		p.position=Vector3(18.,.756,-16.37)
		p.velocity=Vector3.ZERO
		p.rotation=Vector3.ZERO
		p.pitch=-.081
		if not front.find_marker(p,i):errors.append("no front")
		return
	if f==32:t.key(KEY_W,true)
	if f==121:t.key(KEY_SHIFT,true)
	if f==187 and i==1:
		freeze=snapshot(p)
		t.tap(KEY_ESCAPE)
		return
	if f==229:
		t.key(KEY_W,false)
		t.key(KEY_SHIFT,false)
	if f==267:t.key(KEY_S,true)
	if f==287:t.sight(true)
	if f==329:
		t.sight(false)
		t.key(KEY_S,false)
	if f==342:
		p.rotation.y=-PI*.5
		p.pitch=-.013
		p.position=Vector3(19.412,.752,-39.016)
		t.key(KEY_W,true)
	if f==423:t.key(KEY_W,false)
	sleeve.sample(p,t.frame)
	if g.beats!=step_count:
		var difference:float=g.last_dist-previous
		if f>59 and f<122:walks.append(difference)
		if f>162 and f<230:runs.append(difference)
		if f>=396:blocked+=1
		if g.left==left or g.beats!=step_count+1:errors.append("unpaired")
		left=g.left
		step_count=g.beats
		previous=g.last_dist
	peak=maxf(peak,g.inertia.length())
	if f>=230 and f<=249:stops=maxf(stops,g.inertia.length())
	if f>=260 and f<=266:released=maxf(released,g.inertia.length())
	if f>=303 and f<328:
		var bead:Vector3=p.cam.to_local(front.target.to_global(front.bead))
		var err:=Vector2(bead.x,bead.y).length()*540./(-bead.z*tan(deg_to_rad(p.cam.fov*.5)))
		largest=maxf(largest,err)
		if p.zoom>.999:
			held+=1
			if not g.lean.is_zero_approx() or not g.trail.is_zero_approx():errors.append("unsteady")
	if f>399 and f<=423:
		if g.speed<.085 and g.inertia.length()<.006:pressured+=1
	if f in [27,38,51,78,129,140,146,153,161,167,173,225,230,233,238,245,261,274,303,351,386,415]:
		t.picture("walk"+str(i)+"_"+str(f))
