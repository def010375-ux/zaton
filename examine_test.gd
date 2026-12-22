extends RefCounted

## In-game inspection: moving health display, loaded and spent weapons,
## pause, extended hold and exact return of every finger to the old grip.
const Cuff=preload("res://cuff_test.gd")
const SPAN:=357
var cuff=Cuff.new()
var held:=0
var paused:=0
var frozen:=[]
var issues:=[]
var near:=INF
var focus:=1.
var read:=0
var aim:=.0
var biggest:=.0
var longest:=.0
var width:=INF
var previous:=Vector3.ZERO
var loaded:=[]
var dry:=false
var cues:=[]
var audio:=false

func fault(key:String):
	if not issues.has(key):issues.append(key)

func chime(key:String):
	if key in ["coat_pull","holdfast","sleeve_rise","gloveshift","coat_settle"]:cues.append(key)

func pose(p)->Array:
	var a=p.arms
	var v=a.view
	return [v.time,v.weight,v.release,v.age,a.slots[p.weapon].transform,a.palms[p.weapon].transform,a.monitors[p.weapon].face.global_transform]

func test_dial(p):
	var a=p.arms
	var m=a.monitors[p.weapon]
	var dial:Transform3D=a.rig.global_transform.affine_inverse()*m.face.global_transform
	var distance:float=-dial.origin.z
	var active:float=dial.basis.z.dot(dial.origin.direction_to(Vector3.ZERO))
	width=minf(width,49.05/maxf(.001,distance))
	focus=minf(focus,active)
	var plane:float=dial.origin.distance_to(a.view.readout.origin)
	aim=maxf(aim,plane)
	var error:=absf(rad_to_deg(angle_difference(m.angle,deg_to_rad(228.6-2.772*a.hp_shown))))
	if error>.18 or absf(p.hp-a.hp_shown)>.58:fault("health")
	read+=1

func tick(t):
	var n:int=t.frame-paused
	var p=t.p
	var a=p.arms
	var g=t.game
	var v=a.view
	if n==1:
		dry=t.trace_preset.contains("spent")
		audio=t.audio_profiler!=null
		g.sfx.event.connect(chime)
		if v.cases.size()!=15:fault("free finger grip")
		if t.trace_preset.contains("clean"):g.hud.visible=false
		if t.trace_preset.contains("yard"):
			p.position=Vector3(31.,7.753,-88.4)
			t.face(Vector3(29.72,8.874,-131.))
		if t.trace_preset.contains("dock"):
			p.position=Vector3(30.32,7.792,-137.)
			t.face(Vector3(33.,8.55,-161.78))
		if t.trace_preset.contains("dark"):
			p.position=Vector3(18.,.743,-12.1)
			t.face(Vector3(18.47,2.,-31.))
			t.tap(KEY_F)
	if g.mode==g.PAUSE:
		if pose(p)!=frozen:fault("moves while paused")
		paused+=1
		if paused>=13:t.tap(KEY_ESCAPE)
		return
	var gun:=floori((n-1)/float(SPAN))
	if gun>=3:
		if v.starts!=3 or v.completed!=3 or v.exhibited!=3 or v.cancelled!=0:fault("count")
		if cuff.gap<=.0 or focus<.882 or biggest>.049 or near<.02:fault("pose")
		if read<67 or width<179. or aim>.009:fault("dial")
		if not audio and paused!=13:fault("pause")
		if held<98 or cues.count("holdfast")!=3 or cues.count("coat_settle")!=3:fault("hold")
		print("EXAMINE start ",v.starts," complete ",v.completed," linger ",held," frames ",read," diameter ",width," facing ",focus," gauge ",aim," step ",biggest," bend ",longest," minimum ",near," issues ",issues)
		t.done(cuff.report() and issues.is_empty(),"glance, side view and ready")
		return
	var f:=(n-1)%SPAN
	if f==0:
		t.tap(KEY_1+gun)
		if dry:p.ammo[gun]=0
		if gun>0:p.take_damage(24.,p.position+Vector3.RIGHT)
		loaded=[p.ammo.duplicate(),p.reserve.duplicate()]
	if gun==1 and f==90 and paused==0 and not audio:
		frozen=pose(p)
		t.tap(KEY_ESCAPE)
		return
	if f==55:t.key(KEY_G,true)
	if f==294:t.key(KEY_G,false)
	if f in [51,70,78,92,102,127,148,154,168,181,203,231,256,283,318,339]:
		t.picture("check"+str(gun)+"_"+str(f))
	var slot:Node3D=a.slots[gun]
	var palm:Node3D=a.palms[gun]
	var wrist:Vector3=slot.transform*palm.transform*a.cuffs[gun].cuff.position
	if f>=57:biggest=maxf(biggest,wrist.distance_to(previous))
	previous=wrist
	if v.active:
		cuff.sample(p,n)
		near=minf(near,-wrist.z-p.cam.near/a.rig.scale.z)
		if v.release>.995:test_dial(p)
		if v.linger>.001 and f<=294:held+=1
		if p.ammo!=loaded[0] or p.reserve!=loaded[1]:fault("rounds")
		if v.release>.984 and v.time>.715 and v.time<.992:
			for item in v.cases:
				if item[0]==gun and item[1].get_blend_shape_value(item[2])<.98:fault("finger")
		if v.release>.0:longest=maxf(longest,palm.position.length())
		if v.profile>.979 and palm.position.length()>.0001:fault("second grip")
		if gun==2 and f==281:
			for j in 9:
				if absf(a.voltage.charge[j]-(.0 if dry else 1.))>.02:fault("gauge")
	if f==350:
		if v.active or p.total_shots>0 or v.release>.0 or not palm.transform.is_equal_approx(Transform3D.IDENTITY):fault("reset")
		for item in v.cases:
			if item[1].get_blend_shape_value(item[2])>.002:fault("stuck finger")
