extends RefCounted

## Exercise every dialogue trigger, including the warning heard only if
## a living pursuer follows the player past the terminal.
var events:=[]
var issues:=[]
var heard:=0
var paused:=0
var frozen:=-1.
var rejected:=0
var chosen:=false
var records:=[]
var resumed:=false
var early:=false
var longest:=.0
var spoken:=0

func fault(key:String):
	if not issues.has(key):issues.append(key)

func cue(key:String):
	if key.begins_with("set_") or key.begins_with("dock_"):events.append(key)

func check(d):
	var g=d.game
	var radio=g.dialogue
	if radio.count<=heard:return
	var id:int=radio.last
	if heard!=id:fault("sequence")
	heard=radio.count
	if not is_instance_valid(radio.voice):
		fault("audio not playing")
		return
	var a=radio.voice
	if g.line.is_empty() or g.line_t<=.0:fault("subtitle missing")
	if a.stream!=g.sfx.sounds[radio.KEYS[id]]:fault("take mismatch")
	if id>=radio.HAND and (not a is AudioStreamPlayer3D or radio.source!=g.boarding.actor.head):fault("boat voice")
	if id<radio.HAND and not a is AudioStreamPlayer:fault("receiver")
	if a.stream.get_length()>g.line_t+.041:fault("voice too long")
	records.append([snappedf(g.elapsed,.01),snappedf(a.stream.get_length(),.01),g.line])
	print("CUE ",id," t ",snappedf(g.elapsed,.01)," line ",g.line," length ",a.stream.get_length()," frame ",d.frame)

func tick(d):
	var g=d.game
	var p=g.player
	var r=g.dialogue
	var frame:int=d.frame-paused
	var script:String=d.trace_preset
	if frame==1:
		g.sfx.event.connect(cue)
		early=script=="lever"
		for name in r.KEYS:
			if not g.sfx.sounds.has(name):fault("file "+name)
			elif g.sfx.sounds[name].get_length()<.73:fault("take short")
	if g.mode==g.PAUSE:
		if not is_instance_valid(r.voice) or not r.voice.stream_paused:fault("voice still live")
		elif frozen<0.:frozen=r.voice.get_playback_position()
		elif absf(frozen-r.voice.get_playback_position())>.024:fault("voice advanced")
		paused+=1
		if paused>=16:d.tap(KEY_ESCAPE)
		return
	check(d)
	if frame==112 and paused==0 and script!="mix":
		d.tap(KEY_ESCAPE)
		return
	if frame==119 and is_instance_valid(r.voice):resumed=not r.voice.stream_paused
	if frame==142:d.mouse(true)
	if frame==143:d.mouse(false)
	if frame==173 and r.last!=r.CALL:fault("shot cleared voice")
	if early:
		if frame==518:
			p.position=Vector3(17.998,.746,-11.537)
			p.velocity=Vector3.ZERO
		if frame>=520 and frame<544:d.face(g.world.relay.ball()+Vector3(-.311,.092,.0))
		if frame==543:d.tap(KEY_E)
		if frame>543 and r.fade>=.0:rejected+=1
		if frame==574:
			print("CUT ",events," fade ",rejected," issues ",issues)
			d.done(g.stage==g.POWER and not is_instance_valid(r.voice) and heard==2 and issues.is_empty() and rejected>=6,"interrupt directions at switch")
		return
	if frame==785:
		g.set_stage(g.ASCENT)
		p.position=Vector3(38.56,7.77,-39.)
		p.velocity=Vector3.ZERO
	if frame==787:g.wave=4
	if frame==1054:
		p.position=Vector3(30.76,7.77,-121.374)
		p.velocity=Vector3.ZERO
		g.spawn(1,Vector3(31.37,7.78,-99.321))
	if frame==1252:
		p.position=Vector3(30.093,7.77,-140.627)
		p.velocity=Vector3.ZERO
	if frame>=1253 and frame<1273:d.face(g.world.SIGNAL)
	if frame==1272:d.tap(KEY_E)
	if frame==1939 and script!="full":
		g.elapsed+=15.65
		g.stage_t+=15.65
	if frame>1288 and g.stage!=g.RESCUE:fault("signal rejected")
	var run:float=g.world.ferry.pilot.running_time
	var b=g.boarding
	if r.last>=r.HAND and g.elapsed-r.received<.773 and g.mode==g.PLAY:
		if is_instance_valid(r.voice):
			var dist:float=r.voice.global_position.distance_to(b.actor.head.global_position)
			longest=maxf(dist,longest)
			spoken+=1
	if run>29.891 and not b.active:
		d.face(Vector3(30.126,8.847,-145.266))
		d.key(KEY_W,true)
		if b.near:
			d.key(KEY_W,false)
			d.tap(KEY_E)
			chosen=true
	if g.mode==g.END or frame>3999:
		print("RADIO ",r.recorded," names ",events," stopped ",paused," resumed ",resumed," on head ",spoken," displacement ",longest," issues ",issues)
		var sequence:bool=r.recorded==PackedInt32Array([1,1,1,1,1,1,1]) and r.KEYS==events
		var clock:bool=script=="mix" or (paused==16 and resumed)
		var ok:bool=issues.is_empty() and g.mode==g.END and sequence and heard==7 and chosen
		d.done(ok and clock and spoken>=72 and longest<.147,"seven lines, pause, weapon fire, volume and 3D voice at pier")
