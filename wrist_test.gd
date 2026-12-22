extends RefCounted

# Check a real, animated vertex at the end of the pointer, in coordinates of
# the printed dial. Damage, pausing and switching go through gameplay.
var longest:=0.
var tip:Vector3
var locked:Transform3D
var largest:=0.
var checked:=0
var paused_steps:=0

func get_tip(needle:MeshInstance3D)->bool:
	for k in needle.mesh.get_surface_count():
		if needle.get_active_material(k).resource_name!="pointer":continue
		longest=.0
		for v in needle.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			var r:float=v.length()
			if r>longest:
				longest=r
				tip=v
		return longest>.028 and longest<.031
	return false

func screen(cam:Camera3D,where:Vector3)->Vector2:
	var v:=cam.to_local(where)
	return Vector2(960.,540.)+Vector2(v.x,-v.y)*540./maxf(.001,-v.z*tan(deg_to_rad(cam.fov*.5)))

func view(t):
	# A turntable for checking contact under the grip and behind the hammer.
	var f:int=(t.frame-1)%24
	var a:=floori((t.frame-1)/24.)
	var p=t.p
	if t.frame==1:
		t.game.hud.visible=false
		p.position=Vector3(31.,7.753,-88.4)
		t.face(Vector3(29.72,8.874,-131.))
	var poses=[
		[0,.0,.0],[0,-.331,.44],[0,.137,-.28],[0,-.7,-.371],[0,1.37,.19],[0,-1.47,.15],
		[1,.11,.08],[1,1.4,.11],[1,-1.34,.05],[2,.083,.0],[2,-1.071,.11],[2,1.267,.0]]
	if a>=poses.size():
		t.done(true,"grip turntable")
		return
	if f==0:t.tap(KEY_1+poses[a][0])
	var slot:Node3D=p.arms.slots[p.weapon]
	if f==22:
		var rot:=Basis.from_euler(Vector3(poses[a][2],poses[a][1],.0))
		var focus:=Vector3(-.021,-.072,.008) if p.weapon==0 else Vector3(-.031,-.053,-.31)
		var depth:=.34+(.193 if absf(poses[a][1])>.56 else .0)+(.244 if p.weapon>0 else .0)
		var framed:=Transform3D(rot,Vector3(.0,.0,-depth)-rot*focus)
		var rig:Node3D=p.arms.rig
		rig.transform=(framed*slot.transform.affine_inverse()).scaled(Vector3.ONE*.245)
		t.picture("hands"+str(a))

func tick(t):
	if t.trace_preset=="studio":
		view(t)
		return
	var f:int=(t.frame-1)%122
	var slot:=floori((t.frame-1)/122.)
	var p=t.p
	if slot>=3:
		t.done(checked==285 and paused_steps==18 and largest<.28 and is_equal_approx(p.hp,7.),
			"wrist positions=%d frozen=%d measured deviation=%.3f degrees"%[checked,paused_steps,largest])
		return
	if t.frame==1:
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
	var dial=p.arms.monitors[slot]
	if f==0:
		t.tap(KEY_1+slot)
		if not get_tip(dial.pointer) or dial.face.layers!=4 or dial.glass.layers!=4:
			t.done(false,"gauge mesh or visibility layer")
			return
	var id:=str(slot)
	if f==26:t.picture("held"+id)
	if f==31:p.take_damage(31.,p.position+Vector3.LEFT)
	if f==40:
		locked=dial.pointer.global_transform
		t.tap(KEY_ESCAPE)
	if f>=41 and f<=46:
		if t.game.mode!=t.game.PAUSE or not locked.is_equal_approx(dial.pointer.global_transform):
			t.done(false,"needle changed under pause")
			return
		paused_steps+=1
		if f==46:t.tap(KEY_ESCAPE)
	if f==54:t.picture("hurt"+id)
	if f==58:p.aim=true
	if f==77:p.aim=false
	if f==119:t.picture("after"+id)
	if f<27:return
	if p.weapon!=slot or not dial.pointer.is_visible_in_tree() or not dial.face.is_visible_in_tree() or not dial.glass.is_visible_in_tree():
		t.done(false,"missing active gauge")
		return
	var pos:Vector3=dial.face.to_local(dial.pointer.to_global(tip))
	var a:=atan2(pos.y,pos.x)
	var expected:float=deg_to_rad(228.6-2.772*p.arms.hp_shown)
	var error:=absf(rad_to_deg(angle_difference(a,expected)))
	largest=maxf(largest,error)
	checked+=1
	if pos.z<.002 or pos.z>.005 or error>.28:
		t.done(false,"needle misses printed scale by "+str(error)+" at "+str(pos))
		return
	if f==120:
		var point:=screen(p.cam,dial.face.global_position)
		var w:=point.distance_to(screen(p.cam,dial.face.to_global(Vector3(.0324,0,0))))
		var n:Vector3=dial.glass.global_basis.z.normalized()
		var look:Vector3=dial.glass.global_position.direction_to(p.cam.global_position)
		print("WATCH ",slot," at ",point," radius=",w," facing=",look.dot(n)," hp=",p.hp," paper=",p.arms.hp_shown)
		if absf(p.hp-p.arms.hp_shown)>.061 or w<31. or look.dot(n)<.42 or not Rect2(462,623,972,379).has_point(point):
			t.done(false,"unreadable resting dial")
