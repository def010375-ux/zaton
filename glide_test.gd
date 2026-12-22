extends RefCounted

class Meter extends Node:
	var observer
	func _process(_dt):
		observer.measure()

var src
var test_player
var faults:=[]
var steps:=0
var repeated:=0
var delays:=PackedFloat64Array()
var times:=PackedFloat64Array()
var latest:=-1.
var mode:=""
var travel:=.0
var injected:=.0
var sampled:=0
var max_ss:=.0
var difference:=.0
var tip_error:=.0
var tip_samples:=0
var frames:=0
var spins:=0
var rotations:=.0
var save:=Transform3D.IDENTITY
func issue(key:String):
	if not faults.has(key):faults.append(key)
func tick(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	if i==1:
		src=t
		mode=t.trace_preset
		test_player=p
		g.get_tree().process_frame.connect(feed)
		var meter:=Meter.new()
		meter.process_priority=980
		meter.observer=self
		g.add_child(meter)
		print("TEST GLIDE ",mode," camera ",p.cam.get_class()," rate ",Engine.physics_ticks_per_second," legacy ",g.get_tree().physics_interpolation)
	if i==11:t.key(KEY_W,true)
	if 51<=i and i<=64:t.picture("step"+str(i))
	if i==155:t.key(KEY_W,false)
	if i==220:t.sight(true)
	if i==237:t.sight(false)
	if i==246:
		t.tap(KEY_ESCAPE)
		save=p.cam.global_transform
	if i==256:
		if p.cam.global_transform!=save:issue("pose changed while paused")
		t.tap(KEY_ESCAPE)
	if i==266:
		t.mouse(true)
		t.mouse(false)
	if i==270:t.tap(KEY_R)
	if i>260 and i<304 and i%2==0:t.picture("spark"+str(i))
	if i==372:
		if p.total_shots!=1 or p.ammo[0]!=10 or p.reserve[0]!=39:issue("weapon")
		if absf(p.rotation.y+injected+rotations)>.00022:issue("duplicated motion")
		if tip_error>.00019 or tip_samples<1:issue("flash disconnected")
		if difference>.00071:issue("mirror")
		if max_ss>.00021 or sampled<1:issue("mouse latency")
		if steps<1 or (steps>=80 and repeated>2):issue("duplicate views")
		print("COUPLING t=",tip_samples," max ",tip_error," poses ",frames," changes ",spins," shot yaw ",rotations)
		print("GLIDE move frames ",steps," identical ",repeated," coverage ",snappedf(travel,.001)," spread ",noise(times)," look samples ",sampled," err mean ",mean(delays)," err peak ",max_ss," final ",p.rotation.y+injected+rotations," difference ",difference," faults ",faults)
		t.done(faults.is_empty(),"motion between physics steps, direct pointer, pause and reload")
func feed():
	if not is_instance_valid(src):return
	var i:int=src.frame
	if i>=171 and i<=214:
		var e:=InputEventMouseMotion.new()
		e.screen_relative=Vector2(2.375,.0)
		e.relative=e.screen_relative
		injected+=e.screen_relative.x*test_player.SENSITIVITY
		src.game._input(e)
	if i>=262 and i<=271:
		var e:=InputEventMouseMotion.new()
		e.screen_relative=Vector2(12.375,-2.36)
		e.relative=e.screen_relative
		rotations+=e.screen_relative.x*test_player.SENSITIVITY
		src.game._input(e)
func measure():
	if not is_instance_valid(src) or not is_instance_valid(test_player):return
	var i:int=src.frame
	var cam:Camera3D=test_player.cam
	var view:=cam.get_camera_transform()
	var phase_at:=Engine.get_physics_interpolation_fraction()
	frames+=1
	var fx=test_player.arms.firelight
	if fx.source.visible and fx.weapon==test_player.weapon:
		var h:Node3D=test_player.arms.slots[test_player.weapon]
		var socket:Vector3=h.to_global(test_player.arms.sockets[test_player.weapon])
		var ignited:Vector3=fx.source.to_global(Vector3(.0,.0,.5))
		tip_error=maxf(tip_error,socket.distance_to(ignited))
		tip_samples+=1
		if not test_player.look.is_zero_approx():spins+=1
	if i>=37 and i<=144:
		var along:=-view.origin.z
		if steps:
			var change:=along-latest
			if absf(change)<.00001:repeated+=1
			travel+=change
			times.append(change)
		latest=along
		steps+=1
		if i<41:print("WALK ",i," ",phase_at," at ",along," feet ",test_player.position.z)
	if i>=172 and i<=215:
		var a:=atan2(view.basis.z.x,view.basis.z.z)
		var err:=absf(a+injected)
		delays.append(err)
		max_ss=maxf(max_ss,err)
		sampled+=1
		if i<174:print("LOOK ",i," ",phase_at," at ",a," yaw ",test_player.rotation.y," want ",-injected," pending ",test_player.look.x)
	if i>=171 and i<=240 and src.game.world.water.ready_tex:
		var ref:Camera3D=src.game.world.water.mirror
		var m:=Vector3(1.,-1.,1.)
		var expected:=view.basis.z*m
		difference=maxf(difference,expected.distance_to(ref.get_camera_transform().basis.z))
func mean(v:PackedFloat64Array)->float:
	var sum:=.0
	for x in v:sum+=x
	return sum/maxi(1,v.size())
func noise(v:PackedFloat64Array)->float:
	var sum:=.0
	var a:=mean(v)
	for x in v:sum+=(x-a)*(x-a)
	return sqrt(sum/maxi(v.size(),1))
