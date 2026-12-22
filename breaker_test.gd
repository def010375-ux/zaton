extends RefCounted

var travel:=0.
var stroke:=0.
var error:=0.
var moving:=0
var loaded_frames:=0
var reference:Vector3
var seen:={}
var noises:={}
var aborted:=false
var sleeves=preload("res://cuff_test.gd").new()

func cue(key:String):
	noises[key]=noises.get(key,0)+1

func tick(t):
	var p=t.p
	var a=p.arms
	var f:int=t.frame
	if f==1:
		t.game.objective_t=0.
		match t.trace_preset:
			"outside":
				p.position=Vector3(31.,7.753,-88.4)
				t.face(Vector3(29.72,8.874,-131.))
			"evening":
				p.position=Vector3(30.32,7.792,-137.)
				t.face(Vector3(33.,8.55,-161.78))
			"dark":
				p.position=Vector3(18.,.743,-12.1)
				t.face(Vector3(18.47,2.,-31.))
				t.tap(KEY_F)
		t.game.sfx.event.connect(cue)
		p.reserve[1]=3
		t.tap(KEY_2)
		if a.spares.size()!=3:
			t.done(false,"three visible shell loops")
			return
	if f>2:sleeves.sample(p,f)
	var palm:Node3D=a.palms[1]
	var action:Node3D=a.actions[1]
	var thumb:Node3D=palm.find_child("Thumb",true,false)
	if f==27:
		t.picture("rest")
		reference=action.to_local(thumb.global_position)
	if f==31:t.mouse(true)
	if f==32:t.mouse(false)
	if f==33:t.picture("spark")
	if f>33 and f<82:
		travel=maxf(action.position.z,travel)
		stroke=maxf(a.carrier.position.z,stroke)
		if action.position.z>.022:
			moving+=1
			var sep:=reference.distance_to(action.to_local(thumb.global_position))
			error=maxf(sep,error)
	if f==58:t.picture("back")
	if f==85:
		if p.total_shots!=1 or p.ammo[1]!=4 or moving<9 or travel<.072 or stroke<.054 or action.position.z>.001 or error>.00041:
			t.done(false,"pump: movement %.5f, follower %.5f, contact %.5f"%[travel,stroke,error])
			return
		t.tap(KEY_R)
	if f==92:
		t.tap(KEY_1)
		aborted=p.weapon==0 and p.reload_time==.0 and p.reserve[1]==3 and p.ammo[1]==4
	if f==115:t.tap(KEY_2)
	if f==143:t.tap(KEY_R)
	if f>145 and f<274:
		if a.mags[1].is_visible_in_tree():loaded_frames+=1
		if (f-145)%6==0:t.picture("topup"+str(f-145))
	if f==278:
		if not aborted or loaded_frames==0 or p.ammo[1]!=5 or p.reserve[1]!=2 or p.reload_time>.001 or a.mags[1].visible:
			t.done(false,"switch cancels, single top-up")
			return
		t.picture("two")
	if f in [290,348]:t.mouse(true)
	if f in [291,349]:t.mouse(false)
	if f==407:
		if p.ammo[1]!=3 or p.total_shots!=3:
			t.done(false,"pair of single discharges")
			return
		t.tap(KEY_R)
	if f>408 and f<569 and f%6==0:t.picture("pair"+str(f-408))
	if p.weapon==1 and p.reload_time<=.0 and p.equip_time<=.0 and f>3:
		var bright:=0
		for round_mesh in a.spares:
			if round_mesh.is_visible_in_tree():bright+=1
		if bright!=mini(p.reserve[1],3):
			t.done(false,"bandolier visuals disagree with reserve")
			return
		seen[bright]=true
	if f==578:
		t.picture("empty")
		t.tap(KEY_R)
	if f==584:
		print("BURUN travel ",travel," carrier ",stroke," contact ",error," visible ",seen," cues ",noises)
		t.done(sleeves.report() and seen.has(3) and seen.has(2) and seen.has(0) and p.reserve[1]==0 and p.ammo[1]==5 and p.reload_time<=.0 and noises.get("shotgun",0)==3 and noises.get("pump",0)>=3,"pump follows glove, correctly loaded and depleted shell loops, interrupted and repeated reloads")
