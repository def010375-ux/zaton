extends RefCounted

var beast
var kind:=0
var weapon:=0
var ready:=false
var attempts:=0
var first:=-1.
var windup:=.0
var start:=-1
var previous:=.0
var damage:=.0
var proof:=0
var trouble:=[]
var best:=INF

func fault(key:String):
	if not trouble.has(key):trouble.append(key)

func tick(t):
	var g=t.game
	var p=t.p
	var i:int=t.frame
	var mode:String=t.trace_preset
	var s=p.shove
	var tempo:float=.243
	if "early" in mode:tempo=.418
	if "late" in mode:tempo=.145
	if i==1:
		kind=1 if "swift" in mode else 0
		weapon=1 if "pump" in mode else (2 if "auto" in mode else 0)
		t.tap(KEY_1+weapon)
		p.position=Vector3(17.968,.742,-11.54)
		p.velocity=Vector3.ZERO
		g.objective_t=.0
		for k in 5:g.world.power_step(k)
		g.world.latch.set_deferred("disabled",true)
		g.world.gallery.set_barrier(1.)
		g.hud.visible=not OS.get_cmdline_user_args().has("--clean")
	if i==34:
		beast=g.spawn(kind,Vector3(18.,.757,-16.13))
		g.first=beast
		g.set_stage(g.ASSAULT)
		previous=beast.hp
	if i<=34:return
	var axis:Vector3=beast.position-p.position
	var range_:float=Vector2(axis.x,axis.z).length()
	best=minf(best,range_)
	if beast.state==beast.WINDUP:
		windup=maxf(windup,beast.timer)
		if not ready and beast.timer<=tempo+.137:
			ready=true
			start=i
			t.tap(KEY_V)
			attempts+=1
			t.picture("before"+str(attempts))
			print("ATTEMPT ",attempts," gun ",weapon," range ",range_," time left ",beast.timer," hp ",p.hp," ground ",p.position)
	else:ready=false
	if beast.state!=beast.DEAD:
		var aim:Vector3=beast.position+Vector3.UP*(.79 if kind else 1.347)
		if not s.moving:t.face(aim)
		if "press" in mode:t.key(KEY_W,true)
	if start>0 and i-start in [3,7,9,11,13,15,17,19,21,24,29,33,38,44,48,53,61] and attempts==1:
		t.picture("effort%02d"%(i-start))
	if s.moving and s.elapsed>.153 and s.elapsed<.371 and attempts<=1:
		var neck:Vector3=beast.rig.to_global(beast.rig.joint_at(&"Head"))
		var tip:Vector3=beast.rig.to_global(beast.rig.warped(&"Head",Vector3(.0,.646,-1.301) if kind else Vector3(.0,1.235,-1.267)))
		print("HOLD ",i," eff ",snappedf(s.elapsed,.001)," jaw ",p.cam.to_local(neck)," point ",p.cam.to_local(tip)," aim ",s.farthest," touch ",s.pressed," time ",snappedf(beast.timer,.001))
	if s.pressed>proof:
		proof=s.pressed
		print("CONTACT ",proof," eff ",s.struck," range ",p.cam.global_position.distance_to(s.last_point)," part ",s.last_part," body ",s.report.collider.get_path()," damage ",s.strength," hp ",beast.hp," strike ",beast.timer)
		t.picture("contact"+str(proof))
	if beast.hp<previous:
		previous=beast.hp
		damage+=s.strength
		if first<.0:first=g.elapsed
	if g.mode==g.DEATH or beast.state==beast.DEAD or i>882:
		if p.total_shots!=0 or p.ammo!=[10,5,27]:fault("shot")
		if s.touches<1:fault("no hit")
		if s.rebuffed<1:fault("no parry")
		if beast.state!=beast.DEAD:fault("still alive")
		if g.mode==g.DEATH:fault("dead")
		print("PUSH ",attempts," efforts ",s.efforts," blow ",s.pressed," flesh ",s.touches," parry ",s.rebuffed," kills ",s.knocked," hp ",p.hp," beast ",previous," gap ",best," rays ",s.checks," farthest ",s.farthest," shifted ",s.shifted," faults ",trouble)
		t.done(trouble.is_empty(),"close defence and no ammunition spent")
