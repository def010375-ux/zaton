extends RefCounted

## Each utterance is synthesized from the same articulatory score that
## drives the on-screen animal. Sound follows the mouth of its emitter.
const Score=preload("res://call_sheet.gd")
const LEVEL:={&"foghorn":-2.37,&"chase_bell":-4.81,&"swipe":-5.73,&"grunt":-7.86,&"sink":-5.71,
	&"trill":-4.323,&"bite":-6.47,&"squall":-8.37,&"flounder":-6.972}
const ROOM:={&"foghorn":19.2,&"chase_bell":11.14,&"swipe":9.1,&"grunt":7.6,&"sink":8.17,
	&"trill":11.9,&"bite":7.24,&"squall":6.24,&"flounder":7.74}
var key:=&""
var running:AudioStreamPlayer3D
var old:AudioStreamPlayer3D
var fade:=.0
var rate:=1.
var age:=.0
var shape:=Vector3.ZERO
var pressure:=.0
var gape:=.0
var pitch:=.0
var vibrato:=.0
var period:=.0
var peak:=.0
var calls:=0
var blends:=0
var mouth:=Vector3.ZERO
var strongest:=.0
var active:=false

func emit(c,tag:StringName,variation:=1.):
	if is_instance_valid(old):
		old.stop()
		old.queue_free()
		old=null
	if is_instance_valid(running) and age<.0001:
		# A fatal pellet can arrive in the same volley as a flinch.
		running.stop()
		running.queue_free()
		running=null
	if is_instance_valid(running):
		blends+=1
		old=running
		fade=.0
	key=tag
	active=true
	calls+=1
	age=.0
	rate=clampf(variation,.779,1.28)
	peak=.0
	period=float(Score.CALLS[key].size()-1)/Score.RATE
	locate(c.rig)
	running=c.game.sfx.at(key,mouth,LEVEL[key],rate,ROOM[key])

func tick(dt:float):
	if is_instance_valid(old):
		fade+=dt
		old.volume_db=move_toward(old.volume_db,-65.,dt*687.)
		if fade>.08:
			old.stop()
			old.queue_free()
			old=null
	if not active:return
	age+=dt*rate
	var frames:Array=Score.CALLS[key]
	var tick_at:=minf(age*Score.RATE,frames.size()-1.)
	var j:=mini(floori(tick_at),frames.size()-2)
	shape=frames[j].lerp(frames[j+1],tick_at-j)
	pressure=shape.x
	gape=shape.y
	pitch=shape.z
	vibrato+=dt*pitch*TAU*(.103 if pitch<154. else .049)
	peak=maxf(peak,gape)
	strongest=maxf(pressure,strongest)
	if age>=period+.396:
		active=false
		shape=Vector3.ZERO
		pressure=.0
		gape=.0
		pitch=.0
		key=&""

func locate(rig):
	var pos:=Vector3(.0,1.427,-1.185) if rig.heavy else Vector3(.0,.617,-1.181)
	var head:Vector3=rig.warped(&"Head",pos)
	var jaw:Vector3=rig.warped(&"Jaw",pos)
	mouth=rig.to_global(head.lerp(jaw,.391))
	if is_instance_valid(running):running.global_position=mouth
	if is_instance_valid(old):old.global_position=mouth
