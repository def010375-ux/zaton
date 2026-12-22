extends RefCounted

## Independent checks on availability, interruption, contact between
## the visible vial and the cuff, animation pause and finite contents.
var errors:=[]
var heard:=[]

func note(key:String):
	if key in ["clip_open","check_seat","pressure","check_free"]:heard.append(key)

var mark:=Vector3.ZERO
var pocket:=Vector3.ZERO
var old_hp:=.0
var initial:=27.
var old_site:Transform3D
var frozen:=[]
var pause:=0
var error:=.0
var seal_margin:=INF
var continuity:=.0
var readings:=0
var strokes:=0
var tilt:=.0
var previous:=Vector3.ZERO
var unit
var med
var weapon:=0
var before:=0
var blank:=[]
const START:=68

func snapshot(p):
	return [p.hp,med.t,med.right.transform,med.left.transform,med.bottle.transform,med.vial.scale,med.plunger.position.y,med.monitor.angle,med.monitor.spring.position]

func setup(t):
	var game=t.game
	var p=t.p
	game.sfx.event.connect(note)
	game.set_stage(game.ASCENT)
	game.stage_t=3.54
	game.objective_t=.0
	game.line_t=.0
	if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
	for i in 5:game.world.gallery.illuminate(i,true)
	var v:String=t.trace_preset
	if "long" in v:weapon=2
	if "shell" in v:weapon=1
	if "light" in v:t.tap(KEY_F)
	if weapon:t.tap(KEY_1+weapon)
	med=p.arms.medicine
	var street:bool="street" in v
	if street:
		game.set_stage(game.COURT)
		game.wave=2
	unit=med.units[int(street)]
	var place:=Vector3(-.111,0.,.947)
	if "near" in v:place=Vector3(.0,.0,.564)
	if "left" in v:place=Vector3(-.693,.0,.937)
	if "right" in v:place=Vector3(.621,.0,.992)
	if "far" in v:place=Vector3(-.231,.0,1.311)
	if "high" in v:initial=76.
	if "low" in v:initial=7.
	pocket=unit.frame*place
	pocket.y=7.748 if street else .728
	mark=unit.frame*Vector3(-.018,-.044,.145)
	p.position=pocket
	p.velocity=Vector3.ZERO
	t.face(mark)
	old_site=unit.dose.global_transform
	blank=p.ammo.duplicate()
	before=p.total_shots

func check_rig(p):
	var scope:Transform3D=med.monitor.socket.global_transform
	var probe:Transform3D=med.bottle.global_transform
	if med.right.visible and med.t<1.1:
		var tail:Vector3=med.cuff_end
		var field:float=tan(deg_to_rad(p.cam.fov)*.5)
		var dy:float=absf(tail.y)+tail.z*field
		var dx:float=absf(tail.x)+tail.z*field*16./9.
		seal_margin=minf(seal_margin,maxf(dx,dy))
	if med.t>=med.SEATED and med.t<1.941:
		var tip:=probe*(Vector3.DOWN*.0921)
		var goal:=scope*(Vector3.DOWN*.00932)
		if readings==0 and med.monitor.spring.position.y>-.0088:errors.append("shunt piston")
		error=maxf(error,tip.distance_to(goal)/med.VIEW_SCALE)
		tilt=maxf(tilt,probe.basis.y.normalized().angle_to(scope.basis.y.normalized()))
		readings+=1
		if med.click>.941:strokes+=1
	var center:Vector3=probe.origin
	var local:Vector3=p.cam.to_local(center).normalized()
	if med.t>=.316 and med.t<2.32:
		if previous.length()>.0:continuity=maxf(continuity,previous.angle_to(local))
		previous=local
	if med.transferred<=.0 and absf(p.hp-initial)>.001:errors.append("early dose")
	if med.transferred>.0:
		if p.hp+.001<old_hp:errors.append("lost healing")
		var sample:float=minf(100.,initial+med.transferred*54.)
		if absf(sample-p.hp)>.003:errors.append("unmatched dose")
		old_hp=p.hp
	if med.grabbed:
		if unit.light.visible or not unit.used or med.bottle.get_parent()!=med:errors.append("not in hand")
		if not med.bottle.global_transform.is_equal_approx(med.right.global_transform):errors.append("slipping")

func tick(t):
	var p=t.p
	var game=t.game
	var n:int=t.frame
	if n==1:setup(t)
	if n==23:
		t.picture("full")
		if "норме" not in game.prompt:errors.append("no stock")
		t.tap(KEY_E)
	if n==26:
		if med.active or unit.used or med.removed:errors.append("used at full")
		p.hp=initial
	if n==31:
		if "аптечкой" not in game.prompt:errors.append("no prompt")
		t.tap(KEY_E)
	if n==37:t.face(p.position+Vector3(1.,1.211,.71))
	if n==41:
		if med.active or unit.used or med.aborted!=1 or not unit.dose.global_transform.is_equal_approx(old_site):
			errors.append("lost on turning away")
		t.face(mark)
	if n==START-1:t.picture("ready")
	if n==START:t.tap(KEY_E)
	var f:=n-START-pause
	if f>0 and f<145:
		if not med.active:
			t.done(false,"inactive "+str([f,game.prompt,errors,p.position]))
			return
		if game.mode!=game.PAUSE:check_rig(p)
		if f==99 and not pause and frozen.is_empty():
			frozen=snapshot(p)
			t.tap(KEY_ESCAPE)
			return
		if game.mode==game.PAUSE:
			if snapshot(p)!=frozen:errors.append("not frozen")
			pause+=1
			if pause==14:t.tap(KEY_ESCAPE)
			return
		if f==55:t.mouse(true)
		if f==56:t.tap(KEY_R)
		if f==57:t.mouse(false)
		if f==113:t.tap(KEY_E)
		if "walk" in t.trace_preset and f>=32 and f<121:t.key(KEY_S,f<43)
		if "walk" in t.trace_preset and f==79:t.face(p.position+Vector3(2.,2.8,-1.7))
		if "swap" in t.trace_preset and f==60:t.tap(KEY_3)
	if f in [6,11,15,18,21,24,26,28,30,33,36,39,42,45,48,53,58,62,68,72,76,80,84,89,95,101,108,113,117,121,125,132,137,141,148,167,196]:
		t.picture("care"+str(f))
	if f==161:t.tap(KEY_E)
	if f==173:t.tap(KEY_E)
	if f==201:
		var expected:=minf(initial+54.,100.)
		if absf(p.hp-expected)>.001 or absf(p.hp-p.arms.hp_shown)>.031:errors.append("vitals")
		if not unit.used or med.removed!=1 or med.count!=1 or med.active or unit.dose.visible or med.visible or game.busy:errors.append("stock")
		for station in med.units:
			if station!=unit and (station.used or not station.light.visible):errors.append("linked kits")
		if p.ammo!=blank or p.total_shots!=before or p.reload_time>0:errors.append("fired while treating")
		if p.weapon!=(2 if "swap" in t.trace_preset else weapon):errors.append("weapon")
		if heard!=["clip_open","check_seat","pressure","check_free"]:errors.append(["mechanism",heard])
		if not p.cam.position.is_zero_approx() or med.lean_max>.494:errors.append("lean")
		if seal_margin<.13 or med.reach_slot<0:errors.append("short sleeve")
		if pause!=14 or readings<27 or error>.00013 or tilt>.001 or strokes<14:errors.append("port")
		print("CARE ",initial," => ",p.hp," active frames ",readings," contact ",error," tilt ",tilt," angle step ",continuity," plunger ",strokes," pause ",pause," cuff margin ",seal_margin," full ",med.count," problems ",errors)
		t.done(errors.is_empty(),"availability, turn away, pressure cartridge, clear hands, pause and single treatment")
