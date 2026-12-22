extends RefCounted
## The two real swallows bracket the journey with the two paper ones.
## Listen through the master event, and verify position, bones and the
## relative timing between the two releases. No direct state manipulation.
var spoken:=[]
var issues:=[]
var last:=[Vector3.ZERO,Vector3.ZERO]
var sweep:=[0,0]
var step:=.0
var closest:=INF
var span:=.0
var minimum:=INF
var separation:=.0
var song:=.0
var stroke:=.0
var frozen:=-1.
var stop:=0
var rebound:=.0
var start:=-1
var expected:=&"step"
var soaring:=0

func note(tag:String):
	if tag.begins_with("twitter") or tag.begins_with("flick"):spoken.append(tag)

func fault(what:String):
	if not issues.has(what):issues.append(what)

func tick(t):
	var f:int=t.frame-stop
	var g=t.game
	var p=t.p
	var pair=g.world.station.pair
	var profile:String=t.trace_preset
	if f==1:
		g.sfx.event.connect(note)
		if t.mode=="alarm":profile="gun"
		if profile=="gun":expected=&"fire"
		if profile=="lamp":expected=&"lamp"
		if profile=="still":expected=&"roost"
		for n in ["twitter0","twitter1","flick0","flick1"]:
			if not g.sfx.sounds.has(n):fault("sample "+n)
	if g.mode==g.PAUSE:
		if pair.elapsed!=frozen or pair.birds[0].position!=last[0]:fault("left during pause")
		stop+=1
		if stop==17:t.tap(KEY_ESCAPE)
		return
	if f==58:
		match expected:
			&"fire":t.mouse(true)
			&"lamp":t.tap(KEY_F)
			&"step":
				t.key(KEY_W,true)
				if profile!="walk":t.key(KEY_SHIFT,true)
	if f==59 and expected==&"fire":t.mouse(false)
	if f==160:
		t.key(KEY_W,false)
		t.key(KEY_SHIFT,false)
	if pair.leaving>=.0 and start<0:start=f
	for i in 2:
		var b=pair.birds[i]
		var dist:float=b.position.distance_to(last[i])
		if f>1:step=maxf(step,dist)
		last[i]=b.position
		var m:float=b.tip[0].distance_to(b.tip[1])
		span=maxf(span,m)
		minimum=minf(minimum,m)
		song=maxf(song,b.gasp)
		stroke=maxf(stroke,b.wing)
		if b.nest<0 or b.links.bones.size()!=18:fault("feather rig")
		if b.visible and pair.pushed[i]>.0:
			if b.position.y>7.1:soaring+=1
			var gaze:Vector3=p.cam.to_local(b.position)
			if gaze.z< -.04 and absf(gaze.y/gaze.z)<.674 and absf(gaze.x/gaze.z)<1.17:sweep[i]+=1
		if pair.held and b.opened>.005:fault("already flying")
		if pair.pushed[i]<.0 and b.position.distance_to(pair.cable(pair.AT[i]))>.00003:fault("foot slipped")
		rebound=maxf(rebound,pair.cable(pair.AT[i]).distance_to(pair.base(pair.AT[i])))
	if not pair.empty:closest=minf(closest,last[0].distance_to(last[1]))
	if f in [17,49,61,65,68,71,74,77,80,83,86,89,93,97,103,112,119,135,150,166,183,213,268]:t.picture("flit"+str(f))
	if start>0 and f-start==38 and stop==0 and t.audio_profiler==null:
		frozen=pair.elapsed
		t.tap(KEY_ESCAPE)
		return
	if (pair.empty and g.elapsed>5.1) or f>783:
		separation=pair.pushed[1]-pair.pushed[0]
		print("SWALLOWS ",pair.reason," departure ",pair.pushed," span ",minimum," .. ",span," largest ",step," apart ",closest," player ",pair.closest," speed ",pair.speed," wire ",rebound," sight ",sweep," calls ",spoken," stop ",stop," issues ",issues)
		if not pair.empty or pair.reason!=expected:fault("launch or roof")
		if spoken!=["twitter0","twitter1","flick0","flick1"] or song<.58:fault("sounds")
		if step>.214 or closest<.412 or pair.closest<.812 or separation<.042:fault("flight path")
		if stroke<.804 or span<.398 or minimum>.039 or rebound<.007:fault("movement")
		if pair.height<10. or soaring<32 or pair.loft!=2:fault("daylight")
		if mini(sweep[0],sweep[1])<36:fault("screen time")
		t.done(issues.is_empty(),"swallows, cable and tunnel sound "+str(issues))
