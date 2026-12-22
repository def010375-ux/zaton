extends RefCounted
## Liftoff, feet, tip clearance, sight line and pause. Tracking views are
## separate QA cameras. "def" always photographs the keeper's actual view.
const TIMES:=[-.1,.377,.59,.731,.96,1.228,1.741,2.117,2.479,2.712,3.073,3.334,
	3.612,3.814,3.961,4.117,4.286,4.459,4.743,5.021,5.317,5.763,6.192,7.83,8.514,9.102,11.337,14.392]
var cam:Camera3D
var index:=0
var heard:=0
var beats:=0
var min_y:=INF
var min_body:=INF
var pair:=INF
var skip:=.0
var high:=.0
var closest:=INF
var normal:=0
var in_frame:=0
var plane:=0
var collisions:=0
var contacts:=0
var tip_min:=INF
var previous:=[]
var track:=[]
var pause_at:=-1
var stopped:=[]
var clock:=-1.

func hear(key:String):
	if key.begins_with("crane"):heard+=1
	if key.begins_with("wing"):beats+=1

static func record(f)->Array:
	var b=f.family[0]
	return [f.clock,f.splashes,b.global_transform,b.bones.pose.Remex7R,b.bones.pose.HockL]

func takeoff(d,f):
	var p=d.p
	for i in f.family.size():
		var b=f.family[i]
		var at:Vector3=b.global_position
		var t:float=f.ages[i]
		if t>.0:
			var speed:float=60.*at.distance_to(previous[i])
			high=maxf(high,speed)
			for j in i:pair=minf(pair,at.distance_to(f.family[j].global_position))
			var view:float=p.cam.global_position.distance_to(at)
			closest=minf(view,closest)
			if p.cam.is_position_in_frustum(at) and f.clock<7.:
				in_frame+=1
				if view<11.:normal+=1
			var bridge:Vector3=d.game.world.bridge.to_local(at)
			if absf(bridge.z)<6.5:
				plane+=1
				if bridge.y>10. or bridge.y<2.:collisions+=1
				var query:=PhysicsRayQueryParameters3D.create(at-Vector3.UP*.983,at+Vector3.UP*2.,1|16)
				if p.get_world_3d().direct_space_state.intersect_ray(query):collisions+=1
			var level:float=f.LEVEL+d.game.world.water.swell(Vector2(at.x,at.z),d.game.world.water.timer).y
			min_body=minf(min_body,at.y-level)
			for j in 2:
				var tip:Vector3=b.to_global(b.tip[j])
				min_y=minf(min_y,tip.y-level)
				if tip.y-level<-.061 and f.clock>=.6 and d.frame%8==0:print("SKIM ",i," ",f.clock," ",tip.y-level)
				if t<2.1:
					for k in 10:
						var end:Vector3=b.primary(j,k)
						var sea:float=f.LEVEL+d.game.world.water.swell(Vector2(end.x,end.z),d.game.world.water.timer).y
						tip_min=minf(tip_min,end.y-sea)
						if end.y<sea-.011:contacts+=1
				var hand:Vector3=track[i][j]
				if not hand.is_zero_approx():skip=maxf(skip,hand.distance_to(tip))
				track[i][j]=tip
		previous[i]=at
	if d.frame%36==0:
		print("MIGRATE ",snappedf(f.clock,.01)," lead ",f.family[0].position," last ",f.family[4].position," exposure ",normal," hits ",collisions)

func see(d,f,mode:String):
	if not cam:return
	var b=f.family[0 if mode!="young" else 2]
	var eye:Vector3=b.global_position
	var side:Vector3=b.global_basis.x.normalized()
	var aim:Vector3=-b.global_basis.z.normalized()
	match mode:
		"shore":
			cam.global_position=Vector3(40.9,8.47,-150.179)
			cam.look_at(Vector3(45.73,7.591,-156.347))
			cam.fov=36.3
		"channel":
			cam.global_position=Vector3(-23.111,10.81,-181.361)
			cam.look_at(Vector3(-13.433,12.113,-172.54))
			cam.fov=42.3
		"trace","young":
			var q:float=smoothstep(.618,4.22,f.clock)
			cam.global_position=eye+side*2.71+aim*(1.206-.67*q)+Vector3.UP*(.284-.811*q)
			cam.look_at(eye+Vector3.UP*.067)
			cam.fov=36.2
		"chase":
			cam.global_position=eye-aim*3.771+Vector3.UP*.821+side*.491
			cam.look_at(eye-Vector3.UP*.041)
			cam.fov=43.7

func tick(d):
	var game=d.game
	var p=d.p
	var mode:String=d.trace_preset
	var frame:int=d.frame
	var f=game.world.migration
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=74.26
		game.wave=4
		game.objective_t=.0
		p.position=Vector3(30.093,7.77,-140.627)
		if mode=="left":p.position=game.world.dispenser.to_global(Vector3(-.821,.03,1.361))
		if mode=="edge":p.position=game.world.dispenser.to_global(Vector3(.0,.03,.858))
		if mode=="dusk":game.elapsed=201.147
		if mode in ["trace","shore","channel","young","chase"]:
			cam=Camera3D.new()
			game.add_child(cam)
			cam.cull_mask=3
			cam.near=.023
			cam.make_current()
			game.hud.visible=false
		game.sfx.event.connect(hear)
		for b in f.family:
			previous.append(b.global_position)
			track.append([Vector3.ZERO,Vector3.ZERO])
	var shoot:=mode=="shot"
	if shoot:
		if frame<=46:d.face(Vector3(46.124,7.83,-155.64))
		if frame==36:d.mouse(true)
		if frame==37:d.mouse(false)
		if frame>49 and frame<=83:d.face(game.world.SIGNAL)
		if frame==83:d.tap(KEY_E)
	else:
		if frame<=28:d.face(game.world.SIGNAL)
		if frame==28:d.tap(KEY_E)
	if frame==141 and game.stage!=game.RESCUE:
		d.done(false,"signal ignored")
		return
	if frame>157 and not f.launched:
		d.done(false,"unmoved flock")
		return
	if not f.launched:
		see(d,f,mode)
		if frame==23:
			d.picture("flight0")
			index=1
		return
	clock=f.clock
	if pause_at<0 and clock>3.751:
		pause_at=frame
		stopped=record(f)
		d.tap(KEY_ESCAPE)
	if pause_at>=0 and frame==pause_at+27:
		if record(f)!=stopped:
			d.done(false,"birds moved during pause")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	takeoff(d,f)
	see(d,f,mode)
	if index<TIMES.size() and clock>=TIMES[index]:
		d.picture("flight"+str(index))
		index+=1
	if f.fled:
		print("FLOCK min ",pair," wing ",min_y," worst ",tip_min," contacts ",contacts," body ",min_body," delta ",skip," speed ",high,
			" bridge ",plane," hits ",collisions," nearest ",closest," in shot ",in_frame," close ",normal,
			" voice ",heard," flaps ",beats," footprints ",f.splashes)
		var launched:bool=f.score==1 and f.by_shot==shoot and f.splashes>=20 and not f.visible
		var clear:bool=pair>=2.107 and min_y>-.062 and tip_min>-.084 and min_body>.14 and plane>249 and collisions==0
		# An early shot lets the flock pass while the player is still
		# turning back to the signal. Measure the actual camera separately.
		var view:bool=skip<.424 and high<13.712 and closest>2.91
		if OS.get_cmdline_user_args().has("--manual-look"):view=view and not game.world.dispenser.auto_look
		elif shoot:view=view and normal>48 and in_frame>628
		else:view=view and normal>127 and in_frame>1206
		var audio:bool=heard==f.CUES.size() and beats>19
		d.done(launched and clear and view and audio,"liftoff, primary feathers, splash, sight, pause, calls and bridge")
	if frame>1881:d.done(false,"flight timeout")
