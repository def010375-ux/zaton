extends RefCounted

var checked:=0
var eyes:=0
var worst:=0
var trouble:=[]
var stops:=[]
var step:=-1
var shot:=false
var last_point:=Vector2.ZERO
var stalled:=0

func fault(key:String):
	if not trouble.has(key):trouble.append(key)

func pilot(t,from:Vector2,goal:Vector2):
	var g=t.game
	var helper=g.guidance
	var p:Vector2=from
	var recent:=PackedVector2Array()
	var ix:=0
	var probes:=0
	var longest:=0
	var trace:=[]
	while p.distance_to(goal)>.41 and ix<1601:
		var head:=Time.get_ticks_usec()
		var follow:Vector2=helper.trace_path(g.world.hunt,p,goal)
		var time:=Time.get_ticks_usec()-head
		longest=maxi(longest,time)
		if follow.distance_to(p)<.026:
			fault("dead point "+str(p))
			break
		if recent.size()>=4 and p.distance_to(recent[recent.size()-4])<.032:
			fault("loop "+str(from)+" via "+str(p))
			break
		if trace.size()<9 and (trace.is_empty() or trace.back()!=follow):trace.append(follow)
		recent.append(p)
		p=p.move_toward(follow,.452)
		probes+=1
		ix+=1
	worst=maxi(worst,longest)
	checked+=probes
	print("WALK ",from," to ",goal," via ",trace," tests ",probes," us ",longest)
	if p.distance_to(goal)>.41:fault("stranded from "+str(from))

var tag:=""
var where:=""
var legs:=[]
var plan:=0
var waits:=0
var visited:=0
var next:=.0
var stride:=.0
var gone:=.0
var label_at:=-20
var samples:=0

func move(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	var nav=g.guidance
	var at:=Vector2(p.position.x,p.position.z)
	var slow:bool=t.trace_preset in ["slow","stairs"]
	var sprint:bool=t.trace_preset=="fast"
	if plan==0:
		plan=1
		t.tap(KEY_TAB)
		if t.trace_preset=="lost":
			p.position=Vector3(-1.,.04,-12.1)
			p.rotation.y=-PI*.867
		if t.trace_preset=="car":
			p.position=Vector3(7.375,.78,-8.712)
			p.rotation.y=1.44
		if t.trace_preset=="stairs":
			p.position=Vector3(18.,.77,-37.417)
			plan=2
			g.set_stage(g.ASCENT)
			g.world.open_gate()
			g.world.gallery.set_barrier(1.)
		if t.trace_preset.begins_with("transit"):
			g.set_stage(g.COURT)
			g.wave=4
			plan=3
			g.objective="Дойдите до причала у моста"
			var bus:int=t.trace_preset.get_slice("-",1).to_int()
			var offset:float=t.trace_preset.get_slice("-",2).to_float()-5.
			p.position=g.world.transit.fleet[bus].to_global(Vector3(.091,.883,offset))
		if t.trace_preset in ["pool","doors","deadend"]:
			g.set_stage(g.COURT)
			g.wave=4
			plan=3
			g.objective="Дойдите до причала у моста"
			p.position=Vector3(48.5,7.782,-63.5) if t.trace_preset=="pool" else (Vector3(40.9,7.771,-64.7) if t.trace_preset=="doors" else Vector3(44.,7.753,-120.))
		return
	if i==44:t.picture("here")
	if i==47:
		var old:float=nav.ttl
		t.tap(KEY_ESCAPE)
		for j in 3:t.mouse(false)
		if g.mode!=g.PAUSE or is_zero_approx(old):fault("lost on pause")
	if i==58:t.picture("pause")
	if i==75:t.tap(KEY_ESCAPE)
	if i<206:return
	if i==206:
		if nav.active or nav.ttl>.0:fault("hint not released")
		t.key(KEY_TAB,true)
		return
	if i%12==1:visited+=1
	if g.mode!=g.PLAY:return
	if nav.tip!=where:
		where=nav.tip
		label_at=i
		print("POINT ",i," place ",p.position," hint ",where," top ",nav.message)
	if i==label_at+13:
		t.picture("arrow"+str(samples))
		samples+=1
	if plan==1 and g.prompt.contains("рубильник"):
		legs.append(i)
		g.set_stage(g.ASCENT)
		g.world.open_gate()
		g.world.gallery.set_barrier(1.)
		g.objective="Пройдите через ворота справа в конце галереи"
		plan+=1
		waits=14
		t.key(KEY_W,false)
	if plan==2 and p.position.x>37.017:
		legs.append(i)
		g.set_stage(g.COURT)
		g.wave=4
		g.objective="Дойдите до причала у моста"
		plan+=1
	if plan==3 and g.stage==g.RIVER:
		legs.append(i)
		plan+=1
	if waits>0:
		waits-=1
		return
	if plan==4 and g.prompt.contains("красный сигнал"):
		t.key(KEY_W,false)
		legs.append(i)
		print("ORIENT plans ",legs," samples ",samples," queries ",nav.queries," paths ",nav.paths," distance ",gone," faults ",trouble)
		t.done(trouble.is_empty(),"Tab and bearings from station through turns to signal")
		return
	if not nav.active or not nav.show_arrow:
		fault("direction missing "+str(i))
		t.done(false,str(trouble))
		return
	var angle:float=Vector2.UP.angle_to(nav.direction)
	var target:float=clampf(angle,-.041 if slow else -.077,.041 if slow else .077)
	var e:=InputEventMouseMotion.new()
	e.screen_relative=Vector2(target,p.pitch+.099)/p.SENSITIVITY
	e.relative=e.screen_relative
	g._input(e)
	t.key(KEY_SHIFT,sprint)
	t.key(KEY_W,absf(angle)<(.352 if slow else .543))
	if last_point!=Vector2.ZERO:gone+=at.distance_to(last_point)
	last_point=at
	if i%85==1:
		if stride+.22>gone:stalled+=1
		else:stalled=0
		stride=gone
		print("VANE ",i," stage ",g.stage," at ",p.position," bearing ",nav.towards," angle ",angle," hint ",nav.tip)
		if stalled>=3:
			t.picture("stuck")
			t.done(false,"steering failed at "+str(p.position)+" via "+str(nav.towards))


func reports(t):
	var g=t.game
	var p=t.p
	var nav=g.guidance
	var i:int=t.frame
	if i==1:
		if nav.active or nav.ttl!=.0:fault("initial")
		var here:Vector3=p.position
		var stage:int=g.stage
		var phase:float=g.stage_t
		var current:String=g.objective
		g.objective="check"
		for k in [g.POWER,g.ASSAULT,g.RESCUE]:
			g.stage=k
			g.stage_t=3.177
			if nav.objective(g)=="check" or nav.advice(g).is_empty():fault("stale main")
			if k in [g.POWER,g.ASSAULT] and nav.destination(g).is_finite():fault("enemy marker")
		g.boarding.ready=true
		if nav.destination(g)!=nav.DECK or not nav.objective(g).contains("трап"):fault("boarding")
		g.boarding.ready=false
		for k in 2:
			var cabinet=p.arms.medicine.units[k]
			g.stage=g.ASCENT if k==0 else g.COURT
			p.position=cabinet.frame.origin+Vector3(.0,-1.52,1.08)
			p.hp=47.
			if not nav.advice(g).contains("аптечка"):fault("first aid")
			cabinet.used=true
			if nav.advice(g).contains("аптечка"):fault("used cabinet")
			cabinet.used=false
			p.hp=100.
		p.position=here
		g.stage=stage
		g.stage_t=phase
		g.objective=current
		t.tap(KEY_TAB)
	if i==5:
		if not nav.active or not nav.show_arrow or nav.direction.dot(Vector2.UP)<.9:fault("ahead")
		p.rotation.y+=PI*.5
	if i==11:
		if nav.direction.dot(Vector2.RIGHT)<.9:fault("right")
		p.rotation.y+=PI*.5
	if i==14:
		if nav.direction.dot(Vector2.DOWN)<.9:fault("behind")
	if i==181:
		if nav.active:fault("timeout")
		print("NOTICES ",trouble)
		t.done(trouble.is_empty(),"charge and rescue, nearby unused first aid, heading and timeout")

func tick(t):
	if t.trace_preset=="calls":
		reports(t)
		return
	if t.trace_preset!="grid":
		move(t)
		return
	var g=t.game
	var p=t.p
	var train=g.guidance
	var i:int=t.frame
	if i==1:
		stops=[
			[Vector2(0,10),train.RELAY],[Vector2(-1,15),train.RELAY],[Vector2(-1,-14),train.RELAY],
			[Vector2(7.5,12),train.RELAY],[Vector2(2.4,.0),train.RELAY],
			[Vector2(7.5,-4.),train.RELAY],[Vector2(8.7,-8.7),train.RELAY],
			[Vector2(17.968,-11.542),train.EXIT],[Vector2(0,10),train.EXIT],
			[Vector2(44,-39),train.ARCH],[Vector2(40.9,-64.7),train.ARCH],
			[Vector2(48.5,-63.5),train.ARCH],[Vector2(55,-47),train.ARCH],
			[Vector2(49,-59),train.ARCH],[Vector2(29,-84),train.ARCH],[Vector2(43,-93),train.ARCH],
			[Vector2(44,-121),train.FLARE],[Vector2(25,-130),train.FLARE],
			[Vector2(30.49,-140.68),train.DECK],[Vector2(29.08,-143.7),train.FLARE],
			[Vector2(36.75,-132.),train.DECK],[Vector2(7.78,-8.96),train.DECK]]
	if i<=stops.size():
		var pair:Array=stops[i-1]
		pilot(t,pair[0],pair[1])
		return
	print("BEARINGS ",checked," paths ",train.paths," rows ",stops.size()," us ",worst," problems ",trouble)
	t.done(trouble.is_empty(),"directions")
