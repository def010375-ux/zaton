extends Node3D
## A shared mirrored view for each connected stretch of water.
const RiverShader=preload("res://shaders/reach.gdshader")
const Capillary=preload("res://materials/fetch.png")
const WaterShader=preload("res://shaders/water.gdshader")
const Fields=preload("res://materials/fields.png")
const TRACK:=.076
const GALLERY:=.767
const RIVER:=7.06
const NO_REFLECTION:=2
const STREET:=3
var viewport:SubViewport
var mirror:Camera3D
var ripples:=PackedVector4Array()
var ripple_head:=0
var mats:=[]
var game
var full_basin:=false
var bodies:=[]
var last_size:=Vector2i.ZERO
var quality:=.52
# -2 is the untouched state. An outdoor start still has to turn the mirror off.
var plane_index:=-2
var timer:=.0
var ready_tex:=false
var shallows
var channel
var shots_river:=0
var splashes:=0
var splash_time:=-1.
var previous:=Vector3.ZERO
var speed:=.0
var heading:=Vector2(.308,.951)
var last_water_tick:=-1.
var wash

func setup(context):
	game=context
	ripples.resize(8)
	river_collision()
	shallows=preload("res://shallows.gd").new()
	add_child(shallows)
	shallows.setup(self)
	full_basin=OS.get_cmdline_user_args().has("--full-basin")
	if DisplayServer.get_name()=="headless": return
	viewport=SubViewport.new()
	viewport.size=Vector2i(832,468)
	viewport.disable_3d=false
	viewport.gui_disable_input=true
	viewport.handle_input_locally=false
	viewport.own_world_3d=false
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.positional_shadow_atlas_size=1024
	viewport.canvas_cull_mask=0
	add_child(viewport)
	mirror=Camera3D.new()
	mirror.near=.04
	mirror.far=640.0
	mirror.cull_mask=1
	viewport.add_child(mirror)
	mirror.current=true
	pool(Vector3(.0,TRACK,.05),Vector2(6.7,34),.91,"192a2a",.0,1.0)
	pool(Vector3(18,GALLERY,-28.561),Vector2(7.23,30.22),1.2,"14282a")
	pool(Vector3(30,RIVER,-304),Vector2(957,343),1.07,"283c41",1.0)
	wash=preload("res://prop_wash.gd").new()
	add_child(wash)
	wash.setup(mats[2])
	game.world.mats.puddlegrate.set_shader_parameter("water_view",viewport.get_texture())
	game.world.station.coach.floor_polish.set_shader_parameter("mirror_map",viewport.get_texture())
	game.world.passage.polish.set_shader_parameter("mirror_map",viewport.get_texture())
	game.world.pontoon.shine(viewport.get_texture())
	game.world.quay.shine(viewport.get_texture())
	game.world.street.paving.set_shader_parameter("planar",viewport.get_texture())
	ready_tex=true

func pool(p:Vector3,extent:Vector2,gain:float,color:String,river:=0.0,spray:=0.0):
	var mesh:=PlaneMesh.new()
	mesh.size=extent
	var mat:=ShaderMaterial.new()
	if river>.5:
		mesh.subdivide_width=511
		mesh.subdivide_depth=319
		mat.shader=RiverShader
		mat.set_shader_parameter("fetch",Capillary)
		mat.set_shader_parameter("spume",preload("res://materials/spume.png"))
		mat.set_shader_parameter("soundings",preload("res://materials/soundings.png"))
	else:
		mat.shader=WaterShader
		mat.set_shader_parameter("river",river)
		mat.set_shader_parameter("spray",spray)
	mat.set_shader_parameter("fields",Fields)
	mat.set_shader_parameter("planar",viewport.get_texture())
	mat.set_shader_parameter("reflectivity",gain)
	mat.set_shader_parameter("base_tint",Color(color))
	mat.set_shader_parameter("solar_ray",game.world.sun.global_basis.z)
	mat.set_shader_parameter("light_tint",Color("ffb365"))
	mats.append(mat)
	var surface:=MeshInstance3D.new()
	surface.position=p
	surface.mesh=mesh
	if river>.5:surface.custom_aabb=AABB(Vector3(-479.,-1.,-172.),Vector3(958.,2.,552.))
	surface.material_override=mat
	surface.layers=NO_REFLECTION
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	bodies.append(surface)

func ripple(pos:Vector3,strength:float):
	if not ready_tex: return
	ripples[ripple_head]=Vector4(pos.x,pos.z,0,strength)
	ripple_head=(ripple_head+1)%ripples.size()

func _process(dt:float):
	if not ready_tex or not is_instance_valid(game.player): return
	var camera:Camera3D=game.player.cam
	var pos:=camera.global_position
	var index:=-1
	if pos.y<5.9:
		index=0 if pos.x<11.15 else 1
	elif pos.z<-118.64:
		index=2
	elif pos.x>34.14 or pos.z< -72.:
		if not game.world.rain.dry:index=STREET
	if plane_index!=index:
		plane_index=index
		mirror.cull_mask=8 if index==STREET and not game.world.rain.full else 1
		if index==2 and not full_basin:mirror.cull_mask=32
		for i in bodies.size(): bodies[i].visible=i==index
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if index<0 else SubViewport.UPDATE_ALWAYS
	var yard=game.world.street
	yard.paving.set_shader_parameter("plane_gain",(1.-smoothstep(111.,118.44,-pos.z)) if index==STREET else .0)
	if index<0: return
	var size:=get_viewport().get_visible_rect().size
	var dims:=Vector2i(Vector2(get_viewport().get_texture().get_size())*quality)
	if dims!=last_size:
		viewport.size=Vector2i(maxi(64,dims.x),maxi(36,dims.y))
		last_size=dims
	var h:float=yard.LEVEL+yard.reservoir if index==STREET else bodies[index].position.y
	var near_service:=pos.x>6.49 and pos.z< -7.52 and pos.z> -13.07
	if index==0 and (game.world.station.coach.internal or near_service): h=.741
	game.world.passage.polish.set_shader_parameter("gain",smoothstep(6.,8.51,pos.x) if index<2 else .0)
	var basis_cam:=camera.global_basis
	var m:=Vector3(1,-1,1)
	var b:=Basis(basis_cam.x*m,-basis_cam.y*m,basis_cam.z*m)
	mirror.global_transform=Transform3D(b,Vector3(pos.x,2*h-pos.y,pos.z))
	mirror.fov=camera.fov
	timer+=dt
	for i in ripples.size():
		var pulse:=ripples[i]
		pulse.z+=dt
		if pulse.z>1.81: pulse.w=0
		ripples[i]=pulse
	var material:ShaderMaterial=yard.paving if index==STREET else mats[index]
	material.set_shader_parameter("clock",timer)
	material.set_shader_parameter("pulse",ripples)
	if index==2:river_state(material)


func river_collision():
	channel=preload("res://strikable.gd").new()
	channel.collision_layer=16
	channel.collision_mask=0
	channel.lockout=.0
	channel.name="Вода в затоне"
	add_child(channel)
	var plane:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(957.,.183,343.)
	plane.shape=shape
	plane.position=Vector3(30.,RIVER-.0915,-304.)
	channel.add_child(plane)
	channel.struck.connect(hit_river)

func hit_river(at:Vector3,_normal:Vector3,direction:Vector3,gun:int):
	if splash_time!=game.elapsed:
		splash_time=game.elapsed
		splashes=0
		shots_river+=1
		game.sfx.at("jet"+str(shots_river%2),at,-1.47 if gun==1 else -3.135,randf_range(.917,1.083),9.2)
	if splashes>=6:return
	splashes+=1
	var force:=1.52 if gun==0 else (1.411 if gun==2 else 1.203)
	var point:=at+Vector3.UP*.049
	game.scatter.splash(point,23 if gun!=1 else 14,force)
	game.scatter.splash(point+direction*.06,15 if gun!=1 else 9,force*.67)
	ripple(point,.264*force)
	game.world.reeds.wash(point)

func river_state(mat:ShaderMaterial):
	var boat:Node3D=game.world.ferry
	var current:=boat.global_position
	var seconds:float=game.elapsed+(game.state_t if game.mode==game.END else 0.)
	if last_water_tick!=seconds:
		var dt:float=maxf(.0001,seconds-last_water_tick)
		var offset:=Vector2(current.x-previous.x,current.z-previous.z)
		var rate:=offset.length()/dt
		if last_water_tick<.0 or rate>21. or dt>.42:rate=.0
		speed=lerpf(speed,rate,1.-exp(-dt*2.731))
		previous=current
		last_water_tick=seconds
	heading=Vector2(boat.global_basis.z.x,boat.global_basis.z.z).normalized()
	var lamp:Vector3=boat.to_global(Vector3(0,4.79,1.474))
	mat.set_shader_parameter("hull",Vector4(current.x,current.z,heading.x,heading.y))
	mat.set_shader_parameter("speed",speed)
	mat.set_shader_parameter("pilot",lamp)
	mat.set_shader_parameter("running",1.)
	var beam:SpotLight3D=game.world.ferry.source
	var aim:Vector3=-beam.global_basis.z
	mat.set_shader_parameter("lamp_source",beam.global_position)
	mat.set_shader_parameter("lamp_beam",Vector4(aim.x,aim.y,aim.z,game.world.ferry.range_light))
	var light:Node3D=game.world.flare
	var pos:=light.global_position
	var fire:=Vector4(pos.x,pos.y,pos.z,game.world.red_signal.lit if light.visible else .0)
	mat.set_shader_parameter("flare",fire)
	game.world.water_mist.drift(timer,lamp,fire)
	var bell=game.world.buoy
	var loc:Vector3=bell.global_position
	mat.set_shader_parameter("mark",Vector4(loc.x,loc.z,bell.heave,bell.blink))
	mat.set_shader_parameter("lens",bell.beacon.global_position)


# The large waves in reach.gdshader, evaluated at a floating hull. The return
# value stores the two elevation derivatives and the vertical displacement.
const SWELL=[
	[Vector2(.24,.94),9.163,.041,.33,256.],
	[Vector2(-.371,.92),6.476,.023,3.941,181.],
	[Vector2(.588,.72),4.813,.017,2.273,142.],
	[Vector2(-.311,-.97),2.483,.011,4.231,58.],
	[Vector2(.74,-.39),1.37,.0061,2.63,24.]]
func swell(at:Vector2,t:float)->Vector3:
	var d:=at.distance_to(Vector2(30.,-139.))
	var up:=.0
	var slope:=Vector2.ZERO
	for train in SWELL:
		var axis:Vector2=train[0].normalized()
		var k:float=TAU/train[1]
		var phase:float=axis.dot(at)*k-sqrt(k*9.81)*t+train[3]
		var height:float=train[2]*(1.-smoothstep(.41,1.,d/train[4]))
		up+=sin(phase)*height
		slope+=axis*(cos(phase)*height*k)
	var damp:=lerpf(.56,1.,smoothstep(.0,7.,-at.y-132.6))
	return Vector3(slope.x,up,slope.y)*damp
