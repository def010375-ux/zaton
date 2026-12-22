extends RefCounted
## From the signal station to the upper landing. Movement before accepting
## the offered hand is entirely through the player's usual controls.
const VIEWS:=[-.71,-.591,-.497,-.407,-.281,-.149,-.033,.051,.172,.31,.423,
	.618,.771,.862,1.076,1.266,1.486,1.653,1.872,2.273,2.591,2.716]
var count:=0
var state:=0
var goal:=Vector3.ZERO
var paused:=[]
var last:=Vector3.ZERO
var last_hand:=Vector3.ZERO
var speed:=.0
var angular:=.0
var bearing:=Vector3.ZERO
var drift:=.0
var held:=0
var visible:=0
var faces:=0
var pause:=-1
var chosen:=-1
var delivered:=0
var late:=false
var turn:=.0
var high:=.0
var low:=INF
var low_eye:=INF
var upper:=.0
var mark:=.0
var stance:=.0
var seen:=false
var waiting:=-1
var relaxed:=false

func hear(key:String):
	if key=="holdfast":delivered+=1

static func record(d,b)->Array:
	return [b.elapsed,b.fade,d.p.global_transform,d.p.cam.global_transform,b.actor.head.global_transform,
		b.glove.global_transform,b.glove.joints.pose.IndexL2,b.boat.global_transform,b.ladder.slope]

func check(d,b):
	var cam:Camera3D=d.p.cam
	var age:float=b.elapsed-b.clasp
	var pos:Vector3=cam.global_position
	if not last.is_zero_approx():speed=maxf(speed,60.*pos.distance_to(last))
	last=pos
	var dir:Vector3=-cam.global_basis.z
	if not bearing.is_zero_approx():angular=maxf(angular,bearing.angle_to(dir))
	bearing=dir
	var focus:Vector3=b.actor.head.global_position
	var palm:Vector3=b.actor.offer.contact
	if age>.014 and age<1.217:
		held+=1
		drift=maxf(drift,b.catch_error)
		if cam.is_position_in_frustum(palm) and b.glove.visible:visible+=1
		var point:Vector3=cam.to_local(palm)
		low=minf(low,-point.z)
		high=maxf(high,-point.z)
	if age>.914 and age<1.774:
		low_eye=minf(low_eye,pos.distance_to(focus))
		upper=maxf(upper,pos.distance_to(focus))
		if cam.is_position_in_frustum(focus):faces+=1
	if d.frame%11==0:
		print("BOARD ",snappedf(age,.001)," hand ",cam.to_local(palm)," face ",cam.to_local(focus),
			" eye ",pos," lift ",b.actor.offer.lift," drift ",b.catch_error)

func tick(d):
	var frame:int=d.frame
	var mode:String=d.trace_preset
	var game=d.game
	var p=d.p
	var w=game.world
	var boat=w.ferry
	var post=w.dispenser
	var b=game.boarding
	var t:float=boat.pilot.running_time
	if frame==1:
		game.sfx.event.connect(hear)
		game.set_stage(game.RIVER)
		game.elapsed=74.75
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.093,7.77,-140.627)
		if mode=="noon":game.elapsed=125.79
		if mode=="dusk":game.elapsed=209.77
		if mode=="injured":p.hp=22.
		if mode=="north":p.position=post.to_global(Vector3(.0,.03,.837))
		goal=Vector3(30.126,8.847,-145.266)
		if mode=="left":goal.x-=.931
		if mode=="right":goal.x+=.982
		if mode=="sprint":d.key(KEY_SHIFT,true)
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if frame<=20:d.face(w.SIGNAL)
	if frame==20:d.tap(KEY_E)
	if frame==99:
		game.elapsed+=22.234
		game.stage_t+=22.234
	if frame<=99:return
	if game.stage!=game.RESCUE:
		d.done(false,"signal rejected")
		return
	if t>25.816:d.picture("offer0")
	if t>27.633:d.picture("offer1")
	if t>28.917:d.picture("offer2")
	if t>29.394:d.picture("offer3")
	var wait_until:=48.721 if mode=="linger" else 29.882
	if t>29.674 and not b.active and not late:
		d.tap(KEY_E)
		late=true
	if t>32.631 and mode=="linger" and b.actor.offer.waiting>.854:
		seen=true
		d.picture("idle")
	if t>wait_until and not b.active:
		d.face(goal)
		d.key(KEY_W,true)
		if p.position.z< -141.659:d.picture("approach")
		if b.near:
			d.picture("accept")
			relaxed=p.at_rest>.93
			if mode=="read":
				if waiting<0:waiting=frame
				d.key(KEY_W,false)
				if frame-waiting<68:return
			if mode=="left" or mode=="right":
				if p.position.z> -143.611:return
			if mode=="edge" and p.position.z> -143.991:return
			d.key(KEY_W,false)
			d.tap(KEY_E)
			chosen=frame
			stance=p.position.z
	if not b.active:
		if game.mode==game.END or t>wait_until+4.72:
			d.done(false,"could not board "+game.prompt)
		return
	if chosen<0:
		d.done(false,"boarded from too far away")
		return
	if game.mode==game.END:
		print("BOARDING hold ",held," visible ",visible," faces ",faces," drift ",drift,
			" grip ",low,"..",high," eyes ",low_eye,"..",upper," speed ",speed,
			" rotation ",angular," voice ",delivered," relaxed ",relaxed," accepted ",stance)
		var sequence:bool=b.ready and b.taken and b.actor.offer.embrace>.99 and b.first and b.second and b.third and delivered==1 and b.fade>.99
		var view:bool=relaxed and held>67 and drift<.001 and visible>24 and low>.065 and faces>=49
		var move:bool=speed<5.64 and angular<.129 and low_eye>.278 and upper<1.53
		d.done(sequence and view and move and (mode!="linger" or seen),"accept, steps, clasp, view, pause and arrival")
		return
	if b.elapsed>b.clasp+.082 and pause<0:
		pause=frame
		d.tap(KEY_ESCAPE)
		paused=record(d,b)
	if pause>=0 and frame==pause+26:
		if paused!=record(d,b):
			d.done(false,"pause during contact")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	if b.elapsed>0.:
		check(d,b)
		if count<VIEWS.size() and b.elapsed-b.clasp>=VIEWS[count]:
			d.picture("clasp"+str(count))
			count+=1
	if frame>2411:d.done(false,"accept timeout")
