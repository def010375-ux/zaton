extends RefCounted

var v
var c
var p
var car:Node3D
var log_file:FileAccess
var errors:=[]
var firing:=false
var acted:=false
var froze:=0
var paused:=[]
var impact:=false
var crystals:=0
var profile:=""
var following:=true
var chase:=false
var wide:=false
var pane_age:=-1.
var shot:=false
var previous:=Vector3.ZERO
var step:=.0
var height:=.0
var launch_idx:=-1
var post:=0

func listen(key:String):
	if key=="crystal":crystals+=1

func setup(t):
	var game=t.game
	p=t.p
	profile=t.trace_preset
	following=not "fixed" in profile
	wide="wide" in profile
	seed(638315)
	if "rand" in profile:seed(profile.get_slice("rand",1).to_int())
	game.set_stage(game.COURT)
	game.wave=1
	game.sfx.event.connect(listen)
	game.line_t=.0
	game.objective_t=.0
	if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--vault-file=") and OS.has_feature("editor"):
			var tag:=word.trim_prefix("--vault-file=")
			if tag.is_valid_identifier():log_file=FileAccess.open("res://../QA/"+tag+".bin",FileAccess.WRITE)
	v=game.breach
	v.watch(game)
	car=v.bus
	c=v.c
	p.position=Vector3(44.,7.757,-43.117)
	if wide:p.position=Vector3(43.93,7.764,-49.993)
	if "near" in profile:p.position=Vector3(47.231,7.761,-48.964)
	if "left" in profile:p.position=Vector3(41.926,7.772,-45.068)
	if "forward" in profile:p.position=Vector3(44.34,7.77,-42.81)
	if "lamp" in profile:t.tap(KEY_F)
	if "shell" in profile:t.tap(KEY_2)
	if "auto" in profile:t.tap(KEY_3)
	p.velocity=Vector3.ZERO
	t.face(car.to_global(Vector3(.553,2.1,-5.7)) if following else p.position+Vector3(.0,1.63,-15.))
	previous=c.position

func save():
	# Store all animated joints in vehicle space. Include the transform
	# of the entire skeleton, which also changes during a fall.
	if not log_file:return
	var rig=c.rig
	var table:=PackedVector3Array()
	var space:Transform3D=car.global_transform.affine_inverse()*rig.global_transform
	for label in c.zones.tree.data.bones:
		var frame:Transform3D=space*rig.pose[label].translated_local(-rig.bind_points[label])
		table.append(frame.basis.x)
		table.append(frame.basis.y)
		table.append(frame.basis.z)
		table.append(frame.origin)
	log_file.store_float(v.age)
	log_file.store_float(1. if c.state==c.DEAD else .0)
	log_file.store_float(c.game.world.transit.wiper.angle)
	log_file.store_float(c.game.world.transit.wiper.sag)
	log_file.store_buffer(table.to_byte_array())

func sample(t):
	var g=t.game
	if c.entrance and c.state!=c.DEAD and c.state!=c.STAGED:errors.append("attack in air")
	if c.state==c.CHASE:chase=true
	if v.active and c.state!=c.DEAD and c.collision_layer!=0:errors.append("tangible in glass")
	if not c.position.is_finite() or not c.rig.focus.is_finite():errors.append("nonfinite")
	step=maxf(step,c.position.distance_to(previous))
	previous=c.position
	height=maxf(height,c.position.y-car.global_position.y)
	if v.glass.clear and pane_age<.0:pane_age=v.age
	if v.struck and not impact:
		print("BURST ",v.age," at ",v.mark_in," edge ",v.gap," state ",c.state)
		impact=true
	if not v.active:post+=1
	if launch_idx>=0:
		var offset:int=t.frame-launch_idx-froze
		if (offset%8==0 and offset<72) or (offset>=72 and offset<162 and offset%3==0) or offset in [166,187,209,221,246]:
			t.picture("throw%03d"%offset)
		if offset<=167 or (c.state==c.DEAD and c.death_t<1.244):save()
	if post==1:
		print("DOWN ",c.position," window ",v.struck," paw ",v.touched," floor ",g.world.street.grade(c.position)," time ",v.age," death ",c.death_t)

func finish(t):
	if log_file:log_file.close()
	if v.fell_in:
		if v.touched or v.struck or c.state!=c.DEAD:errors.append("died inside")
		if car.to_local(c.position).z< -5.69:errors.append("escaped dead")
	else:
		if not impact or not v.touched or v.active or crystals<1:errors.append("missing landing")
		if absf(v.mark_in.y-2.139)>.566 or absf(v.mark_in.x-.552)>.483:errors.append("pane")
		if c.state!=c.DEAD and (not chase or c.hurt_collider.disabled or not c.collision_layer):errors.append("missing chase")
		if step>.146:errors.append("motion discontinuity")
		var blade=c.game.world.transit.wiper
		if blade.strikes==0 or blade.angle> -1.191:errors.append("wiper")
	if not ("early" in profile or "break" in profile) and not v.fell_in:
		if froze!=11:errors.append("freeze")
		if not shot and absf(pane_age-v.frame_at)>.02:errors.append("timing")
	if not shot and t.game.kills>0:errors.append("unplanned kill")
	if profile=="earlyauto" and (c.state!=c.DEAD or not v.fell_in or v.struck):errors.append("failed to prevent leap")
	if profile=="midauto" and (c.state!=c.DEAD or v.fell_in or not v.touched or chase):errors.append("flight did not continue")
	if profile=="break" and (not v.glass.clear or v.shattered or crystals!=1):errors.append("pane shattered twice")
	if profile.is_empty() and (p.hp>99.99 or c.attack_count<1):errors.append("never attacked")
	var ceiling=t.game.world.transit.lamp
	if ceiling.greatest<.77 or ceiling.power>.001:errors.append("cabin lamp")
	print("WINDSCREEN peak ",height," step ",step," delay ",v.frame_at," broken ",pane_age," glass ",crystals," closest ",v.closest_to_player," death ",c.death_t," chase ",chase," shots ",p.total_shots," hits ",p.hits," ",errors)
	t.done(errors.is_empty(),"trolley concealment, glass, leap, pause, impact, landing and chase")

func tick(t):
	var n:int=t.frame
	if n==1:setup(t)
	var frame:Transform3D=c.rig.global_transform
	var look:Vector3=frame*c.rig.focus
	if following:
		var aim:Vector3=frame*c.rig.joint_at(&"Spine")
		t.face(aim.lerp(look,.537) if not v.holding else car.to_global(Vector3(.553,2.1,-5.7)))
	if n==29:t.picture("covered")
	if t.game.mode==t.game.PAUSE:
		if [c.global_transform,c.rig.focus,v.age,c.death_t,v.glass.age,t.game.world.transit.wiper.angle]!=paused:errors.append("lost pause")
		froze+=1
		if froze==11:t.tap(KEY_ESCAPE)
		return
	if v.holding and n==35 and "break" in profile:
		t.face(v.glass.to_global(v.glass.on_sheet(.741,.733)))
		t.mouse(true)
		shot=true
	if n==36:t.mouse(false)
	if n==53 and v.holding:v.start()
	if not v.holding and launch_idx<0:launch_idx=n
	if "forward" in profile and n>=52:t.key(KEY_W,n<142)
	if "retreat" in profile and n>=52:t.key(KEY_S,n<123)
	if not froze and v.active and v.age>=(1.714 if "mid" in profile else 1.45) and "early" not in profile and "break" not in profile:
		sample(t)
		paused=[c.global_transform,c.rig.focus,v.age,c.death_t,v.glass.age,t.game.world.transit.wiper.angle]
		t.tap(KEY_ESCAPE)
		return
	if v.active and not v.holding and not acted:
		var attack:=.546 if "early" in profile else (1.358 if "mid" in profile else (1.841 if "late" in profile else INF))
		if v.age>attack:
			shot=true
			acted=true
			firing=true
			t.face(look)
			t.mouse(true)
	elif firing:
		firing=false
		t.mouse(false)
	sample(t)
	if n==354:finish(t)
