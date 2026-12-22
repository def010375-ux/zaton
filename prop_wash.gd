extends SubViewport
## Wake history. Each strip remembers where the bow, stern and propeller
## released it. The field is sampled on the moving, tessellated river.
const Flow=preload("res://shaders/ship_wave.gdshader")
const RES:=Vector2i(640,1080)
const METRES:=10.
const FIRST:=Vector2(-2.,-235.)
const STEP:=1./12.
const LANES:=5
const NUMBER:=320
var trail:MultiMeshInstance2D
var slots:MultiMesh
var river:ShaderMaterial
var flow:ShaderMaterial
var count:=0
var next:=.0
var last:=-1.
var running:=false
var max_speed:=.0

func setup(mat:ShaderMaterial):
	name="Кильватер"
	size=RES
	transparent_bg=true
	disable_3d=true
	use_hdr_2d=true
	gui_disable_input=true
	handle_input_locally=false
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	var sheet:=QuadMesh.new()
	sheet.size=Vector2.ONE
	slots=MultiMesh.new()
	slots.transform_format=MultiMesh.TRANSFORM_2D
	slots.use_custom_data=true
	slots.mesh=sheet
	slots.instance_count=NUMBER*LANES
	slots.visible_instance_count=0
	trail=MultiMeshInstance2D.new()
	trail.multimesh=slots
	flow=ShaderMaterial.new()
	flow.shader=Flow
	trail.material=flow
	add_child(trail)
	river=mat
	river.set_shader_parameter("wake_field",get_texture())
	river.set_shader_parameter("chart_origin",FIRST)
	river.set_shader_parameter("chart_gain",Vector2(METRES, METRES)/Vector2(RES))
	river.set_shader_parameter("wake_on",.0)

func change_course():
	count=0
	next=.0
	last=-1.
	slots.visible_instance_count=0
	max_speed=.0

func feed(clock:float,steering):
	if clock<.0:return
	if not running:
		running=true
		render_target_update_mode=SubViewport.UPDATE_ALWAYS
		river.set_shader_parameter("wake_on",1.)
	while count<NUMBER and next<=clock:
		var sample:Vector4=steering.helm(next)
		var heading:=Vector2(sin(sample.z),cos(sample.z))
		var port:=Vector2(heading.y,-heading.x)
		var origin:=(Vector2(sample.x,sample.y)-FIRST)*METRES
		var m:=Transform2D(port*METRES,heading*METRES,origin)
		var offset:=count*LANES
		for i in LANES:
			slots.set_instance_transform_2d(offset+i,m)
			slots.set_instance_custom_data(offset+i,Color(next,sample.w,steering.thrust,i-2))
		max_speed=maxf(max_speed,sample.w)
		count+=1
		next=STEP*count
		slots.visible_instance_count=LANES*count
	flow.set_shader_parameter("age",clock)
	last=clock
