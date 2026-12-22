extends RefCounted
## Mutual recognition. E works during the wave, does not consume firing
## input, and is never required to finish the game.
const PICTURES:=[-.417,-.017,.143,.234,.317,.41,.536,.671,.787,.913,
	1.011,1.176,1.32,1.471,1.647,1.788,1.898,2.117,2.318,2.63]
var now:=20.714
var began:=false
var released:=false
var frozen:=[]
var pause:=-1
var idx:=0
var sounding:=0
var interrupted:=false
var frames:=0
var seen:=0
var closest:=INF
var full:=0
var clock_delta:=.0
var far:=.0
var last:=Vector3.ZERO
var speed:=.0
func listen(key:String):
	if key=="gloveshift":sounding+=1

static func record(a,n)->Array:
	var g=a.glove
	return [a.elapsed,a.direction,a.display,g.transform,g.joints.pose.IndexL2,g.joints.pose.TwistL,
		n.answered,n.head.global_transform,n.amount,g.joints.pose.Pointer]

func tick(d):
	var frame:int=d.frame
	var mode:String=d.trace_preset
	var game=d.game
	var p=d.p
	var w=game.world
	var boat=w.ferry
	var post=w.dispenser
	var n=boat.daughter
	var answer=p.arms.answer
	var gl=answer.glove
	var t:float=boat.pilot.running_time
	var manual:bool=OS.get_cmdline_user_args().has("--manual-look")
	if frame==1:
		game.sfx.event.connect(listen)
		game.set_stage(game.RIVER)
		game.elapsed=74.75
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.093,7.77,-140.627)
		if mode=="near":p.position=post.to_global(Vector3(.0,.03,.837))
		if mode=="far":p.position=post.to_global(Vector3(-.171,.03,1.934))
		if mode=="left":p.position=post.to_global(Vector3(-.821,.03,1.361))
		if mode=="early":now=19.946
		if mode=="late":now=23.537
		if mode=="injured":p.hp=36.
		p.velocity=Vector3.ZERO
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if frame<=20:d.face(w.SIGNAL)
	if frame==20:d.tap(KEY_E)
	if frame==109:
		game.elapsed+=17.748
		game.stage_t+=17.748
	if frame<=109:return
	if game.stage!=game.RESCUE:
		d.done(false,"signal refused")
		return
	if t>=19.061 and manual:d.face(n.head.global_position)
	if mode=="away" and t>19.11:d.face(Vector3(38.,9.,-130.))
	if t>now and not began:
		began=true
		if not answer.offered and mode!="away":
			d.done(false,"no invitation")
			return
		d.tap(KEY_E)
	if t>now+.719 and pause<0 and mode!="away":
		pause=frame
		d.tap(KEY_ESCAPE)
		frozen=record(answer,n)
	if pause>0 and frame==pause+26:
		if frozen!=record(answer,n):
			d.done(false,"gesture moves on pause")
			return
		d.tap(KEY_ESCAPE)
	if game.mode==game.PAUSE:return
	if idx<PICTURES.size() and t>=now+PICTURES[idx]:
		d.picture("reply"+str(idx))
		idx+=1
	if t>now+.936 and not released:
		released=true
		interrupted=true
		match mode:
			"fire":
				d.mouse(true)
				d.mouse(false)
			"sights":
				var button:=InputEventMouseButton.new()
				button.button_index=MOUSE_BUTTON_RIGHT
				button.pressed=true
				game._input(button)
			"switch":d.tap(KEY_3)
			"run":
				d.key(KEY_S,true)
				d.key(KEY_SHIFT,true)
			"back":d.face(w.pontoon.to_global(Vector3(.0,.0,-3.)))
			_:
				d.tap(KEY_E)
				interrupted=false
	if answer.active:
		frames+=1
		if not gl.visible or gl.joints.bones.size()!=19:
			d.done(false,"glove hidden or missing joints")
			return
		clock_delta=maxf(clock_delta,absf(gl.clock-lerpf(1.27*PI,-.27*PI,p.hp*.01)))
		if answer.weight>.813:
			full+=1
			var thumb:Vector3=gl.transform*gl.joints.pose.ThumbL2.origin
			var little:Vector3=gl.transform*gl.joints.pose.LittleL2.origin
			far=maxf(far,little.distance_to(thumb)/gl.hand_scale)
			var clear:=true
			var viewport:Vector2=p.get_viewport().get_visible_rect().size
			var focus:Vector2=p.cam.unproject_position(n.head.global_position)/viewport
			for key in ["WristL","MiddleL2","ThumbL2","LittleL2","IndexL2"]:
				var v:Vector3=gl.transform*gl.joints.pose[key].origin
				var screen:Vector2=p.cam.unproject_position(p.cam.to_global(v))/viewport
				closest=minf(closest,focus.x-screen.x)
				if screen.x<.012 or screen.y<.019 or screen.x>.961 or screen.y>.984:clear=false
			if clear:seen+=1
		var point:Vector3=gl.index
		if not last.is_zero_approx():speed=maxf(speed,point.distance_to(last)*60.)
		last=point
		if frame%18==0:
			print("REPLY t ",t," lens ",p.cam.fov," factors ",answer.display," ",answer.weight," turn ",answer.direction,
				" wrist ",gl.wrist," pointer ",gl.index," closest ",closest)
	if interrupted and t>now+1.178 and answer.active:
		d.done(false,"gesture blocked input")
		return
	if t>now+2.717:
		if mode=="away":
			d.done(not answer.replied and not gl.visible and not sounding,"face turned away")
			return
		var ok:bool=answer.noticed and answer.replied and answer.reached and not gl.visible and not answer.offered and n.answered>now and sounding==1
		if manual and post.auto_look:ok=false
		print("RESPONSE seen ",seen," of ",full," frames ",frames," answer ",n.answered," sound ",sounding,
			" fingers ",far," clock ",clock_delta," clear ",closest," folds ",answer.folds," speed ",speed," interrupted ",answer.cancelled)
		if interrupted:
			var recovered:bool=mode!="fire" or p.total_shots==1
			if mode=="switch" and p.weapon!=2:recovered=false
			d.done(ok and answer.cancelled and recovered,"instant override on "+mode)
		else:
			d.done(ok and clock_delta<.0001 and frames>=130 and seen>74 and seen>=full-3 and far>.121
				and closest>.052 and answer.folds>=2 and not answer.cancelled,"mutual greeting, live gauge, hand in frame, fingers and duration")
	elif frame>811:d.done(false,"wave timeout")
