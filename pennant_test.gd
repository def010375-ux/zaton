extends RefCounted

var cloth
var errors:=[]
var limit:=-INF
var low:=INF
var high:=-INF
var drift:=.0
var step:=.0
var splash:=0
var swish:=0
var frozen:=PackedVector3Array()
var freeze:=0
var targets:=[39,51,23,58]
var rear:=false
var seals:=0

func note(key:String):
	if key=="ripstop":splash+=1
	if key.begins_with("canvas"):swish+=1

func setup(t):
	var game=t.game
	var p=t.p
	game.set_stage(game.COURT)
	game.wave=2
	game.line_t=.0
	game.objective_t=.0
	game.sfx.event.connect(note)
	if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
	cloth=p.arms.medicine.pennant
	rear="rear" in t.trace_preset
	p.position=Vector3(41.926,7.752,-62.793 if not rear else -67.474)
	p.velocity=Vector3.ZERO
	t.face(cloth.location+Vector3.DOWN*.43)
	if "shell" in t.trace_preset:t.tap(KEY_2)
	if "rifle" in t.trace_preset:t.tap(KEY_3)
	seed(7625)

func sample():
	for k in range(0,9,2):
		drift=maxf(drift,cloth.web[k].distance_to(Vector3((k-4)*.097,.0,.0)))
	for j in cloth.e1.size():
		if cloth.gain[j]<.39:continue
		var strain:float=cloth.web[cloth.e1[j]].distance_to(cloth.web[cloth.e2[j]])/cloth.rest[j]
		limit=maxf(limit,strain)
	for k in 81:
		var v:Vector3=cloth.web[k]
		if not v.is_finite() or v.x<-.478:errors.append("escape")
		step=maxf(step,v.distance_to(cloth.prev[k]))
	var hem:Vector3=cloth.web[76]
	low=minf(low,hem.z)
	high=maxf(high,hem.z)

func tick(t):
	var n:int=t.frame
	if n==1:setup(t)
	var p=t.p
	if n in [30,76,108,149,181,227,283,317,361,431]:t.picture("wind"+str(n))
	if n==21:
		var contact:Vector3=cloth.web[42]+cloth.location
		var eye:Vector3=p.cam.global_position
		var dir:=eye.direction_to(contact)
		cloth.pierce(eye,dir,eye.distance_to(contact)-.157,0,t.game.elapsed)
		if cloth.holes:errors.append("pierced behind obstacle")
		var intercept:Dictionary=p.trace(eye,dir)
		if intercept and eye.distance_to(intercept.position)<eye.distance_to(contact)+.081:errors.append("solid cloth")
	if n==121:
		frozen=cloth.web.duplicate()
		t.tap(KEY_ESCAPE)
		return
	if t.game.mode==t.game.PAUSE:
		if cloth.web!=frozen:errors.append("pause")
		freeze+=1
		if freeze==15:t.tap(KEY_ESCAPE)
		return
	if n>20:sample()
	for k in 4:
		var slot:int=53+k*83+freeze
		if n==slot:
			t.face(cloth.location+cloth.web[targets[k]])
			t.mouse(true)
		if n==slot+1:t.mouse(false)
		if n==slot+19 and cloth.holes>=k+1:seals+=1
	if n==391:t.face(cloth.location+Vector3.DOWN*.43)
	if n==444:
		if high-low<.09 or drift>.0001 or freeze!=15 or step>.168 or limit>1.317:errors.append("wind")
		if swish!=cloth.flaps or swish<2 or swish>11:errors.append("flap")
		if p.total_shots<4 or cloth.holes<4 or splash<4 or seals!=4:errors.append("tear")
		if cloth.dirty:errors.append("late uploads")
		for i in cloth.holes:
			var cut:Vector4=cloth.cuts[i]
			if cloth.opening(Vector2(cut.x,cut.y))<.8:errors.append("resealed cloth")
			if cut.x<.0 or cut.y<.0 or cut.x>1. or cut.y>1. or cut.z<=.0:errors.append("misregistered")
		var start:=Time.get_ticks_usec()
		for q in 127:cloth.tick(1./60.,p.position,t.game.elapsed+(q+1)/60.)
		var usec:=(Time.get_ticks_usec()-start)/127.
		print("PENNANT ",p.weapon," hem ",low," to ",high," max step ",step," strain ",limit," tie drift ",drift," holes ",cloth.holes," heard ",splash," ruffles ",swish," mean ",usec," us ",errors)
		t.done(errors.is_empty(),"five ties, wind, pierced canvas, pause and impact behind cloth")
