extends RefCounted
## Physical approach trial. The actual hull and fenders are swept past
## the steelwork, the channel buoy, flooded stock and the timber pier.
var shell:=PhysicsShapeQueryParameters3D.new()
var fender:=PhysicsShapeQueryParameters3D.new()
var stopped:=[]
var last:=Vector3.ZERO
var paused:Transform3D
var path:=.0
var peak:=.0
var lean:=.0
var high:=.0
var near:=INF
var rate:=.0
var last_t:=-2.
var distance_goal:=.0
var checked:=0
var auto:=false
var horns:=0
var contacts:=0
var high_rpm:=.0
var reverse:=.0
var flashes:=0
var on_flash:=false
var best_aim:=0.

func noted(key:String):
	if key=="salute":horns+=1
	if key=="cushion":contacts+=1

func disjoint(d,area:PhysicsShapeQueryParameters3D,pose:Transform3D)->bool:
	area.transform=pose
	var result:=get_contact(d.p.get_world_3d().direct_space_state,area)
	if not result.is_empty():
		d.done(false,"ferry collided "+str(result[0].collider.get_path())+" at "+str(pose.origin))
		return false
	checked+=1
	return true

func get_contact(space:PhysicsDirectSpaceState3D,area:PhysicsShapeQueryParameters3D)->Array:
	return space.intersect_shape(area,2)

func tripod(d,boat,which:String):
	var p=d.p
	var place:=Vector3.ZERO
	var mark:=Vector3(.0,2.382,.0)
	match which:
		"over":place=Vector3(-8.234,27.283,-7.471)
		"stern":place=Vector3(-8.4,2.087,-13.22)
		"bow":place=Vector3(8.7,1.467,14.4)
		"side":place=Vector3(-11.271,2.378,16.371)
		"foam":
			place=Vector3(5.781,2.171,-12.272)
			mark=Vector3(1.784,.3,-6.815)
		"fenders":
			place=Vector3(-7.614,.911,-11.734)
			mark=Vector3(-2.817,.538,.31)
		_:return
	p.velocity=Vector3.ZERO
	p.collision_mask=0
	p.arms.visible=false
	p.position=boat.to_global(place)-Vector3.UP*1.63
	d.face(boat.to_global(mark))

func tick(d):
	var frame:int=d.frame
	var mode:String=d.trace_preset
	var game=d.game
	var p=d.p
	var w=game.world
	var boat=w.ferry
	var route=boat.pilot
	if frame==1:
		game.sfx.event.connect(noted)
		game.set_stage(game.RIVER)
		game.elapsed=74.75 if mode!="noon" else 122.61
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.093,7.77,-140.627)
		if mode=="near":p.position=w.dispenser.to_global(Vector3(.0,.03,.837))
		if mode=="far":p.position=w.dispenser.to_global(Vector3(-.171,.03,1.934))
		if mode=="left":p.position=w.dispenser.to_global(Vector3(-.821,.03,1.361))
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
		shell.shape=boat.parts.SwallowHull.create_convex_shape(true,true)
		fender.shape=boat.parts.FenderRing.create_convex_shape(true,true)
		for a in [shell,fender]:
			a.collision_mask=16
			a.exclude=[w.water.channel.get_rid(),boat.details.get_rid()]
			a.margin=.016
		auto=mode in ["","idle","near","far","left","noon"]
		last=boat.global_position
	if frame<=20:d.face(w.SIGNAL)
	if frame==20:d.tap(KEY_E)
	if frame>23 and game.stage!=game.RESCUE:
		d.done(false,"failed to signal")
		return
	if frame==940:
		d.tap(KEY_ESCAPE)
		paused=boat.global_transform
		stopped=[boat.exhaust.released,boat.wheels[0].global_transform,boat.source.global_transform,
			w.water.wash.last if w.water.wash else .0]
	if frame==963:
		if paused!=boat.global_transform or stopped!=[boat.exhaust.released,boat.wheels[0].global_transform,
				boat.source.global_transform,w.water.wash.last if w.water.wash else .0]:
			d.done(false,"ship not paused")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	if frame>78:
		tripod(d,boat,mode)
		if mode=="look" and frame==704:
			d.face(Vector3(38.,11.,-166.))
	if frame in [83,144,236,346,432,536,621,730,822,873,923,997,1036,1066,1096,1124,1152,1188,1260,1322,1379,1407,1447,1491,1534,1573,1627,1651]:
		d.picture("course"+str(frame))
	if not route.underway:return
	if not boat.diesel or not boat.whirl or not boat.surf:
		d.done(false,"motor audio not available")
		return
	high_rpm=maxf(high_rpm,boat.diesel.pitch_scale)
	reverse=maxf(reverse,boat.reverse)
	best_aim=maxf(best_aim,absf(boat.lamp.rotation.y))
	if boat.range_light>1.41:
		if not on_flash:flashes+=1
		on_flash=true
	else:on_flash=false
	if not boat.lamp.global_transform.is_equal_approx(boat.pivot_hit.global_transform):
		d.done(false,"headlamp without collision")
		return
	for i in boat.wheels.size():
		if not boat.wheels[i].global_transform.is_equal_approx(boat.tyres[i].global_transform):
			d.done(false,"moving tyre collision")
			return
	var time:float=route.running_time
	var now:Vector3=boat.global_position
	var gap:=Vector2(now.x-last.x,now.z-last.z).length()
	if gap>.109 or now.y<6.929 or now.y>7.189:
		d.done(false,"unsafe speed or heave "+str(gap)+" at "+str(time))
		return
	path+=gap
	last=now
	high=maxf(high,absf(now.y-7.06))
	lean=maxf(lean,absf(boat.rotation.z))
	peak=maxf(peak,gap*60.)
	rate=maxf(rate,absf(route.yaw_rate))
	if frame%2==0:
		if not disjoint(d,shell,boat.global_transform):return
		for wheel in boat.tyres:
			if not disjoint(d,fender,wheel.global_transform):return
			near=minf(near,wheel.global_position.distance_to(w.buoy.global_position))
	if time>last_t+1.:
		last_t=time
		print("COURSE t=",snappedf(time,.01)," at=",now," speed=",route.speed," yaw=",boat.rotation.y," roll=",boat.rotation.z)
	if auto and time>9.:
		if not w.dispenser.auto_look:
			d.done(false,"uncommanded release")
			return
		var door:Node3D=boat.portals[0]
		var target:Vector3=boat.to_global(Vector3(-2.258,2.748,boat.ENTRY))
		if time>19.12 and time<25.18:
			# During the close view the bottom hinge drops below the frame.
			# Check all four corners of the glazed opening instead.
			for x in [.143,.775]:
				for y in [.884,1.759]:
					var point:=door.to_global(Vector3(x,y,.031))
					if not p.cam.is_position_in_frustum(point):
						d.done(false,"door window off screen")
						return
			var heading:Vector3=-p.cam.global_basis.z
			distance_goal=maxf(distance_goal,heading.angle_to(p.cam.global_position.direction_to(target)))
	if mode=="look" and frame>734 and w.dispenser.auto_look:
		d.done(false,"forced spectator camera")
		return
	if game.boarding.ready and boat.pilot.running_time>=boat.pilot.FINISH:
		print("MARINE horn ",horns," contact ",contacts," rev peak ",high_rpm," reverse ",reverse,
			" flashes ",flashes," azimuth ",best_aim," smoke ",boat.exhaust.released)
		if horns!=1 or contacts!=1 or high_rpm<1.247 or reverse<.91 or flashes!=2 or best_aim<.39 or boat.exhaust.released<470:
			d.done(false,"ship effects")
			return
		if w.water.wash and (w.water.wash.count<284 or w.water.wash.max_speed<5.41):
			d.done(false,"missing prop wash")
			return
		var step:Vector3=boat.to_global(Vector3(-2.258,1.51,boat.ENTRY))
		var delta:Vector3=now-w.FERRY_LAST
		print("LANDING travel ",path," vmax ",peak," yaw rate ",rate," height ",high," roll ",lean,
			" nearest tire ",near," door ",step," sight ",distance_goal," cleared ",checked)
		var coherent:bool=absf(path-route.Run.LENGTH)<.113 and peak>5.6 and rate<.357 and rate>.266
		var settled:bool=delta.length()<.099 and absf(boat.rotation.y-PI*.5)<.013 and route.speed<.015
		var visible:bool=distance_goal<.128 and absf(step.x-30.126)<.144
		d.done(coherent and settled and visible and lean>.019 and lean<.094 and high>.004 and checked>6400,
			"helm, roll, heave, wire, buoy, fenders, pontoon, sight line and stop")
	elif frame>1970:d.done(false,"took too long to berth")
