extends RefCounted

var game
var held:=0
var paused_at:=[]
var wet_steps:=0
var checked:=0
var origins:=0
var largest:=.0
var released:=0
var last:=0
var got_hit:=false

func state()->Array:
	var ring=game.spoor.crowns
	var a:=[ring.total,ring.pending.size(),ring.mesh.visible_instance_count,game.charge.clock]
	for pulse in ring.pending:
		a.append([pulse.transform,pulse.t,pulse.impulse,pulse.phase])
	return a

func inspect(t):
	var c=game.first
	var ring=game.spoor.crowns
	var waters:=0
	for i in 4:
		var step=c.rig.footing.paws[i]
		var point:Vector3=step.anchor.origin
		if not step.entered or absf(point.x-18.)<=.621 or point.z>=-13.27:continue
		if t.p.position.distance_to(point)>=25.:continue
		waters+=1
		var gap:=INF
		for pulse in ring.pending:
			if pulse.t>.026:continue
			gap=minf(gap,point.distance_to(pulse.transform.origin))
		largest=maxf(largest,gap)
		wet_steps+=1
	if ring.total-last==waters:checked+=1
	if ring.total>last:print("CROWN ",t.frame," distance ",t.p.position.distance_to(c.position)," time ",snappedf(game.charge.clock,.001)," paw ",ring.last," speed ",snappedf(c.rig.footing.speed,.01)," active ",ring.pending.size())
	if ring.total-last!=waters:origins+=1
	last=ring.total
	if ring.mesh.visible_instance_count!=ring.pending.size():origins+=1
	for pulse in ring.pending:
		if absf(pulse.transform.origin.y-.765)>.001:origins+=1
		if pulse.impulse>.84:released+=1

func tick(t):
	var p=t.p
	var f:int=t.frame-held
	var choice:String=t.trace_preset
	if f==1:
		game=t.game
		game.objective_t=.0
		p.position=Vector3(17.998,.746,-11.537)
		p.velocity=Vector3.ZERO
		seed(43272 if not choice.is_valid_int() else choice.to_int())
		if choice=="clean":
			p.arms.visible=false
			game.hud.visible=false
		if choice=="lamp":t.tap(KEY_F)
	var w=game.world
	var ring=game.spoor.crowns
	if game.mode==game.PAUSE:
		if state()!=paused_at:
			t.done(false,"simulation advanced in pause")
			return
		held+=1
		if held==13:t.tap(KEY_ESCAPE)
		return
	if f<35:t.face(w.relay.ball()+Vector3(-.311,.092,.0))
	if f==35:t.tap(KEY_E)
	if f>=57 and f<82:
		var focus:=Vector3(18.,2.245,-29.87)
		t.face(w.relay.ball().lerp(focus,smoothstep(57.,82.,float(f))))
	if (f==121 or f==122) and choice=="fast":t.mouse(f==121)
	if f>118 and f<260 and choice=="angle":
		p.position=Vector3(16.324,.745,-14.873)
		t.face(Vector3(18.,1.723,-23.668))
	if f>82 and game.first:inspect(t)
	if f>140 and ring.active and held==0:
		paused_at=state()
		t.tap(KEY_ESCAPE)
		return
	if (f>=151 and f<=334 and f%6==0) or (f>=335 and f<377 and f%3==0):
		t.picture("bell"+str(f))
	if p.hp<100.:got_hit=true
	if f==414:
		print("TEST CREST ",[ring.total,ring.peak,ring.active,ring.pending.size()]," steps ",wet_steps," max offset ",largest," gaps ",origins," examined ",checked," pressure ",released," paused ",held," hp ",p.hp)
		var good:bool=largest<.268 and origins==0 and wet_steps==ring.total and wet_steps>=9 and held==13 and released>=32
		t.done(good and got_hit and not ring.active and ring.pending.is_empty() and ring.mesh.visible_instance_count==0,"footfall, crown travel, capacity, drying and attack")
