extends RefCounted
## Automatic run of the drawer and links from the signal station. The player
## advances against the end stop as the ladder comes out over their boots.
const SHOTS:=[24.829,25.277,25.57,25.894,26.217,26.411,26.661,26.854,27.038,
	27.214,27.443,27.609,27.843,28.153,28.846,29.266]
var camera:=0
var min_gap:=INF
var min_dip:=INF
var max_dip:=.0
var pin_gap:=.0
var drift:=.0
var side_gap:=.0
var high:=.0
var low:=INF
var shoe_contact:=0
var stopped:=[]
var pause:=-1
var raise_count:=0
var strike_count:=0
var impulse:=-1
var speed:=.0
var last:=Vector3.ZERO
var imprint:Node3D
var relative:=Vector3.ZERO

func on_sound(k:String):
	if k=="ladder":raise_count+=1
	if k=="boardtouch":strike_count+=1

static func record(v)->Array:
	return [v.slide,v.slope,v.carriage.global_transform,v.foot,v.side.global_transform,v.return_link.global_transform,
		v.treads[0].global_transform,v.feet.global_transform,v.root.global_transform]

func inspect(v,d,t:float):
	if not v.running:return
	var p=d.p
	for shape in v.contacts:
		if not shape.global_transform.is_equal_approx(v.contacts[shape].global_transform):
			d.done(false,"delayed collider")
			return
	var hold:Node3D=v.feet
	var edge:=hold.to_global(Vector3(.0,.0,.169))
	var clearance:float=p.position.z-.32-edge.z
	min_gap=minf(min_gap,clearance)
	if not last.is_zero_approx():speed=maxf(speed,last.distance_to(edge)*60.)
	last=edge
	for i in 4:
		var step:Node3D=v.treads[i]
		var up:Vector3=v.root.global_basis.y
		var point:Vector3=Vector3.BACK*(v.SPAN*i/3.)
		var shaft:Vector3=v.side.to_global(point)
		var below:Vector3=v.return_link.to_global(point)
		pin_gap=maxf(pin_gap,step.global_position.distance_to(shaft))
		pin_gap=maxf(pin_gap,(step.global_position-up*v.OFFSET).distance_to(below))
		if step.global_basis.y.dot(up)<.99996:
			d.done(false,"tread tilted")
			return
	if v.deployed:
		var height:float=v.foot.y
		min_dip=minf(min_dip,v.slope)
		max_dip=maxf(max_dip,v.slope)
		drift=maxf(drift,absf(height-v.floor_y))
		high=maxf(high,v.root.global_position.y)
		low=minf(low,v.root.global_position.y)
		for s in [-.347,.347]:
			var test:=hold.to_global(v.SHOE+Vector3.RIGHT*s)
			var q:=PhysicsRayQueryParameters3D.create(test+Vector3.UP*.15,test-Vector3.UP*.154,16)
			q.exclude=[d.game.world.ferry.details.get_rid()]
			var result:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(q)
			if not result or result.collider!=d.game.world.pontoon.details:
				d.done(false,"stair misses pier")
				return
			side_gap=maxf(side_gap,absf(test.y-result.position.y))
			shoe_contact+=1
	if d.frame%17==0:
		print("TREAD ",snappedf(t,.001)," slide ",v.slide," slope ",v.slope," end ",edge,
			" clearance ",clearance," deck ",v.floor_y," foot ",v.foot.y)

func tick(d):
	var frame:int=d.frame
	var mode:String=d.trace_preset
	var game=d.game
	var p=d.p
	var w=game.world
	var boat=w.ferry
	var ladder=boat.steps
	var t:float=boat.pilot.running_time
	if frame==1:
		game.sfx.event.connect(on_sound)
		game.set_stage(game.RIVER)
		game.elapsed=74.75
		if mode=="storm":game.elapsed=389.62
		if mode=="sunrise":game.elapsed=24.51
		if mode=="noon":game.elapsed=127.64
		if mode=="dusk":game.elapsed=214.78
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.116,7.77,-140.627)
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if frame<=20:d.face(w.SIGNAL)
	if frame==20:d.tap(KEY_E)
	if frame==95:
		game.elapsed+=22.594
		game.stage_t+=22.594
	if frame<=95:return
	if game.stage!=game.RESCUE:
		d.done(false,"no call")
		return
	if t>26.773 and pause<0:
		pause=frame
		d.tap(KEY_ESCAPE)
		stopped=record(ladder)
	if pause>0 and frame==pause+28:
		if stopped!=record(ladder):
			d.done(false,"actuator moves on pause")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	if t>23.75:
		var aim:Vector3=ladder.root.to_global(Vector3(.0,-.061,.514))
		var place:=Vector3(.0,.0,.0)
		if mode=="astern":place=Vector3(-1.271,.348,1.654)
		if mode=="track":place=Vector3(1.71,.258,.725)
		if mode=="face":place=Vector3(.082,.557,1.771)
		if mode=="tread":place=Vector3(-.337,1.181,.946)
		if mode=="rim":place=Vector3(.391,.214,1.239)
		if not place.is_zero_approx():
			p.position=ladder.root.to_global(place)-Vector3.UP*1.63
			p.collision_mask=0
			p.velocity=Vector3.ZERO
			p.arms.visible=false
			d.face(aim)
		elif mode=="shot":
			if t<25.137:d.face(ladder.feet.to_global(Vector3(.0,-.011,.138)))
			if t>24.811 and impulse<0:
				d.mouse(true)
				d.mouse(false)
				impulse=frame
			if impulse>0 and frame==impulse+3:
				if game.marks.is_empty():
					d.done(false,"shot missed drawer")
					return
				imprint=game.marks.back()
				if not ladder.feet.is_ancestor_of(imprint):
					d.done(false,"shot on "+str(imprint.get_parent().get_path()))
					return
				relative=ladder.feet.to_local(imprint.global_position)
			if imprint and imprint.global_position.distance_to(ladder.feet.to_global(relative))>.001:
				d.done(false,"moving metal left a floating mark")
				return
		elif mode!="watch":
			d.face(Vector3(30.126,8.361,-145.473))
			d.key(KEY_W,true)
			d.key(KEY_SHIFT,true)
	if camera<SHOTS.size() and t>=SHOTS[camera]:
		d.picture("tread"+str(camera))
		camera+=1
	inspect(ladder,d,t)
	if d.ended:return
	if game.boarding.ready and boat.pilot.running_time>=boat.pilot.FINISH:
		print("LADDER min_gap ",min_gap," max speed ",speed," pins ",pin_gap," lift ",high-low,
			" tilt ",min_dip,"..",max_dip," shoe ",drift," rubber ",side_gap,
			" contact ",shoe_contact," sounds ",raise_count," ",strike_count)
		var edge:bool=mode in ["face","astern","track","rim","tread","shot","watch"] or min_gap>.016
		var rests:bool=drift<.00017 and side_gap<.019 and shoe_contact>174 and pin_gap<.00021
		var range_ok:bool=max_dip<.717 and min_dip>.327 and speed<1.461 and high-low>.003 and raise_count==1 and strike_count==1
		d.done(edge and rests and range_ok,"links, treads, step height, drawer, berth clearance, contact and sound")
	elif frame>663:d.done(false,"ladder timeout")
