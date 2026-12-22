extends RefCounted
## Verification of the greeting in gameplay, including cabin clearances,
## visibility through the porthole, gaze, skeleton, idle aim and overriding it.
var previous:=Vector3.ZERO
var speed:=.0
var beams:=0
var checks:=0
var nearest:=INF
var min_angle:=INF
var max_angle:=.0
var max_hand:=.0
var low:=1.
var spread:=.0
var swing:=0
var sign_t:=.0
var paused:=[]
var aim:=false
var note:=0.
var right_foot:Vector3
var left_foot:Vector3
var footslip:=.0
var palm_sight:=0
var mouth_sight:=0
var blinked:=false
var cursor:=0

static func record(woman:Node3D,ship:Node3D)->Array:
	return [woman.global_transform,woman.head.global_transform,woman.hand_state,
		woman.figure.pose.ThumbR2,woman.figure.pose.MiddleR2,woman.amount,woman.sight,ship.global_transform]

func inspect(d,woman,boat,t:float):
	var rig=woman.figure
	if rig.bones.size()<56:
		d.done(false,"missing digit bones")
		return
	var player=d.p
	var eyes:Vector3=woman.head.to_global(Vector3(.0,.0,.08))
	var door=boat.portals[0]
	var local:Vector3=door.to_local(eyes)
	var palm:Vector3=woman.to_global(rig.warp("WristR",rig.bind_points.WristR+Vector3(.0,-.061,-.018)))
	if not previous.is_zero_approx():speed=maxf(speed,previous.distance_to(palm)*60.)
	previous=palm
	for key in ["WristR","IndexR2","MiddleR2","RingR2","LittleR2","ThumbR2"]:
		var p:Vector3=rig.pose[key].origin
		if key!="WristR":p-=rig.pose[key].basis.y*.021
		var m:Vector3=door.to_local(woman.to_global(p))
		nearest=minf(nearest,-.014-m.z)
		checks+=1
	if t>18.91 and t<23.86:
		var dot_eye:float=woman.head.global_basis.z.dot(eyes.direction_to(player.cam.global_position))
		min_angle=minf(min_angle,acos(clampf(dot_eye,-1.,1.)))
		max_angle=maxf(max_angle,acos(clampf(dot_eye,-1.,1.)))
		var r:Vector3=boat.to_local(woman.to_global(rig.pose.AnkleR.origin))
		var l:Vector3=boat.to_local(woman.to_global(rig.pose.AnkleL.origin))
		if right_foot.length_squared()>.0:
			footslip=maxf(footslip,maxf(r.distance_to(right_foot),l.distance_to(left_foot)))
		else:
			right_foot=r
			left_foot=l
		if woman.amount.y>.84:blinked=true
	if t>21.01 and t<23.614:
		var from:Vector3=player.cam.global_position
		var eye_sight:=clear(door,from,eyes)
		if eye_sight and player.cam.is_position_in_frustum(eyes):mouth_sight+=1
		if clear(door,from,palm) and player.cam.is_position_in_frustum(palm):palm_sight+=1
		if woman.smile>.781 and woman.lift>.831:beams+=1
		max_hand=maxf(max_hand,woman.wave)
		low=minf(low,woman.wave)
		var separation:Vector3=rig.pose.LittleR2.origin-rig.pose.IndexR2.origin
		spread=maxf(spread,separation.length())
		if absf(woman.wave)>.31:
			if sign_t*woman.wave<.0:swing+=1
			sign_t=woman.wave
	if t>note+.78:
		note=t
		print("WELCOME ",snappedf(t,.01)," lens ",player.cam.fov," near ",nearest," teeth ",woman.smile,
			" eyes ",local," palm ",door.to_local(palm)," speed ",speed," arms ",player.at_rest)

static func clear(door:Node3D,from:Vector3,point:Vector3)->bool:
	var p:=door.to_local(from)
	var q:=door.to_local(point)
	var k:=(-.014-p.z)/(q.z-p.z)
	var at:=p.lerp(q,k)
	return k>.0 and k<1. and absf(at.x-.459)<.278 and absf(at.y-1.321)<.407


const SHOTS=[14.511,15.891,16.337,16.821,17.356,18.176,18.977,19.666,
	20.121,20.441,20.691,20.978,21.224,21.488,21.744,22.047,22.37,22.721,
	23.157,23.636,24.11,24.711,25.137,25.721,26.417,26.701,27.127,27.571,28.154,28.69,29.35]
func tick(d):
	var frame:int=d.frame
	var mode:String=d.trace_preset
	var game=d.game
	var p=d.p
	var w=game.world
	var boat=w.ferry
	var post=w.dispenser
	var woman=boat.daughter
	var automatic:=not OS.get_cmdline_user_args().has("--manual-look")
	if frame==1:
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
	if frame==18 and mode=="torch":d.tap(KEY_F)
	if frame==20:d.tap(KEY_E)
	if frame==119:
		# The long journey is checked separately by the berth run. Jump
		# over open water for quick iterations on close approaches.
		game.elapsed+=12.18
		game.stage_t+=12.18
	if frame>23 and game.stage!=game.RESCUE:
		d.done(false,"signal rejected")
		return
	var t:float=boat.pilot.running_time
	if t<13. or frame<=119:return
	if frame==598:
		d.tap(KEY_ESCAPE)
		paused=record(woman,boat)
	if frame==626:
		if paused!=record(woman,boat):
			d.done(false,"motion while paused")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	if cursor<SHOTS.size() and t>=SHOTS[cursor]:
		d.picture("look"+str(cursor))
		cursor+=1
	if t>14.1 and t<25.159:
		inspect(d,woman,boat,t)
		if d.ended:return
	if mode in ["detail","profile","inside","whole","reverse","slope"]:
		var near:=Vector3(-2.919,2.875,boat.ENTRY)
		var aim_at:=Vector3(-1.738,2.829,boat.ENTRY+.057)
		if mode=="profile":
			near=Vector3(-2.113,2.817,boat.ENTRY-1.024)
		if mode=="whole":
			near=Vector3(-2.55,3.019,boat.ENTRY-.032)
			aim_at=Vector3(-1.641,2.773,boat.ENTRY+.061)
		if mode=="inside":
			near=Vector3(-2.181,2.933,boat.ENTRY-.061)
			aim_at=Vector3(-1.667,2.913,boat.ENTRY+.039)
		if mode=="reverse":
			near=Vector3(-.029,2.877,boat.ENTRY+.18)
			aim_at=Vector3(-1.781,2.757,boat.ENTRY)
		if mode=="slope":
			near=Vector3(-3.957,2.281,boat.ENTRY+.268)
		p.collision_mask=0
		p.position=boat.to_global(near)-Vector3.UP*1.63
		p.velocity=Vector3.ZERO
		p.arms.visible=false
		d.face(boat.to_global(aim_at))
		automatic=false
		if mode!="slope" and t>25.54:
			d.done(speed<5.4 and nearest>.0 and max_hand>.617 and swing>=3,"detail of hand and face")
			return
	if t>23.711 and not aim and mode in ["move","sights","look","switch"]:
		aim=true
		match mode:
			"move": d.key(KEY_S,true)
			"sights":
				var button:=InputEventMouseButton.new()
				button.button_index=MOUSE_BUTTON_RIGHT
				button.pressed=true
				game._input(button)
			"switch":d.tap(KEY_3)
			"look":d.face(w.pontoon.to_global(Vector3(-3.,.0,-11.)))
	if aim and t>24.024:d.key(KEY_S,false)
	if aim and t>24.111 and t<24.43:
		if post.auto_look or p.at_rest>.12 or p.cam.fov<49.:
			d.done(false,"unable to override at greeting "+str([post.auto_look,p.at_rest,p.cam.fov]))
			return
	if game.boarding.ready and boat.pilot.running_time>=boat.pilot.FINISH:
		print("CONTACT clear ",nearest," samples ",checks," foot drift ",footslip,
			" palm through pane ",palm_sight," eyes ",mouth_sight," smiles ",beams," swing ",swing,
			" max speed ",speed," gaze ",min_angle,"..",max_angle," separation ",spread)
		if automatic and (mouth_sight<146 or palm_sight<116 or max_angle>.341 and not aim):
			d.done(false,"window blocked")
			return
		if automatic and not aim and (p.at_rest<.961 or p.cam.fov>55.5):
			d.done(false,"weapon raised during landing")
			return
		if automatic and not aim and (not p.cam.is_position_in_frustum(boat.steps.foot)
			or not p.cam.is_position_in_frustum(woman.head.global_position+Vector3.UP*.163)):
			d.done(false,"did not lower weapon or focus")
			return
		if not automatic and post.auto_look:
			d.done(false,"moved camera in manual mode")
			return
		d.done(speed<5.4 and nearest>.009 and swing>=3 and max_hand>.534 and low<-.521 and spread>.062
			and checks>3900 and beams>71 and blinked and footslip<.011,"greeting, glass, fingers, planted boots, pause and sight")
	elif frame>1272:d.done(false,"greeting did not finish")
