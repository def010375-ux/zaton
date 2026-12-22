extends RefCounted

var clicks:=0
var surveyed:=false
var weak:=0
var screened:=0
var seen:=[]
var first_hit:=-1
var frozen:=[]
var parked:=0
var drift:=.0
var pace_before:=.0
var lowest:=20.
var blocked:=0
var hazard:=0
var finished:=false
var strong:=.0

func cue(k:String):
	if k=="escape":clicks+=1

func pulse(t)->Array:
	var g=t.game
	var p=g.world.gallery.pressure
	var v=p.last
	return [v.rim.rotation.x,v.valve.rotation.x,v.age,p.clock,g.charge.clock,g.first.position]

func aperture(player,c):
	var rig=c.rig
	var eye:Vector3=player.cam.global_position
	for i in range(-8,9):
		for j in range(-5,6):
			var rest:=Vector3(float(i)*.041,1.421+float(j)*.062,-1.318)
			var mark:Vector3=rig.to_global(rig.warped(&"Head",rest))
			var hit:Dictionary=c.zones.ray(rig,eye,eye.direction_to(mark),17.)
			if hit and hit.plate:screened+=1
			elif hit and hit.part in [&"Head",&"Jaw",&"Hyoid"]:weak+=1
	surveyed=true
	print("APERTURE ",weak," open and ",screened," screened")

func tick(t):
	var game=t.game
	var p=t.p
	var pressure=game.world.gallery.pressure
	var f:int=t.frame-parked
	var test:String=t.trace_preset
	var left:bool=test.begins_with("left")
	var fire_at:=202 if left else 269
	if test.is_valid_int():fire_at=test.to_int()
	if test=="soon":fire_at=146
	if f==1:
		game.objective_t=.0
		p.position=Vector3(17.998,.746,-11.537)
		p.velocity=Vector3.ZERO
		seed(762815)
		if test=="light":t.tap(KEY_F)
		game.sfx.event.connect(cue)
		if test=="clean":game.hud.visible=false
		for v in pressure.vents:print("WHEEL ",v.location," normal ",v.normal," tip ",v.tip)
	if game.mode==game.PAUSE:
		if frozen!=pulse(t):
			t.done(false,"pressure leaked during pause")
			return
		parked+=1
		if parked>=11:t.tap(KEY_ESCAPE)
		return
	if f<35:t.face(game.world.relay.ball()+Vector3(-.311,.092,.0))
	if f==35:t.tap(KEY_E)
	if f==120 and test in ["buck","rifle"]:t.tap(KEY_2 if test=="buck" else KEY_3)
	var target=pressure.vents[0 if left else 2]
	var center:Vector3=target.location
	var focus:=Vector3(18.,2.245,-29.87)
	if test=="edge":center+=Vector3(.0,.335,0)
	if f>=57 and f<82:t.face(game.world.relay.ball().lerp(focus,smoothstep(57.,82.,float(f))))
	if f>=fire_at-23 and f<=fire_at:
		t.face(focus.lerp(center,smoothstep(float(fire_at-23),float(fire_at-5),float(f))))
	if f==fire_at-2:
		var from:Vector3=p.cam.global_position
		for v in pressure.vents:
			var r:Dictionary=p.trace(from,from.direction_to(v.location))
			if r:
				print("PROBE ",v.location," ",r.collider.get_path()," ",r.position)
				if r.collider==v.valve:seen.append(v.location)
	if f==fire_at:
		pace_before=game.first.pace
		t.mouse(true)
	if f==fire_at+1:t.mouse(false)
	var elapsed:=f-fire_at
	var beast=game.first
	if f>fire_at and beast:
		if elapsed==2 and test=="rifle":t.face(center)
		if elapsed>=12 and elapsed<=36:
			t.face(center.lerp(beast.position+Vector3.UP*1.351,smoothstep(12.,36.,float(elapsed))))
		if elapsed%11==1 and elapsed<128:
			print("TEST ",f," t ",snappedf(game.stage_t,.001)," z ",beast.position.z," v ",beast.pace," wt ",pressure.weight," contact ",pressure.catches," age ",target.age," clocks ",game.charge.clock," hood ",beast.hood.fold," hp ",beast.hp)
		if pressure.catches and first_hit<0:first_hit=f
		if pressure.clock>.427 and not surveyed:aperture(p,beast)
		if pressure.clock>.38 and pressure.clock<.716:
			lowest=minf(lowest,beast.pace)
			if beast.hood.fold>.071:blocked+=1
			if beast.state==beast.WINDUP:hazard+=1
		if pressure.catches and pressure.clock>=.311 and parked==0:
			frozen=pulse(t)
			t.tap(KEY_ESCAPE)
			return
		strong=maxf(strong,pressure.weight)
		drift=maxf(drift,absf(target.valve.rotation.x-target.rim.rotation.x))
	if elapsed in [-2,1,4,7,10,13,16,19,22,25,28,31,34,41,48,54,60,69,76,88,102,118,136,157,191]:
		t.picture("jet"+str(elapsed))
	if elapsed>157 and not finished:
		finished=true
		if pressure.active or target.steam.visible:
			t.done(false,"wet after venting")
			return
	if elapsed>196:
		print("BLOW ",[test,fire_at,seen.size(),pressure.released,pressure.impacts,clicks,pressure.catches,pressure.active,pressure.contact,game.charge.delay,drift,blocked,lowest,strong,parked,hazard]," rotation ",target.rim.rotation.x," hp ",p.hp," beast ",beast.hp," attacks ",beast.attack_count)
		var correct:bool=pressure.released==1 and pressure.active==0 and clicks==1 and absf(target.rim.rotation.x)>.113 and drift<.00031
		if test=="soon":
			t.done(correct and pressure.catches==0 and game.charge.delay==.0 and p.hp<100.,"premature release misses")
			return
		correct=correct and pressure.catches==1 and strong>.9 and parked==11 and blocked==0 and hazard==0
		correct=correct and pace_before>1. and lowest<.89 and weak>56 and game.stage==game.ASSAULT and p.hp<100.
		correct=correct and beast.hp==205. and absf(pressure.last.rest)<.00001
		t.done(correct,"shootable steam valve, charge and exposure")
