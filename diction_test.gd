extends "res://board_test.gd"
## Exercise the same landing with an extra check on each mouth posture
## and the two independently converging optical axes in the close-up.
var first_p:=0
var next_p:=0
var second_p:=0
var call:=0
var round_u:=0
var final_e:=0
var lift_i:=0
var peeks:=0
var frozen:=[]
var blinks:=0
var near_iris:=.0
var far_iris:=1.
var largest:=.0

func snapshot(n)->Array:
	var vals:=[]
	for i in n.visage.get_blend_shape_count():
		vals.append(n.visage.get_blend_shape_value(i))
	return [n.gaze.get_shader_parameter("focus"),n.gaze.get_shader_parameter("vergence"),
		n.gaze.get_shader_parameter("pupil"),n.gaze.get_shader_parameter("glance"),vals]

func tick(d):
	if d.frame<100:
		super.tick(d)
		return
	var b=d.game.boarding
	var n=b.actor
	if not n.visage or n.keys.size()!=8 or -1 in n.keys.values():
		d.done(false,"missing facial geometry")
		return
	if d.game.mode==d.game.PAUSE:
		if frozen.is_empty():frozen=snapshot(n)
		if frozen!=snapshot(n):
			d.done(false,"expression changed during pause")
			return
	var t:float=d.game.world.ferry.pilot.running_time
	var voice:float=t-28.011
	var u:float=n.offer.elapsed
	var word:float=u-1.159
	var mouth:Vector4=n.speech
	var jaw:float=n.visage.get_blend_shape_value(n.keys.Jaw)
	if t>27.5 and t<29.4:
		far_iris=minf(far_iris,n.vergence)
		if voice<.0 and mouth.y>.56 and jaw<.03:first_p+=1
		if voice>.14 and voice<.325 and mouth.y>.46 and jaw<.03:next_p+=1
		if voice>.878 and voice<1.31 and mouth.x>.511:call+=1
	if b.active and word>-.046 and word<.769:
		peeks+=1
		near_iris=maxf(near_iris,n.vergence)
		if word<.146 and mouth.x>.873:round_u+=1
		if word>.152 and word<.258 and mouth.y>.372 and jaw<.031:second_p+=1
		if word>.25 and word<.41 and jaw>.282 and mouth.z>.415:final_e+=1
		if word>.446 and word<.68 and mouth.z>.288:lift_i+=1
		var point:Vector3=n.head.to_local(d.p.cam.global_position)-Vector3(.0,.0,.068)
		for s in [-1.,1.]:
			var k:Vector3=(point-Vector3(.03159*s,.0,.0)).normalized()
			var ideal:=Vector2(k.x,-k.y)*11.61
			var pupil:Vector2=n.sight-Vector2(n.vergence*s,.319)
			largest=maxf(largest,ideal.distance_to(pupil))
	if u>.8 and u<1.14 and n.amount.y>.87 and mouth.w<.054:blinks+=1
	if d.game.mode==d.game.END:
		print("FACE consonants ",[first_p,next_p,second_p]," vowels ",[call,round_u,final_e,lift_i],
			" eyes ",far_iris,"..",near_iris," maximum deviation mm ",largest," samples ",peeks," shut ",blinks)
		var words_ok:=first_p>=3 and next_p>=3 and second_p>=2 and call>=11 and round_u>=6 and final_e>=4 and lift_i>=4
		var focus_ok:=far_iris<.132 and near_iris>.53 and largest<.741 and peeks>=46
		if not words_ok or not focus_ok or frozen.is_empty() or blinks<2:
			d.done(false,"consonants, vowels, close focus, stillness and lid travel")
			return
	super.tick(d)
