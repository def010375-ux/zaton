extends Node
signal event(key:String)

var sounds:={}
var vault
var basement=preload("res://undertow.gd").new()
var wind
var breeze=preload("res://gale.gd").new()
var reload_sound
var muted:=false
const VAULT_BUS:=&"ZatonGarage"
const RAIL_BUS:=&"ZatonPlatform"
var room:=false
var guard:=AudioEffectHardLimiter.new()

func _ready():
	# Catch simultaneous transients before they reach the output. The QA
	# recorder is inserted after this effect so it measures the final mix.
	guard.ceiling_db=-1.87
	guard.pre_gain_db=-1.06
	guard.release=.128
	AudioServer.add_bus_effect(0,guard)
	var bus:=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,VAULT_BUS)
	AudioServer.set_bus_send(bus,&"Master")
	var effect:=AudioEffectReverb.new()
	effect.room_size=.781
	effect.damping=.367
	effect.wet=.229
	effect.dry=.971
	effect.predelay_msec=37.91
	effect.spread=.879
	effect.hipass=.127
	AudioServer.add_bus_effect(bus,effect)
	bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,RAIL_BUS)
	AudioServer.set_bus_send(bus,&"Master")
	var vaults:=AudioEffectReverb.new()
	vaults.room_size=.897
	vaults.damping=.481
	vaults.wet=.289
	vaults.dry=.931
	vaults.predelay_msec=71.38
	vaults.spread=.963
	vaults.hipass=.153
	AudioServer.add_bus_effect(bus,vaults)
	room=true
	for tag in preload("res://call_sheet.gd").CALLS:
		sounds[String(tag)]=load("res://audio/%s.wav"%tag)
	for k in "pistol shotgun rifle pump switch click relay lamp lever gate stomp hit impact vault wind ferry launch pawl starsplit phosphor brine step0 step1 step2 step3 splash0 splash1 splash2 splash3 paper roof crystal coach0 coach1 coach2 coach3 shaft escape bleed drip0 drip1 drip2 bonnet carhinge tincan0 tincan1 tincan2 winder tear strap jet0 jet1 buoy toll floatiron straw0 straw1 straw2 straw3 brush0 brush1 jetty0 jetty1 jetty2 jetty3 creak0 creak1 creak2 lapping0 lapping1".split(" "):
		var path:="res://audio/%s.wav"%k
		if ResourceLoader.exists(path):
			sounds[k]=load(path)
	for k in ["diesel","screw","parting","salute","cushion","cabincatch","cabinstop","bootleft","bootright","ladder","boardtouch","gloveshift","holdfast","crane0","crane1","crane2","wing0","wing1",
		"sleeve_rise","shell_lift0","shell_lift1","shell_lift2","shell_seat0","shell_seat1","shell_seat2",
		"mag_unlock0","mag_unlock2","mag_fresh0","mag_fresh2","mag_lock0","mag_lock2","mag_snap0","mag_snap2","pull_back",
		"case_fall0","case_fall1","case_fall2","case_pool0","case_pool1","case_pool2",
		"cavity","burstglass","chinks","canvas0","canvas1","canvas2","ripstop",
		"coat_pull","coat_settle","clip_open","check_seat","pressure","check_free",
		"clam_shut","clam_release","pock","ding","splinter","shellcrack0","shellcrack1","thump0","thump1"]:
		sounds[k]=load("res://audio/%s.wav"%k)
	for tag in ["rush","thud","seam","gasp","heart","lungs"]:
		for i in (3 if tag in ["heart","lungs"] else 4):
			var key:String=tag+str(i)
			sounds[key]=load("res://audio/%s.wav"%key)
	for k in ["padrum","patter","deckhit","froth","riser","shingle","meshboot","strapboot","gritboot"]:
		for n in 4:
			var id:String=k+str(n)
			sounds[id]=load("res://audio/%s.wav"%id)
	for key in ["flick0","flick1","twitter0","twitter1","cascade","ironhum","droplet0","droplet1","droplet2","droplet3","droplet4"]:
		sounds[key]=load("res://audio/%s.wav"%key)
	for key in ["reachcoat","pivotpin","contactor","igniter0","igniter1","igniter2","igniter3","igniter4"]:
		sounds[key]=load("res://audio/%s.wav"%key)
	for key in ["hawser0","hawser1","hawser2","hawser3","leafbuzz0","leafbuzz1","leafbuzz2","leafbuzz3","leafbuzz4"]:
		sounds[key]=load("res://audio/%s.wav"%key)
	for pair in [["thrust",6],["check",9]]:
		for j in pair[1]:
			var key:String=pair[0]+str(j)
			sounds[key]=load("res://audio/%s.wav"%key)
	sounds["last_run"]=preload("res://audio/last_run.wav")
	vault=loop("vault",-18.0)
	wind=loop("wind",-60.0)

func _exit_tree():
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==guard:
			AudioServer.remove_bus_effect(0,i)
			break
	if not room:return
	for key in [RAIL_BUS,VAULT_BUS]:
		var slot:=AudioServer.get_bus_index(key)
		if slot>0:AudioServer.remove_bus(slot)
	room=false

func loop(key,db):
	if not sounds.has(key): return null
	var player:=AudioStreamPlayer.new()
	var stream:AudioStreamWAV=sounds[key]
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=int(stream.get_length()*stream.mix_rate)
	player.stream=stream
	player.volume_db=db
	add_child(player)
	player.play()
	return player

func blend(outside:float):
	if vault: vault.volume_db=linear_to_db(0.13*maxf(0.001,1.0-outside))
	if wind: wind.volume_db=linear_to_db(0.18*maxf(0.001,outside))
	basement.tick(self,outside)
	breeze.tick(self,outside)

func play(key:String,db:=0.0,pitch:=1.0):
	if not sounds.has(key) or muted: return
	event.emit(key)
	var v:=AudioStreamPlayer.new()
	v.stream=sounds[key]
	v.volume_db=db
	v.pitch_scale=pitch
	v.finished.connect(v.queue_free)
	add_child(v)
	v.play()
	return v

func acoustic(where:Vector3)->StringName:
	if not room or where.y>6.68 or where.z< -46.72 or where.x>37.36:return &"Master"
	return RAIL_BUS if where.x<10.76 and where.z> -26.83 else VAULT_BUS

func at(key:String,where:Vector3,db:=0.0,pitch:=1.0,unit_size:=4.0):
	if not sounds.has(key) or muted: return
	event.emit(key)
	var v:=AudioStreamPlayer3D.new()
	v.stream=sounds[key]
	v.volume_db=db
	v.pitch_scale=pitch
	v.unit_size=unit_size
	v.max_db=db
	v.bus=acoustic(where)
	v.max_distance=68.0
	v.finished.connect(v.queue_free)
	add_child(v)
	v.global_position=where
	v.play()
	return v

func mechanism(key:String,db:float):
	reload_sound=play(key,db)

func interrupt():
	if is_instance_valid(reload_sound):
		reload_sound.stop()
		reload_sound.queue_free()
	reload_sound=null


# The imported resource may also be used as a one-shot. Set loop points only
# on the local copy. Spatial loops are muted by distance beyond their room.
func source(key:String,where:Vector3,db:float,unit:float,distance:float)->AudioStreamPlayer3D:
	if not sounds.has(key):return null
	var stream:AudioStreamWAV=sounds[key].duplicate()
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
	var voice:=AudioStreamPlayer3D.new()
	voice.stream=stream
	voice.volume_db=db
	voice.unit_size=unit
	voice.max_db=db
	voice.max_distance=distance
	voice.attenuation_filter_cutoff_hz=8721.
	voice.attenuation_filter_db=-16.
	add_child(voice)
	voice.global_position=where
	voice.play()
	return voice
