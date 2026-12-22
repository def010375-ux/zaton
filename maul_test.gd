extends RefCounted

## Each trial starts a fresh encounter but uses the same player, movement
## and weapon inputs. Shields are inserted only after the swing has begun.
const CASES:=["strike","left","right","back","steel","glass","wall","press"]
var seq:=[]
var subject
var barrier:StaticBody3D
var number:=-1
var local:=0
var action:=""
var kind:=0
var mark:=-1
var pivot:=.0
var gap:=INF
var lag:=.0
var visits:=0
var blocked:=0
var missed:=0
var escaped:=0
var origin:=Vector3.ZERO
var bad:=[]
var touch:=PackedStringArray()
var frames:=[]
var strikes:=0
var previous:=Vector3.ZERO
var edge:=.0
var shot:=0
var turn:=.0
var dead:=-1
var eye:=INF
var distance_slot:=-1
var seed_offset:=.0
var corner:=false
var detail:=false
var wall_pos:=0
var angle_test:=0
var min_mesh:=INF
var min_id:=&""
var min_frame:=-1
var measure=preload("res://maul.gd").new()

func shield(t,at:Vector3,layer:int):
	barrier=StaticBody3D.new()
	barrier.collision_layer=layer
	barrier.collision_mask=0
	var shape:=CollisionShape3D.new()
	var solid:=BoxShape3D.new()
	solid.size=Vector3(3.1,2.77,.079)
	shape.shape=solid
	barrier.add_child(shape)
	t.game.world.add_child(barrier)
	barrier.global_position=at+Vector3.UP*1.12

func reset(t):
	var p=t.p
	for key in [KEY_A,KEY_D,KEY_S,KEY_W,KEY_SHIFT]:t.key(key,false)
	if subject:
		t.game.enemies.erase(subject)
		# queue_free releases the body after this physics tick. Disarm it
		# now so the next independent duel starts with an empty arena.
		subject.collision_layer=0
		subject.collision_mask=0
		subject.queue_free()
		subject=null
	if barrier:
		barrier.collision_layer=0
		barrier.queue_free()
		barrier=null
	number+=1
	if number==seq.size():
		print("DUEL cases ",seq.size()," contacts ",strikes," hit points ",touch," times ",frames," evaded ",missed," shields ",blocked," after-death crossings ",escaped," failed ",bad)
		t.done(seq.size()>0 and bad.is_empty(),"committed strikes, dodges, occlusion and collision clearance")
		return
	var param:Array=seq[number]
	action=param[0]
	wall_pos=number
	if param.size()>2:
		seed_offset=param[2]
		wall_pos=param[3]
		angle_test=param[4]
	min_mesh=INF
	min_frame=-1
	min_id=&""
	kind=param[1]
	local=0
	mark=-1
	visits=0
	turn=.0
	dead=-1
	eye=INF
	distance_slot=-1
	lag=.0
	edge=.0
	shot=0
	gap=INF
	p.hp=100.
	p.hurt_cooldown=0.
	p.wound=.0
	p.stagger.clear()
	p.shake=.0
	p.yaw_kick=.0
	p.kick=.0
	p.velocity=Vector3.ZERO
	p.pitch=.0
	p.rotation.y=.0
	var far:float=4.66 if kind==0 else 4.12
	if action=="wall":far=1.739 if kind==0 else 1.516
	if corner:far+=.08*wall_pos
	if action=="press":far=5.56
	if action=="press":
		p.ammo[1]=5
		t.tap(KEY_2)
	origin=Vector3(18.,.72,-15.19) if "under" in t.trace_preset else Vector3(44.,7.737,-44.46)
	p.position=origin
	previous=p.position
	subject=t.game.spawn(kind,origin+Vector3.FORWARD*far)
	subject.phase=1.971+seed_offset+kind*.727
	subject.rotation.y=PI+.198*angle_test
	subject.rig.breath=2.83-seed_offset*.85
	if "opposite" in t.trace_preset:subject.attack_count=1
	if action=="wall":shield(t,origin+Vector3.BACK*.402,1)
	t.face(subject.rig.to_global(subject.rig.focus))

func tick(t):
	var f:int=t.frame
	if f==1:
		seed(189113)
		var words:String=t.trace_preset
		seed_offset=words.get_slice("-",1).to_float() if "-" in words else 0.
		if OS.get_cmdline_user_args().has("--clean"):t.game.hud.visible=false
		for j in 5:t.game.world.gallery.illuminate(j,true)
		if "under" in t.trace_preset:t.tap(KEY_F)
		corner="corner" in words
		detail="detail" in words
		if corner:
			for n in (1 if "one" in words else 6):
				for j in (1 if "one" in words else 4):
					for a in ([0] if "one" in words else [0,-1,1]):
						seq.append(["wall",0 if "giant" in words else 1,seed_offset+n*1.037,j,a])
			reset(t)
			return
		for a in CASES:
			for k in 2:
				if "one" in t.trace_preset and a!="strike":continue
				seq.append([a,k])
		reset(t)
		return
	if t.ended:return
	local+=1
	var c=subject
	var p=t.p
	var at=subject.maul
	var label:=action+str(kind)
	if corner:label+="_"+str(number)
	if c.state!=c.DEAD:
		t.face(c.rig.to_global(c.rig.focus))
		gap=minf(gap,Vector2(p.position.x-c.position.x,p.position.z-c.position.z).length())
	else:
		if dead<0:dead=local
		t.face(p.position+Vector3(0.,1.24,-5.))
	var moved:float=p.position.distance_to(previous)
	lag=maxf(lag,moved)
	previous=p.position
	if action=="press":
		t.key(KEY_W,true)
		t.key(KEY_SHIFT,true)
		if at.attempts and local>74 and dead<0 and p.shot_time<=.0:
			t.mouse(true)
			t.mouse(false)
			shot+=1
	if mark<0 and at.locked and at.open:
		mark=local
		pivot=c.rotation.y
		if action=="steel" or action=="glass":
			shield(t,p.position+Vector3.FORWARD*.787,16 if action=="glass" else 1)
		if action=="left":t.key(KEY_A,true)
		if action=="right":t.key(KEY_D,true)
		if action=="back":t.key(KEY_S,true)
	if action=="wall":edge=maxf(edge,p.position.z-origin.z)
	if mark>=0 and at.open and at.locked:
		turn=maxf(turn,absf(angle_difference(pivot,c.rotation.y)))
	if mark>=0 and local-mark<34 and c.state!=c.DEAD:
		var eye_at:Vector3=c.rig.to_local(p.cam.global_position)
		measure.key=at.key
		measure.present.clear()
		measure.radii.clear()
		if kind==0:measure.paw(c.rig)
		else:measure.teeth(c.rig)
		for k in measure.present.size():
			var distance:float=eye_at.distance_to(measure.present[k])-measure.radii[k]
			if distance<eye:eye=distance;distance_slot=k
	if corner and mark>=0 and local-mark<34 and local-mark>=6:
		var close:=INF
		var what:=&""
		var pos:Vector3=p.cam.global_position
		var tr:Transform3D=p.cam.global_transform
		for k in 27:
			var dir:=Vector3(float(k%3-1),float(k/3%3-1),float(k/9-1)).normalized()
			if dir.is_zero_approx():continue
			var target:Dictionary=c.zones.ray(c.rig,pos,tr.basis*dir,.551)
			if not target:continue
			var d:float=target.position.distance_to(pos)
			if d<close:close=d;what=target.tissue
			if d<min_mesh:min_mesh=d;min_id=target.tissue;min_frame=local-mark
		if detail:
			print("FACIAL ",local-mark," ",c.rig.to_local(pos)," upper ",measure.present[5]," clearance ",snappedf(close,.001)," tissue ",what," contact ",at.contacts," eye ",eye)
			t.picture(label+"_snap"+str(local-mark))
	if mark>0 and local-mark in [0,4,8,11,15,17,19,21,24,28,33]:
		t.picture(label+"_"+str(local-mark))
	if at.contacts>visits:
		visits=at.contacts
		strikes+=1
		touch.append(String(at.key))
		frames.append(snappedf(at.early,.0001))
		t.picture(label+"_hit")
	if mark>0 and not at.open and action!="press":
		if action=="strike" and at.attempts<2:return
		var ok:bool=lag<.179 and turn<.0019 and eye>.031
		if action=="strike":
			ok=ok and at.contacts==2 and p.hp==(40. if kind==0 else 64.) and at.separation<=.0
		elif action in ["left","right","back"]:
			ok=ok and p.hp==100. and at.dodges==1 and not t.game.hud.rim.visible
			if ok:missed+=1
		elif action in ["glass","steel"]:
			ok=ok and p.hp==100. and at.deflected>0 and not t.game.hud.rim.visible
			if ok:blocked+=1
		elif action=="wall":
			ok=ok and edge<.057 and at.contacts==1 and p.hp<100.
		evaluate(t,ok)
		return
	if action=="press" and dead>=0 and local-dead>55:
		var clear:bool=p.position.z<c.position.z-.71
		if clear:escaped+=1
		evaluate(t,clear and shot>0 and gap>(1.912 if kind==0 else 1.512) and lag<.178 and eye>.031)
		return
	if local>=291:evaluate(t,false)

func evaluate(t,ok:bool):
	var c=subject
	var at=c.maul
	if corner:
		ok=ok and min_mesh>.047
		print("CLOSEUP ",number," ",kind," ",ok," seed ",seed_offset," delta ",wall_pos," start ",angle_test," teeth ",eye," skin ",min_mesh," material ",min_id," frame ",min_frame)
	print("ARC ",action," ",kind," ",ok," gap ",snappedf(gap,.001)," near ",snappedf(at.closest,.001)," contact ",at.contacts," blocked ",at.deflected," evade ",at.dodges," damage ",100.-t.p.hp," duration ",local," pivot ",turn," step ",lag," edge ",edge," shots ",shot," eye ",snappedf(eye,.001)," closest ",distance_slot)
	if not ok:bad.append([action,kind])
	reset(t)
