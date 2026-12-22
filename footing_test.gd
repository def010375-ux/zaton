extends RefCounted

## Independent contact measurements in the real level. The virtual mark
## tracked here is under the hand, not at the wrist or on the leg axis.
const Stair=preload("res://ascent.gd")
const LENGTH:=155
var actor
var prior:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var on_ground:=[false,false,false,false]
var errors:=[]
var slides:=[]
var peaks:=[]
var lifts:=0
var contacts:=0
var passed:=0
var runs:=[]
var path:=""
var details:=false
var toe_min:=1.
var toe_max:=-1.
var step_height:=-1.
var extent:=.0

func floor_at(w,q:Vector3)->float:
	match path:
		"grate":return .795 if absf(q.x-18.)<.888 else .741
		"stairs","down":return Stair.ground(q)
	return w.street.grade(q)

func walk(t,age:int):
	var w=t.game.world
	var u:=float(age)/float(LENGTH-1)
	var delta:=u*PI*1.1
	var pos:=Vector3.ZERO
	var facing:=Vector3.BACK
	match path:
		"grate":
			pos=Vector3(18.,.72,lerpf(-33.,-19.,u))
		"road":
			pos=Vector3(44.,.0,lerpf(-59.,-44.125,u))
			pos.y=w.street.grade(pos)-.017
		"turn":
			pos=Vector3(44.25+1.725*cos(delta),.0,-52.+1.725*sin(delta))
			pos.y=w.street.grade(pos)-.017
			facing=Vector3(-sin(delta),.0,cos(delta))
		"stairs","down":
			var x:=lerpf(25.56,36.593,u if path=="stairs" else 1.-u)
			pos=Vector3(x,Stair.grade(x),-39.)
			facing=Vector3.RIGHT if path=="stairs" else Vector3.LEFT
	var speed:=.0 if age==0 else pos.distance_to(actor.position)*60.
	actor.global_position=pos
	actor.rotation.y=atan2(-facing.x,-facing.z)
	actor.pace=speed
	actor.velocity=facing*speed
	actor.animate(1./60.)
	var side:Vector3=actor.basis.x
	var at:=pos+facing*(2.391 if actor.kind==1 else 3.742)
	if path in ["road","turn"]:at=pos+side*(2.746 if actor.kind==1 else 3.964)+facing*1.57
	if path in ["stairs","down"]:at+=side*1.372
	if "flank" in t.trace_preset:at=pos-side*3.47+facing*.531
	if path=="grate":at.y=.72
	else:at.y=Stair.grade(at.x) if path in ["stairs","down"] else w.street.grade(at)
	t.p.velocity=Vector3.ZERO
	t.p.position=at
	var level:=.476 if actor.kind==1 else .755
	if "high" in t.trace_preset:level=1.583
	t.p.cam.position.y=level-1.63
	t.face(pos+Vector3.UP*(.546 if actor.kind==1 else .913))
	if t.mode=="pads" and age in [25,31,37,43,49,55,61,67,73,79,85,91,97,103,109,115,121,127]:
		t.picture(path+str(actor.kind)+"_"+str(age))

func measure(w,age:int):
	var rig=actor.rig
	for k in 4:
		var step=rig.footing.paws[k]
		var key:String=rig.JOINTS[k][2]
		var pos:Vector3=rig.to_global(rig.warped(key,rig.bind_points[key]+step.offset))
		var nail:Vector3=rig.bind_points[key]
		nail.z-=(.514 if k<2 else .423) if rig.heavy else .276
		nail.y=(.001 if k<2 else .025) if rig.heavy else .004
		var point:Vector3=rig.to_global(rig.warped(key,nail))
		var level:float=floor_at(w,pos)
		if age>22:
			if step.planted:
				contacts+=1
				var error:=absf(pos.y-level)
				var drift:=.0
				if on_ground[k]:
					drift=pos.distance_to(prior[k])*60.
					slides.append(drift)
				errors.append(error)
				var toe:=point.y-floor_at(w,point)
				toe_min=minf(toe_min,toe)
				toe_max=maxf(toe_max,toe)
				if step.entered:lifts+=1
				if details and (error>.053 or drift>.362):
					print("OFFSET ",path," k ",k," f ",age," ",pos," target ",step.anchor.origin," y ",snappedf(error,.001)," drift ",snappedf(drift,.001))
			else:
				step_height=maxf(step_height,pos.y-level)
			peaks.append(pos.distance_to(prior[k])*60.)
			extent=maxf(extent,point.distance_to(actor.position))
		prior[k]=pos
		on_ground[k]=step.planted

func read(a:Array,v:float)->float:
	if a.is_empty():return INF
	return snappedf(a[floori((a.size()-1)*v)],.0001)

func sn(v:float)->float:
	return snappedf(v,.001)

func finish():
	errors.sort()
	slides.sort()
	peaks.sort()
	print("PAWS ",path," #",actor.kind," points ",contacts," planted ",lifts,
		" slide ",read(slides,.95),"/",read(slides,1.)," height ",read(errors,.95),"/",read(errors,1.),
		" claws ",sn(toe_min),"/",sn(toe_max)," apex ",sn(step_height)," speed ",read(peaks,1.)," extent ",sn(extent))
	var success:bool=contacts>157 and lifts>=7 and read(errors,.95)<.017 and read(slides,.95)<.027
	success=success and toe_min>-.049 and toe_max<.049 and read(errors,1.)<.051 and read(slides,1.)<1.24
	success=success and extent<2.8 and step_height>.117 and read(peaks,1.)<35.
	if success:passed+=1

func tick(t):
	var f:int=t.frame-1
	var age:=posmod(f,LENGTH)
	var index:=f/LENGTH
	if f==0:
		seed(727101)
		t.p.arms.visible=false
		t.game.hud.visible=false
		details="inspect" in t.trace_preset
		for j in 5:t.game.world.gallery.illuminate(j,true)
		for point in ["grate","road","turn","stairs","down"]:
			if not ("only" in t.trace_preset) or point in t.trace_preset:
				for kind in 2:runs.append([point,kind])
		if runs.is_empty():
			t.done(false,"empty inspection")
			return
	if age==0:
		if actor:actor.queue_free()
		contacts=0
		lifts=0
		step_height=-1.
		extent=.0
		toe_min=1.
		toe_max=-1.
		peaks.clear()
		slides.clear()
		errors.clear()
		path=runs[index][0]
		var at:=Vector3(18.,.72,-29.) if path=="grate" else Vector3(44.,7.72,-52.)
		actor=t.game.spawn(runs[index][1],at,false)
		actor.phase=.178
		if "shift" in t.trace_preset:actor.phase=4.214
		if t.trace_preset.is_valid_float():actor.phase=t.trace_preset.to_float()
		t.game.enemies.erase(actor)
	walk(t,age)
	measure(t.game.world,age)
	if age+1==LENGTH:
		finish()
		if index+1==runs.size():
			t.done(passed==runs.size(),"paw stance, curves and two directions on the stairway "+str(passed)+"/"+str(runs.size()))
