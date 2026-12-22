extends RefCounted

var trial:=[]
var faults:=[]
var longest:=.0
var worst:=.0
var slowest:=.0
var nearest:=1.
var droop:=.0
var passed:=0
var drift:=.0
var last_tip:=Vector3.ZERO
var clipping:=0
var horn_clear:=1.
const EYE_A:=Vector3(.4904,3.239,8.3377)
const EYE_B:=Vector3(.3238,3.272,8.4588)
const CLAMP:=Vector3(.403,3.211,8.402)
const ALONG:=Vector3(-.8015,.1408,.5811)
var most:=.0

func scan(tie):
	for j in 2:
		var cord=tie.tails[j]
		var line:PackedVector3Array=cord.now
		var spans:PackedVector3Array=cord.span
		if line[0].length()>.0001 or spans[0].length()<.001:
			if not faults.has("knot"):faults.append("knot")
		var run:=.0
		for i in range(1,line.size()):
			var r:Vector3=line[i]
			run+=r.distance_to(line[i-1])
			var p:Vector3=r+tie.HOOK
			for q in [p-spans[i],p,p+spans[i]]:
				var k:Vector3=Geometry3D.get_closest_point_to_segment(q,EYE_A,EYE_B)
				var w:Vector3=Geometry3D.get_closest_point_to_segment(q,CLAMP-ALONG*.048,CLAMP+ALONG*.048)
				horn_clear=minf(horn_clear,minf(k.distance_to(q)-.019,w.distance_to(q)-.046))
			var distance:=Vector2(p.x,p.z-8.677).length()
			nearest=minf(nearest,distance)
			var z:=p.z-8.684+.714*absf(p.x)
			if absf(z)<.123 and p.y<3.243-.169*absf(p.x):
				clipping+=1
			if not r.is_finite() or not spans[i].is_finite():
				if not faults.has("finite"):faults.append("finite")
		worst=maxf(worst,absf(run-tie.PIECES[j])/tie.PIECES[j])
		var tip:=line[tie.SPANS]
		if j==0:
			longest=maxf(longest,tip.x)
			droop=minf(droop,tip.y)
			if last_tip!=Vector3.ZERO:
				drift+=tip.distance_to(last_tip)
				most=maxf(most,tip.distance_to(last_tip))
			last_tip=tip
		else:slowest=minf(slowest,tip.y)
		passed+=1

func tick(t):
	var i:int=t.frame
	var game=t.game
	var p=t.p
	var hull=game.world.ferry
	var tie=hull.ribbons
	if i==1:
		game.set_stage(game.RIVER)
		game.elapsed=79.17
		game.objective_t=0.
		game.wave=4
		p.collision_mask=0
		p.velocity=Vector3.ZERO
		p.arms.visible=false
		game.hud.visible=false
	if i==134:
		t.tap(KEY_ESCAPE)
		trial=[tie.total,tie.previous,tie.tails[0].now.duplicate(),tie.tails[1].now.duplicate()]
	if i==164:
		if trial!=[tie.total,tie.previous,tie.tails[0].now,tie.tails[1].now]:faults.append("pause")
		t.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	var time:float=game.elapsed-79.17
	var speed:=1.363+2.724*smoothstep(.0,7.36,time)
	var angle:=PI-.0523-.036*sin(time*.466)
	if t.trace_preset=="storm":speed+=.8
	if t.trace_preset=="inbound":angle+=PI
	if t.trace_preset=="slow":speed=1.148
	var velocity:=Vector3(sin(angle),.0,cos(angle))*speed
	if i==1:hull.position=Vector3(24.036,7.06,-154.78)
	hull.position+=velocity/60.
	hull.rotation=Vector3(-.011*cos(i*.06),angle,.018*sin(i*.051))
	hull.pilot.velocity=velocity
	hull.pilot.speed=speed
	var eye:=Vector3(-.299,3.519,7.661)
	var gaze:=Vector3(-.374,2.411,19.5)
	if t.trace_preset=="close" or i>554:
		eye=Vector3(-.147,3.511,7.917)
		gaze=Vector3(-.03,3.237,8.585)
	p.position=hull.to_global(eye)-Vector3.UP*1.63
	p.velocity=Vector3.ZERO
	t.face(hull.to_global(gaze))
	if i>25:scan(tie)
	if i in [31,83,132,174,237,281,347,412,489,534,564,608,638]:
		t.picture("bow"+str(i))
	if i>=640:
		if t.trace_preset!="inbound" and longest<.226:faults.append("stream")
		if not hull.parts.has("BowCleat") or not hull.parts.has("CastingLine") or horn_clear<.0:faults.append("cleat")
		if drift<1.17 or worst>.132 or nearest<.016 or clipping>0 or slowest>-.088:faults.append("motion")
		print("TIE ",passed," max stretch ",worst," nearest ",nearest," travel ",drift," tip jump ",most," hang ",slowest," drift ",longest," clear ",horn_clear," contact ",clipping," faults ",faults)
		t.done(faults.is_empty() and passed>1010,"twin lengths, wind, post, board clearance, pause and gusts")
