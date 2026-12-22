extends RefCounted

## Measure the real imported luminous sight mesh against the firing ray.
## This does not assume that the offsets in the rig are correct.
var target:Node3D
var bead:Vector3
var largest:=0.
var samples:=0
var sleeves=preload("res://cuff_test.gd").new()

func find_marker(player,slot:int)->bool:
	target=null
	var gun:Node3D=player.arms.guns[slot]
	for item in gun.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=item.mesh
		for i in mesh.get_surface_count():
			var ink:Material=item.get_active_material(i)
			if ink.resource_name!=["pilotbeam","wakebeam","speck"][slot]:continue
			var points:PackedVector3Array=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var low:=Vector3.ONE*100.
			var high:=-low
			for point in points:
				if slot==0 and point.z>-.16:continue
				if slot==2 and point.y<.115:continue
				low=low.min(point)
				high=high.max(point)
			if low.x>high.x:continue
			target=item
			bead=(low+high)*.5
			print("SIGHT ",slot," part=",item.name," model=",bead," extent=",high-low)
			return true
	return false

func shoulder(t,pressed:bool):
	var btn:=InputEventMouseButton.new()
	btn.button_index=MOUSE_BUTTON_RIGHT
	btn.pressed=pressed
	t.game._input(btn)

func tick(t):
	var p=t.p
	var i:=floori((t.frame-1)/179.)
	var f:=int(t.frame-1)%179
	var key:String=["pilot","burun","bosun"][mini(i,2)]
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
	if i>2:
		t.done(sleeves.report() and samples==78 and largest<.5 and p.total_shots==5,"physical beads, sight line and moving aim deviation %.3f pixels at 1080p"%largest)
		return
	if f==0:
		t.tap(KEY_1+i)
		if not find_marker(p,i):
			t.done(false,"front marker "+str(i))
			return
	if t.frame>1:sleeves.sample(p,t.frame)
	if f==24:t.picture(key+"_hip")
	if f==29:shoulder(t,true)
	if f==42:t.picture(key+"_aim")
	if f==43:t.key(KEY_W,true)
	if f>43 and f<64:
		var e:=InputEventMouseMotion.new()
		e.screen_relative=Vector2(sin(f*.38)*6.,cos(f*.71)*3.)
		t.game._input(e)
	if f==62:t.key(KEY_W,false)
	if f>=41 and f<=66:
		var v:Vector3=p.cam.to_local(target.to_global(bead))
		var err:=Vector2(v.x,v.y).length()*540./(-v.z*tan(deg_to_rad(p.cam.fov*.5)))
		largest=maxf(largest,err)
		samples+=1
		if err>.5 or v.z>=0. or p.zoom<.999:
			t.done(false,"physical sight error "+str(err)+" at "+str(f))
			return
	if f==68:t.mouse(true)
	if f==69:t.mouse(false)
	if f==70:t.picture(key+"_flash")
	if f==77:shoulder(t,false)
	if f==90:t.tap(KEY_R)
	if f==111:t.picture(key+"_open")
	if f==137:t.picture(key+"_insert")
	if f==151:t.picture(key+"_rack")
