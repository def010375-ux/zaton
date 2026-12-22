extends RefCounted

var beast
var point:=Vector3.ZERO
var xform:=Transform3D.IDENTITY
var flight:=Vector3.ZERO
var height:=.0
var paused:=0
var recorded:=0
var tumble:=.0
var speed:=.0
var stationary:=0
var seen:=0
var victim:=&"ValveL0"
var stance:=Vector3(18.,.72,-19.45)
var shots:=0
var early:=false
var floor_hit:=false
var minimum:=INF
var slit:=0

func tick(t):
	var f:int=t.frame
	var game=t.game
	var p=t.p
	var outside:bool="road" in t.trace_preset
	if f==1:
		if OS.get_cmdline_user_args().has("--clean"):game.hud.visible=false
		seed(9216)
		for j in 5:game.world.gallery.illuminate(j,true)
		if outside:stance=Vector3(44.,7.737,-49.)
		if "right" in t.trace_preset:victim=&"ValveR0"
		p.position=stance+Vector3.BACK*3.756
		beast=game.spawn(0,stance,true)
		beast.phase=3.271
		beast.rig.breath=2.12
		beast.animate(.016)
		if not outside:t.tap(KEY_F)
		if "full" in t.trace_preset:p.arms.visible=false
	var rig=beast.rig
	var mantle=rig.mantle
	var side:=1. if victim==&"ValveR0" else -1.
	if mantle.vanes.size()!=6:
		t.done(false,"six independent plates")
		return
	var pane=mantle.vanes[victim]
	if f in [17,73]:
		point=rig.to_global(rig.warped(victim,Vector3(.564*side,1.43,-.837)))
		t.face(point)
	if f==25 or f==76:
		var probe:Dictionary=p.trace(p.cam.global_position,-p.cam.global_basis.z)
		if probe.get("part",&"")!=victim:
			t.done(false,"no exterior "+str(probe.get("part","air")))
			return
		t.picture("before"+str(f))
		flight=probe.position
	if f in [26,77]:
		t.mouse(true)
		t.mouse(false)
		shots+=1
	for age in [0,1,2,4,7,9,13,16,20,24,34,41,46]:
		if f==26+age:t.picture("crack"+str(age))
		if f==77+age:t.picture("away"+str(age))
	if f==31:
		if pane.broken or pane.load<26. or mantle.shatters!=0 or pane.tremor<=.0:
			t.done(false,"protective first strike")
			return
	if f==78:
		if not pane.broken or mantle.shatters!=1 or not pane.loose or not pane.loose.is_ancestor_of(pane.mesh):
			t.done(false,"detached mesh")
			return
		for i in pane.mesh.mesh.get_surface_count():
			var mat:ShaderMaterial=pane.mesh.get_surface_override_material(i)
			if mat in rig.materials.values() or mat.get_shader_parameter("injury_count")!=rig.wound_count or mat.get_shader_parameter("injuries")!=rig.wounds:
				t.done(false,"debonded fracture state")
				return
		# The same line through the original surface must now hit a
		# deeper layer or pass through empty air.
		for dx in range(-5,6):
			for dy in range(-7,8):
				var eye:Vector3=p.cam.global_position
				var target:=flight+Vector3(dx*.021,dy*.032,.0)
				var probe:Dictionary=p.trace(eye,eye.direction_to(target))
				if probe.get("part",&"")==victim:
					t.done(false,"removed plate still blocks a shot")
					return
				if probe.get("collider")==beast:slit+=1
		xform=pane.loose.global_transform
		t.tap(KEY_ESCAPE)
	if f>78 and f<=91:
		if pane.loose.global_transform!=xform:
			t.done(false,"shift during pause")
			return
		paused+=1
		if f==91:t.tap(KEY_ESCAPE)
	if f>=92:
		var pos:Vector3=pane.loose.global_position
		var m:Basis=pane.loose.global_basis
		if not pos.is_finite() or not m.is_finite() or absf(m.determinant()-1.)>.009 or pos.y<stance.y-.31:
			t.done(false,"unstable plate "+str(pos))
			return
		seen+=1
		speed=maxf(speed,pane.loose.linear_velocity.length())
		height=maxf(height,pos.distance_to(xform.origin))
		minimum=minf(minimum,pos.y)
		tumble=maxf(tumble,m.get_rotation_quaternion().angle_to(xform.basis.get_rotation_quaternion()))
		if pane.loose.linear_velocity.length()<.046:stationary+=1
		if f<153 and f%6==0:t.picture("fall"+str(f-91))
		if f==131 or f==198:t.picture("open"+str(f))
		if f==205 or f==242:t.face(pos)
		if f==265:t.picture("rest")
	if f==292:
		print("CAST ",victim," speed ",speed," min height ",minimum," distance ",height," roll ",tumble," pause ",paused," clear ",slit," final ",pane.loose.global_position," stops ",stationary," touches ",mantle.knocks," water ",pane.water)
		t.done(shot_ok(mantle) and paused==13 and speed>.9 and height>.73 and tumble>.863 and slit>46 and stationary>=4 and mantle.knocks==1 and pane.water!=outside,"independent shell, first crack, shed, open fire line, pause, tumble and rest")

func shot_ok(r)->bool:
	return shots==2 and r.shatters==1 and r.guarded==2 and beast.hp>140. and beast.hp<153.
