extends RefCounted

var access=preload("res://board_test.gd").new()
var hull:=PhysicsShapeQueryParameters3D.new()
var fender:=PhysicsShapeQueryParameters3D.new()
var cab:=PhysicsShapeQueryParameters3D.new()
var issues:=[]
var visits:=0
var checks:=0
var times:=[]
var last_place:=Vector3.ZERO
var last_eye:=Vector3.ZERO
var swept:=.0
var max_turn:=.0
var max_step:=.0
var worst:=.0
var open_water:=0
var nearest:=INF
var seen:=0
var start_values:=[]
var camera_on:=false
const TAKES:=[.018,.151,.426,.733,.962,1.321,1.881,2.4,3.8,5.3,6.83,8.91,10.36,12.14,14.61,18.3,21.42,24.84,31.12,35.63]
var next:=0

func room(t,check:PhysicsShapeQueryParameters3D,pose:Transform3D):
	check.transform=pose
	var result: Array=t.p.get_world_3d().direct_space_state.intersect_shape(check,2)
	if result.size()>0 and issues.is_empty():
		issues.append("Collision at "+str(pose.origin)+" with "+str(result[0].collider.get_path()))
	checks+=1

func tick(t):
	var game=t.game
	var p=t.p
	var w=game.world
	var ship=w.ferry
	var route=game.voyage
	var mode:String=t.trace_preset
	var i:int=t.frame
	if i==1:
		hull.shape=ship.parts.SwallowHull.create_convex_shape(true,true)
		cab.shape=ship.parts.SwallowCanopy.create_convex_shape(true,true)
		fender.shape=ship.parts.FenderRing.create_convex_shape(true,true)
		for a in [hull,fender,cab]:
			a.collision_mask=16
			a.exclude=[w.water.channel.get_rid(),ship.details.get_rid()]
			a.margin=.019
		if mode in ["ticket","lucky"]:p.arms.fare.taken=true
		if mode not in ["quick","ticket","idle"]:
			access.tick(t)
			return
		game.set_stage(game.RIVER)
		game.elapsed=108.827
		game.kills=6
		game.wave=4
		p.position=Vector3(30.093,7.77,-140.627)
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if game.mode!=game.END:
		if mode not in ["quick","ticket","idle"]:access.tick(t)
		elif i==19:game.finish()
		return
	var current:float=game.state_t
	if visits==0:
		start_values=[game.elapsed,p.hp,game.kills,p.total_shots,p.ammo.duplicate()]
		if not route.active or ship.steps.deployed or ship.door.swing>.001:issues.append("cab door or gangway")
		if route.ticket!=(mode in ["ticket","lucky"]):issues.append("passenger stub")
	if i%2==0:
		room(t,hull,ship.global_transform)
		room(t,cab,ship.global_transform)
		for wheel in ship.tyres:
			room(t,fender,wheel.global_transform)
			nearest=minf(nearest,wheel.global_position.distance_to(w.buoy.global_position))
	if next<TAKES.size() and current>=TAKES[next]:
		var suffix:="pass%02d"%next
		t.picture(suffix)
		next+=1
	var at:Vector3=p.cam.global_position
	var local:Vector3=ship.to_local(at)
	if local.y>3.32 and local.y<3.86 and local.z>7.23 and local.z<7.95:seen+=1
	var forward:Vector3=-p.cam.global_basis.z
	if visits>0:
		swept+=last_place.distance_to(ship.global_position)
		max_turn=maxf(max_turn,last_eye.angle_to(forward))
		max_step=maxf(max_step,last_place.distance_to(ship.global_position))
	last_place=ship.global_position
	last_eye=forward
	visits+=1
	if t.capture:
		if w.water.plane_index==2:open_water+=1
		worst=maxf(worst,w.water.speed)
	if visits%240==1:print("FAIRWAY ",current," ship ",ship.global_position," cam ",at," fov ",p.cam.fov," roll ",ship.pilot.tilt)
	if start_values!=[game.elapsed,p.hp,game.kills,p.total_shots,p.ammo] and not issues.has("score"):issues.append("score")
	var end:=99.881 if mode=="idle" else 36.075
	if current>end:
		if route.speed_peak<2.08 or ship.pilot.speed>.01 or checks<10601:issues.append("course")
		if swept<26.188 or swept>36.2 or max_turn>.026 or max_step>.049 or seen!=visits:issues.append("tracking")
		if t.capture and (worst<1.46 or open_water<visits-6 or (w.water.wash and w.water.wash.count<318)):issues.append("water")
		print("OUTWARD route ",swept," visits ",visits," seen ",seen," angular ",max_turn," step ",max_step," space ",nearest," checks ",checks," mirror ",open_water," wake ",worst," issues ",issues)
		t.done(issues.is_empty(),"bow camera, stowed steps, moving fenders, channel clearance, wake and score")
