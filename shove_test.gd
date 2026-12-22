extends RefCounted

var faults:=[]
var anchor:Vector3
var pane
var snap:=[]
var first_hit:=0
var peak:=.0
var cast:=0
var swing:=0
var before:=0
var stock:=[]

func issue(note:String):
	if not faults.has(note):faults.append(note)

func capture(p,s)->Array:
	var a:Node3D=p.arms.slots[p.weapon]
	return [p.position,p.head.position,p.cam.transform,p.weapon,p.ammo.duplicate(),p.reserve.duplicate(),s.elapsed,s.rest,a.transform,s.weight,s.checks,s.pressed,s.shifted]

func tick(t):
	var g=t.game
	var p=t.p
	var s=p.shove
	var i:int=t.frame
	var mode:String=t.trace_preset if t.trace_preset!="" else "glasspump"
	var gun:int=1 if "pump" in mode else (2 if "auto" in mode else 0)
	var glass:bool=mode.begins_with("glass")
	var barring:bool=mode.begins_with("wall")
	if i==1:
		t.tap(KEY_1+gun)
		g.objective_t=.0
		stock=[p.ammo.duplicate(),p.reserve.duplicate()]
		if glass:
			pane=g.world.station.coach.windows[Vector2i(-2,-1)]
			anchor=pane.global_position+Vector3(.0,-.071,.041)
			p.position=Vector3(anchor.x+.817,.758,anchor.z-.017)
			print("PANE ",anchor," from ",p.position)
		elif barring:
			var lever=g.world.relay
			p.position=lever.board.to_global(Vector3(.0,.0,.914))
			p.position.y=.767
			anchor=lever.face_point
			print("BOARD ",anchor," from ",p.position)
		else:anchor=Vector3(.0,1.52,-9.)
		p.velocity=Vector3.ZERO
	if i<34:t.face(anchor)
	if i==30:t.picture("unmarked")
	if i==31 and p.weapon!=gun:issue("selection")
	if i==37:
		if gun==2:
			var e:=InputEventMouseButton.new()
			e.pressed=true
			e.button_index=MOUSE_BUTTON_MIDDLE
			g._input(e)
			e.pressed=false
			g._input(e)
		else:t.tap(KEY_V)
		before=g.scatter.break_count
	if i==43:
		if not s.moving:issue("did not lift")
		t.tap(KEY_E)
		t.tap(KEY_R)
		t.tap(KEY_V)
		t.mouse(true)
		t.mouse(false)
		if p.use_pressed or p.reload_time>0.:issue("interaction")
	if i==47:
		t.picture("draw")
		t.tap(KEY_ESCAPE)
		snap=capture(p,s)
	if i==71:
		if capture(p,s)!=snap or not g.get_tree().paused:issue("pause")
		t.tap(KEY_ESCAPE)
	if i==74:
		t.tap(KEY_1+(gun+1)%3)
		if p.weapon!=gun or s.waiting!=(gun+1)%3:issue("change too early")
	if g.mode==g.PAUSE:return
	if s.moving:
		peak=maxf(peak,s.force)
		cast=maxi(cast,s.checks)
		swing+=1
		if i<137 and p.weapon!=gun:issue("active weapon")
		if s.pressed>0 and not first_hit:
			first_hit=i
			t.picture("connect")
		if i-first_hit==5 and first_hit:t.picture("exit")
	if i in [78,81,84,86,92,101,109,117,129]:t.picture("trace"+str(i))
	if i==137 and glass:
		if p.weapon!=(gun+1)%3:issue("incomplete handover")
		elif p.equip_time>.0:issue("delayed handover")
		else:t.tap(KEY_V)
	if i==154 and glass:
		if not s.moving:issue("glass follow-through")
		t.picture("opening")
	if i==217:
		if s.moving or s.efforts!=(2 if glass else 1) or p.weapon!=(gun+1)%3:issue("queued weapon")
		if p.total_shots!=0 or p.ammo!=stock[0] or p.reserve!=stock[1]:issue("ammunition")
		if swing<36 or s.touches:issue("timing")
		if s.pressed>1 and not (glass and s.last_part==&"wall"):issue("repeat contact")
		if g.stage!=g.FIND or g.busy:issue("stray use")
		if glass:
			if not pane.clear or g.scatter.break_count!=before+1 or s.panes!=1:issue("glass")
		elif barring:
			if s.pressed!=1 or s.last_part!=&"wall":issue("wall")
		else:
			if s.pressed!=0:issue("air")
		var readout=g.hud.empty_advice(p)
		if not readout.begins_with("R"):issue("reload advice")
		p.ammo[p.weapon]=0
		p.reserve[p.weapon]=0
		readout=g.hud.empty_advice(p)
		if not ("Сменить" in readout and "Удар" in readout):issue("change advice")
		p.ammo=[0,0,0]
		p.reserve=[0,0,0]
		if g.hud.empty_advice(p)!="V    Удар оружием":issue("empty advice")
		p.ammo=stock[0].duplicate()
		p.reserve=stock[1].duplicate()
		print("SWING ",mode," from ",p.position," gun ",gun," ticks ",swing," traces ",cast," contacts ",s.pressed," panes ",s.panes," frame ",first_hit," part ",s.last_part," force ",peak," faults ",faults)
		t.done(faults.is_empty(),"guard, movement, missed swing, pane, wall shield, pause and selection")
