extends RefCounted
## Physical checks for the outward-swinging saloon door. Distances are
## computed on the real moving vessel, on both sides of the coaming.
const PICTURES:=[23.703,24.132,24.411,24.693,24.855,25.062,25.208,25.429,25.581,
	25.717,25.878,26.063,26.258,26.411,26.525,26.71,26.867,27.038,27.221,27.393,
	27.516,27.871,28.125,28.44,28.773,29.266]
var count:=0
var peak_grip:=.0
var hand_slip:=.0
var gap_time:=.0
var held:=0
var stamped:=0
var hands:={}
var feet:={}
var slip:=.0
var coaming:=INF
var toe_time:=.0
var toe_point:=Vector3.ZERO
var heel_min:=INF
var helmet:=INF
var palm_gap:=INF
var fingertip:=.0
var tip:=""
var high:=.0
var sounds:={}
var pause:=[]
var gap:=INF
var pos:Vector3
var mark:Node3D
var time:=0
var samples:=0
var clock:=-.0
var already:=false

func cue(key:String):
	sounds[key]=sounds.get(key,0)+1

func camera(d,n,t:float):
	var boat=n.get_parent()
	var place:=Vector3(.0,1.26,.69)
	var aim:=Vector3(.0,1.41,.0)
	var pov=d.p
	match d.trace_preset:
		"latch":
			place=Vector3(-1.899,2.671,-4.571)
			aim=boat.to_local(boat.door.handle.to_global(boat.door.INSIDE))
		"hand":
			place=Vector3(-1.653,2.459,-4.964)
			aim=boat.to_local(boat.door.handle.to_global(boat.door.INSIDE))
		"hinge":
			place=Vector3(-1.803,2.578,-5.631)
			aim=boat.to_local(boat.door.handle.to_global(boat.door.INSIDE))
		"above":
			place=Vector3(-1.787,3.542,-4.812)
			aim=Vector3(-1.956,2.343,-4.933)
		"interior":
			place=Vector3(-.311,2.634,-5.431)
			aim=Vector3(-2.218,2.319,-5.104)
		"legs":
			place=Vector3(-2.95,1.587,-4.676)
			aim=Vector3(-2.194,1.721,-5.09)
		"soles":
			place=Vector3(-1.117,1.688,-5.532)
			aim=Vector3(-2.334,1.592,-5.116)
		"side":
			place=Vector3(-3.611,2.616,-3.934)
			aim=Vector3(-2.215,2.199,-5.124)
		"quay":
			place=Vector3(-3.964,2.301,-5.011)
			aim=Vector3(-2.368,2.209,-5.018)
		"close":
			place=Vector3(-3.569,2.831,-5.014)
			aim=boat.to_local(n.head.global_position)-Vector3.UP*.15
		_:return
	pov.position=boat.to_global(place)-Vector3.UP*1.63
	pov.collision_mask=0
	pov.velocity=Vector3.ZERO
	pov.arms.visible=false
	d.face(boat.to_global(aim))

func snapshot(boat)->Array:
	var n=boat.daughter
	return [boat.global_transform,n.global_transform,n.hand_state,n.head.global_transform,n.amount,
		n.figure.pose.WristL,n.figure.pose.AnkleL,boat.door.leaf.global_transform,boat.door.handle.global_transform]

func inspect(n,boat,t:float):
	var rig=n.figure
	var actor:Transform3D=n.transform
	var leaf:Transform3D=boat.door.leaf.transform
	var space:=leaf.affine_inverse()*actor
	var step=n.crossing
	var door=boat.door
	var head:Vector3=actor*n.head.position
	if head.x< -1.997 and head.x> -2.469:helmet=minf(helmet,3.462-head.y-.167)
	if t>=door.CATCH and t<=door.LET_GO:
		peak_grip=maxf(peak_grip,step.error)
		held+=1
	for sd in ["R","L"]:
		var key:String="Ankle"+sd
		var knee:String="Knee"+sd
		var wrist:String="Wrist"+sd
		var target:Vector3=actor*rig.pose[key].origin
		if t>23.977 and t<28.317:
			var grounded:bool=not ((t>24.851 and t<25.499 or t>26.683 and t<27.542) if sd=="R" else t>25.817 and t<26.722)
			if grounded:
				if feet.has(key):slip=maxf(slip,target.distance_to(feet[key]))
				else:feet[key]=target
				heel_min=minf(heel_min,target.y-.104)
			else:feet.erase(key)
			for z in [-.073,-.029,.026,.067,.117,.164,.206]:
				var foot:String="Toe"+sd if z>.139 else key
				var sample:Vector3=actor*rig.warp(foot,Vector3(rig.bind_points[key].x,.001,z))
				if sample.x< -2.128 and sample.x> -2.293:
					if sample.y-1.534<coaming:
						coaming=sample.y-1.534
						toe_time=t
						toe_point=sample
					samples+=1
		var p:Vector3=actor*rig.pose[wrist].origin
		if hands.has(wrist):
			var speed:float=p.distance_to(hands[wrist])*60.
			if speed>hand_slip:
				hand_slip=speed
				gap_time=t
		hands[wrist]=p
		for k in [wrist,"Index"+sd+"2","Middle"+sd+"2","Little"+sd+"2","Thumb"+sd+"2","Elbow"+sd]:
			var q:Vector3=space*rig.pose[k].origin
			if q.x>.0 and q.x<.918 and q.y>.0 and q.y<2.021:
				var clear:float=-q.z-.059-(.048 if k==wrist else .012)
				if clear<palm_gap:
					fingertip=t
					tip=k+str(q)
					palm_gap=clear
	var sash:Vector3=space*rig.pose.Pelvis.origin
	if sash.x>.0 and sash.x<.918:gap=minf(gap,-sash.z-.19)
	high=maxf(high,door.swing)
	if clock<t-.133:
		clock=t
		print("THRESHOLD t ",snappedf(t,.001)," swing ",snappedf(door.swing,.001),
			" push ",snappedf(door.press,.001)," grip ",snappedf(step.error,.001),
			" R ",actor*rig.pose.AnkleR.origin," L ",actor*rig.pose.AnkleL.origin,
			" pelvis ",actor*rig.pose.Pelvis.origin," reach ",actor*rig.pose.WristL.origin)


func tick(d):
	var frame:int=d.frame
	var mode:String=d.trace_preset
	var game=d.game
	var p=d.p
	var w=game.world
	var boat=w.ferry
	var post=w.dispenser
	var n=boat.daughter
	var hatch=boat.door
	var t:float=boat.pilot.running_time
	if frame==1:
		game.sfx.event.connect(cue)
		game.set_stage(game.RIVER)
		game.elapsed=74.75
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.093,7.77,-140.627)
		if mode=="near":p.position=post.to_global(Vector3(.0,.03,.837))
		if mode=="far":p.position=post.to_global(Vector3(-.171,.03,1.934))
		if mode=="left":p.position=post.to_global(Vector3(-.821,.03,1.361))
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if frame<=20:d.face(w.SIGNAL)
	if frame==20:d.tap(KEY_E)
	if frame==112:
		game.elapsed+=21.601
		game.stage_t+=21.601
	if frame<=112:return
	if game.stage!=game.RESCUE:
		d.done(false,"signal not accepted")
		return
	if t>25.355 and not already:
		already=true
		time=frame
		d.tap(KEY_ESCAPE)
		pause=snapshot(boat)
	if frame==time+22 and already:
		if pause!=snapshot(boat):
			d.done(false,"leaf, handle or actor moved while paused")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	camera(d,n,t)
	if count<PICTURES.size() and t>=PICTURES[count]:
		d.picture("open"+str(count))
		count+=1
	if t<23.481:return
	if mode=="shot":
		var centre:Vector3=hatch.leaf.to_global(Vector3(.416,.384,.016))
		if t<24.26:d.face(centre)
		if t>=24.067 and not d.p.total_shots:
			d.mouse(true)
			d.mouse(false)
		if t>24.187 and not mark:
			if game.marks.is_empty():
				d.done(false,"no impact on leaf")
				return
			mark=game.marks.back()
			pos=hatch.leaf.to_local(mark.global_position)
		if is_instance_valid(mark) and hatch.leaf.to_global(pos).distance_to(mark.global_position)>.002:
			d.done(false,"impact not attached to door")
			return
	inspect(n,boat,t)
	for item in hatch.leaf_hits:
		if not hatch.leaf.global_transform.is_equal_approx(item.global_transform):
			d.done(false,"door collider lag")
			return
	if not hatch.lever_hit.global_transform.is_equal_approx(hatch.handle.global_transform):
		d.done(false,"latch collider lag")
		return
	if mode in ["","near","left","far"] and t>26.366:
		var head:Vector3=n.head.global_position
		if not p.cam.is_position_in_frustum(head):
			d.done(false,"face out of frame")
			return
	if t>=27.731 and not stamped:
		stamped=frame
		var point:Vector3=hatch.closed*Vector3(.347,.894,.124)
		var hp:Vector3=boat.to_global(point)
		var aim:Vector3=boat.global_basis.x
		var r:Dictionary=p.trace(hp,aim)
		if r and hp.distance_to(r.position)<.384:
			d.done(false,"solid opening")
			return
	if game.boarding.ready and boat.pilot.running_time>=boat.pilot.FINISH:
		print("HATCH hold ",held," peak ",peak_grip," speed ",hand_slip," t ",gap_time,
			" heel ",heel_min," planted ",slip," crown ",helmet," palm_gap ",palm_gap," t ",fingertip," ",tip," torso_gap ",gap)
		print("SILL samples ",samples," minimum ",coaming," at ",toe_time," p ",toe_point," angle ",high," fx ",sounds)
		var emitted:bool=sounds.get("cabincatch",0)==1 and sounds.get("cabinstop",0)==1 and sounds.get("bootleft",0)==1 and sounds.get("bootright",0)==2
		var latch:bool=peak_grip<.009 and held>=45 and high>1.61 and hatch.stopped and hand_slip<4.752 and palm_gap>.0 and gap>.0
		var step:bool=slip<.009 and helmet>.029 and heel_min>1.329 and samples>68 and coaming>.006
		d.done(emitted and latch and step,"grip, clearance, jamb, planted feet, hinge, recoil, steps and pause")
	elif frame>812:d.done(false,"doorway timeout")
