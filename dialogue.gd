extends RefCounted

## Incoming transmissions are heard at the keeper's receiver. At the pier
## Nadya's two lines originate at her mouth on board the moving boat.
enum {CALL,DIRECTIONS,SMOKE,WARNING,ANSWER,HAND,HOME}
const KEYS:=["set_call","set_platform","set_smoke","set_hurry","set_reply","dock_hand","dock_safe"]
const TRIM:=[-4.25,-4.63,-3.96,-1.279,-3.884,-1.318,-2.866]
var gain:=.0
var voice
var last:=-1
var count:=0
var trim:=.0
var fade:=-1.
var source:Node3D
var at:=Vector3.ZERO
var received:=.0
var recorded:=PackedInt32Array([0,0,0,0,0,0,0])

func setup(sfx):
	for key in KEYS:sfx.sounds[key]=load("res://audio/"+key+".wav")

func adjust(level:float):
	gain=linear_to_db(maxf(level,.00001))
	volume()

func volume():
	if not is_instance_valid(voice):return
	var db:=gain+trim
	if fade>=.0:db-=54.*smoothstep(.0,.123,fade)
	voice.volume_db=db
	if voice is AudioStreamPlayer3D:voice.max_db=db

func cancel():
	if is_instance_valid(voice) and fade<.0:fade=.0

func play(game,id:int):
	if id<0 or id>=KEYS.size():return
	if is_instance_valid(voice):
		voice.stop()
		voice.queue_free()
	source=null
	fade=-1.
	last=id
	trim=TRIM[id]
	count+=1
	recorded[id]+=1
	received=game.elapsed
	if id<HAND:
		voice=game.sfx.play(KEYS[id],gain+trim)
	else:
		source=game.world.ferry.daughter.head
		at=source.global_position
		voice=game.sfx.at(KEYS[id],at,gain+trim,1.,4.67)
		if voice:
			voice.max_distance=38.
			voice.panning_strength=.72
			voice.attenuation_filter_cutoff_hz=12810.
			voice.attenuation_filter_db=-4.31

func tick(dt:float):
	if not is_instance_valid(voice):return
	if is_instance_valid(source):
		at=source.global_position
		voice.global_position=at
	if fade<.0:return
	fade+=dt
	volume()
	if fade>=.123:
		voice.stop()
		voice.queue_free()
		voice=null
		fade=-1.
