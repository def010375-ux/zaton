extends Node
## Opt-in inspection of the game's stereo mix, before the output device.
## The QA path reads only the master bus of this instance.
var meter:AudioEffectCapture
var driver
var data:FileAccess
var timeline:FileAccess
var samples:=0
var active:=false

func setup(context):
	driver=context
	if driver.out.is_empty():return
	data=FileAccess.open(driver.out+"/sound.f32",FileAccess.WRITE)
	timeline=FileAccess.open(driver.out+"/mix.csv",FileAccess.WRITE)
	if not data or not timeline:return
	timeline.store_line("sample,frame,clock,stage,stage_t,action,px,py,pz")
	meter=AudioEffectCapture.new()
	meter.buffer_length=1.6
	AudioServer.add_bus_effect(0,meter)
	driver.game.sfx.event.connect(cue)
	active=true
	print("MIX rate=",AudioServer.get_mix_rate()," stereo master")

func drain():
	var n:=meter.get_frames_available()
	if n==0:return
	var packet:=meter.get_buffer(n)
	data.store_buffer(packet.to_byte_array())
	samples+=packet.size()
func cue(key:String):
	if not active:return
	var p:Vector3=driver.p.global_position
	timeline.store_csv_line(PackedStringArray([str(samples+meter.get_frames_available()),str(driver.frame),"%.4f"%driver.game.elapsed,str(driver.game.stage),"%.4f"%driver.game.stage_t,key,"%.2f"%p.x,"%.2f"%p.y,"%.2f"%p.z]))
func _process(_dt):
	if not active:return
	drain()
func finish():
	if not active:return
	drain()
	cue("end")
	active=false
	set_process(false)
	print("MIX saved ",samples," frames, dropped ",meter.get_discarded_frames())
	data.close()
	timeline.close()
func _exit_tree():
	finish()
	if not meter:return
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==meter:
			AudioServer.remove_bus_effect(0,i)
			break
