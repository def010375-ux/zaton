extends RefCounted

## Inertia tests feed the final impulse in skeleton space. The end-to-end
## weapon tests cover ray picking and damage on the animated animal.
const RATE:=60.
const CYCLE:=144
var who
var bad:=[]
var route:=[]
var trial:=-1
var elapsed:=0
var freeze:=0
var snap:=[]
var mark:=Vector3.ZERO
var resting:=Vector3.ZERO
var last:=Vector3.ZERO
var largest:=.0
var block:=false
var checked:=0
var longest:=.0

func make(t):
	var wet:=Vector3(18.,.72,-21.04)
	var dry:=Vector3(33.25,7.72,-81.77)
	var stair:=Vector3(29.,3.222,-39.)
	route=[
		[wet,0,Vector3.BACK*8.243,Vector3.FORWARD,1],
		[dry,1,Vector3.BACK*5.94,Vector3.FORWARD,1],
		[dry,0,Vector3.RIGHT*4.18,Vector3.FORWARD,1],
		[wet,0,Vector3.ZERO,Vector3.FORWARD,1],
		[dry,1,Vector3.ZERO,Vector3.FORWARD,1],
		[stair,0,Vector3.RIGHT*3.83,Vector3.LEFT,1],
		[stair,1,Vector3.LEFT*5.94,Vector3.RIGHT,1],
		[wet,0,Vector3.BACK*6.12,Vector3.FORWARD,1],
		[dry,1,Vector3.BACK*7.46,Vector3.FORWARD,1],
		[wet+Vector3.RIGHT*.578,0,Vector3.RIGHT*6.56,Vector3.LEFT,1],
		[dry,1,Vector3.BACK*6.07,Vector3(-.861,.043,-.489),1],
		[dry,0,Vector3.ZERO,Vector3.FORWARD,11],
		[dry,1,Vector3.ZERO,Vector3.FORWARD,11]]
	for j in 5:t.game.world.gallery.illuminate(j,true)
	if "clean" in t.trace_preset:
		t.game.hud.visible=false
		t.p.arms.visible=false
	seed(9215)

func body_at(t,age:int):
	var g=t.game
	var p=t.p
	var a:Vector3=route[trial][0]
	var k:int=route[trial][1]
	var v:Vector3=route[trial][2]
	if not age:
		if who:
			g.enemies.erase(who)
			who.queue_free()
		var look:=Vector3.BACK*4.85+Vector3.RIGHT*.78
		if trial in [5,6]:look=Vector3(4.,2.,.57)*(1. if trial==5 else -1.)
		elif trial in [7,8]:look=Vector3.BACK*(2.389 if not k else 1.938)
		p.position=a+look
		p.velocity=Vector3.ZERO
		if p.torch.visible!=(a.y<2.):t.tap(KEY_F)
		who=g.spawn(k,a-v*.29,true)
		who.phase=.74 if trial<7 else 5.41
		who.rig.breath=2.04
		who.rig.footing.restart()
	who.position=a+v*((age-17.)/RATE)
	if trial in [5,6]:who.position.y=.72+.5*(who.position.x-24.)
	who.pace=v.length()
	t.face(a+v*.061+Vector3.UP*(.79 if not k else .421))

func hit():
	mark=who.position
	who.hp=1.
	var tissue:=Vector3(.158,1.42,-.364) if who.kind==0 else Vector3(.071,.649,-.246)
	var point:Vector3=who.rig.to_global(who.rig.warped("Spine",tissue))
	for j in route[trial][4]:
		who.wound({"part":&"Spine","tissue":&"hide","position":point,"force":16. if route[trial][4]>1 else 38.,"plate":false,"rest":tissue},route[trial][3])
	last=who.rig.to_global(who.rig.focus)

func current():
	return [who.global_transform,who.death_t,who.rig.focus,who.collapse.drive,who.collapse.struck,who.collapse.shifted]

func conclude(t):
	var f=who.collapse
	var travel:Vector3=who.position-mark
	var drive:Vector3=route[trial][2]
	var step:=drive.normalized().dot(travel)
	var heavy:bool=who.kind==0
	if not f.struck or f.active or not f.launched or who.state!=who.DEAD or who.rig.start_fall.is_empty():bad.append([trial,"state"])
	if f.solid!=heavy or (heavy and (who.hurt_collider.disabled or who.collision_layer!=128)):bad.append([trial,"contact"])
	if t.game.kills!=trial+1:bad.append([trial,"kill count"])
	if f.shifted>3.1 or f.shifted<.081:bad.append([trial,"travel",f.shifted])
	if trial in [0,1,5,6,10] and step<.229:bad.append([trial,"inertia",step])
	if trial in [7,8] and f.braked:block=true
	if trial in [0,3,7,9] and f.splashes!=3:bad.append([trial,"missing splash"])
	if trial>=11 and (f.impulse<.99 or travel.z>-.167):bad.append([trial,"pellets",travel])
	if trial in [5,6]:
		var expected:float=.72+.5*(who.position.x-24.)
		if absf(who.position.y-expected)>.045:bad.append([trial,"ramp",expected,who.position])
		var feet:=.0
		for i in 4:
			var wrist:Vector3=who.rig.to_global(who.rig.joint_at(who.rig.JOINTS[i][2]))
			var floor_y:float=preload("res://ascent.gd").ground(wrist)
			feet=minf(wrist.y-floor_y,feet)
		if feet<-.011:bad.append([trial,"paw",feet])
	if who.position.distance_to(resting)>.00001:bad.append([trial,"late slide"])
	longest=maxf(longest,f.shifted)
	checked+=1
	print("FALL ",trial," shot ",route[trial][4]," speed ",snappedf(f.speed,.01)," delta ",travel," hit ",snappedf(f.arrives,.001)," foam ",f.splashes," wall ",f.obstruction," guard ",f.braked)

func tick(t):
	var g=t.game
	if t.frame==1:make(t)
	if g.mode==g.PAUSE:
		if current()!=snap:bad.append([trial,"pause"])
		freeze+=1
		if freeze==11:t.tap(KEY_ESCAPE)
		return
	var age:=posmod(elapsed,CYCLE)
	if age==0:
		trial+=1
		if trial>=route.size():
			print("COLLAPSE ",checked," trials, max head step ",largest," travel ",longest," contact limit ",block," problems ",bad)
			t.done(checked==13 and bad.is_empty() and block and freeze==11 and largest<.34,"slide, slope, splash, freeze, follow-through")
			return
	if age<18:body_at(t,age)
	elif age==18:hit()
	else:
		var s:=age-18
		var nose:Vector3=who.rig.to_global(who.rig.focus)
		largest=maxf(largest,nose.distance_to(last))
		last=nose
		if s==11 and trial==0:
			snap=current()
			t.tap(KEY_ESCAPE)
		if s in [1,8,17,25,32,39,45,56,89]:t.picture("fall"+str(trial)+"_"+str(s))
		if s==109:resting=who.position
		if age==CYCLE-1:conclude(t)
	elapsed+=1
