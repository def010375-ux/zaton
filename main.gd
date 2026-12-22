extends Node3D
const World=preload("res://world.gd")
const Player=preload("res://player.gd")
const Creature=preload("res://creature.gd")
const Sound=preload("res://sound.gd")
const HUD=preload("res://hud.gd")
const Tests=preload("res://test_driver.gd")

enum {PLAY, PAUSE, DEATH, END}
enum {FIND, POWER, ASSAULT, ASCENT, COURT, RIVER, RESCUE}
var mode:=PLAY
var stage:=FIND
var elapsed:=0.0
var state_t:=0.0
var stage_t:=0.0
var player
var panel=preload("res://panel.gd").new()
var dialogue=preload("res://dialogue.gd").new()
var hide_text:=false
var story_view:=false
var dispatch=preload("res://dispatcher.gd").new()
var charge=preload("res://charge.gd").new()
var guidance=preload("res://guidance.gd").new()
var voyage=preload("res://outbound.gd").new()
var boarding=preload("res://boarding.gd").new()
var world
var sfx
var hud
var qa
var enemies:=[]
var first
var prompt:=""
var objective:=""
var line:=""
var line_t:=0.0
var objective_t:=0.0
var hit_time:=0.0
var kills:=0
var busy:=false
var wave:=0
var breach:=preload("res://windshield.gd").new()
var pack:=preload("res://pack.gd").new()
var sensitivity:=1.0
var marks:=[]
var trauma
var scatter
var spoor
var impacts
var start_stamp:=0
var is_qa:=false
var death_delay:=0.0
var restarting:=false
var loading:=true
var stowed:=[[],[]]
var bench_views:=0

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	is_qa=OS.get_cmdline_user_args().has("--qa")

func loading_steps(render:bool)->Array:
	# Completion markers are only reached when a whole section is built.
	world=World.new()
	var jobs:=[[setup_station,.402],[world.build_service,.443],[world.build_street,.464],
		[world.build_houses,.513],[world.build_motorpool,.591],[world.build_depot,.654],
		[world.build_gardens,.688],[world.build_services,.714],[world.build_river,.746],
		[world.build_port,.771],[world.build_breakwater,.798],[world.build_mooring,.821],
		[world.build_terminal,.851],[world.build_reeds,.869],[world.build_ferry,.894],
		[world.finish_river,.907],[setup_player,.919],[prepare_cast.bind(render),.941]]
	if render:
		jobs.append_array([[preview.bind(Vector3(18,World.DECK,-11.33),1,true),.961],
			[preview.bind(Vector3(44,World.SURFACE,-48.),2,false),.973],
			[preview.bind(Vector3(30,7.711,-138.),0,false),.985],
			[preview.bind(Vector3(0,.08,10),0,false),.995]])
	jobs.append([prepare_hud,1.])
	return jobs

func prepare_cast(render:bool):
	voyage.papers.prepare(world.ferry)
	# One in front of the lens from each species. No tick, sound,
	# or collision is possible until spawn() calls deploy().
	for type in 2:
		for i in [2,4][type]:
			var c:=build_creature(type)
			c.visible=render and i==0
			stowed[type].append(c)
	if render:preview(Vector3(0,.08,10),0,true)

func prepare_hud():
	world.weather_tick=-.3
	world.water.last_water_tick=-1.
	player.clean_input()
	hud=HUD.new()
	add_child(hud)
	hud.setup(self)
	panel.setup(self)

func preview(place:Vector3,gun:int,lit:bool):
	if bench_views==1:
		for group in stowed:
			for c in group:c.visible=false
	bench_views+=1
	# A pane can be hit before the first step. Prime the splinter material
	# under the plate, without breaking any glass or advancing its clock.
	if bench_views==1:
		scatter.splinters.set_instance_transform(0,Transform3D(Basis.IDENTITY,Vector3(0,1.34,6.)))
		scatter.splinters.visible_instance_count=1
	elif bench_views==2:
		scatter.splinters.visible_instance_count=0
		world.exit_sign.shaded=false
	elif bench_views==3:
		world.exit_sign.shaded=true
	player.position=place
	player.weapon=gun
	player.torch.visible=lit
	player.arms.show_weapon(gun)
	player.arms.tick(.0)
	player.figure.preview(place,bench_views==1)
	if bench_views in [2,3]:
		spoor.crowns.preview(bench_views==2)
		world.gallery.pressure.preview(bench_views==2)
	if bench_views>=4:voyage.papers.preview(place,bench_views==4)
	if bench_views<=2:
		trauma.warm_up(Vector3(.0,1.63,9.21),bench_views==1)
		impacts.warm_up(Vector3(.0,1.63,9.21),bench_views==1)
		player.arms.firelight.warm_up(Vector3(.0,1.63,9.2),bench_views==1)
		player.arms.cases.warm_up(Vector3(.0,1.71,9.27),bench_views==1)
	world.update_light(place)
	world.water._process(.0)

func setup_station():
	sfx=Sound.new()
	sfx.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(sfx)
	dialogue.setup(sfx)
	scatter=preload("res://scatter.gd").new()
	add_child(scatter)
	impacts=preload("res://impacts.gd").new()
	add_child(impacts)
	spoor=preload("res://spoor.gd").new()
	add_child(spoor)
	trauma=preload("res://impact_tissue.gd").new()
	add_child(trauma)
	world.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.setup(self)

func setup_player():
	player=Player.new()
	player.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.setup(self)
	boarding.setup(self)

func begin():
	loading=false
	if is_qa:
		# QA injects its own events through _input. Keep desktop mouse motion
		# out of the deterministic runs in windows on the same display.
		set_process_input(false)
		qa=Tests.new()
		add_child(qa)
		qa.setup(self)
	elif get_window().has_focus():
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	else:
		# If the window lost focus during loading, preserve the first call.
		pause_game(true)
	set_objective(MetroText.t("Найдите щитовую и включите питание выхода","Find the power room and restore power to the exit"))
	print("ZATON_READY ",Time.get_ticks_msec()-start_stamp," ms")

func fullscreen():
	var window:=get_window()
	window.mode=Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	dispatch.cancel()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and dispatch:
		dispatch.cancel()
		if panel and panel.opened:
			panel.cancel()
			panel.commit(self)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and player and mode==PLAY and not is_qa and not loading and not restarting:
		pause_game(true)

func _input(e):
	if loading or player==null or restarting: return
	if mode!=PLAY and (e is InputEventMouseButton or e is InputEventMouseMotion):
		if mode==PAUSE and panel.opened:panel.pointer(self,e)
		else:dispatch.pointer(self,e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var code=e.physical_keycode if e.physical_keycode!=0 else e.keycode
		if code==KEY_F11 or (code==KEY_ENTER and e.alt_pressed):
			fullscreen()
			return
		if mode==PAUSE and panel.opened:
			panel.key(self,code)
			return
		if code==KEY_F3 and mode in [PLAY,PAUSE]:
			story_view=hide_text or not story_view
			hide_text=false
			dispatch.cancel()
			return
		if code==KEY_F2 and mode!=DEATH:
			hide_text=not hide_text
			dispatch.cancel()
			if mode==END and not is_qa:Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if hide_text else Input.MOUSE_MODE_VISIBLE
			return
		if code==KEY_ESCAPE:
			if mode==PLAY or mode==PAUSE: pause_game(mode==PLAY)
			else: get_tree().quit()
			return
		if mode==PAUSE:
			dispatch.key(self,code)
			return
		if mode==DEATH or mode==END:
			if state_t>.48 and code in [KEY_R,KEY_ENTER,KEY_SPACE]: restart()
			return
	if mode==PLAY and not boarding.active:
		if e is InputEventKey and e.pressed and not e.echo:
			if (e.physical_keycode if e.physical_keycode!=0 else e.keycode)==KEY_TAB:guidance.summon()
		player.input(e)

func pause_game(on:bool):
	if panel.opened:panel.hide(self)
	dispatch.reset()
	mode=PAUSE if on else PLAY
	get_tree().paused=on
	player.clean_input()
	if not on:player.resume_motion()
	if not is_qa: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	state_t=0

func restart():
	if restarting:return
	panel.commit(self)
	restarting=true
	get_tree().paused=false
	get_tree().reload_current_scene.call_deferred()

func die():
	if mode!=PLAY: return
	mode=DEATH
	dialogue.cancel()
	hide_text=false
	dispatch.reset()
	state_t=0
	player.clean_input()
	sfx.interrupt()
	if not is_qa: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func finish():
	mode=END
	hide_text=false
	dispatch.reset()
	state_t=0
	voyage.cast_off(self)
	player.clean_input()
	if not is_qa: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func set_stage(new_stage:int):
	stage=new_stage
	stage_t=0
	print("STAGE ",stage," t=",snappedf(elapsed,.01)," pos=",player.position)

func set_objective(msg:String):
	objective=msg
	objective_t=6.4

func subtitle(msg:String,seconds:=4.0,id:=-1):
	dialogue.play(self,id)
	line=msg
	line_t=seconds

func build_creature(type:int)->Creature:
	var c:=Creature.new()
	add_child(c)
	c.prepare(self,type,Vector3(-.69+type*1.54,.08,5.75))
	return c

func spawn(type:int,p:Vector3,staged:=false):
	var t0:=Time.get_ticks_usec()
	var c=build_creature(type) if stowed[type].is_empty() else stowed[type].pop_front()
	c.deploy(p,staged)
	enemies.append(c)
	if qa and qa.profiler:print("PREPARE actor ",type," step ",qa.frame," t=",snappedf(elapsed,.001)," dt=",snappedf((Time.get_ticks_usec()-t0)*.001,.001))
	return c

func _physics_process(dt:float):
	if loading:return
	state_t+=dt
	if qa: qa.tick(dt)
	if mode==PAUSE: return
	dialogue.tick(dt)
	if mode==DEATH:
		player.head.position.y=lerpf(1.63,.32,smoothstep(.04,1.05,state_t))
		player.cam.rotation.z=lerpf(0,.68,smoothstep(0,1.12,state_t))
		return
	if mode==END:
		voyage.tick(self,dt)
		return
	elapsed+=dt
	stage_t+=dt
	line_t-=dt
	hit_time-=dt
	objective_t-=dt
	player.arms.medicine.pennant.tick(dt,player.position,elapsed)
	if not boarding.active:player.tick(dt)
	player.arms.medicine.pennant.upload()
	world.update_light(player.position)
	world.station.pair.tick(dt)
	update_story(dt)
	guidance.tick(self,dt)
	player.use_pressed=false
	for c in enemies:
		c.tick(dt)
	spoor.tick(dt)
	trauma.tick(dt)
	scatter.tick(dt)
	impacts.tick(dt)
	hud.rim.step()

func update_story(dt:float):
	prompt=""
	var p:Vector3=player.position
	var aiding:=false
	if player.arms.medicine.active or stage in [ASCENT,COURT]:
		aiding=player.arms.medicine.interact(dt)
	match stage:
		FIND:
			if elapsed>=1.15 and elapsed-dt<1.15:
				subtitle(MetroText.t("«Затон», ответьте. Заберём вас у старого моста. Дайте красный.","Zaton, come in. We’ll pick you up at the old bridge. Fire a red flare."),5.6,dialogue.CALL)
			if elapsed>=8.33 and elapsed-dt<8.33 and p.x<7.0:
				subtitle(MetroText.t("Выход обесточен. Пройдите в щитовую через санитарный вагон.","The exit has no power. Go through the medical carriage to the power room."),4.2,dialogue.DIRECTIONS)
			if player.arms.letter.interact(dt):return
			if world.relay.reachable(player.cam.global_position,-player.cam.global_basis.z):
				prompt=MetroText.t("E    Дёрнуть рубильник","E    Throw the switch")
				if player.use_pressed:
					set_stage(POWER)
					objective_t=0
					line_t=0
					dialogue.cancel()
					prompt=""
					sfx.play("reachcoat",-14.57)
					busy=true
		POWER:
			world.relay.tick(dt)
			player.arms.contact.operate(world.relay)
			if stage_t>=.685: busy=false
			if stage_t>.79 and first==null:
				first=spawn(0,Vector3(18,World.DECK,World.LAMP_Z[0]),true)
				first.voice.emit(first,&"foghorn")
			charge.tick(self,dt)
		ASSAULT:
			if first.state==Creature.DEAD:
				set_stage(ASCENT)
				set_objective(MetroText.t("Пройдите через ворота справа в конце галереи","Take the gate on the right at the end of the gallery"))
				world.open_gate()
		ASCENT:
			world.gate.position.y=World.DECK+3.46*smoothstep(0,2.52,stage_t)
			if p.x>37.7:
				set_stage(COURT)
				breach.watch(self)
				pack.lay_out(self)
				set_objective(MetroText.t("Дойдите до причала у моста","Reach the pier by the bridge"))
				subtitle(MetroText.t("Мы у пролёта. Видишь дым? Пройдёшь дворами к воде.","We’re by the bridge. See the smoke? Cut through the yards to reach the water."),4.35,dialogue.SMOKE)
		COURT:
			if not aiding:player.arms.fare.interact(dt)
			if wave==0 and p.z<-43.0:
				if not breach.c:breach.watch(self)
				breach.start()
				wave+=1
			if wave==1 and p.z<-52.0:
				pack.advance(self,1)
				wave+=1
			if wave==2 and p.z<-75.9:
				pack.advance(self,2)
				wave+=1
			if wave==3 and p.z<-96:
				pack.advance(self,3)
				wave+=1
			if p.z<-121:
				set_stage(RIVER)
				set_objective(MetroText.t("Подайте красный сигнал на конце настила","Fire the red flare at the end of the dock"))
				for c in enemies:
					if c.prowling and c.state!=c.DEAD:
						subtitle(MetroText.t("Беги к ракетнице! Вспышка их отпугнёт.","Run to the flare launcher! The flash will scare them off."),3.369,dialogue.WARNING)
						break
		RIVER:
			if player.arms.promise.interact(dt):return
			if world.dispenser.reachable(player.cam.global_position,-player.cam.global_basis.z):
				prompt=MetroText.t("E    Подать красный сигнал","E    Fire the red flare")
				if player.use_pressed:
					set_stage(RESCUE)
					busy=true
					world.dispenser.begin(player)
					prompt=""
					objective_t=0
		RESCUE:
			world.dispenser.animate(stage_t,dt)
			player.arms.pull.operate(world.dispenser,stage_t)
			if stage_t>.824:busy=false
			var t:float=stage_t-world.dispenser.LIGHT_TIME
			world.ferry.sail(t,dt)
			if t<0:return
			pack.break_away(self)
			world.red_signal.fire(t,dt)
			player.arms.answer.react(world.ferry.daughter,t)
			# Her call follows the long second blast of the ferry whistle.
			if t>=5.91 and t-dt<5.91:
				subtitle(MetroText.t("Вижу огонь, «Затон». Иду за тобой.","I see the flare, Zaton. I’m coming for you."),4.17,dialogue.ANSWER)
			boarding.tick(t,dt)
			busy=busy or boarding.active

func impact(report:Dictionary,dir:Vector3,organic:bool,audible:bool,parent:Node3D=null):
	if qa and qa.trace_fire:print("IMPACT ",qa.frame," t=",snappedf(elapsed,.001)," organic=",organic," marks=",marks.size())
	if not organic:
		impacts.hit(report,dir,audible,parent)
		return
	trauma.hit(report,dir)
