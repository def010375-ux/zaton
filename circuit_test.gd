extends RefCounted

var game
var when:=[]
var order:=[]
var clock:=[]
var turns:=[]
var issues:=[]
var lights:=[]
var pause:=[]
var frozen:=0
var powered:=false
const EVENTS:=["reachcoat","pivotpin","contactor","igniter0","igniter1","igniter2","igniter3","igniter4"]

func hear(key:String):
	if not key in EVENTS:return
	var w=game.world
	order.append(key)
	when.append(game.stage_t)
	clock.append(game.charge.clock)
	turns.append(w.relay.handle.rotation.x)
	lights.append(w.lit_count)
	if game.mode!=game.PLAY:issues.append("sound during pause")
	if key=="pivotpin":
		var hand:Vector3=game.player.arms.contact.right.global_position
		var gap:float=hand.distance_to(w.relay.ball())
		if gap>.052:issues.append("early fingers "+str(gap))
	if key=="contactor":
		powered=w.relay.connected
		if not powered or w.relay.timer<.495:issues.append("early")
	if key.begins_with("igniter"):
		var i:=int(key.right(1))
		if w.lit_count!=i+1 or w.gallery_lamps[i][1].light_energy<3.19:issues.append("lamp")

func finish(t):
	var good:bool=order==EVENTS
	print("CIRCUIT ",order," wall ",when," clock ",clock," turn ",turns," lamps ",lights," frozen ",frozen," issues ",issues)
	if good:
		if absf(when[0])>.0001 or absf(when[1]-.241)>.017 or absf(when[2]-.495)>.017:issues.append("sync")
		if turns[1]>-.879 or turns[2]<.76:issues.append("throw")
		for i in 5:
			if absf(clock[i+3]-(.82+i*.89))>.031:issues.append("speed")
	if not powered or frozen!=(0 if t.trace_preset.contains("smooth") else 17):issues.append("pause")
	t.done(good and issues.is_empty(),"grip, travel, energized relay and starters "+str(issues))

func state():
	var w=game.world
	return [w.relay.timer,w.relay.connected,w.relay.handle.transform,game.player.arms.contact.right.transform,game.charge.clock,w.lit_count,order.size()]


func tick(t):
	var p=t.p
	var f:int=t.frame-frozen
	if f==1:
		game=t.game
		game.sfx.event.connect(hear)
		game.objective_t=.0
		p.position=Vector3(17.998,.746,-11.537)
		p.velocity=Vector3.ZERO
		seed(43272)
	var w=game.world
	if game.mode==game.PAUSE:
		if state()!=pause:issues.append("changed")
		frozen+=1
		if frozen==17:t.tap(KEY_ESCAPE)
		return
	if f<35:t.face(w.relay.ball()+Vector3(-.311,.092,.0))
	if f==35:
		t.tap(KEY_E)
	if f==55 and not t.trace_preset.contains("smooth"):
		pause=state()
		t.tap(KEY_ESCAPE)
		return
	if f>=57 and f<82:
		var focus:=Vector3(18.,2.245,-29.87)
		t.face(w.relay.ball().lerp(focus,smoothstep(57.,82.,float(f))))
	if (f==121 or f==122) and t.trace_preset.contains("fast"):
		t.mouse(f==121)
	if f in [17,46,53,62,69,87,139,193,248,303]:
		t.picture("throw"+str(f))
	if f==351:
		finish(t)
		return