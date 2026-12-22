extends Node

# Deterministic playtest. Uses the same input path as normal play.
var game
var p
var frame:=0
var mode:="story"
var out:=""
var index:=0
var progress_t:=0
var down:={}
var sight_held:=false
var log_at:=0
var shots:={}
var last_mode:=-1
var target:Vector3
var last_weapon:=-1
var ended:=false
var capture:=false
var crossed:=false
var ftab:=false
var restarted:=false
var tried_early:=false
var marked_attacks:=0
var trace_preset:=""
var relay_start:=-1.
var cue_count:=0
var cue_last:=-100.
var first_damage:=-1.
var sequence_saved:=false
var profiler
var trace_fire:=OS.get_cmdline_user_args().has("--trace-fire")
var probe
var sample_key:=""
var audio_profiler
var paper_start:=-1
var berthing

const ROUTE=[
	Vector3(0,0,-1.99),Vector3(7.561,.72,-1.99),Vector3(7.58,.72,-9.79),Vector3(12,.72,-9.78),
	Vector3(17.94,.72,-9.86),Vector3(18,.72,-11.54),Vector3(18,.72,-17.32),
	Vector3(18,.72,-38.99),Vector3(23,.72,-39),Vector3(32,4.72,-39),
	Vector3(39.1,7.72,-39),Vector3(44,7.72,-39.8),Vector3(44,7.72,-58),
	Vector3(43.6,7.72,-70),Vector3(43.5,7.72,-78.6),Vector3(31.3,7.72,-80.6),
	Vector3(30.58,7.72,-101),Vector3(30.79,7.72,-120.0),Vector3(30.22,7.72,-129),
	Vector3(30.12,7.72,-140.79)
]

func setup(context):
	game=context
	p=game.player
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--run="): mode=a.trim_prefix("--run=")
		if a.begins_with("--preset="): trace_preset=a.trim_prefix("--preset=")
		if a.begins_with("--out="):
			out=a.trim_prefix("--out=").replace("\\","/").trim_suffix("/")
			capture=DisplayServer.get_name()!="headless"
			if capture: DirAccess.make_dir_recursive_absolute(out)
	if mode=="egress":
		mode="operator"
		trace_preset="back-4316-aid"
	if mode in ["vault_cab","vault_air"]:
		trace_preset="earlyauto" if mode=="vault_cab" else "midauto"
		mode="vault"
	if mode=="fieldcare":
		mode="care"
		if trace_preset.is_empty():trace_preset="streetfar"
	if OS.get_cmdline_user_args().has("--audio-profile"):
		audio_profiler=preload("res://audio_profile.gd").new()
		add_child(audio_profiler)
		audio_profiler.setup(self)
		capture=false
	if OS.get_cmdline_user_args().has("--frame-profile"):
		profiler=preload("res://frame_profile.gd").new()
		add_child(profiler)
		profiler.setup(self)
		capture=false
		if OS.get_cmdline_user_args().has("--no-sun-shadows"):game.world.sun.shadow_enabled=false
		if OS.get_cmdline_user_args().has("--hide-estate"):game.world.housing.visible=false
		if OS.get_cmdline_user_args().has("--no-residential-shadows"):
			for obj in game.world.housing.find_children("*","GeometryInstance3D",true,false):
				if obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					obj.visible=false
				else:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if OS.get_cmdline_user_args().has("--static-histogram"):
		var count:=0
		var total:=0
		for body in game.world.find_children("*","StaticBody3D",true,false):
			count+=1
			total+=body.get_child_count()
			if body.get_child_count()>=108:
				print("SHAPES ",body.get_parent().get_script().resource_path if body.get_parent().get_script() else str(body.get_path())," shapes=",body.get_child_count()," layer=",body.collision_layer)
		print("TOTAL bodies=",count," shapes=",total)
	if mode=="story" and trace_preset.is_valid_int():
		seed(trace_preset.to_int())
	restarted=Engine.has_meta("zaton_qa_restart")
	var pigments=game.world.gear.pigments
	print("PALETTES ",pigments.groups," groups, ",pigments.total," -> ",pigments.after," surfaces")
	print("TEST ",mode," video=",capture," restarted=",restarted)

func key(k:int,on:bool):
	if down.get(k,false)==on: return
	var e:=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=on
	game._input(e)
	down[k]=on

func tap(k:int):
	key(k,true)
	key(k,false)

func sight(on:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=on
	game._input(e)
	sight_held=on

func mouse(on:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=on
	game._input(e)

func face(point:Vector3):
	var v:=point-p.cam.global_position as Vector3
	var yaw:=atan2(-v.x,-v.z)
	var pitch:=atan2(v.y,Vector2(v.x,v.z).length())
	var e:=InputEventMouseMotion.new()
	e.screen_relative=Vector2(wrapf(p.rotation.y-yaw,-PI,PI),p.pitch-pitch)/p.SENSITIVITY
	e.relative=e.screen_relative
	game._input(e)

func picture(tag:String):
	if not capture or shots.has(tag): return
	shots[tag]=true
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img: img.save_png(out+"/"+tag+".png")
	if OS.get_cmdline_user_args().has("--inspect-wash") and game.world.water.wash:
		var slice:Image=game.world.water.wash.get_texture().get_image()
		if slice:
			slice.convert(Image.FORMAT_RGB8)
			slice.save_png(out+"/"+tag+"_wash.png")
	if OS.get_cmdline_user_args().has("--inspect-water") and game.world.water.ready_tex:
		var mirror:Image=game.world.water.viewport.get_texture().get_image()
		if mirror: mirror.save_png(out+"/"+tag+"_mirror.png")
		var hall=game.world.terminal.hall
		if hall.water_light:
			var floor_view:Image=hall.viewport.get_texture().get_image()
			if floor_view:floor_view.save_png(out+"/"+tag+"_hall.png")

func done(success:bool,reason:String):
	if ended: return
	ended=true
	if profiler:profiler.finish()
	if audio_profiler:audio_profiler.finish()
	print("RESULT ",("PASS" if success else "FAIL")," ",reason," frame=",frame," t=",game.elapsed," waypoint=",index," pos=",p.position," hp=",p.hp," kills=",game.kills," shots=",p.total_shots)
	get_tree().quit(0 if success else 1)

func tick(_dt):
	if ended: return
	frame+=1
	if frame>(15100 if mode=="sill" else 7900) and mode!="operator":
		done(false,"timeout")
		return
	if frame%300==0:
		print("QA ",frame," wp=",index," pos=",p.position," weapon=",p.weapon," shots=",p.total_shots," hp=",p.hp," kills=",game.kills)
	if mode=="story" and game.stage==game.COURT and frame%90==0:
		for beast in game.enemies:
			if beast.state==beast.DEAD:continue
			var blocked:=[]
			for j in beast.get_slide_collision_count():
				var bump:KinematicCollision3D=beast.get_slide_collision(j)
				if bump.get_normal().y>.87:continue
				var shape=bump.get_collider_shape()
				blocked.append([bump.get_collider().get_path(),bump.get_position(),bump.get_normal(),shape.global_position if shape is Node3D else ""])
			print("HUNT ",frame," #",beast.kind," ",beast.state," hp=",beast.hp," pos=",beast.position," speed=",beast.get_real_velocity()," bumps=",blocked)
			if frame>3290 and index==14:picture("blocked")
	if mode=="hunt":
		test_hunt()
		return
	if mode=="cranes":
		if not berthing:berthing=preload("res://crane_test.gd").new()
		berthing.tick(self)
		return
	if mode=="plume":
		if not berthing:berthing=preload("res://plume_test.gd").new()
		berthing.tick(self)
		return
	if mode=="board":
		if not berthing:berthing=preload("res://board_test.gd").new()
		berthing.tick(self)
		return
	if mode=="reply":
		if not berthing:berthing=preload("res://reply_test.gd").new()
		berthing.tick(self)
		return
	if mode=="landing":
		if not berthing:berthing=preload("res://landing_test.gd").new()
		berthing.tick(self)
		return
	if mode=="threshold":
		if not berthing:berthing=preload("res://threshold_test.gd").new()
		berthing.tick(self)
		return
	if mode=="welcome":
		if not berthing:berthing=preload("res://welcome_test.gd").new()
		berthing.tick(self)
		return
	if mode=="berth":
		if not berthing:berthing=preload("res://berth_test.gd").new()
		berthing.tick(self)
		return
	if mode=="pawprint":
		if frame==1:
			game.world.open_gate()
			game.world.gate.position.y=game.world.DECK+3.46
		if frame==4:
			done(preload("res://hunt_chart.gd").new().bake(game.world),"street footprint generation")
		return
	if mode=="voltage":
		if not berthing:berthing=preload("res://voltmeter_test.gd").new()
		berthing.tick(self)
		return
	if mode=="portview":
		if not berthing:berthing=preload("res://portview_test.gd").new()
		berthing.tick(self)
		return
	if mode=="keeper":
		if not berthing:berthing=preload("res://keeper_test.gd").new()
		berthing.tick(self)
		return
	if mode=="sheath":
		if not berthing:berthing=preload("res://sheath_test.gd").new()
		berthing.tick(self)
		return
	if mode=="radiocut":
		trace_preset="lever"
		mode="radio"
	if mode=="radio":
		if not berthing:berthing=preload("res://radio_test.gd").new()
		berthing.tick(self)
		return
	if mode=="distance":
		if not berthing:berthing=preload("res://distance_test.gd").new()
		berthing.tick(self)
		return
	if mode=="record":
		if not berthing:berthing=preload("res://record_test.gd").new()
		berthing.tick(self)
		return
	if mode=="ready":
		if not berthing:berthing=preload("res://ready_test.gd").new()
		berthing.tick(self)
		return
	if mode=="examine":
		if not berthing:berthing=preload("res://examine_test.gd").new()
		berthing.tick(self)
		return
	if mode=="roost":
		if not berthing:berthing=preload("res://roost_test.gd").new()
		berthing.tick(self)
		return
	if mode=="alarm":
		if not berthing:berthing=preload("res://roost_test.gd").new()
		berthing.tick(self)
		return
	if mode=="slide":
		if not berthing:berthing=preload("res://slide_test.gd").new()
		berthing.tick(self)
		return
	if mode=="skirt":
		if not berthing:berthing=preload("res://skirt_test.gd").new()
		berthing.tick(self)
		return
	if mode=="sill":
		if not berthing:berthing=preload("res://sill_test.gd").new()
		berthing.tick(self)
		return
	if mode=="gland":
		if not berthing:berthing=preload("res://gland_test.gd").new()
		berthing.tick(self)
		return
	if mode=="tide":
		if not berthing:berthing=preload("res://tide_test.gd").new()
		berthing.tick(self)
		return
	if mode=="braking":
		if not berthing:berthing=preload("res://braking_test.gd").new()
		berthing.tick(self)
		return
	if mode=="whitewater":
		if not berthing:berthing=preload("res://whitewater_test.gd").new()
		berthing.tick(self)
		return
	if mode=="diction":
		if not berthing:berthing=preload("res://diction_test.gd").new()
		berthing.tick(self)
		return
	if mode=="glide":
		if not berthing:berthing=preload("res://glide_test.gd").new()
		berthing.tick(self)
		return
	if mode=="spar":
		if not berthing:berthing=preload("res://spar_test.gd").new()
		berthing.tick(self)
		return
	if mode=="shove":
		if not berthing:berthing=preload("res://shove_test.gd").new()
		berthing.tick(self)
		return
	if mode=="panel":
		if not berthing:berthing=preload("res://panel_test.gd").new()
		berthing.tick(self)
		return
	if mode=="dispatcher":
		if not berthing:berthing=preload("res://dispatcher_test.gd").new()
		berthing.tick(self)
		return
	if mode=="guidance":
		if not berthing:berthing=preload("res://guidance_test.gd").new()
		berthing.tick(self)
		return
	if mode=="coda":
		if not berthing:berthing=preload("res://coda_test.gd").new()
		berthing.tick(self)
		return
	if mode=="overflight":
		if not berthing:berthing=preload("res://overflight_test.gd").new()
		berthing.tick(self)
		return
	if mode=="singleletter":
		trace_preset="miss"
		mode="origami"
	if mode=="origami":
		if not berthing:berthing=preload("res://origami_test.gd").new()
		berthing.tick(self)
		return
	if mode=="fairway":
		if not berthing:berthing=preload("res://fairway_test.gd").new()
		berthing.tick(self)
		return
	if mode=="ribbon":
		if not berthing:berthing=preload("res://ribbon_test.gd").new()
		berthing.tick(self)
		return
	if mode=="forecastle":
		if not berthing:berthing=preload("res://forecastle_test.gd").new()
		berthing.tick(self)
		return
	if mode=="glazing":
		if not berthing:berthing=preload("res://glazing_test.gd").new()
		berthing.tick(self)
		return
	if mode=="wind":
		if not berthing:berthing=preload("res://wind_test.gd").new()
		berthing.tick(self)
		return
	if mode=="mist":
		if not berthing:berthing=preload("res://mist_test.gd").new()
		berthing.tick(self)
		return
	if mode=="circuit":
		if not berthing:berthing=preload("res://circuit_test.gd").new()
		berthing.tick(self)
		return
	if mode=="subway":
		if not berthing:berthing=preload("res://subway_test.gd").new()
		berthing.tick(self)
		return
	if mode=="boots":
		if not berthing:berthing=preload("res://boot_test.gd").new()
		berthing.tick(self)
		return
	if mode=="stride":
		if not berthing:berthing=preload("res://stride_test.gd").new()
		berthing.tick(self)
		return
	if mode=="clearance":
		if not berthing:berthing=preload("res://clearance_test.gd").new()
		berthing.tick(self)
		return
	if mode=="intercept":
		if not berthing:berthing=preload("res://cut_test.gd").new()
		berthing.tick(self)
		return
	if mode in ["stampede","homeward","hunt_again"]:
		if not berthing:berthing=preload("res://runner_test.gd").new()
		berthing.tick(self)
		return
	if mode=="pack":
		if not berthing:berthing=preload("res://pack_test.gd").new()
		berthing.tick(self)
		return
	if mode=="vault":
		if not berthing:berthing=preload("res://vault_test.gd").new()
		berthing.tick(self)
		return
	if mode=="pennant":
		if not berthing:berthing=preload("res://pennant_test.gd").new()
		berthing.tick(self)
		return
	if mode=="care":
		if not berthing:berthing=preload("res://firstaid_test.gd").new()
		berthing.tick(self)
		return
	if mode=="hood":
		if not berthing:berthing=preload("res://hood_test.gd").new()
		berthing.tick(self)
		return
	if mode=="vitals":
		if not berthing:berthing=preload("res://vitals_test.gd").new()
		berthing.tick(self)
		return
	if mode=="bruise":
		if not berthing:berthing=preload("res://bruise_test.gd").new()
		berthing.tick(self)
		return
	if mode=="stagger":
		if not berthing:berthing=preload("res://stagger_test.gd").new()
		berthing.tick(self)
		return
	if mode=="voices":
		if not berthing:berthing=preload("res://vocal_test.gd").new()
		berthing.tick(self)
		return
	if mode=="prints":
		if not berthing:berthing=preload("res://spoor_test.gd").new()
		berthing.tick(self)
		return
	if mode=="pads":
		if not berthing:berthing=preload("res://footing_test.gd").new()
		berthing.tick(self)
		return
	if mode=="breath":
		if not berthing:berthing=preload("res://spittle_test.gd").new()
		berthing.tick(self)
		return
	if mode=="duel":
		if not berthing:berthing=preload("res://maul_test.gd").new()
		berthing.tick(self)
		return
	if mode=="sail":
		if not berthing:berthing=preload("res://sail_test.gd").new()
		berthing.tick(self)
		return
	if mode=="throat":
		if not berthing:berthing=preload("res://throat_test.gd").new()
		berthing.tick(self)
		return
	if mode=="shell":
		if not berthing:berthing=preload("res://shell_test.gd").new()
		berthing.tick(self)
		return
	if mode=="flinch":
		if not berthing:berthing=preload("res://flinch_test.gd").new()
		berthing.tick(self)
		return
	if mode=="tissue":
		if not berthing:berthing=preload("res://tissue_test.gd").new()
		berthing.tick(self)
		return
	if mode=="strikes":
		if not berthing:berthing=preload("res://strike_test.gd").new()
		berthing.tick(self)
		return
	if mode=="cases":
		if not berthing:berthing=preload("res://case_test.gd").new()
		berthing.tick(self)
		return
	if mode=="discharge":
		if not berthing:berthing=preload("res://discharge_test.gd").new()
		berthing.tick(self)
		return
	if mode=="magazine":
		if not berthing:berthing=preload("res://magazine_test.gd").new()
		berthing.tick(self)
		return
	if mode=="tubes":
		if not berthing:berthing=preload("res://feed_test.gd").new()
		berthing.tick(self)
		return
	if mode=="pump":
		if not berthing:berthing=preload("res://breaker_test.gd").new()
		berthing.tick(self)
		return
	if mode=="wrist":
		if not berthing:berthing=preload("res://wrist_test.gd").new()
		berthing.tick(self)
		return
	if mode=="sights":
		if not berthing:berthing=preload("res://sight_test.gd").new()
		berthing.tick(self)
		return
	if mode=="casement":
		if frame==2:done(preload("res://casement_test.gd").new().verify(self),"estate bullet geometry")
		return
	if mode=="startup":
		preload("res://launch_test.gd").new().verify(self)
		return
	if mode=="sky":
		done(game.world.skylight.verify(),"street irradiance, interior, road and door probes")
		return
	if mode=="court_survey":
		done(preload("res://court_survey.gd").new().survey(game.world),"export street triangle survey")
		return
	if mode=="sun_bake":
		done(game.world.shadowbook.survey(),"export static casters")
		return
	if mode=="shadow":
		done(game.world.shadowbook.verify(),"static layout, indices, surface materials, visual and depth layers")
		return
	if mode=="coatings":
		var unit=game.world.gear.pigments
		var count:int=unit.Cabinets.STOCK.size()
		print("CHECKED ",unit.validated.size(),"/",count," mismatches ",unit.failures)
		done(unit.failures.is_empty() and unit.validated.size()==count and count>180 and unit.after<unit.total*.51,
			"LOD ranges, vertices, material indices and triangle winding")
		return
	if mode=="paint_bake":
		done(game.world.gear.pigments.bake(),"offline material groups")
		return
	if mode=="swallow":
		test_ferry()
		return
	if mode=="redflight":
		test_red_signal()
		return
	if mode=="pull":
		test_pull()
		return
	if mode=="booking":
		test_booking()
		return
	if mode=="terminal":
		test_terminal()
		return
	if mode=="quay":
		test_quay()
		return
	if mode=="pontoon":
		test_pontoon()
		return
	if mode=="floodchart":
		test_floodchart()
		return
	if mode=="bell_buoy":
		test_bell_buoy()
		return
	if mode=="shallows":
		test_shallows()
		return
	if mode=="harbor":
		test_harbor()
		return
	if mode=="bridge":
		test_bridge()
		return
	if mode=="river":
		test_river()
		return
	if mode=="lights":
		test_lights()
		return
	if mode=="heat":
		test_heat()
		return
	if mode=="canopy_run":
		test_canopy_run()
		return
	if mode=="blades":
		var garden=game.world.grove
		done(garden.adaptive and garden.leaf_sets.verify(garden.centres.size()),"crown LOD, preserved positions, petioles and count")
		return
	if mode=="twigs":
		var park=game.world.grove
		done(park.slim and park.branchlets.verify(park.centres.size()),"fine twigs, radii, joint axes, berry meshes and high detail fallback")
		return
	if mode=="grove":
		test_grove()
		return
	if mode=="meadow":
		test_meadow()
		return
	if mode=="puddles":
		test_puddles()
		return
	if mode=="ticket":
		test_ticket()
		return
	if mode=="trolley":
		test_trolley()
		return
	if mode=="wreck":
		test_wreck()
		return
	if mode=="foyer":
		test_foyer()
		return
	if mode=="openings":
		test_openings()
		return
	if mode=="reach":
		test_reach()
		return
	if mode=="gangway":
		test_gangway()
		return
	if mode=="zones":
		test_zones()
		return
	if mode=="views":
		inspect()
		return
	if mode=="smoke":
		if frame==75: picture("start")
		if frame==90: done(true,"boot")
		return
	if mode=="operator":
		if not berthing:berthing=preload("res://operator_test.gd").new()
		if berthing.tick(self):return
	if mode=="controls" or restarted:
		if mode=="encore" and frame==1:
			var prev:int=Engine.get_meta("zaton_old_id")
			var fresh:bool=game.get_instance_id()!=prev and game.mode==game.PLAY and game.stage==game.FIND
			fresh=fresh and not game.boarding.active and not game.boarding.ready and not game.busy
			fresh=fresh and game.elapsed==.0 and game.wave==0 and game.kills==0 and game.enemies.is_empty()
			fresh=fresh and p.weapon==0 and p.reserve==[40,25,108] and p.total_shots==0 and not p.arms.fare.taken
			if not fresh:
				done(false,"residual state from previous crossing")
				return
			print("ENCORE clean start ",game.get_instance_id()," after ",prev)
		controls()
		return
	if game.mode==game.DEATH:
		if game.state_t>.9:
			picture("death")
			if mode=="death":
				Engine.set_meta("zaton_qa_restart",true)
				tap(KEY_R)
			else: done(false,"died")
		return
	if game.mode==game.END:
		if game.state_t>.58: picture("end")
		if mode=="encore":
			if not tried_early:
				tap(KEY_R)
				if game.restarting:done(false,"accidental replay")
				tried_early=true
			if game.state_t>1.217:
				if not game.boarding.taken or game.kills<1 or index!=ROUTE.size():
					done(false,"premature end screen")
					return
				Engine.set_meta("zaton_old_id",game.get_instance_id())
				Engine.set_meta("zaton_qa_restart",true)
				var replay:=KEY_R
				if trace_preset=="enter":replay=KEY_ENTER
				if trace_preset=="space":replay=KEY_SPACE
				tap(replay)
				tap(KEY_R)
				if not game.restarting:done(false,"replay ignored")
		elif game.state_t>1.0:done(true,"level complete")
		return
	if mode=="assault" and game.stage>=game.POWER:
		test_assault()
		return
	if mode=="steam" and p.position.x>12.73 and index==4:
		test_steam()
		return
	if mode=="windows" and p.position.z< -4.803 and index==2:
		test_window()
		return
	if mode=="documents" and p.position.z< -5.9 and index==2:
		test_document()
		return
	if frame==36: picture("tracks")
	if frame<66: return
	if game.stage==game.POWER:
		key(KEY_W,false)
		face(Vector3(18,2.14,-28))
		if game.stage_t>1.07: picture("first")
		if game.stage_t>2.91: picture("closer")
		if game.stage_t>4.42: picture("charge")
		return
	if game.stage==game.RESCUE:
		key(KEY_W,false)
		if game.stage_t>1.92: picture("signal")
		if game.stage_t>9.6: picture("ferry")
		if game.stage_t>15.27:picture("turning")
		if game.stage_t>20.92:picture("moored")
		if game.stage_t>21.463 and p.arms.answer.offered:tap(KEY_E)
		if p.arms.answer.active and p.arms.answer.elapsed>.931:picture("reply")
		if game.stage_t>22.66:picture("wave")
		if game.stage_t>24.71:picture("window")
		if game.stage_t>27.61:picture("passage")
		if game.stage_t>29.89:picture("landing")
		var last=game.boarding
		if last.active:
			if last.elapsed-last.clasp>-.077:picture("take")
			if last.elapsed-last.clasp>1.376:picture("close")
		elif last.ready and game.stage_t>30.613:
			face(Vector3(30.128,9.313,-145.412))
			key(KEY_W,true)
			if last.near:
				key(KEY_W,false)
				tap(KEY_E)
		return
	var prey
	var best:=64.0
	for c in game.enemies:
		if c.state==c.DEAD or (c.entrance and c.entrance.concealed) or (c.den and c.den.underneath()):continue
		var distance:float=c.global_position.distance_to(p.global_position)
		if distance<best:
			prey=c
			best=distance
	if prey and mode!="operator":
		key(KEY_W,false)
		face(prey.to_global(Vector3(0,1.39,-.21) if prey.kind==0 else Vector3(0,.64,-.23)))
		if best<9: picture("fight"+str(game.kills))
		if mode=="death": return
		var slot:int=[0,1,2,2,1,0][mini(5,game.kills)]
		if p.weapon!=slot: tap(KEY_1+slot)
		if p.ammo[p.weapon]==0: tap(KEY_R)
		elif best<(7 if slot==1 else 18) and p.equip_time<=0 and p.shot_time<=0 and p.reload_time<=0:
			mouse(true)
			mouse(false)
		return
	if index==6 and game.stage==game.FIND:
		key(KEY_W,false)
		face(Vector3(18.34,2.15,-19))
		if not ftab:
			progress_t=frame
			ftab=true
		if frame-progress_t>35: picture("switch")
		if frame-progress_t>55: tap(KEY_E)
		return
	if mode=="stairs" and index>=8:
		test_steps()
		return
	if index==ROUTE.size():
		key(KEY_W,false)
		face(game.world.SIGNAL)
		tap(KEY_E)
		return
	var pos:Vector3=ROUTE[index]
	var diff:Vector3=pos-p.position
	if Vector2(diff.x,diff.z).length()<.288:
		index+=1
		key(KEY_W,false)
		return
	key(KEY_W,true)
	face(p.cam.global_position+Vector3(diff.x,0,diff.z))
	if index==1 and p.position.x>.84: picture("platform")
	if index==2 and p.position.z<-2.55: picture("carriage")
	if index==2 and p.position.z<-5.88: picture("dim")
	if index==3: picture("leave_car")
	if index==4: picture("alcove")
	if index==7 and p.position.z<-22: picture("gallery")
	if index==9: picture("stairs")
	if index==12 and p.position.z<-41: picture("yard")
	if index==16 and p.position.z<-83: picture("second_yard")
	if index==18 and p.position.z<-127: picture("bridge")

func controls():
	if frame==3 and (p.hp!=100 or p.ammo!=[10,5,27] or p.position.z<9.0):
		done(false,"initial state")
		return
	if frame==11: key(KEY_W,true)
	if frame==15: key(KEY_A,true)
	if frame==19: key(KEY_A,false)
	if frame==21: key(KEY_D,true)
	if frame==25: key(KEY_D,false)
	if frame==33:
		key(KEY_W,false)
		if p.position.z>=9.3: done(false,"movement")
		tap(KEY_F)
		if not p.torch.visible: done(false,"light")
	if frame==46:
		tap(KEY_ESCAPE)
		if game.mode!=game.PAUSE: done(false,"pause")
	if frame==58:
		picture("pause")
		key(KEY_W,true)
		key(KEY_A,true)
		mouse(true)
	if frame==60:key(KEY_A,false)
	if frame==62:
		tap(KEY_ESCAPE)
		if game.mode!=game.PLAY: done(false,"resume")
		if not p.keys.get(KEY_W,false) or p.keys.get(KEY_A,false) or p.primary or p.press:
			done(false,"release or resume held movement, no menu clicks")
		key(KEY_W,false)
		mouse(false)
		tap(KEY_F)
	if frame<74: return
	for i in 3:
		var step:=frame-74-205*i
		if step==0: tap(KEY_1+i)
		if step==27: picture("weapon"+str(i))
		if step==34: mouse(true)
		if step==35: mouse(false)
		if step==36: picture("shot"+str(i))
		if step==53: picture("cycle"+str(i))
		if step==59:
			var n:=3 if i==2 else 1
			if p.ammo[i]!=p.CAPACITY[i]-n: done(false,"fire "+str(i))
			tap(KEY_R)
		if step==95: picture("reload"+str(i))
		if step==117: picture("mag"+str(i))
		if step==139: picture("close"+str(i))
		if step==181:
			var e:=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_RIGHT
			e.pressed=true
			game._input(e)
		if step==196: picture("aim"+str(i))
		if step==200:
			var e:=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_RIGHT
			e.pressed=false
			game._input(e)
		if step==198 and p.ammo[i]!=p.CAPACITY[i]:
			done(false,"reload "+str(i))
	if frame==688: done(true,"controls, shooting, reload"+(", restart" if restarted else ""))

# Static views for repeatable rendering comparisons. Available only via the QA command line.
var views:=[]
var interval:=34
var view_index:=-1
var view_started:=0
var ship_tripod:=Vector3.ZERO
var photo:=""
var hide_info:=false
var sample_count:=0
var scene_max:=0
var subject

func init_views():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--views="): views=Array(a.trim_prefix("--views=").split(","))
		if a.begins_with("--interval="): interval=maxi(8,int(a.trim_prefix("--interval=")))
		if a=="--clean": hide_info=true
	if views.is_empty():
		views=["start","station","ramp","entry","switch","one","three","five","gallery","ascent","yard","middle","arch","reveal","dock","sunset","ferry"]
	if hide_info: game.hud.visible=false
	game.busy=false
	game.objective_t=0
	game.elapsed=12.7

func inspect():
	if frame==1: init_views()
	if ship_tripod!=Vector3.ZERO:
		p.position=ship_tripod
		p.velocity=Vector3.ZERO
	if frame==1 or frame-view_started==interval:
		view_index+=1
		if view_index>=views.size():
			done(true,"views")
			return
		view_started=frame
		ship_tripod=Vector3.ZERO
		sample_key=views[view_index]
		photo=sample_key.get_slice("~",0)
		if "~" in sample_key and profiler:
			if not probe:
				probe=preload("res://render_probe.gd").new()
				probe.prepare(game)
				if OS.get_cmdline_user_args().has("--tally"):probe.tally()
			probe.apply(sample_key.get_slice("~",1))
		if subject:
			subject.queue_free()
			subject=null
		p.cam.position.y=0.
		p.cam.position.z=0.
		p.torch.visible=false
		p.arms.visible=true
		var at:=Vector3(0,0,10)
		var focus:=Vector3(0,1.3,-9.6)
		var held:=0
		var lights:=0
		var monster:=-1
		var location:=Vector3.ZERO
		for e in game.enemies: e.queue_free()
		game.enemies=[]
		game.first=null
		game.stage=game.FIND
		game.stage_t=.1
		game.world.flare.visible=false
		game.world.ferry.position=game.world.FERRY_INITIAL
		game.world.ferry.rotation=Vector3(.0,.113,.0)
		game.world.lever.rotation.x=game.world.relay.START
		game.world.relay.set_power(false)
		game.world.relay.update_meters(0.)
		game.world.gallery.reset_lamps()
		game.world.gallery.manual=photo in ["one","three","five"]
		game.world.gate.position.y=.72
		game.world.exit_light.light_energy=0.
		game.world.exit_sign.shaded=true
		match photo:
			"swallow","forefoot","greenport","behindship","tire","painted","muster","aloft","wheelhouse","islet","lightship","sidepass":
				var boat:Node3D=game.world.ferry
				boat.position=Vector3(33.418,7.06,-164.63)
				boat.rotation.y=.973
				var deck:={
					"swallow":[Vector3(-10.84,1.68,10.28),Vector3(.0,2.16,.52)],
					"forefoot":[Vector3(-5.652,1.654,10.116),Vector3(-.337,1.69,6.449)],
					"greenport":[Vector3(10.773,2.49,8.62),Vector3(.0,2.37,.316)],
					"behindship":[Vector3(-6.526,2.43,-13.492),Vector3(.0,2.321,-3.821)],
					"tire":[Vector3(-4.946,1.69,-1.873),Vector3(-2.828,.72,-.74)],
					"painted":[Vector3(-3.92,1.51,7.773),Vector3(-1.892,1.464,6.798)],
					"muster":[Vector3(-1.292,3.126,6.576),Vector3(.022,3.71,1.66)],
					"aloft":[Vector3(-6.711,8.819,10.776),Vector3(.0,4.217,1.445)],
					"wheelhouse":[Vector3(-3.736,5.46,6.137),Vector3(-.137,4.86,3.)],
					"islet":[Vector3(.0,1.442,18.779),Vector3(.0,2.821,2.414)],
					"lightship":[Vector3(-12.661,1.732,-.56),Vector3(-.2,2.581,-.3)],
					"sidepass":[Vector3(-6.27,1.981,-5.18),Vector3(-1.795,2.168,-4.562)]}
				var eye:Vector3=boat.to_global(deck[photo][0])
				at=eye-Vector3.UP*1.63
				ship_tripod=at
				focus=boat.to_global(deck[photo][1])
				p.arms.visible=false
			"surfacewater":
				at=Vector3(-.323,0,9.174)
				focus=Vector3(-1.269,.043,4.972)
			"ceramic","ceramic_lit":
				at=Vector3(-1.593,.0,2.978)
				focus=Vector3(-3.29,1.576,2.33)
				p.torch.visible=photo=="ceramic_lit"
			"lamp_close":
				at=Vector3(-1.338,0,6.852)
				focus=Vector3(-2.51,2.369,6.44)
			"mural":
				at=Vector3(.34,.0,6.176)
				focus=Vector3(-3.32,1.838,2.496)
			"wetlamp":
				at=Vector3(-.066,0,10.451)
				focus=Vector3(-2.633,.931,4.665)
			"waterfall":
				at=Vector3(.326,0,1.673)
				focus=Vector3(-.859,.34,-3.374)
			"breach":
				at=Vector3(.633,.0,1.741)
				focus=Vector3(.365,6.14,-3.375)
			"tower":
				at=Vector3(0,0,10.)
				focus=Vector3(.429,5.864,-4.087)
				p.arms.visible=false
			"station":
				at=Vector3(-.2,.0,3.8)
				focus=Vector3(.0,2.52,-9)
				held=1
			"ramp":
				at=Vector3(-1,0,.343)
				focus=Vector3(5,2.12,-2.14)
				held=2
			"entry":
				at=Vector3(3.23,.72,-1.998)
				focus=Vector3(8.13,2.24,-1.93)
			"car","cabin","exitcar","nose","carseat","carriage","returncar","manifest","bag","medkit","throw":
				at=Vector3(7.44,.731,{"car":-1.926,"cabin":-4.566,"exitcar":-9.76,"nose":-8.5,"carriage":-4.245,"carseat":-5.7,"manifest":-6.1,"bag":-5.015,"medkit":-4.936,"throw":-5.233,"returncar":-9.658}[photo])
				focus=Vector3(7.56,2.016,-11.046)
				if photo=="exitcar":focus=Vector3(13.45,2.217,-9.828)
				if photo=="carseat":focus=Vector3(8.689,1.884,-6.777)
				if photo=="returncar":focus=Vector3(7.46,2.31,-.77)
				if photo in ["manifest","bag","medkit","throw"]:
					p.arms.visible=false
					at.x=7.923 if photo!="throw" else 7.281
					focus={"manifest":Vector3(8.336,1.226,-6.306),"bag":Vector3(8.39,1.277,-5.631),"medkit":Vector3(8.691,2.307,-5.79),"throw":Vector3(6.671,1.291,-6.264)}[photo]
				if photo=="carriage":
					p.cam.position.y=-.217
					p.arms.visible=false
			"seal","notice","northwall","passage","panelwall","fancoil","tee","reverse","pressure":
				at=Vector3(10.54,.72,-9.843)
				focus=Vector3(20.3,1.97,-9.86)
				match photo:
					"seal":
						at.x=8.74
						focus=Vector3(11.45,2.003,-9.711)
					"passage":
						at.x=11.673
						focus=Vector3(17.01,2.194,-10.65)
					"notice","northwall":
						at.x=11.71
						at.z=-10.955 if photo=="notice" else -9.839
						focus=Vector3(11.893,2.132,-11.765)
						p.arms.visible=false
					"panelwall":
						at.x=17.65
						focus=Vector3(21.3,2.549,-9.86)
					"fancoil":
						at=Vector3(18.47,.72,-12.201)
						focus=Vector3(17.911,3.012,-7.11)
					"tee":
						at.x=15.62
						focus=Vector3(18.644,2.241,-13.492)
					"reverse":
						at.x=16.803
						focus=Vector3(7.5,2.188,-9.873)
					"pressure":
						at.x=11.32
						focus=Vector3(10.43,2.114,-8.916)
			"cross":
				at=Vector3(9.91,.72,-9.65)
				focus=Vector3(18,2.42,-11.2)
			"switch","one","three","five":
				at=Vector3(18,.72,-11.53)
				focus=Vector3(18.5,2.22,-30)
				lights={"switch":0,"one":1,"three":3,"five":5}[photo]
				if lights>0:
					monster=0
					location=Vector3(18,.72,game.world.LAMP_Z[lights-1])
					game.world.lever.rotation.x=game.world.relay.END
					game.world.relay.set_power(true)
					game.world.relay.update_meters(float(lights))
			"board","lever","pull":
				at=Vector3(18.25,.72,-11.863) if photo!="lever" else Vector3(18.981,.72,-12.688)
				focus=game.world.LEVER+Vector3.UP*.112
				if photo=="pull":
					game.world.lever.rotation.x=game.world.relay.END
					game.world.relay.set_power(true)
					game.world.relay.update_meters(2.)
			"gallery":
				at=Vector3(18,.72,-20.3)
				focus=Vector3(18,2.22,-40)
				lights=5
				held=1
			"gate","landing","ascent","firststeps","halfstairs","sunwell","breech","archway","top","outside","downstairs","lowsteps","closeleaf":
				var x:float={"gate":18.018,"landing":21.163,"ascent":23.03,"firststeps":25.83,"halfstairs":29.362,"sunwell":31.942,"breech":33.589,"archway":35.393,"top":37.528,"outside":43.42,"downstairs":37.034,"lowsteps":25.934,"closeleaf":34.071}[photo]
				at=Vector3(x,game.world.ascent.grade(x)+.086,-39.02)
				game.world.gate.position.y=4.18
				game.world.exit_light.light_energy=3.82
				game.world.exit_sign.shaded=false
				lights=5
				focus=Vector3(39.368,9.248,-39.)
				if photo=="gate":
					focus=Vector3(21.689,2.964,-39.05)
				if photo=="outside":
					focus=Vector3(37.87,9.482,-39.06)
				if photo=="sunwell":
					focus=Vector3(33.18,8.118,-37)
				if photo=="downstairs":
					focus=Vector3(23.13,2.318,-39.)
				if photo=="lowsteps":focus=Vector3(28.,2.466,-39.51)
				if photo=="closeleaf":
					p.arms.visible=false
					at.z=-39.985
					focus=Vector3(34.918,6.21,-40.494)
					p.cam.position.y=-.733
			"willow","canopy","wicket","pavement":
				at=Vector3(39.1,7.77,-39.342)
				focus=Vector3(42.16,9.662,-35.316)
				if photo=="canopy":focus=Vector3(41.486,14.492,-39.376)
				if photo=="wicket":
					at=Vector3(42.97,7.724,-44.274)
					focus=Vector3(42.82,11.048,-36.912)
				if photo=="pavement":
					at=Vector3(42.481,7.742,-36.869)
					focus=Vector3(41.838,7.893,-35.888)
			"fence","flowerbed","scrollwork":
				at=Vector3(43.321,7.743,-39.09)
				focus=Vector3(47.61,8.794,-39.399)
				if photo=="flowerbed":
					at=Vector3(44.881,7.764,-39.367)
					focus=Vector3(41.991,8.133,-35.664)
				if photo=="scrollwork":
					at=Vector3(45.868,7.748,-40.323)
					focus=Vector3(47.107,8.652,-40.323)
					p.arms.visible=false
			"block","porch","quarters","glaze","quarterdeck","rowhouse","gables","shutter":
				at=Vector3(44.73,7.72,-43.719)
				focus=Vector3(38.1,14.48,-55.)
				if photo=="porch":
					at=Vector3(43.759,7.72,-56.635)
					focus=Vector3(38.1,10.714,-51.61)
				if photo=="quarters":
					at=Vector3(44.637,7.72,-52.464)
					focus=Vector3(38.1,13.817,-50.68)
				if photo=="glaze":
					at=Vector3(40.21,7.72,-48.623)
					focus=Vector3(38.1,9.328,-48.566)
				if photo=="quarterdeck":
					at=Vector3(29.813,7.72,-83.616)
					focus=Vector3(15.8,14.946,-100.)
				if photo=="rowhouse":
					at=Vector3(49.261,7.72,-67.282)
					focus=Vector3(61.91,18.614,-55.191)
				if photo=="gables":
					at=Vector3(45.16,7.72,-41.622)
					focus=Vector3(36.896,14.627,-45.031)
				if photo=="shutter":
					at=Vector3(39.19,7.72,-45.742)
					focus=Vector3(37.671,9.27,-45.216)
			"entry17","threshold","notices","mail","return17","lower17","address","doorway":
				at=Vector3(43.16,7.72,-49.678)
				focus=Vector3(38.1,10.229,-51.759)
				if photo=="threshold":
					at=Vector3(40.134,8.018,-51.52)
					focus=Vector3(37.919,9.808,-51.569)
				if photo=="notices":
					at=Vector3(39.327,8.3,-52.667)
					focus=Vector3(38.1,9.419,-52.874)
					p.arms.visible=false
				if photo=="mail":
					at=Vector3(37.116,8.3,-51.54)
					focus=Vector3(35.44,9.504,-51.471)
					p.arms.visible=false
				if photo=="return17":
					at=Vector3(36.053,8.3,-51.59)
					focus=Vector3(44.511,9.53,-51.41)
				if photo=="doorway":
					at=Vector3(38.779,8.3,-51.525)
					focus=Vector3(35.339,9.634,-51.474)
				if photo=="lower17":
					at=Vector3(40.858,7.72,-51.58)
					focus=Vector3(38.333,8.487,-51.477)
				if photo=="address":
					at=Vector3(42.844,7.72,-54.281)
					focus=Vector3(37.806,11.424,-51.66)
			"wound","peeling","underflat","farflat":
				at=Vector3(45.135,7.72,-40.87)
				focus=Vector3(36.682,18.954,-45.356)
				if photo=="peeling":
					at=Vector3(42.08,7.72,-44.668)
					focus=Vector3(37.281,15.389,-45.232)
					p.arms.visible=false
				if photo=="underflat":
					at=Vector3(41.429,7.72,-42.374)
					focus=Vector3(36.867,19.247,-45.59)
				if photo=="farflat":
					at=Vector3(42.451,7.72,-72.182)
					focus=Vector3(27.341,17.526,-73.252)
			"sedan","saloon","spokes","driver","underhood","wheel","boot","fascia","passenger","roof","sideview","roadside","farcar":
				var car_body:Node3D=game.world.wrecks.hero
				if photo=="farcar":car_body=game.world.wrecks.fleet[0]
				var pos1:=Vector3(-2.581,.014,-3.681)
				var aim:=Vector3(.0,.708,-.413)
				match photo:
					"saloon":
						pos1=Vector3(-1.081,.04,-.216)
						aim=Vector3(.327,.782,-.647)
					"spokes":
						pos1=Vector3(-1.528,.04,-.136)
						aim=Vector3(-.382,.804,-.518)
					"driver":
						pos1=Vector3(-2.626,.04,.327)
						aim=Vector3(-.746,.994,-.471)
					"underhood":
						pos1=Vector3(.23,.04,-2.636)
						aim=Vector3(.0,.655,-1.621)
					"wheel":
						pos1=Vector3(-1.549,.034,-1.612)
						aim=Vector3(-.737,.47,-1.357)
					"boot":
						pos1=Vector3(2.542,.014,3.664)
						aim=Vector3(.0,.693,.633)
					"fascia","farcar":
						pos1=Vector3(-.242,.014,-3.913)
						aim=Vector3(.0,.624,-1.774)
					"passenger":
						pos1=Vector3(2.616,.014,-2.94)
						aim=Vector3(.0,.764,-.398)
					"roof":
						pos1=Vector3(-1.859,.014,.006)
						aim=Vector3(.05,1.161,.404)
					"sideview":
						pos1=Vector3(-3.913,.014,-.142)
						aim=Vector3(.0,.671,.0)
					"roadside":
						pos1=Vector3(-2.981,.014,-5.671)
						aim=Vector3(-.371,.829,-.954)
						held=1
				at=car_body.to_global(pos1)
				focus=car_body.to_global(aim)
				p.arms.visible=photo=="roadside"
			"trolley","lineside","frontbus","flattyre","backbus","foldbus","busseat","brakeman","busrear","schedule","parkedbus":
				var bus:Node3D=game.world.transit.fleet[1 if photo=="parkedbus" else 0]
				var samples:={
					"trolley":[Vector3(4.543,.0,-8.738),Vector3(.0,1.581,-3.158)],
					"lineside":[Vector3(4.417,.0,-6.514),Vector3(1.848,1.541,2.973)],
					"frontbus":[Vector3(.758,.0,-8.212),Vector3(.0,1.544,-5.612)],
					"flattyre":[Vector3(2.517,.0,-4.098),Vector3(1.247,.671,-2.889)],
					"backbus":[Vector3(-.051,.0,8.4),Vector3(.0,1.706,4.173)],
					"foldbus":[Vector3(3.043,.0,.72),Vector3(.0,1.556,.191)],
					"busseat":[Vector3(.0,.866,3.257),Vector3(.111,1.991,-.731)],
					"busrear":[Vector3(.0,.866,-3.267),Vector3(.0,2.043,1.327)],
					"brakeman":[Vector3(.081,.866,-3.448),Vector3(-.351,1.672,-5.036)],
					"schedule":[Vector3(.0,.866,-3.147),Vector3(-.399,1.776,-3.96)],
					"parkedbus":[Vector3(3.463,.0,-9.434),Vector3(.0,1.588,-3.46)]}
				at=bus.to_global(samples[photo][0])
				focus=bus.to_global(samples[photo][1])
				p.arms.visible=photo=="lineside" or photo=="busseat"
			"sludge","trackmark","poolside","basins","wetside","lowloop","wetjunction","wetcourt","bend","lastlane":
				var cuts:={
					"sludge":[Vector3(43.145,7.743,-39.512),Vector3(44.357,8.231,-45.663)],
					"trackmark":[Vector3(43.077,7.733,-49.217),Vector3(44.93,7.689,-55.316)],
					"poolside":[Vector3(43.419,7.769,-51.617),Vector3(44.903,8.392,-58.527)],
					"basins":[Vector3(44.22,7.73,-54.443),Vector3(45.114,7.77,-56.36)],
					"wetside":[Vector3(44.044,7.746,-61.871),Vector3(44.499,8.649,-69.957)],
					"lowloop":[Vector3(43.601,7.738,-74.176),Vector3(37.71,7.863,-79.813)],
					"wetjunction":[Vector3(38.843,7.788,-79.113),Vector3(31.52,8.734,-83.883)],
					"wetcourt":[Vector3(29.963,7.765,-86.725),Vector3(30.65,8.547,-94.948)],
					"bend":[Vector3(30.726,7.791,-97.932),Vector3(31.367,7.799,-105.352)],
					"lastlane":[Vector3(30.812,7.771,-108.214),Vector3(30.346,8.311,-115.698)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["poolside","wetcourt","lastlane"]
				held=1 if photo=="wetcourt" else 2
			"hedge","sickle","slope","field","seeds","pasture","tufts","kerb":
				var cuts:={
					"hedge":[Vector3(40.803,7.838,-42.231),Vector3(39.526,7.938,-44.537)],
					"sickle":[Vector3(41.831,7.72,-58.627),Vector3(40.872,8.05,-61.352)],
					"slope":[Vector3(45.236,7.751,-47.47),Vector3(48.263,8.169,-46.61)],
					"field":[Vector3(23.433,7.797,-77.927),Vector3(24.11,7.927,-82.063)],
					"seeds":[Vector3(21.693,7.76,-79.464),Vector3(21.452,7.85,-80.269)],
					"pasture":[Vector3(38.76,7.761,-103.716),Vector3(38.666,7.87,-108.57)],
					"tufts":[Vector3(40.71,7.749,-78.724),Vector3(40.207,7.884,-75.864)],
					"kerb":[Vector3(34.802,7.746,-99.126),Vector3(35.391,8.03,-102.212)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["field","sickle"]
			"bark","silver","orchard","amber","hiprose","deadwood","alley","rows","fruit","catkin":
				var cuts:={
					"bark":[Vector3(41.717,7.777,-43.221),Vector3(40.981,9.731,-43.617)],
					"silver":[Vector3(44.116,7.781,-41.366),Vector3(41.081,12.919,-43.617)],
					"orchard":[Vector3(54.218,7.811,-45.974),Vector3(54.327,12.96,-37.323)],
					"amber":[Vector3(39.676,7.764,-81.19),Vector3(35.496,11.316,-86.34)],
					"hiprose":[Vector3(39.153,7.722,-79.174),Vector3(38.635,9.31,-74.172)],
					"deadwood":[Vector3(29.138,7.724,-82.317),Vector3(26.173,11.386,-83.328)],
					"alley":[Vector3(30.397,7.777,-87.194),Vector3(30.38,12.98,-107.38)],
					"rows":[Vector3(26.124,7.784,-80.11),Vector3(23.686,10.994,-103.347)],
					"fruit":[Vector3(34.85,7.777,-106.582),Vector3(36.836,11.136,-109.638)],
					"catkin":[Vector3(28.021,7.771,-94.457),Vector3(26.224,15.845,-94.331)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["amber","alley"]
			"wayfront","waytop","wayleft","wayrear","wayclose","waystop","signpost":
				var cuts:={
					"wayfront":[Vector3(43.916,7.764,-39.941),Vector3(44.582,10.421,-47.83)],
					"waytop":[Vector3(45.516,7.756,-44.031),Vector3(44.84,11.971,-47.73)],
					"wayleft":[Vector3(43.716,7.784,-71.683),Vector3(40.76,9.743,-82.714)],
					"wayrear":[Vector3(36.188,7.737,-87.032),Vector3(38.633,9.372,-83.634)],
					"wayclose":[Vector3(41.153,7.746,-80.135),Vector3(38.381,9.712,-83.634)],
					"waystop":[Vector3(44.125,7.764,-48.638),Vector3(46.22,10.32,-51.535)],
					"signpost":[Vector3(44.611,7.711,-66.084),Vector3(42.033,9.422,-77.91)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["wayleft","wayfront","signpost"]
			"fixed","pipefar","pipefoot","westwall","elbow","returnrail","farpipe","railroost","bridle","bracket":
				var cuts:={
					"fixed":[Vector3(43.795,7.764,-44.031),Vector3(41.152,11.459,-48.12)],
					"pipefar":[Vector3(48.722,7.766,-46.443),Vector3(50.371,11.116,-48.131)],
					"pipefoot":[Vector3(42.093,7.79,-46.443),Vector3(40.872,9.103,-47.351)],
					"westwall":[Vector3(41.478,7.807,-50.077),Vector3(39.673,11.511,-48.263)],
					"elbow":[Vector3(51.241,7.855,-51.961),Vector3(53.991,10.36,-48.272)],
					"returnrail":[Vector3(57.371,7.81,-49.971),Vector3(54.711,10.391,-56.034)],
					"farpipe":[Vector3(43.531,7.896,-60.768),Vector3(44.603,11.833,-65.778)],
					"railroost":[Vector3(44.013,7.738,-69.84),Vector3(47.418,11.76,-65.512)],
					"bridle":[Vector3(47.115,7.727,-45.838),Vector3(46.137,12.749,-47.432)],
					"bracket":[Vector3(42.736,7.752,-47.362),Vector3(40.936,12.403,-47.931)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["fixed","farpipe","returnrail"]
			"column","crown","lines","lattice","fusebox","transitwire","boul","mainlight","swan","duskway","broken":
				var cuts:={
					"column":[Vector3(43.801,7.764,-40.821),Vector3(42.721,11.185,-45.11)],
					"crown":[Vector3(43.156,7.764,-42.638),Vector3(43.924,13.787,-45.145)],
					"lines":[Vector3(45.429,7.756,-39.812),Vector3(46.202,12.702,-51.727)],
					"lattice":[Vector3(46.176,7.751,-49.498),Vector3(47.717,12.473,-47.843)],
					"fusebox":[Vector3(41.721,7.784,-44.448),Vector3(41.344,9.192,-44.915)],
					"transitwire":[Vector3(46.079,7.719,-51.191),Vector3(46.886,11.943,-57.2)],
					"boul":[Vector3(44.277,7.722,-71.674),Vector3(36.795,11.32,-84.236)],
					"mainlight":[Vector3(44.523,7.726,-56.371),Vector3(43.041,12.093,-60.017)],
					"swan":[Vector3(30.42,7.719,-84.216),Vector3(27.792,11.477,-90.313)],
					"duskway":[Vector3(31.479,7.721,-101.622),Vector3(30.787,10.497,-116.176)],
					"broken":[Vector3(35.69,7.739,-93.51),Vector3(38.462,11.683,-95.57)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["column","boul","duskway"]
			"yard":
				at=Vector3(44,7.72,-41.3)
				focus=Vector3(44.2,9.74,-58)
				held=2
			"middle":
				at=Vector3(31,7.72,-82)
				focus=Vector3(30,10.05,-101)
				held=1
			"current","abyss","lighttrail","lowwater","wash","confluence":
				var cuts:={
					"current":[Vector3(30.612,7.777,-143.71),Vector3(30.61,7.22,-151.82)],
					"abyss":[Vector3(30.6,7.777,-143.972),Vector3(31.3,7.14,-145.39)],
					"lighttrail":[Vector3(30.431,7.77,-143.38),Vector3(35.81,7.19,-156.279)],
					"lowwater":[Vector3(30.712,7.754,-143.946),Vector3(31.861,7.94,-164.6)],
					"wash":[Vector3(28.153,7.778,-140.6),Vector3(19.84,7.09,-141.77)],
					"confluence":[Vector3(31.719,7.777,-143.477),Vector3(54.76,8.118,-172.619)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["current"]
				if photo=="lowwater":
					p.cam.position.y=-1.935
					p.cam.position.z=-1.82
			"ticketroom","dispatch","till","wetbench","bagtag","crackedseat","innerclock","port_schedule","basinmap","totheriver","port_shutter","counterseat":
				var cuts:={
					"ticketroom":[Vector3(30.727,7.877,-120.537),Vector3(30.73,9.54,-130.43)],
					"dispatch":[Vector3(31.203,7.814,-124.313),Vector3(28.294,9.279,-125.386)],
					"till":[Vector3(29.536,7.814,-125.643),Vector3(28.43,9.27,-125.408)],
					"wetbench":[Vector3(30.702,7.823,-121.257),Vector3(28.522,8.52,-122.178)],
					"bagtag":[Vector3(29.828,7.153,-121.934),Vector3(29.073,8.065,-122.111)],
					"crackedseat":[Vector3(30.44,7.911,-126.91),Vector3(32.78,8.42,-128.54)],
					"innerclock":[Vector3(29.847,7.849,-124.309),Vector3(28.231,10.578,-124.193)],
					"port_schedule":[Vector3(29.718,7.888,-122.806),Vector3(28.102,9.55,-122.845)],
					"basinmap":[Vector3(31.336,7.817,-122.236),Vector3(33.366,9.611,-122.362)],
					"totheriver":[Vector3(30.245,7.806,-122.622),Vector3(29.956,9.585,-130.814)],
					"port_shutter":[Vector3(31.428,7.832,-126.913),Vector3(33.121,9.434,-125.336)],
					"counterseat":[Vector3(30.404,7.802,-120.919),Vector3(28.841,9.699,-124.18)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"paperbird","leftovers","direction":
				var cuts:={
					"paperbird":[Vector3(29.091,7.394,-125.951),Vector3(28.506,8.885,-125.806)],
					"leftovers":[Vector3(29.472,7.753,-125.454),Vector3(28.523,8.874,-125.413)],
					"direction":[Vector3(30.6,7.876,-121.37),Vector3(30.683,9.744,-129.115)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"busfight","approachbus","longcourt","sightline","acrossstreet","lastfight","turnback","wholeentry":
				var cuts:={
					"busfight":[Vector3(44,7.764,-43.127),Vector3(44.017,8.231,-54.739)],
					"approachbus":[Vector3(44,7.766,-40.06),Vector3(44,9.392,-54.13)],
					"longcourt":[Vector3(43.621,7.777,-63.013),Vector3(43.57,9.349,-80.164)],
					"sightline":[Vector3(31.34,7.792,-82.256),Vector3(30.609,8.919,-93.173)],
					"acrossstreet":[Vector3(43.883,7.72,-81.944),Vector3(32.15,9.373,-80.433)],
					"lastfight":[Vector3(30.817,7.721,-101.194),Vector3(30.617,8.786,-108.74)],
					"turnback":[Vector3(30.694,7.831,-108.73),Vector3(31.42,9.713,-84.653)],
					"wholeentry":[Vector3(28.864,3.933,-39.991),Vector3(38.673,9.024,-39.611)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"pylon","serigraphy","dawnarm","vintage","choke","rearpost","craddle":
				var cuts:={
					"pylon":[Vector3(30.093,7.708,-140.627),Vector3(29.24,8.573,-141.895)],
					"serigraphy":[Vector3(29.669,7.712,-141.124),Vector3(29.226,8.739,-141.9)],
					"dawnarm":[Vector3(29.196,7.71,-141.067),Vector3(29.182,8.927,-142.126)],
					"vintage":[Vector3(29.64,7.204,-140.731),Vector3(29.1,8.615,-142.12)],
					"choke":[Vector3(30.16,7.68,-142.149),Vector3(29.062,8.898,-142.17)],
					"rearpost":[Vector3(28.543,7.698,-143.62),Vector3(28.89,8.56,-142.29)],
					"craddle":[Vector3(30.35,7.718,-139.2),Vector3(29.32,8.819,-142.281)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"medicine","chip","ampoule","cabinet":
				var cuts:={
					"medicine":[Vector3(22.89,0.72,-39.628),Vector3(22.902,2.184,-40.649)],
					"chip":[Vector3(22.531,0.726,-39.993),Vector3(22.897,2.151,-40.723)],
					"ampoule":[Vector3(22.865,0.482,-40.21),Vector3(22.855,2.081,-40.682)],
					"cabinet":[Vector3(21.91,0.714,-38.751),Vector3(22.951,2.153,-40.716)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"fieldkit","stanchion","banner","westwind","seenfar":
				var cuts:={
					"fieldkit":[Vector3(40.913,7.73,-63.54),Vector3(40.923,9.283,-64.8)],
					"stanchion":[Vector3(43.92,7.77,-59.71),Vector3(41.52,10.48,-65.39)],
					"banner":[Vector3(41.62,8.74,-63.86),Vector3(41.7,10.625,-65.07)],
					"westwind":[Vector3(43.37,7.72,-63.07),Vector3(41.512,9.897,-64.9)],
					"seenfar":[Vector3(44,7.77,-51.8),Vector3(43.38,9.652,-65.3)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"curbside","riddle","pairdoors","athand","ledge","vestibule":
				var cuts:={
					"curbside":[Vector3(44,7.72,-43),Vector3(44,9.34,-57.74)],
					"riddle":[Vector3(44.61,7.73,-43),Vector3(48.05,9.52,-53.11)],
					"pairdoors":[Vector3(43.47,7.72,-52),Vector3(47.26,9.651,-58.63)],
					"athand":[Vector3(47.15,7.72,-48.982),Vector3(48.26,9.571,-53.2)],
					"ledge":[Vector3(45.24,7.72,-55.76),Vector3(47.22,9.829,-55.934)],
					"vestibule":[Vector3(48.497,8.648,-56.401),Vector3(48.35,9.62,-53.58)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"driverpanel","gangway","leapout","landwin":
				var cuts:={
					"driverpanel":[Vector3(48.581,8.648,-55.924),Vector3(48.22,9.189,-53.128)],
					"gangway":[Vector3(48.211,8.64,-59.518),Vector3(48.128,9.286,-53.578)],
					"leapout":[Vector3(45.541,7.77,-47.6),Vector3(48.121,9.618,-53.3)],
					"landwin":[Vector3(43.803,7.72,-43.1),Vector3(46.193,9.54,-51.399)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"crook","newtiles","terrazzo","goinghome","barrels","chandelier","lightsout","onway","rearentry","exitlight","archreturn","openingwater","goldenquay","office","lowwing","scupper","crowning","mezzanine","avenue01","dialclose","name","ticketfront","portal","approachterm","recessed","newgate","grouted","faience","goldbeam","canopy01","molegate","meridian","embankment","portico","chemin","paving","screens","slip","slipwater","choker","breezeway","buoyant","lantern01","lantern02","lantern03","lockup","tabernacle","cork","donut","coil","lineknot","ringloop","chest","lock","treads","infill","strakes","riveted","mooring","piling","bollards","towharf","endcap","bulrush","oat","frogs","tuft","farpost","lashing","doublepost","landingbay","bronze","waterlight","bellframe","floatiron","shallow","wreckage","tide","whistle","diamond","weeds","wiper","frontwindow","ridge","grit","towers","tundra","mill","coal","grain","derelict","silo","derrick","moles","lonely","loading","collier":
				var cuts:={
					"crook":[Vector3(30.446,7.871,-119.011),Vector3(30.853,10.204,-131.381)],
					"newtiles":[Vector3(30.778,7.905,-120.546),Vector3(30.654,8.35,-127.555)],
					"terrazzo":[Vector3(30.779,7.906,-122.972),Vector3(30.718,7.774,-125.791)],
					"goinghome":[Vector3(30.873,7.876,-129.995),Vector3(30.728,9.634,-119.078)],
					"barrels":[Vector3(30.723,7.881,-120.141),Vector3(30.742,11.601,-127.445)],
					"chandelier":[Vector3(30.688,7.911,-121.167),Vector3(30.714,11.905,-123.116)],
					"lightsout":[Vector3(30.746,7.856,-126.069),Vector3(30.74,11.935,-127.72)],
					"onway":[Vector3(31.191,7.891,-125.433),Vector3(30.668,9.396,-132.388)],
					"rearentry":[Vector3(30.757,7.887,-132.922),Vector3(30.693,9.923,-120.489)],
					"exitlight":[Vector3(29.973,7.891,-128.496),Vector3(30.302,9.64,-137.346)],
					"archreturn":[Vector3(29.52,7.887,-127.717),Vector3(30.668,10.713,-120.687)],
					"openingwater":[Vector3(29.452,7.897,-124.77),Vector3(30.168,10.243,-138.217)],
					"office":[Vector3(28.673,7.823,-136.761),Vector3(21.989,12.987,-130.921)],
					"lowwing":[Vector3(23.652,7.823,-132.709),Vector3(21.633,9.842,-131.01)],
					"scupper":[Vector3(39.321,7.851,-132.825),Vector3(38.863,10.668,-130.941)],
					"crowning":[Vector3(31.719,15.596,-144.851),Vector3(30.615,18.176,-131.282)],
					"mezzanine":[Vector3(30.216,11.169,-151.723),Vector3(30.492,13.855,-130.534)],
					"goldenquay":[Vector3(38.095,7.841,-132.506),Vector3(26.703,8.784,-132.215)],
					"avenue01":[Vector3(30.878,7.823,-89.777),Vector3(30.725,12.12,-119.413)],
					"dialclose":[Vector3(30.44,17.146,-114.869),Vector3(30.644,18.897,-119.097)],
					"name":[Vector3(29.189,14.875,-114.771),Vector3(30.665,16.399,-119.23)],
					"ticketfront":[Vector3(25.231,10.451,-111.333),Vector3(30.47,15.567,-120.416)],
					"portal":[Vector3(30.89,7.841,-101.051),Vector3(30.755,13.43,-119.511)],
					"approachterm":[Vector3(30.282,7.861,-107.419),Vector3(30.725,12.136,-119.423)],
					"recessed":[Vector3(30.39,7.851,-114.546),Vector3(30.838,11.771,-120.575)],
					"newgate":[Vector3(30.56,7.841,-117.222),Vector3(30.671,9.713,-132.653)],
					"grouted":[Vector3(29.417,7.824,-118.026),Vector3(27.717,9.627,-119.552)],
					"faience":[Vector3(27.815,8.398,-116.826),Vector3(24.824,12.6,-119.954)],
					"goldbeam":[Vector3(28.183,7.833,-122.766),Vector3(28.025,11.115,-129.705)],
					"canopy01":[Vector3(31.686,8.053,-115.381),Vector3(31.63,15.509,-119.422)],
					"molegate":[Vector3(30.58,7.823,-124.162),Vector3(30.14,8.843,-139.72)],
					"meridian":[Vector3(30.64,7.821,-129.551),Vector3(30.21,8.694,-140.822)],
					"embankment":[Vector3(29.981,7.856,-143.929),Vector3(30.56,11.948,-130.831)],
					"portico":[Vector3(30.616,7.81,-140.185),Vector3(30.59,12.41,-130.792)],
					"chemin":[Vector3(28.647,7.821,-132.377),Vector3(22.716,9.337,-132.621)],
					"paving":[Vector3(32.78,7.821,-131.604),Vector3(34.73,7.748,-132.827)],
					"screens":[Vector3(35.017,7.821,-131.56),Vector3(33.536,8.316,-133.313)],
					"slip":[Vector3(23.843,7.81,-132.29),Vector3(22.234,7.109,-134.984)],
					"slipwater":[Vector3(23.564,7.013,-139.091),Vector3(22.963,7.684,-133.346)],
					"choker":[Vector3(33.19,7.342,-135.433),Vector3(34.826,7.648,-133.501)],
					"breezeway":[Vector3(30.217,7.825,-134.154),Vector3(37.846,9.077,-132.954)],
					"buoyant":[Vector3(30.245,7.842,-136.315),Vector3(21.983,9.017,-133.714)],
					"lantern01":[Vector3(33.681,7.87,-131.402),Vector3(37.937,10.997,-133.367)],
					"lantern02":[Vector3(24.238,7.871,-131.466),Vector3(22.648,11.006,-133.335)],
					"lantern03":[Vector3(40.347,7.907,-132.282),Vector3(38.349,9.657,-133.219)],
					"lockup":[Vector3(39.412,7.866,-132.471),Vector3(31.355,8.529,-132.248)],
					"tabernacle":[Vector3(30.629,7.917,-148.513),Vector3(30.688,12.852,-130.651)],
					"cork":[Vector3(29.528,7.823,-138.452),Vector3(28.02,8.392,-140.292)],
					"donut":[Vector3(29.232,7.781,-139.814),Vector3(28.074,8.346,-140.279)],
					"coil":[Vector3(30.461,7.806,-141.311),Vector3(31.48,7.846,-143.393)],
					"lineknot":[Vector3(31.618,7.121,-143.228),Vector3(31.746,7.868,-144.08)],
					"ringloop":[Vector3(28.735,7.24,-139.921),Vector3(28.052,8.736,-140.261)],
					"chest":[Vector3(29.622,7.867,-140.72),Vector3(28.111,8.103,-141.246)],
					"lock":[Vector3(28.876,7.012,-141.145),Vector3(28.209,8.215,-141.353)],
					"treads":[Vector3(30.11,7.823,-133.71),Vector3(30.04,7.734,-141.171)],
					"infill":[Vector3(30.141,7.817,-135.431),Vector3(30.231,7.711,-137.153)],
					"strakes":[Vector3(30.351,7.831,-139.638),Vector3(30.277,7.726,-141.273)],
					"riveted":[Vector3(31.73,7.932,-138.179),Vector3(32.317,7.846,-139.02)],
					"mooring":[Vector3(31.83,7.836,-140.611),Vector3(31.821,8.243,-144.434)],
					"piling":[Vector3(28.203,7.814,-137.34),Vector3(27.708,8.581,-140.316)],
					"bollards":[Vector3(30.049,7.821,-139.541),Vector3(30.77,8.33,-144.483)],
					"towharf":[Vector3(30.216,7.881,-143.714),Vector3(30.495,7.817,-138.469)],
					"endcap":[Vector3(30.138,7.738,-148.566),Vector3(30.145,7.756,-144.677)],
					"bulrush":[Vector3(28.046,7.823,-137.498),Vector3(26.263,8.874,-141.143)],
					"oat":[Vector3(31.912,7.82,-137.46),Vector3(33.271,8.383,-141.789)],
					"frogs":[Vector3(26.721,7.481,-146.903),Vector3(26.337,8.083,-141.416)],
					"tuft":[Vector3(32.387,7.882,-134.726),Vector3(39.492,8.421,-135.846)],
					"farpost":[Vector3(17.562,7.37,-148.707),Vector3(12.37,7.636,-157.472)],
					"lashing":[Vector3(13.097,7.879,-151.466),Vector3(12.414,7.823,-153.694)],
					"doublepost":[Vector3(54.679,7.381,-149.228),Vector3(57.331,8.084,-155.546)],
					"landingbay":[Vector3(30.234,7.779,-142.87),Vector3(2.637,9.817,-166.718)],
					"bronze":[Vector3(21.33,6.869,-158.619),Vector3(19.631,8.48,-162.17)],
					"waterlight":[Vector3(23.717,7.127,-154.813),Vector3(19.631,8.33,-162.17)],
					"bellframe":[Vector3(30.612,7.723,-143.779),Vector3(19.631,8.497,-162.17)],
					"floatiron":[Vector3(17.119,8.36,-158.589),Vector3(19.631,8.277,-162.17)],
					"shallow":[Vector3(30.341,7.788,-143.139),Vector3(49.36,9.127,-175.18)],
					"wreckage":[Vector3(39.911,8.118,-163.375),Vector3(50.9,8.514,-174.172)],
					"tide":[Vector3(43.512,7.126,-169.797),Vector3(52.536,8.951,-171.617)],
					"whistle":[Vector3(49.882,7.797,-159.718),Vector3(53.47,9.481,-165.272)],
					"diamond":[Vector3(48.281,11.771,-167.636),Vector3(52.645,10.177,-171.427)],
					"weeds":[Vector3(39.658,7.399,-181.355),Vector3(52.573,8.226,-175.588)],
					"wiper":[Vector3(51.538,8.243,-164.03),Vector3(53.641,9.622,-165.718)],
					"frontwindow":[Vector3(54.133,8.123,-161.316),Vector3(53.532,9.313,-165.584)],
					"ridge":[Vector3(-6.43,19.917,-257.356),Vector3(-76.,56.221,-433.7)],
					"grit":[Vector3(98.72,15.791,-274.8),Vector3(339.781,42.187,-421.7)],
					"towers":[Vector3(-38.14,36.73,-387.515),Vector3(-118.,79.164,-505.14)],
					"tundra":[Vector3(-92.32,11.774,-207.662),Vector3(-398.,31.48,-229.55)],
					"mill":[Vector3(-36.216,11.44,-253.3),Vector3(-34.171,22.668,-312.55)],
					"coal":[Vector3(-6.481,11.377,-268.72),Vector3(19.643,26.443,-301.614)],
					"grain":[Vector3(65.843,11.446,-264.552),Vector3(69.717,22.196,-307.539)],
					"derelict":[Vector3(-41.47,12.746,-286.241),Vector3(-54.383,21.652,-307.361)],
					"silo":[Vector3(77.465,12.184,-293.923),Vector3(99.361,25.213,-341.031)],
					"derrick":[Vector3(23.831,11.451,-264.691),Vector3(16.74,28.773,-301.512)],
					"moles":[Vector3(16.174,8.209,-218.219),Vector3(18.656,17.177,-307.531)],
					"lonely":[Vector3(28.448,8.926,-252.317),Vector3(39.862,21.246,-346.071)],
					"loading":[Vector3(32.637,13.497,-250.74),Vector3(15.017,25.143,-305.89)],
					"collier":[Vector3(31.731,8.61,-251.753),Vector3(38.432,12.21,-282.911)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"girder","bowed","downline","loose","deckend","severed","gap","brokenrail":
				var cuts:={
					"girder":[Vector3(15.381,9.174,-163.217),Vector3(12.667,23.284,-187.31)],
					"bowed":[Vector3(43.287,9.427,-179.273),Vector3(48.812,21.483,-205.884)],
					"downline":[Vector3(23.186,13.633,-171.815),Vector3(13.661,16.743,-192.439)],
					"loose":[Vector3(25.532,8.778,-177.984),Vector3(17.351,19.812,-189.783)],
					"deckend":[Vector3(23.133,27.218,-185.339),Vector3(14.453,18.632,-191.868)],
					"severed":[Vector3(42.119,12.893,-192.273),Vector3(44.227,14.671,-204.663)],
					"gap":[Vector3(25.836,8.476,-163.473),Vector3(32.556,18.422,-203.256)],
					"brokenrail":[Vector3(17.843,26.847,-203.169),Vector3(7.472,19.601,-186.893)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=false
			"footing","archspan","eastspan","lifeline","lowerdeck","bearing","weathered","farshore","navigation","roller":
				var cuts:={
					"footing":[Vector3(26.491,7.88,-142.908),Vector3(-3.2,15.68,-178.71)],
					"archspan":[Vector3(11.317,9.257,-154.816),Vector3(-12.686,23.871,-176.813)],
					"eastspan":[Vector3(31.3,7.811,-143.751),Vector3(55.681,21.22,-213.432)],
					"lifeline":[Vector3(30.542,7.758,-143.697),Vector3(30.538,18.447,-219.552)],
					"lowerdeck":[Vector3(-17.51,8.29,-157.891),Vector3(-20.651,18.941,-177.189)],
					"bearing":[Vector3(1.553,8.391,-168.301),Vector3(-.821,13.418,-176.561)],
					"weathered":[Vector3(.0,10.421,-170.371),Vector3(-1.398,12.531,-175.819)],
					"farshore":[Vector3(14.1,14.751,-166.818),Vector3(34.1,22.341,-205.319)],
					"navigation":[Vector3(-18.713,19.147,-164.319),Vector3(-6.017,23.419,-178.42)],
					"roller":[Vector3(-10.375,16.894,-168.196),Vector3(-3.342,18.942,-178.281)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				if photo in ["bearing","weathered","roller"]:
					at+=Vector3(5.17,.0,-1.28)
					focus+=Vector3(5.17,.0,-1.28)
				p.arms.visible=false
			"truss","docksun","west","east","nimbus","banklight","behind","tunnelend","pierframe","pierlook":
				var cuts:={
					"truss":[Vector3(30.612,7.777,-140.43),Vector3(35.,15.87,-204.)],
					"docksun":[Vector3(30.613,7.77,-140.9),Vector3(63.31,36.,-223.216)],
					"west":[Vector3(31.,7.723,-140.),Vector3(-71.,27.,-162.)],
					"east":[Vector3(29.,7.724,-136.),Vector3(131.,28.,-144.)],
					"nimbus":[Vector3(30.,7.72,-136.9),Vector3(32.,81.,-138.)],
					"banklight":[Vector3(45.516,7.722,-43.719),Vector3(47.,39.32,-65.91)],
					"behind":[Vector3(30.61,7.722,-141.),Vector3(38.,32.,-61.)],
					"tunnelend":[Vector3(30.794,7.72,-120.173),Vector3(30.653,10.06,-134.31)],
					"pierframe":[Vector3(30.709,7.721,-126.743),Vector3(32.,19.162,-234.)],
					"pierlook":[Vector3(30.408,7.727,-131.01),Vector3(29.501,11.38,-201.)]}
				at=cuts[photo][0]
				focus=cuts[photo][1]
				p.arms.visible=photo in ["pierframe","pierlook"]
			"arch":
				at=Vector3(30.7,7.72,-112)
				focus=Vector3(30.7,10.13,-124)
			"reveal":
				at=Vector3(30.4,7.72,-125.6)
				focus=Vector3(30.1,13.85,-185)
			"dock","sunset","ferry":
				at=Vector3(30.3,7.72,-134.9 if photo=="dock" else -140.61)
				focus=Vector3(28,15.2,-195)
				if photo=="ferry": game.world.ferry.position=Vector3(28,7.06,-159)
			"bell","skimmer":
				at=Vector3(18,.72,-16.03)
				location=Vector3(18,.72,-19.45)
				monster=0 if photo=="bell" else 1
				focus=location+Vector3.UP*(1.22 if monster==0 else .7)
				lights=5
			"pistol","shotgun","carbine":
				held=["pistol","shotgun","carbine"].find(photo)
			"platform":
				at=Vector3(4.06,.72,-8.63)
				focus=Vector3(5.1,2.5,12)
		if photo.begins_with("rig_"):
			var parts:=photo.split("_")
			lights=5
			monster=parts[1].to_int()
			var exterior:=not "lamp" in parts
			location=Vector3(44,7.72,-49) if exterior else Vector3(18,.72,-19.45)
			var diameter:float=parts[4].to_float() if parts.size()>4 else 3.4
			at=location+Vector3.BACK*diameter
			var camera_level:=parts[5].to_float() if parts.size()>5 else 1.41
			var level:=1.06 if monster==0 else .569
			if parts[2]=="dead": level=.648 if monster==0 else .323
			if parts[2]=="eye": level=1.453 if monster==0 else .627
			focus=location+Vector3.UP*level
			p.cam.position.y=camera_level-1.63
			p.arms.visible=false
		for j in lights: game.world.gallery.illuminate(j,true)
		if lights>2: game.world.gallery.set_barrier(smoothstep(2.,5.,lights))
		if OS.get_cmdline_user_args().has("--lit-views"):p.torch.visible=true
		p.position=at
		p.velocity=Vector3.ZERO
		p.weapon=held
		p.arms.show_weapon(held)
		p.rotation.y=atan2(at.x-focus.x,at.z-focus.z)
		var v:Vector3=focus-(at+Vector3.UP*(1.63+p.cam.position.y))
		p.pitch=atan2(v.y,Vector2(v.x,v.z).length())
		if monster>=0:
			var c=game.spawn(monster,location,true)
			c.phase=1.6
			c.rig.breath=1.
			if photo.begins_with("rig_"):
				subject=c
				game.enemies.erase(c)
				pose_photo(c,photo.split("_"))
		game.world.update_light(at)
		print("VIEW ",sample_key," ",at)
	if frame-view_started==interval-2:
		var mirror_pass=game.world.water
		if mirror_pass.ready_tex:
			var none:bool=mirror_pass.plane_index<0
			if none!=(mirror_pass.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED):
				done(false,"planar reflection state "+photo)
				return
		picture(photo)
		print("DRAW ",photo," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," calls, ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," tris, ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576," MB")


func pose_photo(c,info:PackedStringArray):
	var angle:=info[3].to_float()
	c.rotation.y=PI+deg_to_rad(angle)
	c.rig.breath=2.41
	c.tilt=.82
	c.state=c.CHASE
	c.animate(.001)
	match info[2]:
		"dead":
			c.state=c.DEAD
			c.death_t=1.2
		"walk":
			c.pace=4.16
			c.rig.gait=1.
			c.phase=info[6].to_float() if info.size()>6 else 5.41
		"attack":
			c.state=c.WINDUP
			c.timer=info[6].to_float() if info.size()>6 else 0.
		"pain":
			c.wound_t=.154
		"roar","eye":
			c.state=c.STAGED
		"reach":
			c.state=c.WINDUP
			c.timer=.24 if c.kind==0 else .154
	c.animate(.001)


func test_zones():
	if frame==1:
		p.position=Vector3(18,.72,-11.65)
		game.spawn(0,Vector3(18,.72,-19.45),true)
	if frame==14 or frame==34:
		var c=game.enemies.back()
		var origin:Vector3=p.cam.global_position
		var point:Vector3=c.rig.to_global(c.rig.focus)
		var head:Dictionary=p.trace(origin,origin.direction_to(point))
		if head.get("collider")!=c or head.get("scale",0.)<1.46:
			done(false,"head pose "+str(c.kind))
			return
		var shoulder:Vector3=c.rig.to_global(c.rig.joint_at("ArmL"))
		var hand:Vector3=c.rig.to_global(c.rig.joint_at("HandL"))
		var limb:Dictionary=p.trace(origin,origin.direction_to(hand))
		if limb.get("collider")!=c:
			done(false,"hand pose "+str(c.kind))
			return
		var stop:=Vector3(10,2.,-19.45)
		var block:Dictionary=p.trace(stop,stop.direction_to(shoulder))
		if not block or block.collider==c:
			done(false,"can shoot through wall")
			return
		var miss:Dictionary=p.trace(origin,origin.direction_to(point+Vector3.UP*2.7))
		if miss.get("collider")==c:
			done(false,"false positive over head")
			return
		print("HIT TEST ",c.kind," head=",head.part," x",head.scale," hand=",limb.part)
		game.enemies.erase(c)
		c.queue_free()
		if frame==14:
			game.spawn(1,Vector3(18,.72,-19.45),true)
		else:
			done(true,"articulated head, limb, miss, occlusion")


func test_assault():
	key(KEY_W,false)
	if relay_start<0: relay_start=game.elapsed
	var t:float=game.elapsed-relay_start
	if game.world.lit_count>cue_count:
		if game.world.lit_count>cue_count+1 or t-cue_last<.5:
			done(false,"lamp interval")
			return
		cue_last=t
		cue_count+=1
		var distance:float=p.position.distance_to(game.first.position)
		print("CUE ",cue_count," t=",snappedf(t,.001)," distance=",distance," covered=",not game.world.latch.disabled)
	var subject_point:=Vector3(18,2.073,-21)
	if trace_preset=="handle":
		subject_point=game.world.relay.face_point.lerp(subject_point,smoothstep(.72,1.928,t))
	if trace_preset=="torch" and t<.05 and not p.torch.visible: tap(KEY_F)
	if trace_preset=="left" and t<.31: key(KEY_A,true)
	if t>=.31: key(KEY_A,false)
	if trace_preset=="right" and t<.24: key(KEY_D,true)
	if t>=.24: key(KEY_D,false)
	if trace_preset=="retreat" and t<1.04: key(KEY_S,true)
	if t>=1.04: key(KEY_S,false)
	face(subject_point)
	for when in [.02,.12,.19,.276,.37,.45,.53,.63,.74,1.09,1.36,1.68,1.91,2.29,2.84,3.126,3.584,4.01,4.342,4.576,4.726,4.942,5.206,5.429,5.62,5.82,5.97,6.11,6.342,6.674]:
		if t>=when: picture("event%03d"%roundi(when*100.))
	if p.hp<100. and first_damage<0.:
		first_damage=t
		print("FIRST DAMAGE t=",snappedf(t,.001)," hp=",p.hp)
		picture("damage")
	if first_damage>0. and t>first_damage+.72:
		if cue_count!=5 or first_damage<4.2 or game.first.attack_count==0:
			done(false,"attacked too early or incomplete lamps")
		else:
			done(true,"relay sequence and hit")
	if t>14: done(false,"did not take damage")

func test_document():
	if paper_start==-1:
		key(KEY_W,false)
		paper_start=frame
	var t:=frame-paper_start
	var doc=p.arms.letter
	if t<54:face(doc.source.global_position)
	else:face(p.cam.global_position+Vector3(.0,-.077,-1))
	if t==18:
		picture("invitation")
		if not game.prompt.contains("лист"): done(false,"no document prompt")
	if t==23:tap(KEY_E)
	if t==33:picture("lifting")
	if t==51:picture("handreading")
	if t==76:
		picture("reading")
		if not (game.busy and doc.active and doc.opened and doc.read_it and doc.visible and not doc.source.visible):
			done(false,"paper not held")
	if t==87: tap(KEY_ESCAPE)
	if t==93:
		if game.mode!=game.PAUSE:done(false,"pause while reading")
		tap(KEY_ESCAPE)
	if t==111: tap(KEY_E)
	if t==112:picture("fold")
	if t==146:
		if doc.active or game.busy or not doc.source.visible:
			done(false,"note not restored")
		tap(KEY_2)
	if t==169:
		mouse(true)
		mouse(false)
	if t==175:
		if p.weapon!=1 or p.total_shots!=1 or p.ammo[1]!=4:
			done(false,"weapon unavailable")
	if t in range(188,214):face(doc.source.global_position)
	if t==192:tap(KEY_E)
	if t==225:
		if not doc.active:done(false,"second pickup")
		key(KEY_W,true)
	if t==294:
		key(KEY_W,false)
		picture("moving")
		if game.busy or doc.active or not doc.source.visible:done(false,"walk-away failed")
		else:done(true,"document, pause, shoot, walk away")

func test_window():
	if paper_start==-1:
		key(KEY_W,false)
		paper_start=frame
	var t:=frame-paper_start
	var coach=game.world.station.coach
	var w=coach.windows[Vector2i(-2,-1)]
	face(w.global_position+Vector3(.0,-.064,.152))
	if t==29:
		picture("clear")
		if w.clear or game.scatter.break_count!=0 or not coach.passed:done(false,"initial pane")
	if t in [36,100]:
		mouse(true)
		mouse(false)
	if t==38:picture("breaking")
	if t==45:picture("fragments")
	if t==55:
		if not w.clear or w.collision_layer!=8 or game.scatter.fragments.size()<45: done(false,"no splinters")
		picture("shattered")
	if t==78:picture("down")
	if t==114:
		picture("through")
		if p.total_shots!=2 or game.scatter.break_count!=1:done(false,"already broken")
		key(KEY_W,true)
	if t==199:
		key(KEY_W,false)
		if p.position.x<6.12 or game.scatter.fragments.size()!=0:done(false,"sill or leak")
		else:done(true,"glass shatters, shots pass, frame blocks, shards expire")

const BOARDING_RUN=[
	Vector3(-.74,0,-.469), Vector3(3.41,.72,-2.14), Vector3(4.8,.72,-2.274),
	Vector3(6.78,.72,-1.85), Vector3(7.7,.72,-2.18), Vector3(7.487,.72,-9.6),
	Vector3(10.318,.72,-9.791), Vector3(7.51,.72,-9.768), Vector3(7.361,.72,-1.86),
	Vector3(3.698,.72,-1.81), Vector3(-.638,0,-1.17),Vector3(-.633,.0,-3.15),
	Vector3(3.396,.72,-1.893),Vector3(3.574,.72,-2.655),Vector3(-.472,0,-2.449)]
func test_gangway():
	if frame<21:return
	if frame>2730:
		done(false,"ramp blocked at "+str(index))
		return
	if index==BOARDING_RUN.size():
		done(true,"diagonal boarding, sprint, cabin, both exits, backtracking")
		return
	if trace_preset=="debug" and frame>690 and frame<880 and frame%4==0:print("TRACK ",frame," i=",index," ",p.position," ",p.velocity)
	var diff:Vector3=BOARDING_RUN[index]-p.position
	if Vector2(diff.x,diff.z).length()<.173:
		if absf(diff.y)>.144:done(false,"boarding height")
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		index+=1
		return
	face(p.cam.global_position+Vector3(diff.x,0,diff.z))
	key(KEY_W,true)
	key(KEY_SHIFT,index in [1,5,11,12,14])
	if index==1 and p.position.x>.59:picture("approach")
	if index==8 and p.position.z> -7.52:picture("back")
	if index==10 and p.position.x<2.451:picture("down")


func test_reach():
	if frame!=17:return
	var board=game.world.relay
	var end:Vector3=board.ball()
	var spots=[Vector3(17.9784,2.34,-11.357),Vector3(18,2.341,-11.53),Vector3(18.9,2.34,-12.39),Vector3(19.646,2.36,-11.783),Vector3(18,2.34,-10.51),Vector3(18.889,2.345,-14.53),Vector3(20.3,2.34,-13.764)]
	for i in spots.size():
		var origin:Vector3=spots[i]
		var aim:=origin.direction_to(end)
		if i<2:aim=Vector3.FORWARD
		var success:bool=board.reachable(origin,aim)
		print("REACH ",i," eye=",origin," distance=",origin.distance_to(end)," can=",success)
		if success!=(i<4) or board.reachable(origin,-origin.direction_to(end)):
			done(false,"handle reach "+str(i))
			return
	done(true,"reach, distance, direction, behind panel")


func test_steam():
	var room=game.world.passage
	var target_point:Vector3=room.handwheel.global_position
	if paper_start<0:
		key(KEY_W,false)
		paper_start=frame
	var t:=frame-paper_start
	face(target_point)
	if t==9:tap(KEY_2)
	if t==38:picture("turn")
	if t in [40,129]:
		mouse(true)
		mouse(false)
	if t==63:
		if room.burst_count!=1 or not room.gush.emitting or absf(room.handwheel.rotation.z)<.11:
			done(false,"no burst from wheel")
		picture("burst")
	if t==105:picture("steam")
	if t==159:
		if room.burst_count!=2:done(false,"hit count")
		picture("repeat")
		tap(KEY_ESCAPE)
	if t==162:tap(KEY_ESCAPE)
	if t==168:tap(KEY_1)
	if t==214:
		mouse(true)
		mouse(false)
	if t==235:picture("third")
	if t==367:
		picture("residual")
		var bad:bool=room.blast>0. or room.gush.emitting or room.burst_count!=3
		for jet in room.condensing:
			if jet.visible:bad=true
		print("VENT impulses=",room.burst_count," time=",room.blast," emitting=",room.gush.emitting," fog=",room.condensing.back().visible)
		done(not bad,"steam, wheel, cooldown, pellet count, release")


const STEP_RUN:=[
	Vector2(22.458,-38.039),Vector2(23.936,-37.996),Vector2(29.129,-40.138),Vector2(33.512,-40.12),
	Vector2(36.127,-39.51),Vector2(38.772,-39.47),Vector2(40.483,-38.1),
	Vector2(38.371,-38.537),Vector2(36.442,-38.537),Vector2(33.08,-38.009),Vector2(26.234,-37.946),
	Vector2(21.3,-39.379),Vector2(19.213,-39.188),Vector2(22.339,-39.636),Vector2(26.276,-38.761),
	Vector2(34.694,-39.32),Vector2(39.472,-38.974),Vector2(44.11,-39.49)]
var step_last:=-1
var foot_off:=0
var max_air:=0

func test_steps():
	var i:=index-8
	if step_last==-1:step_last=frame
	if i>=STEP_RUN.size():
		var leaf=game.world.ascent.leaf
		print("STAIR flight=",max_air," leaves=",leaf.count_leaves," disturbances=",leaf.kicks)
		done(max_air<6 and game.stage==game.COURT,"sprint, diagonal, descend, re-enter, climb")
		return
	if frame-step_last>467:
		done(false,"blocked stair "+str(i))
		return
	var loc:Vector2=STEP_RUN[i]
	var delta:=loc-Vector2(p.position.x,p.position.z)
	var h:float=game.world.ascent.grade(p.position.x)
	if absf(p.position.y-h)>.194:
		done(false,"step height "+str(p.position.y-h))
		return
	if not p.is_on_floor():foot_off+=1
	else:foot_off=0
	max_air=maxi(foot_off,max_air)
	if delta.length()<.194:
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		step_last=frame
		index+=1
		return
	var look_y:=clampf(delta.x*.441,-2.614,2.614)
	if p.position.x<23. or p.position.x>37.773:look_y=0.
	face(p.cam.global_position+Vector3(delta.x,look_y,delta.y))
	key(KEY_W,true)
	key(KEY_SHIFT,i in [0,2,3,5,8,9,10,11,13,14,15,16])
	if i in [3,9,14] and frame-step_last>8:
		picture("walking%d"%i)


func test_openings():
	var fence=game.world.garden
	var base:Transform3D=fence.centre.global_transform
	if frame==1:
		p.position=base*Vector3(3.756,.097,2.411)
		p.velocity=Vector3.ZERO
	var aim:=base*Vector3(3.756,1.58,-.16)
	face(aim)
	if frame==24:
		for data in [[3.675,1.12,true],[3.7555,1.143,true],[3.7555,1.229,false],[3.59,1.231,false],[3.756,1.464,true],[2.45,1.163,true],[3.732,.245,true]]:
			var origin:=base*Vector3(data[0],data[1],1.551)
			var hit:Dictionary=p.trace(origin,-base.basis.z)
			var stopped:bool=hit and hit.collider==fence.details
			print("GARDEN ",data[0]," ",data[1]," stopped=",stopped," expected=",data[2])
			if stopped!=data[2]:
				done(false,"fence hit at "+str(data))
				return
		key(KEY_W,true)
		key(KEY_SHIFT,true)
	if frame==92:
		key(KEY_W,false)
		var point:=base.affine_inverse()*(p.position as Vector3)
		done(point.z>.264 and point.z<.698,"iron rails, cut-outs, movement")


func test_foyer():
	var landing=game.world.housing.foyer
	var base:Transform3D=landing.entries["17а"].global_transform
	var points:=[Vector3(-.194,.0,2.911),Vector3(-.212,.582,1.312),Vector3(-.213,.582,-1.47),
		Vector3(.424,.582,-1.642),Vector3(-.206,.582,-.861),Vector3(-.221,.582,.841),
		Vector3(-.247,.0,3.519),Vector3(-.087,.582,1.164),Vector3(-.211,.582,-1.521)]
	if frame==1:
		p.position=base*Vector3(-.347,.051,4.846)
		p.velocity=Vector3.ZERO
	if frame<16:return
	if frame>617:
		done(false,"entrance "+str(index)+" local "+str(base.affine_inverse()*(p.position as Vector3)))
		return
	if frame==16:
		for d in [[-.226,1.73,2.551],[.622,1.921,.014],[-1.147,1.94,.0]]:
			var origin:=base*Vector3(d[0],d[1],1.647)
			var h:Dictionary=p.trace(origin,-base.basis.z)
			if not h:
				done(false,"open into void")
				return
			var z:float=(base.affine_inverse()*(h.position as Vector3)).z
			print("LETTER PLATE ",d," depth=",-z)
			if h.collider!=landing.details or absf(absf(z)-d[2])>.046:
				done(false,"door trace "+str(d))
				return
	if index==points.size():
		done(true,"porch, threshold, mailboxes, retreat, running return")
		return
	var diff:Vector3=base*points[index]-p.position
	if Vector2(diff.x,diff.z).length()<.116:
		if absf(diff.y)>.11:
			done(false,"doorstep height "+str(p.position))
			return
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		index+=1
		return
	face(p.cam.global_position+Vector3(diff.x,0,diff.z))
	key(KEY_W,true)
	key(KEY_SHIFT,index in [0,5,6,7])
	if index==1:picture("approach17")
	if index==3:picture("letters17")
	if index==5:picture("reverse17")


func test_wreck():
	var cars=game.world.wrecks
	var hero:Node3D=cars.hero
	var w:Dictionary=cars.panes[hero]
	var moving:Dictionary=cars.shutters[hero]
	var hood=moving.hood
	var left=moving.Left
	var front=w.FrontPane
	var light=cars.lamps[hero][-1]
	var bench:Node3D=cars.fleet[0]
	var cross:Dictionary=cars.panes[bench]
	if frame==1:
		p.position=hero.to_global(Vector3(-.211,.037,-3.681))
		p.velocity=Vector3.ZERO
	var aim:=Vector3.ZERO
	if frame<61:
		aim=hood.to_global(Vector3(-.148,.006,-.697))
	elif frame<98:
		aim=light.to_global(Vector3(.0,.0,-.074))
	elif frame<147:
		aim=front.to_global(front.on_sheet(front.guaranteed_rim.x,front.guaranteed_rim.y))
	elif frame<217:
		if frame==147:
			p.position=hero.to_global(Vector3(-2.345,.043,.601))
			p.velocity=Vector3.ZERO
		aim=left.to_global(Vector3(.017,.433,.464))
	else:
		if frame==217:
			p.position=bench.to_global(Vector3(-3.567,.049,.414))
			p.velocity=Vector3.ZERO
		aim=bench.to_global(Vector3(-.688,1.219,.381))
	if frame>=253:
		if frame==253:
			p.position=hero.to_global(Vector3(-3.256,.049,.317))
			p.velocity=Vector3.ZERO
		aim=hero.to_global(Vector3(-.671,1.277,.311))
	face(aim)
	if frame==14:
		for u in [front.guaranteed_rim,front.hole_uv]:
			var normal:Vector3=front.global_basis.z
			var start:Vector3=front.to_global(front.on_sheet(u.x,u.y))+normal*.049
			var stop:Dictionary=p.trace(start,-normal)
			var on_pane:bool=stop and stop.collider==front
			print("RIM ",u," stopped=",on_pane)
			if (u==front.guaranteed_rim)!=on_pane:
				done(false,"hole in car glass")
				return
	if frame==226:
		if cross.BackLeft.clear or cross.BackRight.clear:done(false,"cross shot not clear to start")
	if frame in [17,74,114,169,235]:
		var origin:Vector3=p.cam.global_position
		var hit:Dictionary=p.trace(origin,origin.direction_to(aim))
		if hit:
			var which:Node=hit.collider
			print("CAR ",frame," at ",hero.to_local(hit.position)," target=",hero.to_local(aim)," body=",which.name)
		mouse(true)
		mouse(false)
	if frame==11:picture("raised")
	if frame==26:picture("falling")
	if frame==58:
		print("BONNET shots=",hood.impacts," angle=",hood.angle," clanks=",hood.clanks)
		if hood.impacts!=1 or not hood.released or hood.angle>.02 or hood.strut.visible or hood.clanks<1:
			done(false,"bonnet")
	if frame==82:picture("lens")
	if frame==93 and (cars.breaks!=1 or light.collision_layer!=0):done(false,"headlamp")
	if frame==121:picture("wind")
	if frame==133:
		print("WINDSCREEN ",front.clear," struck ",front.last_uv)
		if not front.clear:done(false,"front window")
	if frame==194:
		print("HINGE hits=",left.impacts," moved=",left.angle-left.opening)
		if left.impacts!=1 or absf(left.angle-left.opening)<.025:done(false,"left hinge")
	if frame==244:
		print("SIDE GLASS ",cross.BackLeft.clear," -> ",cross.BackRight.clear)
		picture("splinters")
		if not cross.BackLeft.clear or not cross.BackRight.clear:done(false,"side shot")
	if frame==256:
		key(KEY_W,true)
		key(KEY_SHIFT,true)
	if frame==324:
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		var offset:=hero.to_local(p.position)
		print("STOP ",offset)
		done(offset.x< -1.053 and offset.x> -1.417 and p.total_shots==5,"bonnet, shattered glass, lens, door movement and collision")

var bus_id:=0
var walk_tick:=-1
var cabin_t:=0
func test_trolley():
	var cars=game.world.transit
	var bus:Node3D=cars.fleet[bus_id]
	var v:Vector3=bus.to_local(p.position)
	var front:float=.266 if bus_id==0 else -4.749
	var path:Array=[Vector3(1.86,.0,front)]
	if bus_id==0:
		path.append_array([Vector3(.0,.86,front),Vector3(.0,.86,-3.213),Vector3(.0,.86,1.996)])
	else:
		path.append_array([Vector3(.102,.86,front),Vector3(.089,.86,-3.595),Vector3(.0,.86,1.537)])
	path.append_array([Vector3(.0,.86,4.522),Vector3(2.412,.0,4.513),Vector3(.0,.86,4.548),Vector3(.0,.86,-2.841)])
	if bus_id==1:
		path.append_array([Vector3(.091,.86,-3.557),Vector3(.113,.86,front)])
	else:path.append(Vector3(.0,.86,front))
	path.append(Vector3(2.553,.0,front))
	if walk_tick<0:
		p.position=bus.to_global(Vector3(2.716,.029,front+.066))
		p.velocity=Vector3.ZERO
		walk_tick=frame
		cabin_t=frame
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		return
	if frame-cabin_t<16:return
	if frame-walk_tick>188:
		print("TROLLEY stuck ",bus_id," ",index," ",v," wanted=",path[index])
		picture("blocked")
		done(false,"trolley movement "+str(index))
		return
	if index==path.size():
		if bus_id==0:
			bus_id=1
			walk_tick=-1
			index=0
			return
		done(true,"two deck traversals, return through front and centre, side glass")
		return
	if index==2 and bus_id==0 and p.total_shots==0 and v.z< -1.776:
		key(KEY_W,false)
		if frame-walk_tick>51:
			mouse(true)
			mouse(false)
		face(bus.to_global(Vector3(1.24,2.218,-3.031)))
		if frame-walk_tick>56:done(false,"no fire from deck")
		return
	if index==2 and bus_id==0 and p.total_shots>0:
		if not cars.glass[bus].Right1.clear:
			done(false,"glass blocked by seat")
			return
		picture("from_bus")
	var diff:Vector3=path[index]-v
	if Vector2(diff.x,diff.z).length()<.116:
		if absf(diff.y)>.126:
			done(false,"trolley step "+str(v))
			return
		if diff.y>.041 and not cars.on_deck(p.position):
			done(false,"bus step classification")
			return
		print("ONBOARD ",bus_id," wp=",index," pos=",v)
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		walk_tick=frame
		index+=1
		return
	if index==0:picture("stop"+str(bus_id))
	if index==4:picture("inside"+str(bus_id))
	if index==6:picture("again"+str(bus_id))
	var wish:Vector3=bus.basis*Vector3(diff.x,0,diff.z)
	face(p.cam.global_position+wish-Vector3.UP*.097)
	key(KEY_W,true)
	key(KEY_SHIFT,index in [3,6,7])


func test_ticket():
	var cart:Node3D=game.world.transit.fleet[0]
	var ticket=p.arms.fare
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=57.833
		game.wave=4
		game.objective_t=.0
		p.position=cart.to_global(Vector3(.0,.879,-2.971))
		p.velocity=Vector3.ZERO
	var facing:=cart.to_global(ticket.SLOT)
	face(facing if frame<61 or frame>79 else cart.to_global(Vector3(-.5,1.9,-1.7)))
	match frame:
		32:
			if "ручку" not in game.prompt:
				done(false,"no farebox prompt")
				return
			picture("fare")
		37:tap(KEY_E)
		51:picture("turn")
		67:
			if ticket.printing<.361 or not ticket.paper.visible or ticket.active:
				done(false,"paper travel")
				return
			tap(KEY_E)
		103:
			if ticket.active or not ticket.paper.visible or "Оторвать" not in game.prompt:
				done(false,"ticket did not stay in cutter")
				return
			picture("coupon")
		111:tap(KEY_E)
		122:picture("approach")
		126:picture("pluck")
		137:picture("taken")
		161:
			if not ticket.active or not game.busy or ticket.paper.visible or not ticket.taken:
				done(false,"ticket pickup")
				return
			picture("hold")
		165:tap(KEY_ESCAPE)
		181:
			if game.mode!=game.PAUSE or not ticket.active:
				done(false,"pause while holding a ticket")
				return
			tap(KEY_ESCAPE)
		189:
			mouse(true)
			mouse(false)
		218:
			if ticket.active or game.busy or p.total_shots!=0 or game.prompt!="":
				done(false,"ticket put away")
				return
			mouse(true)
			mouse(false)
		259:
			tap(KEY_E)
		286:done(ticket.taken and not ticket.active and not game.busy and p.total_shots==1,"issue, pocket, no repeated ticket, resume fire")


func test_puddles():
	var yard=game.world.street
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=61.
		game.wave=4
		game.objective_t=0.
		p.position=Vector3(45.03,7.764,-52.544)
		p.velocity=Vector3.ZERO
	var goal:=Vector3(45.04,7.663,-56.625)
	if frame<126:face(goal)
	elif frame<278:face(p.cam.global_position+Vector3(.0,-.238,-1.))
	match frame:
		32:
			if not yard.pool(goal) or yard.pool(p.position) or not p.is_on_floor():
				done(false,"street level mismatch")
				return
			picture("surface")
		37:
			mouse(true)
			mouse(false)
		43:picture("jet")
		66:
			if yard.splashes!=1 or game.marks.size()>0:
				done(false,"water hit count "+str(yard.splashes))
				return
			tap(KEY_2)
		92:
			mouse(true)
			mouse(false)
		104:
			if yard.splashes<2 or yard.hits_in_volley<1 or yard.hits_in_volley>5:
				done(false,"pellet splash cap "+str(yard.hits_in_volley))
				return
			picture("wash")
		128:key(KEY_W,true)
		166:picture("feet")
		187:key(KEY_SHIFT,true)
		232:
			key(KEY_W,false)
			key(KEY_SHIFT,false)
	if frame>130 and frame<235:
		var offset:float=p.position.y-yard.grade(p.position)
		if absf(offset)>.08:
			done(false,"wrong street elevation "+str(offset))
			return
	if frame==277:
		print("WATER steps=",yard.strokes," strikes=",yard.splashes," at=",p.position)
		done(yard.strokes>=2 and p.position.z< -59.51 and p.is_on_floor(),"dry tarmac, reflected puddles, two weapons, walking, sprint")

func test_meadow():
	var clump=game.world.sward
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=61.
		game.wave=4
		game.objective_t=0.
		p.position=Vector3(23.427,7.889,-75.384)
		p.velocity=Vector3.ZERO
		for k in ["straw1","straw2","straw3","straw0","brush0","brush1"]:
			if not game.sfx.sounds.has(k):done(false,"grass audio "+k)
	if frame<127:
		face(p.cam.global_position+Vector3(.0,-.952,-1.))
	else:face(p.cam.global_position+Vector3(.0,-.326,-1.))
	match frame:
		20:
			if not clump.active or clump.total<12000 or clump.bristles(Vector3(45.03,7.72,-52.544))>.11:
				done(false,"no grass or blocked road")
				return
			picture("stems")
			key(KEY_W,true)
		57:key(KEY_SHIFT,true)
		78:picture("tread")
		116:
			key(KEY_W,false)
			key(KEY_SHIFT,false)
		129:
			if not p.is_on_floor() or clump.paces<2 or clump.impulses<11 or clump.leaves.count<10000 or clump.leaves.moved<1:
				done(false,"no audible steps "+str([clump.paces,clump.impulses,clump.leaves.moved,p.position]))
				return
			game.spawn(1,p.position+Vector3(-.29,.109,-8.311))
		162:picture("scuttler")
		194:
			if clump.footprint[5].w<.8:
				done(false,"animal grass contact")
				return
		217:
			print("BANK steps=",clump.paces," rustles=",clump.rustles," kicks=",clump.leaves.moved," shrubs=",clump.briar.count," at=",p.position)
			done(clump.rustles>0 and clump.footprint[1].w<.03 and clump.footprint[0].w>1.,"verge, pressure, recovery, footsteps, predator")

func test_canopy_run():
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=57.
		game.wave=4
		game.objective_t=0.
	p.arms.visible=false
	var ratio:=clampf(float(frame-21)/492.,.0,1.)
	var at:=Vector3(30.886+sin(ratio*PI)*.441,7.931,-81.661-26.72*ratio)
	at.y=game.world.street.grade(at)+.069
	p.position=at
	p.velocity=Vector3.ZERO
	face(Vector3(35.52,13.716,-108.52))
	if frame>=21 and (frame-21)%4==0:
		picture("crown%03d"%((frame-21)/4))
	if frame==515:
		done(p.position.z< -108.1 and p.hp>99.,"approach under moving crown")

func test_grove():
	var trees=game.world.grove
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=57.
		game.wave=4
		game.objective_t=0.
		if trees.centres.size()<48 or trees.spots.size()!=trees.centres.size():
			done(false,"no street trees")
			return
		p.position=trees.centres[0]+Vector3(2.427,.16,.03)
		p.velocity=Vector3.ZERO
	var centre:Vector3=trees.centres[0]
	face(p.cam.global_position-Vector3(1.,.091,.0))
	match frame:
		24:
			var aimed:Vector3=p.cam.global_position
			var struck:Dictionary=p.trace(aimed,Vector3.LEFT)
			var beside:Dictionary=p.trace(aimed+Vector3.BACK*.91,Vector3.LEFT)
			if not struck or struck.collider!=trees.details or aimed.distance_to(struck.position)>2.43:
				done(false,"no bole")
				return
			if beside and aimed.distance_to(beside.position)<2.956:
				done(false,"branch blocks gap")
				return
			mouse(true)
			mouse(false)
		43:
			picture("target")
			if game.marks.size()!=1:
				done(false,"bark bullet scar")
				return
			key(KEY_W,true)
		103:
			picture("stop")
			var gap:=Vector2(p.position.x-centre.x,p.position.z-centre.z).length()
			if gap<.39 or gap>.817 or p.position.x<centre.x:
				done(false,"walk through tree "+str(gap))
				return
			key(KEY_W,false)
			key(KEY_A,true)
		125:
			key(KEY_A,false)
			key(KEY_W,true)
		151:
			key(KEY_W,false)
			picture("bypass")
		162:done(p.position.x<centre.x-.576 and p.is_on_floor(),"bark, walk obstruction and side gap")
func test_heat():
	var network=game.world.heatmain
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=52.
		game.wave=4
		game.objective_t=0.
		p.position=Vector3(51.241,7.976,-53.774)
		p.velocity=Vector3.ZERO
	var gaze:=Vector3(.0,.11,1.)
	face(p.cam.global_position+gaze)
	match frame:
		17:
			for ray in [[40.913,9.54,-46.481,Vector3.FORWARD,true],[50.093,9.47,-46.481,Vector3.FORWARD,true],
					[42.437,9.211,-47.646,Vector3.UP,true],[44.821,9.222,-48.346,Vector3.UP,true],
					[54.47,9.461,-58.003,Vector3.UP,true],[45.446,9.226,-47.339,Vector3.FORWARD,false]]:
				var o:=Vector3(ray[0],ray[1],ray[2])
				var hit:Dictionary=p.trace(o,ray[3])
				var hv:bool=hit and hit.collider==network.details and o.distance_to(hit.position)<4.341
				if hv!=ray[4]:
					done(false,"pier or pipe test "+str(ray))
					return
			key(KEY_W,true)
		49:picture("through")
		78:picture("behind")
		113:
			if p.position.z< -48.347 or not p.is_on_floor():
				done(false,"forward across pipe")
				return
			key(KEY_W,false)
			key(KEY_S,true)
		164:picture("back")
		212:key(KEY_S,false)
		222:
			if p.position.z> -53.226:
				done(false,"return through bramble")
				return
			p.position=Vector3(50.093,7.94,-46.229)
			p.velocity=Vector3.ZERO
		246:key(KEY_S,true)
		291:
			key(KEY_S,false)
			var gap:float=p.position.z+48.
			done(gap>.853 and gap<1.334,"pipes and supports, forward and reverse, concrete cover")


func test_lights():
	var network=game.world.overhead
	var lamp=network.lamps[0]
	if frame==1:
		game.set_stage(game.COURT)
		game.elapsed=53.
		game.wave=4
		game.objective_t=0.
		p.position=Vector3(43.153,7.89,-42.638)
		p.velocity=Vector3.ZERO
	var aim:Vector3=lamp.to_global(Vector3(.0,-.116,.0))
	if frame>=62:aim=network.posts[0].to_global(Vector3(.0,1.313,.327))
	face(aim)
	match frame:
		13:
			picture("lit")
			if network.contacts<20 or network.lamps.size()!=7 or lamp.shattered or lamp.light.light_energy<7.:
				done(false,"no overhead power")
				return
		21:
			var start:Vector3=p.cam.global_position
			var struck:Dictionary=p.trace(start,start.direction_to(aim))
			if not struck or struck.collider!=lamp:
				done(false,"fixture hidden "+str(struck))
				return
			mouse(true)
			mouse(false)
		26:
			picture("shower")
			if not lamp.shattered or lamp.bowl.visible or lamp.light.visible or lamp.collision_layer!=0 or game.scatter.fragments.size()<41:
				done(false,"burst")
				return
		32:picture("arc")
		57:
			picture("blackout")
			if is_instance_valid(lamp.flash) or not network.lamps[1].light.visible:
				done(false,"flash or parallel circuit")
				return
			var start:Vector3=p.cam.global_position
			var cover:Dictionary=p.trace(start,start.direction_to(aim))
			if not cover or cover.collider!=network.details:
				done(false,"reflector missing")
				return
		71:
			mouse(true)
			mouse(false)
		151:
			done(game.scatter.break_count==1 and p.total_shots==2 and lamp.shattered and not network.lamps[1].shattered and game.marks.size()==1,"overhead wiring, live lamp, burst, fuse box and isolated blackout")


func test_river():
	var water=game.world.water
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=68.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.824,7.83,-143.656)
		p.velocity=Vector3.ZERO
	var aim:=Vector3(31.3,7.053,-148.368)
	face(aim)
	match frame:
		13:
			picture("still")
			var from:Vector3=p.cam.global_position
			var struck:Dictionary=p.trace(from,from.direction_to(aim))
			if not struck or struck.collider!=water.channel or absf(struck.position.y-water.RIVER)>.021:
				done(false,"no river hit "+str(struck))
				return
			mouse(true)
			mouse(false)
		22:picture("fountain")
		34:
			picture("wave")
			if water.splashes!=1 or water.shots_river!=1 or game.marks.size()!=0:
				done(false,"pistol splash")
				return
			tap(KEY_2)
		71:
			mouse(true)
			mouse(false)
		80:picture("pellets")
		96:
			if p.total_shots!=2 or water.shots_river!=2 or water.splashes<2 or water.splashes>6:
				done(false,"pellets")
				return
		196:
			picture("quiet")
			if water.ready_tex:
				for entry in water.ripples:
					if entry.w>.001:
						done(false,"unexpired ripple")
						return
			done(game.marks.is_empty() and game.scatter.lists[0].is_empty(),"river surface, pistol and shot, no decals, wake expiry")


var fairway:PhysicsShapeQueryParameters3D
var ran_under:=false
var cleared:=false

func test_bridge():
	var w=game.world
	var bridge=w.bridge
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=69.
		game.wave=4
		game.objective_t=0.
		p.position=Vector3(30.093,7.826,-140.627)
		p.velocity=Vector3.ZERO
		fairway=PhysicsShapeQueryParameters3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(6.63,10.06,17.76)
		fairway.shape=box
		fairway.collision_mask=16
		fairway.exclude=[w.water.channel.get_rid(),w.ferry.details.get_rid()]
	var boat:Node3D=w.ferry
	var look:Vector3=w.SIGNAL if frame<58 else Vector3(30.4,16.337,-202.)
	face(look)
	if frame==14:
		if bridge.boards.size()!=2 or bridge.piers.size()!=8 or bridge.spans.size()!=6:
			done(false,"truss count")
			return
		for ray in [[.0,6.167,5.239,36.],[.0,8.429,bridge.FOOT,36.],[-21.,13.645,bridge.FOOT,26.],
				[5.933,19.614,bridge.FOOT,27.],[bridge.SPAN,2.597,bridge.FOOT,31.]]:
			var q:=Vector3(bridge.FIRST+ray[0],ray[1],ray[2])
			var target:Vector3=bridge.to_global(q)
			var from:Vector3=bridge.to_global(q+Vector3.BACK*ray[3])
			var test:Dictionary=p.trace(from,from.direction_to(target))
			if not test or test.collider!=bridge.details:
				done(false,"no bridge steel "+str(ray))
				return
		var point:Vector3=bridge.to_global(Vector3(-7.,6.,19.))
		var delta:Vector3=-bridge.global_basis.z
		var channel:Dictionary=p.trace(point,delta)
		if channel and channel.collider==bridge.details:
			done(false,"closed crossing")
			return
		picture("signal_box")
		tap(KEY_E)
	if frame==23 and game.stage!=game.RESCUE:
		done(false,"failed to signal")
		return
	if game.stage==game.RESCUE:
		var centre:Vector3=bridge.to_local(boat.global_position)
		if frame%4==0:
			var tow:=boat.global_transform
			tow.origin.y=bridge.RIVER+5.046
			fairway.transform=tow
			var inv:=tow.affine_inverse()
			if bridge.crossing_cables.is_empty():
				done(false,"no overhead wire heights")
				return
			for q in bridge.crossing_cables:
				var pos:Vector3=inv*q
				if absf(pos.x)<3.447 and absf(pos.z)<8.92 and pos.y<5.107:
					done(false,"mast fouls wire "+str(pos))
					return
			for info in p.get_world_3d().direct_space_state.intersect_shape(fairway,8):
				if info.collider==bridge.details:
					done(false,"hull intersects truss "+str(centre))
					return
		if not ran_under and centre.z>.0:
			ran_under=true
			print("SHIP local crossing ",centre)
			picture("crossing")
		if ran_under and centre.z>10.33:cleared=true
	if frame in [78,146,224,351,518,623]:
		picture("tug"+str(frame))
	if game.boarding.ready and boat.pilot.running_time>=boat.pilot.FINISH:
		done(cleared and ran_under and boat.position.distance_to(w.FERRY_LAST)<.372,"signal, concrete and steel, ship passage, arrival")
	elif frame>1881:
		done(false,"no mooring")

var frozen:=.0
func test_harbor():
	var w=game.world
	var port=w.harbor
	var hills=w.uplands
	var fog=w.water_mist
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=72.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.341,7.823,-143.64)
		p.velocity=Vector3.ZERO
	face(Vector3(29.,16.22,-211.46))
	if frame==12:
		if port.crane_centres.size()!=2 or port.summits<13 or port.buildings.size()!=10:
			done(false,"missing port structures")
			return
		var woods:=0
		var tiles:=0
		for item in hills.get_children():
			if item is MultiMeshInstance3D:woods+=item.multimesh.instance_count
			if item is MeshInstance3D:tiles+=1
			if not item.layers&32:
				done(false,"bank reflection")
				return
		if tiles<55 or woods!=hills.count or woods<19000:
			done(false,"shore heights and woodland distribution")
			return
		print("BANK terrain ",tiles," cells, ",woods," trees, ",port.summits," skyline buildings")
		if fog.count!=2097152 or (w.water.ready_tex and (not fog.active or not fog.sheet.layers&32 or not fog.density)):
			done(false,"density data or mirror mask")
			return
		for rec in [["Coal7",-1.,13.14],["Grain8",-1.,13.15],["Collier",13.46,3.8]]:
			var object:Node3D=port.buildings[rec[0]]
			var a:Vector3=object.to_global(Vector3(rec[1],rec[2],28.))
			var hit:Dictionary=p.trace(a,-object.global_basis.z)
			if not hit or hit.collider!=port.details:
				done(false,"ray missed "+rec[0])
				return
		picture("channel")
	if frame==26:
		frozen=w.water.timer
		tap(KEY_ESCAPE)
	if frame==38:
		if game.mode!=game.PAUSE or w.water.timer!=frozen:
			done(false,"water in pause")
			return
		tap(KEY_ESCAPE)
	if frame==97:
		picture("mist")
		if w.water.ready_tex:
			if w.water.timer<=frozen or fog.fog.get_shader_parameter("wind_time")<=frozen:
				done(false,"mist drift")
				return
		done(game.mode==game.PLAY,"harbor structures and hull, high bank, haze, pause and reflection layers")

func test_shallows():
	var w=game.world
	var train=w.drowned
	var rail:Node3D=train.rail
	var window=train.panes.CoachR8
	var hole=train.panes.CabR
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=73.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.42,7.823,-143.63)
		p.velocity=Vector3.ZERO
	var aim:Vector3=window.to_global(window.on_sheet(.491,.551))
	face(aim)
	if frame==12:
		var end:Vector3=rail.to_global(Vector3(.0,3.187,.0))
		var bow:Vector3=rail.to_global(Vector3(train.LEN,.0,.0))
		if end.y>w.water.RIVER or bow.y<w.water.RIVER+.39:
			done(false,"grounding angle")
			return
		var point:=rail.to_global(Vector3(17.8,1.677,4.412))
		var hit:Dictionary=p.trace(point,-rail.global_basis.z)
		if not hit or hit.collider!=train.details:
			done(false,"cab sheet")
			return
		for u in [hole.hole_uv,hole.guaranteed_rim]:
			point=hole.to_global(hole.on_sheet(u.x,u.y))+hole.global_basis.z*.022
			if u==hole.guaranteed_rim:
				var wiper:Dictionary=p.trace(point+hole.global_basis.z*.111,-hole.global_basis.z)
				if not wiper or wiper.collider!=train.details or hole.to_local(wiper.position).z<.047:
					done(false,"no wiper over glass")
					return
			hit=p.trace(point,-hole.global_basis.z)
			print("CAB ",u," glass ",hit and hit.collider==hole)
			if (hit and hit.collider==hole)!=(u==hole.guaranteed_rim):
				done(false,"cab hole")
				return
		for i in 91:
			var a:Vector4=w.Pilot.helm(w.Pilot.Run.ARRIVAL*i/90.)
			for j in 17:
				var b:Vector3=rail.to_global(Vector3(j*train.LEN/16.,1.,.0))
				var v:=Vector2(b.x-a.x,b.z-a.y)
				if v.length()<12.84:
					done(false,"car blocks ferry")
					return
		print("TIDE rear ",end.y," bow ",bow.y," water ",w.water.RIVER)
	if frame==16:
		var origin:Vector3=p.cam.global_position
		var hit:Dictionary=p.trace(origin,origin.direction_to(aim))
		if not hit or hit.collider!=window:
			print("Aim ",aim," from ",origin," result ",hit)
			done(false,"quay to glass")
			return
		picture("porthole")
		mouse(true)
		mouse(false)
	if frame==23:
		picture("flurry")
		if not window.clear:
			done(false,"pier shot")
			return
	if frame==43:picture("rings")
	if frame==88:
		print("GLASS in water ",game.scatter.shards_in_water)
		done(p.total_shots==1 and game.scatter.shards_in_water>=92 and game.scatter.fragments.is_empty(),"grounded car, rail shell, clearance and window shot from pier")

# Offline river survey for Tools/river_field.py. All triangles are transformed
# from the final world placements, including individual MultiMesh instances.
const BAKE_ZONE:=AABB(Vector3(-124.,5.73,-387.),Vector3(336.,77.,259.))
var bake_count:=0
var bake_triangles:={}
func test_floodchart():
	if frame!=2:return
	if not OS.has_feature("editor"):
		done(false,"survey needs project sources")
		return
	var dir:=ProjectSettings.globalize_path("res://../QA/Basin")
	DirAccess.make_dir_recursive_absolute(dir)
	var stream:=FileAccess.open(dir+"/river.bin",FileAccess.WRITE)
	var world=game.world
	stream.store_buffer(PackedVector3Array([world.sun.global_basis.z,Vector3(.0,world.water.RIVER,.0)]).to_byte_array())
	# Mirror receivers do not appear in the reflection, but still cast shadows.
	survey_mesh(stream,world.pontoon.parts.Treads,world.pontoon.global_transform)
	for item in world.river.find_children("*","GeometryInstance3D",true,false):
		if not item.layers&32 or item.layers==32:continue
		if world.ferry.is_ancestor_of(item) or world.red_signal.is_ancestor_of(item):continue
		if world.migration.is_ancestor_of(item):continue
		if item in [world.dispenser.cap,world.dispenser.handle]:continue
		if world.water_mist.is_ancestor_of(item) or world.buoy.is_ancestor_of(item) or world.reeds.is_ancestor_of(item):continue
		if world.uplands.is_ancestor_of(item) and item is MultiMeshInstance3D:continue
		if item.get_parent() in world.quay.lamps:continue
		if item.get_parent() in world.terminal.hall.booking.panes:continue
		if world.terminal.hall.booking.crane.is_ancestor_of(item) or p.arms.promise.source.is_ancestor_of(item):continue
		if item.get_parent() in world.terminal.hall.roots or item.get_parent() in world.terminal.hall.lamps:continue
		if item is MultiMeshInstance3D:
			var group:MultiMesh=item.multimesh
			var placements:Array=item.get_meta("survey",[])
			for i in group.instance_count:
				var placement:Transform3D=placements[i] if placements.size()==group.instance_count else group.get_instance_transform(i)
				var xf:Transform3D=item.global_transform*placement
				survey_mesh(stream,group.mesh,xf)
		elif item is MeshInstance3D:
			survey_mesh(stream,item.mesh,item.global_transform)
	stream.close()
	bake_triangles.clear()
	done(bake_count>72000,"offline river survey, vertices "+str(bake_count))
func survey_mesh(stream:FileAccess,shape:Mesh,xf:Transform3D):
	if not shape or not BAKE_ZONE.intersects(xf*shape.get_aabb()):return
	if not bake_triangles.has(shape):bake_triangles[shape]=shape.get_faces()
	var points:PackedVector3Array=xf*bake_triangles[shape]
	stream.store_buffer(points.to_byte_array())
	bake_count+=points.size()
var peak_blink:=.0
var peak_swing:=.0
var minimum_blink:=1.
var held_buoy:=Vector3.ZERO
func test_bell_buoy():
	var w=game.world
	var buoy=w.buoy
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=66.3
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.42,7.823,-143.497)
		p.velocity=Vector3.ZERO
	if frame==5:
		if w.breakwater.marks.size()<49 or w.breakwater.festoons<15:
			done(false,"wood pilings missing")
			return
		for pile in w.breakwater.marks:
			if Vector2(pile.x,pile.z).distance_to(Vector2(buoy.PATCH.x,buoy.PATCH.z))<4.2:
				done(false,"swing clearance")
				return
		for key1 in ["buoy","toll","floatiron"]:
			if not game.sfx.sounds.has(key1):
				done(false,"no chime "+key1)
				return
	var f:Node3D=buoy.bell
	var aim:=f.to_global(Vector3(.047,-.421,.0))
	if frame>=234:
		f=buoy.marker
		aim=f.to_global(Vector3(.0,.394,1.164))
	if frame>=288:
		f=buoy.beacon
		aim=f.to_global(Vector3(.052,-.026,.091))
	face(aim)
	peak_swing=maxf(peak_swing,absf(buoy.clapper.rotation.x))
	if not buoy.shattered:
		peak_blink=maxf(peak_blink,buoy.blink)
		minimum_blink=minf(minimum_blink,buoy.blink)
	if frame==31:
		held_buoy=buoy.global_position
		tap(KEY_ESCAPE)
	if frame==53:
		if game.mode!=game.PAUSE or held_buoy!=buoy.global_position:
			done(false,"buoy in pause")
			return
		tap(KEY_ESCAPE)
	if frame==151:
		print("FLOAT natural ",buoy.rings," heave ",buoy.crest," peak swing ",peak_swing)
		if buoy.rings<1 or buoy.crest<.031 or peak_swing<.364:
			done(false,"no roll or chime")
			return
	if frame in [27,162,200,249,299,321,352]:
		picture("float"+str(frame))
	if frame in [194,252,304]:
		var origin:Vector3=p.cam.global_position
		var hit:Dictionary=p.trace(origin,origin.direction_to(aim))
		print("FLOAT aim ",frame," at ",f.name," hit ",hit.collider.name if hit else "-", " channel ",buoy.blink)
		if not hit or hit.collider!=f:
			done(false,"obscured "+f.name)
			return
		mouse(true)
		mouse(false)
	if frame==419:
		print("FLOAT hits ",buoy.blows," body ",buoy.jolts," blown ",buoy.shattered," flash ",minimum_blink,"-",peak_blink)
		var contacts:bool=buoy.blows==1 and buoy.jolts==1 and buoy.shattered
		var lens_off:bool=buoy.blink==.0 and not buoy.light.visible and not buoy.lens.visible
		done(contacts and lens_off and peak_blink>.831 and minimum_blink<.159 and p.total_shots==3,"wave, bronze, drum and Fresnel lens")
func test_pontoon():
	var board=game.world.pontoon
	var reeds=game.world.reeds
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=63.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.03,7.877,-131.42)
		p.velocity=Vector3.ZERO
	var angle:=-.256
	if frame>50 and frame<157:angle=-.54
	if frame>=211 and frame<435:angle=-.08
	face(p.cam.global_position+Vector3(.0,angle,-1.))
	# The last 0.43 m of the return climb the sloped lip of the concourse.
	var lip:=clampf(.072+tan(.168)*(p.position.z+131.11),.0,.072)
	if frame>19 and (absf(p.position.y-7.718-lip)>.039 or not p.is_on_floor()):
		done(false,"pier footing")
		return
	if frame==17:
		for sound in ["jetty0","jetty1","jetty2","jetty3","lapping0","lapping1","creak0","creak1","creak2"]:
			if not game.sfx.sounds.has(sound):
				done(false,"no sound "+sound)
				return
		if not board.settled or not board.surf[0] or not board.surf[1] or board.fall.count_leaves<168 or not reeds.active or reeds.foreground<253 or reeds.count<527:
			print("strands ",reeds.foreground," clumps ",reeds.count," leaves ",board.fall.count_leaves)
			done(false,"bank, no reeds or leaves")
			return
		var solid:=0
		var clear:=0
		var space=p.get_world_3d().direct_space_state
		for i in 168:
			var at:Vector3=board.BASE+Vector3(-1.448+i*.005,.193,-5.224)
			var ray:=PhysicsRayQueryParameters3D.create(at,at+Vector3.DOWN*.41,16)
			var result:Dictionary=space.intersect_ray(ray)
			if not result:clear+=1
			elif result.collider==board.details:solid+=1
		print("DECK rays through slit ",clear," on plank ",solid," clumps ",reeds.count," leaves ",board.fall.count_leaves)
		if clear<2 or solid<142:
			done(false,"no plank gap or no boards")
			return
		game.world.reeds.wash(Vector3(33.754,7.063,-140.112))
	if frame==21:
		if reeds.breeze.y<.46:
			done(false,"reeds unresponsive")
			return
		key(KEY_W,true)
	if frame==81:key(KEY_SHIFT,true)
	if frame==210:
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		if absf(p.position.z+144.023)>.094 or board.paces<7 or board.crackles<1 or reeds.breeze.y>.012:
			done(false,"pier edge or sound "+str([p.position,board.paces,board.crackles,reeds.breeze]))
			return
	if frame in [31,83,142,213,286,359,446,531]:picture("walk"+str(frame))
	match frame:
		223:key(KEY_S,true)
		305:key(KEY_S,false)
		314:key(KEY_D,true)
		372:
			if absf(p.position.x-31.96)>.055:
				done(false,"east side")
				return
			key(KEY_D,false)
		375:key(KEY_A,true)
		458:
			if absf(p.position.x-28.04)>.055:
				done(false,"west side")
				return
			key(KEY_A,false)
		464:key(KEY_D,true)
		497:key(KEY_D,false)
		506:key(KEY_S,true)
		638:
			key(KEY_S,false)
			print("DECK paces ",board.paces," knocks ",board.crackles," disturbed ",board.fall.kicks)
			done(p.position.z> -132. and not board.crossing(p.position) and board.paces>19 and board.fall.kicks>0,
				"out and back, kicking leaves, reed wash, bullet gaps, all three edges")

func test_quay():
	var quay=game.world.quay
	var left=quay.lamps[0]
	var right=quay.lamps[1]
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=61.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.056,7.838,-132.183)
		p.velocity=Vector3.ZERO
	var aim:Vector3=left.global_position
	if frame>=64:aim=right.global_position
	if frame>=126:
		var s:=1. if frame<273 or frame>=542 else -1.
		aim=p.cam.global_position+Vector3(s,-.107,.0)
	face(aim)
	if frame>21 and (absf(p.position.y-7.718)>.036 or not p.is_on_floor()):
		done(false,"no quay footing")
		return
	if frame==16:
		if quay.screen_count<17 or quay.paving_count<182 or left.shattered or right.shattered or not left.light.visible:
			done(false,"terminal furniture")
			return
		var steel:=0
		var gap:=0
		var space=p.get_world_3d().direct_space_state
		for i in 168:
			var start:Vector3=quay.BASE+Vector3(2.712+.01*i,.543,1.012)
			var ray:=PhysicsRayQueryParameters3D.create(start,start+Vector3.FORWARD*.88,16)
			var hit:Dictionary=space.intersect_ray(ray)
			if not hit:gap+=1
			elif hit.collider==quay.details:steel+=1
		print("QUAY open ",gap," iron ",steel," paving ",quay.paving_count)
		if gap<71 or steel<16:
			done(false,"railing")
			return
	if frame in [31,82]:
		var origin:Vector3=p.cam.global_position
		var hit:Dictionary=p.trace(origin,origin.direction_to(aim))
		var lens=left if frame==31 else right
		if not hit or hit.collider!=lens:
			done(false,"lantern blocked "+str(hit))
			return
		mouse(true)
		mouse(false)
	if frame in [22,35,75,85,134,221,377,483]:picture("landing"+str(frame))
	match frame:
		52:
			if not left.shattered or right.shattered or left.light.visible or not right.light.visible or left.collision_layer!=0:
				done(false,"quay lamps in series")
				return
		124:
			if not right.shattered or p.total_shots!=2 or is_instance_valid(right.flash):
				done(false,"second light")
				return
		134:
			key(KEY_W,true)
			key(KEY_SHIFT,true)
		259:
			key(KEY_W,false)
			print("QUAY east ",p.position)
			if absf(p.position.x-40.34)>.14:
				done(false,"east approach")
				return
		284:key(KEY_W,true)
		531:
			key(KEY_W,false)
			print("QUAY west ",p.position)
			if absf(p.position.x-19.66)>.14:
				done(false,"west approach")
				return
		553:key(KEY_W,true)
		659:
			key(KEY_W,false)
			key(KEY_SHIFT,false)
		685:
			print("QUAY leaves ",quay.autumn.count_leaves," disturbances ",quay.autumn.kicks)
			done(absf(p.position.x-30.)<.719 and quay.autumn.kicks>0,
				"quay footing, both lamp circuits, open ironwork, collapse at each end")

var clock_before:=.0
var suspended:=Vector3.ZERO
var highest_step:=.0
var last_walk_y:=.0
func test_terminal():
	var t=game.world.terminal
	var hall=t.hall
	var lamp=hall.lamps[0]
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=61.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.725,7.916,-116.942)
		p.velocity=Vector3.ZERO
	var aim:Vector3=p.cam.global_position+Vector3(.0,-.071,-1.)
	if frame>=147 and frame<=184:
		aim=t.HOME+Vector3(.617,.074,1.076)
	elif frame>184 and frame<232:
		aim=lamp.to_global(Vector3(.119,.184,.131))
	elif frame>=414:
		aim=p.cam.global_position+Vector3(.0,.034,1.)
	face(aim)
	if frame>17:
		highest_step=maxf(highest_step,absf(last_walk_y-p.position.y))
		if absf(p.position.y-7.72)>.143 or highest_step>.103:
			done(false,"terminal step "+str(highest_step))
			return
	last_walk_y=p.position.y
	if frame in [21,93,131,166,211,247,311,389,456,517,581]:
		picture("terminal"+str(frame))
	match frame:
		23:
			if t.panels.size()!=4 or t.bays!=24 or t.faces.size()!=3 or t.hands[0].size()!=3:
				done(false,"clock and mosaics")
				return
			for i in 3:
				if absf(t.hands[0][i].rotation.z-t.hands[1][i].rotation.z)>.001 or absf(t.hands[0][i].rotation.z-t.hands[2][i].rotation.z)>.001:
					done(false,"clocks differ")
					return
			clock_before=t.hands[0][2].rotation.z
			suspended=lamp.global_position
			tap(KEY_ESCAPE)
		51:
			if game.mode!=game.PAUSE or suspended!=lamp.global_position or clock_before!=t.hands[0][2].rotation.z:
				done(false,"clock or pendant not paused")
				return
			tap(KEY_ESCAPE)
		63:key(KEY_W,true)
		144:
			key(KEY_W,false)
			if absf(t.hands[0][2].rotation.z-clock_before)<.029 or suspended.distance_to(lamp.global_position)<.011:
				done(false,"clock or lamp motion")
				return
			if capture and not hall.water_light:
				done(false,"no floor mirror")
				return
		199:
			var origin:Vector3=p.cam.global_position
			var underside:Vector3=lamp.to_global(Vector3(.0,-.458,.0))
			var result:Dictionary=p.trace(origin,origin.direction_to(underside))
			if not result or result.collider!=hall.roots[0]:
				done(false,"no protection below glass")
				return
		160,207:
			var origin:Vector3=p.cam.global_position
			var result:Dictionary=p.trace(origin,origin.direction_to(aim))
			var target1=lamp if frame==207 else hall.bulk
			print("HALL ",frame," at ",p.position," aim ",aim," hit ",result.collider.name if result else "-")
			if not result or result.collider!=target1:
				done(false,"obscured "+str(result))
				return
			mouse(true)
			mouse(false)
		177:
			if hall.strikes!=1 or not game.marks.is_empty():
				done(false,"wet tiles")
				return
		238:
			if not lamp.shattered or hall.lamps[1].shattered or lamp.light.visible or lamp.collision_layer!=0:
				done(false,"pendant glass")
				return
			key(KEY_W,true)
		403:
			key(KEY_W,false)
			if p.position.z> -131.67 or p.position.z< -133.61:
				done(false,"gallery obstructed")
				return
		429:
			key(KEY_W,true)
			key(KEY_SHIFT,true)
		602:
			key(KEY_SHIFT,false)
			key(KEY_W,false)
		619:
			print("VAULT wet steps ",hall.walked," jump ",highest_step," hits ",hall.strikes," at ",p.position)
			done(p.position.z> -117.633 and hall.walked>=3 and p.total_shots==2 and p.is_on_floor(),
				"both clocks, pause, thresholds, splash, shattered lantern and return")


var note_progress:=.0
func test_booking():
	var t=game.world.terminal
	var booking=t.hall.booking
	var note=p.arms.promise
	var desk:Node3D=booking.desk
	var pane=booking.panes[2]
	var look:Vector3=note.source.global_position
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=74.
		game.objective_t=0.
		game.wave=4
		var distance:=1.694
		if trace_preset=="near":distance=.928
		elif trace_preset=="far":distance=2.14
		p.position=desk.to_global(Vector3(-.237,.092,distance))
		p.velocity=Vector3.ZERO
	if frame<26:look=p.cam.global_position+Vector3.RIGHT
	elif frame>163 and frame<238:
		look=pane.to_global(pane.on_sheet(pane.guaranteed_rim.x,pane.guaranteed_rim.y))
	face(look)
	if frame in [27,38,53,56,63,69,75,99,107,117,127,137,156,182,193,201,224,283,311,346,367]:
		picture("fold"+str(frame))
	match frame:
		22:
			if game.prompt!="" or booking.panes.size()!=20 or booking.benches.size()!=4 or booking.drift.count_leaves<180:
				done(false,"office setup and direction "+str([booking.panes.size(),booking.benches.size(),booking.drift.count_leaves]))
				return
		37:
			if "Развернуть" not in game.prompt:
				done(false,"no note prompt")
				return
		40:tap(KEY_E)
		69:
			if note.source.visible or not note.active or not game.busy:
				done(false,"did not pick up note")
				return
		76:
			note_progress=note.unfold
			tap(KEY_ESCAPE)
		94:
			if note_progress!=note.unfold or note.unfold<.01 or note.unfold>=.99 or game.mode!=game.PAUSE:
				done(false,"pause while unfolding")
				return
			tap(KEY_ESCAPE)
		125:
			if not note.finished or note.unfold<.99 or not note.visible or "Положить" not in game.prompt:
				done(false,"not unfolded")
				return
			mouse(true)
			mouse(false)
		162:
			if note.active or game.busy or not note.source.visible or p.total_shots!=0:
				done(false,"put down note")
				return
		192:
			var eye:Vector3=p.cam.global_position
			var hit:Dictionary=p.trace(eye,eye.direction_to(look))
			print("BOOKING aim ",look," player ",p.position," hit ",hit.collider.name if hit else "-")
			if not hit or hit.collider!=pane:
				done(false,"frame blocks hit on pane")
				return
			mouse(true)
			mouse(false)
		229:
			if not pane.clear or pane.collision_layer!=0 or p.total_shots!=1:
				done(false,"ticket office window")
				return
		242:tap(KEY_E)
		311:
			if not note.active or not game.busy:
				done(false,"reread")
				return
			key(KEY_S,true)
		351:key(KEY_S,false)
		411:
			done(not note.active and note.source.visible and not game.busy and game.prompt=="" and p.is_on_floor(),
				"two folds, direction, pause, gloved grip, close, window and walk away")


var pull_angle:=.0
var launches:=0
var aim_mark:=Vector3.ZERO
func test_pull():
	var w=game.world
	var post=w.dispenser
	var glove=p.arms.pull
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=74.
		game.objective_t=0.
		game.wave=4
		var point:=Vector3(-.022,.03,1.332)
		match trace_preset:
			"near":point=Vector3(-.085,.03,.815)
			"far":point=Vector3(.158,.03,1.947)
			"side":point=Vector3(-.773,.03,1.231)
			"other":point=Vector3(1.002,.03,1.182)
			"away":point=Vector3(.163,.03,1.541)
		p.position=post.to_global(point)
		p.velocity=Vector3.ZERO
		game.sfx.event.connect(func(k):if k=="launch":launches+=1)
		aim_mark=post.to_global(Vector3(.0,1.032,.359))
	var look:=aim_mark
	if frame<26:look=p.cam.global_position+post.global_basis.z
	if trace_preset=="away" and frame>63:
		look=p.cam.global_position+post.global_basis.z
	if frame>94 and trace_preset!="away":
		look=post.muzzle()+Vector3(0,1.,-5.)
	if frame>102:look=Vector3(29.,14.16,-184.)
	if frame>124:look=Vector3(26.128,8.,-155.)
	face(look)
	if frame in [27,38,47,51,55,59,61,64,78,83,87,90,94,96,98,101,103,109,113,126,131,164]:
		picture("pull"+str(frame))
	match frame:
		22:
			if game.prompt!="" or post.reachable(post.to_global(Vector3(.0,1.634,-.872)),post.global_basis.z):
				done(false,"operated from behind")
				return
			var far:Vector3=post.to_global(Vector3(.0,1.638,2.52))
			if post.reachable(far,far.direction_to(look)):
				done(false,"distance limit")
				return
		37:
			if "сигнал" not in game.prompt:
				done(false,"no signal prompt at "+str(post.to_local(p.position)))
				return
			var eye:Vector3=p.cam.global_position
			var direct:Dictionary=p.trace(eye,eye.direction_to(post.grip()))
			if not direct or direct.collider!=post.details:
				done(false,"grip collision")
				return
		42:tap(KEY_E)
		63:
			if game.stage!=game.RESCUE or not game.busy or not glove.visible or not post.started:
				done(false,"no hand")
				return
			print("HANDLE ",post.grip()," CAMERA ",p.cam.global_position," GLOVE ",glove.rig.global_position)
			if glove.rig.global_position.distance_to(post.grip())>.003:
				done(false,"not touching")
				return
		65:
			if trace_preset=="away" and (not glove.stopped or glove.visible):
				done(false,"turning away did not release")
				return
			pull_angle=post.handle.rotation.x
			tap(KEY_ESCAPE)
		78:
			if pull_angle!=post.handle.rotation.x or pull_angle<=post.REST or pull_angle>=post.DOWN or game.mode!=game.PAUSE:
				done(false,"slip during pause")
				return
			tap(KEY_ESCAPE)
		85:
			tap(KEY_E)
			mouse(true)
			mouse(false)
		93:
			if launches!=0 or not post.pulled or w.flare.visible or post.pilot.light_energy>.013:
				done(false,"ignition order")
				return
			if not glove.clasped and trace_preset!="away":
				done(false,"fingers separated")
				return
		107:
			tap(KEY_E)
			if not w.flare.visible or not post.launched or launches!=1 or p.total_shots!=0:
				done(false,"one red flare")
				return
		135:
			if glove.visible or game.busy or not is_equal_approx(p.head.position.y,1.63):
				done(false,"glove did not withdraw")
				return
			mouse(true)
			mouse(false)
		166:
			done(p.total_shots==1 and launches==1 and post.lever_hit.global_position.distance_to(post.handle.global_position)<.002,
				"reach, pause, pilot light, pull, launch, repeated input, withdrawal and resume fire")


var tip:=Vector3.ZERO
var paused_at:=Vector3.ZERO
var apogee:=.0
var sampled:=0
func test_red_signal():
	var w=game.world
	var beam=w.red_signal
	var post=w.dispenser
	var centre:Vector3=w.flare.global_position
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=74.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.093,7.77,-140.627)
		if trace_preset=="left":p.position=post.to_global(Vector3(-.821,.03,1.361))
		if trace_preset=="near":p.position=post.to_global(Vector3(.0,.03,.851))
		p.velocity=Vector3.ZERO
		tip=post.muzzle()
		game.hud.visible=not OS.get_cmdline_user_args().has("--clean")
		print("FLIGHT mouth ",tip," flare ",beam.flight," cloud ",beam.clouds)
	var eye:Vector3=p.cam.global_position
	var objective:=Vector3(28.53,18.109,-197.1)
	if trace_preset=="track":
		objective=centre+Vector3(.0,.193,-1.62)
	if trace_preset=="long":
		objective=Vector3(35.245,14.148,-198.)
	var approach:=smoothstep(48.,66.,float(frame))
	if trace_preset!="idle" or frame<24:
		var towards:Vector3=eye.direction_to(w.SIGNAL)
		face(eye+towards.slerp(eye.direction_to(objective),approach)*8.)
	if frame==24:tap(KEY_E)
	if frame==52 and game.stage!=game.RESCUE:
		done(false,"no rescue after press")
		return
	if frame in [18,37,48,53,60,64,65,66,67,69,72,76,82,88,98,112,131,153,167,174,181,193,201,234,258,283,317,363,407,477,530,552,571,607]:
		picture("fire"+str(frame))
	if frame==143 and trace_preset=="idle":
		if not post.auto_look or not p.cam.is_position_in_frustum(centre):
			done(false,"no view of idle launch")
			return
	if frame==118 and trace_preset!="idle" and post.auto_look:
		done(false,"manual aim did not interrupt")
		return
	if frame==201:
		paused_at=centre
		tap(KEY_ESCAPE)
	if frame==223:
		if paused_at.distance_to(centre)>.001 or game.mode!=game.PAUSE:
			done(false,"unpaused red flare")
			return
		tap(KEY_ESCAPE)
	if frame>70 and w.flare.visible and centre.distance_to(tip)>.012:
		var check:=PhysicsRayQueryParameters3D.create(tip,centre,1|16,[w.water.channel.get_rid()])
		var hit:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(check)
		if hit:
			done(false,"flare struck "+str(hit.collider.get_path())+" at "+str(hit.position))
			return
		apogee=maxf(apogee,centre.y)
		tip=centre
		sampled+=1
	if beam.exploded and frame>190 and not beam.cloud.visible:
		done(false,"no lingering smoke")
		return
	if frame==639:
		print("RED FLARE ",apogee,"m down ",centre," over ",sampled," samples. Sparks ",beam.stars)
		done(beam.exploded and beam.liquid and not w.flare.visible and absf(centre.y-7.06)<.002 and apogee>24. and sampled>430 and beam.stars>427,
			"free flight, plume, burst, pause and splash")


var moored:Node3D
var spray_mark:=Vector3.ZERO
var flag_time:=.0
func test_ferry():
	var w=game.world
	var boat=w.ferry
	if frame==1:
		game.set_stage(game.RIVER)
		game.elapsed=73.
		game.objective_t=0.
		game.wave=4
		p.position=Vector3(30.42,7.77,-143.42)
		p.velocity=Vector3.ZERO
		boat.position=Vector3(31.48,7.06,-155.711)
		boat.rotation.y=1.171
	var north:Vector3=boat.to_global(Vector3(-2.703,.873,.891))
	face(north)
	if frame in [17,35,48,53,81,109,153]:picture("ship"+str(frame))
	match frame:
		13:
			if boat.portals.size()!=4 or boat.tyres.size()!=8 or boat.lamps.size()!=8:
				done(false,"ship inventory")
				return
			for view in [[Vector3(.0,1.093,12.58),Vector3(.0,1.093,6.41)],
					[Vector3(-1.183,2.573,6.177),Vector3(-1.183,2.57,3.98)],
					[Vector3(-4.783,2.27,-5.104),Vector3(-1.141,2.27,-5.104)],
					[Vector3(.0,4.794,8.296),Vector3(.0,4.794,3.697)],
					[Vector3(1.74,2.519,-.693),Vector3(2.948,2.519,-.693)]]:
				var a:Vector3=boat.to_global(view[0])
				var b:Vector3=boat.to_global(view[1])
				var ray:Dictionary=p.trace(a,a.direction_to(b))
				if not ray or ray.collider!=boat.details or ray.position.distance_to(a)>a.distance_to(b)+.03:
					done(false,"boat plate "+str(view)+" hit "+str(ray.get("position")))
					return
			if not boat.pennant.layers&32:
				done(false,"water reflection")
				return
		26:
			var eye:Vector3=p.cam.global_position
			var target:Dictionary=p.trace(eye,eye.direction_to(north))
			if not target or target.collider!=boat.details:
				done(false,"pier aim "+str(target.get("position")))
				return
			mouse(true)
			mouse(false)
		37:
			if game.marks.is_empty() or p.total_shots!=1:
				done(false,"no impact")
				return
			moored=game.marks.back()
			spray_mark=boat.to_local(moored.global_position)
			if not boat.is_ancestor_of(moored):
				done(false,"loose mark")
				return
		47:
			flag_time=boat.silk.get_shader_parameter("wind_time")
			tap(KEY_ESCAPE)
		68:
			if not is_equal_approx(boat.silk.get_shader_parameter("wind_time"),flag_time):
				done(false,"pennant pause")
				return
			tap(KEY_ESCAPE)
		159:
			if not is_instance_valid(moored) or boat.to_local(moored.global_position).distance_to(spray_mark)>.001:
				done(false,"mark left on the river")
				return
			var q:Vector3=boat.to_global(Vector3(-3.831,.871,.908))
			var test:Dictionary=p.trace(q,boat.global_basis.x)
			done(not test.is_empty() and test.collider==boat.details and test.position.distance_to(q)<1.17,
				"both hulls, apertures, wheelhouse, moorings, flag pause, motion and attached impact")
	if frame>70 and frame<141:
		boat.rotation.y+=.004
		boat.position.z+=.084


# The player waits on the far side of the obstruction. The animal has to walk
# round it. No steering inputs or transforms are supplied after placement.
const HUNT_PAIRS:=[
	["trunk",0,32.,-95.,43.53211,-76.02317,492],
	["sedan",1,31.,-106.,43.53211,-76.02317,475],
	["tree",0,34.95,-91.51,34.95,-89.33,167],
	["705",1,52.,-58.5,44.,-58.5,311],
	["705 reverse",0,44.,-58.5,52.,-58.5,429],
	["712",0,47.2,-88.,39.15,-83.,366],
	["under tanks",1,31.,-109.,43.5,-70.,618],
	["way back",0,43.53,-76.02,31.,-109.,735],
	["gardens",1,46.,-70.,52.4,-35.14,635],
	["straight",1,46.,-70.,45.,-36.,424],
	["downriver",0,30.,-112.,30.,-140.,534]
]
var hunt_failures:=[]
var chase_trace:=PackedVector3Array()
func test_hunt():
	if frame==1:
		game.wave=4
		game.set_stage(game.COURT)
	if frame<4:return
	if game.enemies.is_empty():
		if index>=HUNT_PAIRS.size():
			done(hunt_failures.is_empty(),"hunting round trees, vehicles, arches and pier. Failed "+str(hunt_failures))
			return
		var trial:Array=HUNT_PAIRS[index]
		if trace_preset.is_valid_int() and index!=trace_preset.to_int():
			index+=1
			return
		p.hp=100.
		p.hurt_cooldown=0.
		p.wound=.0
		p.velocity=Vector3.ZERO
		p.position=Vector3(trial[4],7.79,trial[5])
		var start:=Vector3(trial[2],7.79,trial[3])
		game.spawn(trial[1],start)
		chase_trace.clear()
		progress_t=frame
	var beast=game.enemies[0]
	var t:=frame-progress_t
	var record:Array=HUNT_PAIRS[index]
	var passed:bool=p.hp<100.
	face(beast.position+Vector3.UP*(1.18 if beast.kind==0 else .646))
	if t%12==1:chase_trace.append(beast.position)
	if t in [17,61,103,158,228,284] or (beast.state==beast.WINDUP and not passed):
		picture("trial%02d_"%index+("hit" if beast.state==beast.WINDUP else str(t)))
	if t==1 and index==2 and beast.clear_attack():
		done(false,"would hit through a birch")
		return
	if t%60==33:
		print("TRACK ",index," t=",t," at=",beast.position," corner=",beast.detour," reroutes=",beast.reroutes)
	if passed or t>record[6]:
		print("CHASE ",record[0]," steps=",t," reroutes=",beast.reroutes," hp=",p.hp," at=",beast.position)
		var expected_turn:=index<9
		if not passed or not beast.clear_attack() or (beast.reroutes>0)!=expected_turn:
			hunt_failures.append(record[0])
			print("MISSED ",record[0]," route=",chase_trace)
		game.enemies.clear()
		beast.queue_free()
		index+=1
