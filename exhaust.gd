extends MultiMeshInstance3D
## Short puffs follow the ship only while inside the exhaust stack. They
## retain a little of its momentum and disperse separately after emergence.
const Crown:=Vector3(.0,5.878,-3.491)
const SLOTS:=144
const BEAT:=.0487
var cloud:ShaderMaterial
var rng:=RandomNumberGenerator.new()
var interval:=.0
var released:=0
var last_point:=Vector3.ZERO
var stamp:=-10.
var high:=.0

func install(w):
	name="Выхлоп"
	rng.seed=60549
	cloud=ShaderMaterial.new()
	cloud.shader=preload("res://shaders/stack.gdshader")
	cloud.set_shader_parameter("vapor",w.water_mist.density)
	cloud.set_shader_parameter("sunlight",w.sun.global_basis.z)
	cloud.render_priority=-23
	var sheet:=QuadMesh.new()
	sheet.size=Vector2.ONE
	sheet.material=cloud
	multimesh=MultiMesh.new()
	multimesh.mesh=sheet
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.instance_count=SLOTS
	multimesh.visible_instance_count=0
	multimesh.custom_aabb=AABB(Vector3(-16.,6.,-246.),Vector3(85.,39.,146.))
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level=true
	global_transform=Transform3D.IDENTITY
	visible=false

func tick(boat,time:float,dt:float):
	var point:Vector3=boat.to_global(Crown)
	if stamp+.38<time:
		interval=0.
		last_point=point
	interval-=dt
	visible=true
	var pilot=boat.pilot
	var effort:float=maxf(absf(pilot.thrust),pilot.load_ratio)
	var idle:=.176+.083*sin(time*1.838)+.059*cos(time*2.568)
	var stroke:float=.681+.269*sin(pilot.screw*5.31)+.063*cos(pilot.screw*10.62)
	while interval<=.0:
		var rng1:=rng.randf()
		var portion:=maxf(.0,1.+interval/dt)
		var root:=last_point.lerp(point,portion)+Vector3(rng.randf_range(-.104,.104),-.081,rng.randf_range(-.104,.104))
		var strength:=clampf((idle+effort)*stroke,.067,1.)
		var i:=released%SLOTS
		high=maxf(high,strength)
		var axes:Basis=boat.global_basis
		multimesh.set_instance_transform(i,Transform3D(axes,root))
		multimesh.set_instance_custom_data(i,Color(time+interval,rng1,strength,pilot.speed))
		released+=1
		interval+=BEAT
	multimesh.visible_instance_count=mini(SLOTS,released)
	stamp=time
	last_point=point
	cloud.set_shader_parameter("clock",time)
