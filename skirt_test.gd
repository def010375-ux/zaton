extends RefCounted

var trial:=-1
var c
var axis:Vector3
var origin:Vector3
var nearest:=INF
var expected:=0
var finish:=0
var fail:=0
var total:=0
var crossings:=0
var last:=Vector3.ZERO
var wait_time:=.0
var location:=Vector3(18.,.72,-25.)
var target_clearance:=.0
const CYCLE:=193

func setup(t):
	var g=t.game
	var p=t.p
	if trial==0:
		seed(4569)
		for j in 5:g.world.gallery.illuminate(j,true)
		t.tap(KEY_F)
		g.hud.visible=false
		expected=36
	if trial>=expected:
		t.done(fail==0 and total>300 and finish==36,"passed "+str(finish)+" of "+str(expected)+" pressure "+str(total)+" problems "+str(fail))
		return
	if c:
		g.enemies.erase(c)
		c.queue_free()
	location=Vector3(18.,.72,-25.) if trial<18 else Vector3(33.25,7.737,-81.77)
	c=g.spawn(0,location,true)
	c.rotation.y=PI
	c.phase=.371
	c.rig.breath=2.14
	c.rig.footing.restart()
	c.pace=.0
	nearest=INF
	crossings=0
	var side:=float((trial%9)-4)*.231
	if trial<9:side*=1.117
	p.velocity=Vector3.ZERO
	p.position=location+Vector3(side,.0,2.669)
	t.face(location+Vector3.UP*1.6)
	t.key(KEY_W,false)
	t.key(KEY_SHIFT,true)
	last=p.position
	target_clearance=.0
	wait_time=.0

func tick(t):
	var f:int=t.frame-1
	var age:=posmod(f,CYCLE)
	if age==0:
		trial+=1
		setup(t)
		return
	var p=t.p
	if age<5:c.rotation.y=PI
	if age==6:
		c.hp=1.
		var tissue:=Vector3(.158,1.42,-.364)
		var actual:Vector3=c.rig.to_global(c.rig.warped("Spine",tissue))
		c.wound({"part":&"Spine","tissue":&"hide","position":actual,"force":38.,"plate":false,"rest":tissue},Vector3.FORWARD)
	var row:=trial/9
	var starts:=7 if not row else 65
	if age==starts:
		axis=Vector3.FORWARD.rotated(Vector3.UP,[.0,.0,1.571,-.782][row])
		origin=location if not row else c.rig.to_global(c.rig.warped("Spine",Vector3(.0,1.488,-.053)))
		origin.y=location.y
		var side:=float(trial%9-4)*.231
		if row:p.position=origin-axis*2.246+Vector3(-axis.z,.0,axis.x)*side
		t.face(p.position+axis*5.+Vector3.UP*.95)
		t.key(KEY_W,true)
	if age>=starts:
		var heading:float=axis.dot(p.position-origin)
		target_clearance=maxf(target_clearance,heading)
		if heading>2.32:
			t.key(KEY_W,false)
			crossings+=1
		if p.position.distance_to(last)<.001 and not crossings:wait_time+=1./60.
		last=p.position
		var d:float=p.position.distance_to(c.position)
		nearest=minf(d,nearest)
		if age-starts in [10,16,20,24,28,32,36,40,44,48,54,60] and trial%9 in [0,4,8] and t.trace_preset=="walk":t.picture("walk"+str(trial)+"_"+str(age-starts))
	if age==CYCLE-1:
		if target_clearance<2.05 or wait_time>.414 or not c.collapse.solid:fail+=1
		else:finish+=1
		var n:int=c.collapse.avoided
		total+=n
		print("SKIRT ",trial," near ",snappedf(nearest,.001)," wait ",wait_time," passed ",snappedf(target_clearance,.001)," pressure ",n," end ",p.position)
