extends RefCounted

var clicks:=0
var splashes:=0
var frozen:=Vector3.ZERO
var stopped:=0
var total:=0
var rot:=.0
var events:=[]
var fired:=0
var contact:=.0
var first:=0
var maximum:=.0
var maximum_throw:=.0
var saved:=0
var swept:=0

func cue(key:String):
	if key.begins_with("case_fall"):clicks+=1
	elif key.begins_with("case_pool"):splashes+=1

func tick(t):
	var f:int=t.frame
	var p=t.p
	var a=p.arms
	var cases=a.cases
	t.game.line_t=.0
	t.game.objective_t=.0
	if f==1:
		t.game.sfx.event.connect(cue)
		if cases.layers.size()!=3:
			t.done(false,"three meshes")
			return
	if f==23:t.picture("ready")
	if f in [26,148,239,370,558]:t.mouse(true)
	if f in [27,149,240,371,559]:t.mouse(false)
	if f==28:
		if cases.counts[0]!=1 or cases.active.size()!=1:
			t.done(false,"single spent case")
			return
		frozen=cases.active[0].point
		t.tap(KEY_ESCAPE)
	if f>28 and f<=42:
		if cases.active[0].point!=frozen:
			t.done(false,"moving during pause")
			return
		stopped+=1
		if f==42:t.tap(KEY_ESCAPE)
	if cases.emitted>fired:
		fired=cases.emitted
		var h=cases.active[-1]
		var i:int=p.weapon
		if h.kind!=i or not h.point.is_finite() or not h.rotation.is_finite() or h.scale<.241:
			t.done(false,"case at port")
			return
		var barrel:Node3D=a.slots[i]
		var part:Node3D=a.actions[i]
		var mouth:Vector3=barrel.to_global(cases.PORT[i]+Vector3.BACK*part.position.z)
		contact=maxf(contact,mouth.distance_to(h.first))
		first=f
		events.append([f,i,snappedf(h.air,.001)])
	if fired>0 and f<first+16:
		t.picture("throw"+str(fired)+"_"+str(f-first))
	if f>42 and f<73 and f%2==0:t.picture("first"+str(f-42))
	if cases.wet>saved:
		saved=cases.wet
		t.picture("pool"+str(saved))
	for item in cases.active:
		maximum=maxf(maximum,item.point.distance_to(item.first))
		if not item.at_rest and not item.flooded:
			rot=maxf(rot,item.speed)
			maximum_throw=maxf(maximum_throw,item.motion.length())
	var alive:=0
	for batch in cases.layers:alive+=batch.visible_instance_count
	if alive!=cases.active.size():
		t.done(false,"instance count out of step")
		return
	if f==122:
		print("CATCH ",events," water ",cases.wet," dry ",cases.dry," taps ",cases.taps," at ",cases.water_point)
		if cases.wet!=1 or splashes!=1 or stopped!=14 or cases.active.size()!=0:
			t.done(false,"track water")
			return
		p.position=Vector3(4.397,.747,5.2)
		t.face(Vector3(4.397,2.067,-4.))
		t.tap(KEY_2)
	if f==156:t.tap(KEY_1)
	if f==190:
		if cases.emitted!=1 or not cases.fired[1]:
			t.done(false,"only the pump expels a red case")
			return
		t.tap(KEY_2)
	if f==227:
		if cases.deferrals!=1 or cases.counts[1]!=1 or cases.fired[1]:
			t.done(false,"finish pump on return")
			return
	if f==338:
		print("PLATFORM ",events," water ",cases.wet," dry ",cases.dry," taps ",cases.taps," still ",cases.grounded)
		if cases.counts[1]!=2 or cases.dry<2 or clicks<2:
			t.done(false,"two expended red shells")
			return
		t.tap(KEY_3)
	if f==480:
		print("RIFLE ",events," water ",cases.wet," dry ",cases.dry," taps ",cases.taps," still ",cases.grounded)
		if cases.counts[2]!=3 or cases.grounded<3 or cases.first_contact!=6:
			t.done(false,"land and settle")
			return
		var point:=Vector3.ZERO
		for h in cases.active:
			if h.at_rest:
				point=h.point
				break
		t.face(point)
		swept=cases.casts
	if f==527:t.picture("platform")
	if f==533:
		if cases.casts!=swept:
			t.done(false,"stationary cases still raycasting")
			return
		p.position=Vector3(18.,.762,-24.3)
		t.face(Vector3(18.,2.2,-37.))
		t.tap(KEY_1)
	if f==673:
		print("HULL ",events," requests ",cases.requests," emitted ",cases.emitted," wet ",cases.wet," dry ",cases.dry," ground ",cases.grounded," audio ",clicks," ",splashes," gap ",contact," radius ",maximum," speed ",maximum_throw," ω ",rot)
		t.done(contact<.0044 and cases.emitted==7 and cases.requests==7 and cases.counts==[2,2,3] and cases.wet>=2 and cases.wet==splashes and clicks>=4 and maximum>1.3 and maximum_throw>3.1 and rot>16.1 and p.total_shots==7,"visible cases, pump interrupted, bounce and settle, track and tunnel water")
