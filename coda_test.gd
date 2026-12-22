extends RefCounted

var counts:={}
var faults:=[]
var caught:=false
var sample
var length:=.0
var heard:=false

func count(key:String):
	counts[key]=counts.get(key,0)+1

func ending():
	caught=true

func tick(t):
	var game=t.game
	var p=t.p
	var i:int=t.frame
	var route=game.voyage
	var sound=game.sfx
	var clocked:=OS.get_cmdline_user_args().has("--audio-profile")
	if i==1:
		game.set_stage(game.RIVER)
		game.elapsed=129.611
		p.position=Vector3(30.093,7.77,-140.627)
		game.kills=6
		game.wave=4
		p.total_shots=30
		sound.event.connect(count)
		if t.trace_preset=="muted":sound.muted=true
	if i==58:
		if counts.get("last_run",0)!=0 or route.music!=null:faults.append("early music")
		game.finish()
		var stream:AudioStreamWAV=sound.sounds.get("last_run")
		if not stream:
			t.done(false,"missing cue")
			return
		length=stream.get_length()
		if not stream.stereo or stream.mix_rate!=44100:faults.append("channels / rate")
		if absf(length-36.84)>.008 or stream.loop_mode!=AudioStreamWAV.LOOP_DISABLED:faults.append("duration")
		if sound.muted:
			if route.music!=null:faults.append("mute")
		else:
			if not is_instance_valid(route.music):
				t.done(false,"missing voice")
				return
			sample=route.music
			if sample.stream!=stream or sample.get_parent()!=sound:faults.append("resource")
			if sample.volume_db< -24. or sample.volume_db> -8. or sample.pitch_scale!=1.:faults.append("gain")
			sample.finished.connect(ending)
			heard=sample.playing
	if game.mode!=game.END:return
	if i in [71,116,227]:route.cast_off(game)
	var target:=1 if not sound.muted else 0
	if i==228 and not sound.muted and (sample!=route.music or not heard):faults.append("retrigger")
	if (clocked and game.state_t>39.8) or (not clocked and game.state_t>12.761):
		if counts.get("last_run",0)!=target:faults.append("extra cue")
		if counts.get("crane0",0)+counts.get("crane1",0)+counts.get("crane2",0)!=6*target:faults.append("calls")
		if clocked and not sound.muted and (not caught or is_instance_valid(route.music)):faults.append("cleanup")
		print("CODA duration ",length," triggered ",counts.get("last_run",0)," stereo ",heard," released ",caught," realtime ",clocked," faults ",faults)
		t.done(faults.is_empty(),"stereo ending, mute, single play and accompanying calls")
