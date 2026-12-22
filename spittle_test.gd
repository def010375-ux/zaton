extends RefCounted

var beast
var first:=Vector3.ZERO
var stuck:=Transform3D.IDENTITY
var freeze:=0
var waited:=0
var results:=[]
var cum:=0
var shot:=false
var runs:=[]
var counter:=0

func tick(t):
	var f:int=t.frame
	var game=t.game
	var p=t.p
	if f==1:
		for j in 5:game.world.gallery.illuminate(j,true)
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		if "full" in t.trace_preset:p.arms.visible=false
		seed(218515)
		runs=[0,1]
		if "swap" in t.trace_preset:runs.reverse()
		if "under" in t.trace_preset:t.tap(KEY_F)
	var index:=0 if f<=305 else 1
	var age:=posmod(f-1,305)
	var kind:int=runs[index]
	if age==0:
		if beast:
			game.enemies.erase(beast)
			beast.queue_free()
		shot=false
		p.hp=100.
		p.hurt_cooldown=.0
		p.stagger.clear()
		p.shake=.0
		p.wound=.0
		p.kick=.0
		p.pitch=.0
		p.yaw_kick=.0
		p.position=Vector3(18.,.72,-15.88) if "under" in t.trace_preset else Vector3(44.,7.737,-44.46)
		p.ammo[0]=10
		p.ammo[1]=5
		p.velocity=Vector3.ZERO
		t.tap(KEY_1)
		var d:=3.28 if kind==0 else 2.67
		beast=game.spawn(kind,p.position+Vector3.FORWARD*d,true)
		beast.phase=1.952
		beast.rig.breath=2.61
		beast.animate(.001)
	var rig=beast.rig
	var mist=rig.spittle
	var tag:="bell" if kind==0 else "swift"
	if age==4:
		if mist.drops.is_empty():
			t.done(false,"empty spray on a staged cry "+tag)
			return
		first=mist.drops[0].p
		stuck=mist.mesh.get_instance_transform(0)
		t.tap(KEY_ESCAPE)
	if age>4 and age<=14:
		if mist.drops[0].p!=first or stuck!=mist.mesh.get_instance_transform(0):
			t.done(false,"fluid advanced during pause")
			return
		freeze+=1
		if age==14:t.tap(KEY_ESCAPE)
	if age<=17 or (age>=26 and beast.state!=beast.DEAD):t.face(rig.to_global(rig.focus))
	if age==44:
		t.mouse(true)
		t.mouse(false)
	if age==60:
		beast.state=beast.CHASE
		t.tap(KEY_2)
	if age>=141 and age<=230 and beast.state!=beast.DEAD and p.shot_time<=.0:
		t.mouse(true)
		t.mouse(false)
		shot=true
	if age in [24,32,41,43,47,51,59,68,76,83,86,89,92,95,98,101,104,107,112,118,123,136,148,165,199,269]:
		t.picture(tag+str(age))
	if mist.total>mist.LIMIT or mist.total!=mist.mesh.visible_instance_count:
		t.done(false,"exceeded surface pool")
		return
	if beast.state!=beast.DEAD:
		if mist.total>0:counter+=1
	for drop in mist.drops:
		if not drop.p.is_finite() or not drop.v.is_finite() or drop.v.length()>12.:
			t.done(false,"unstable droplet")
			return
	if age==304:
		print("VAPOUR ",tag," gusts ",mist.gusts," ruptures ",mist.tears," drops ",mist.flights," high ",mist.largest," puffs ",mist.exhales," hits ",mist.impacts," active ",mist.total," paused ",freeze," received ",100.-p.hp)
		var ok:bool=shot and beast.state==beast.DEAD and mist.total==0 and mist.gusts>=2 and mist.tears>=1 and mist.exhales>2 and mist.flights>18 and mist.impacts>1
		results.append(ok)
		if index==1:
			t.done(not false in results and counter>190 and freeze==20 and game.kills==2,"strands and exhalations on both jaws, injury, flight, pause and cleanup")
