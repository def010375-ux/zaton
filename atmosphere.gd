extends Node3D
const Mist=preload("res://shaders/vapor.gdshader")
const Flow=preload("res://shaders/cascade.gdshader")
const Cone=preload("res://shaders/lightshaft.gdshader")
const Fields=preload("res://materials/fields.png")
var rng:=RandomNumberGenerator.new()
var disk:GradientTexture2D
var count:=0

func _init():
	rng.seed=562892
	disk=GradientTexture2D.new()
	disk.width=64
	disk.height=64
	disk.fill=GradientTexture2D.FILL_RADIAL
	disk.fill_from=Vector2(.5,.5)
	disk.fill_to=Vector2(1,.5)
	var g:=Gradient.new()
	g.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.6),Color(1,1,1,.0)])
	g.offsets=PackedFloat32Array([0,.36,1])
	disk.gradient=g

func shader(program:Shader,parameters:Dictionary) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=program
	mat.set_shader_parameter("fields",Fields)
	for k in parameters: mat.set_shader_parameter(k,parameters[k])
	return mat

func sheet(p:Vector3,w:float,h:float,mat:Material,yaw:float,subdiv:=0) -> MeshInstance3D:
	var q:=QuadMesh.new()
	q.size=Vector2(w,h)
	q.subdivide_width=1
	q.subdivide_depth=subdiv
	q.material=mat
	var obj:=MeshInstance3D.new()
	obj.mesh=q
	obj.position=p
	obj.extra_cull_margin=maxf(w,h)*.54
	obj.rotation.y=yaw
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return obj

func vapor(p:Vector3,w:float,h:float,tint:String,opacity:float,speed:float,settings:={}) -> MeshInstance3D:
	count+=1
	var parameters:={"color":Color(tint),"opacity":opacity,"speed":speed,"seed":rng.randf_range(-24,24)}
	parameters.merge(settings,true)
	return sheet(p,w,h,shader(Mist,parameters),.0)

func stream(p:Vector3,end_y:float,w:float,yaw:float,tint:String,opacity:float,speed:float,wind:=0.0) -> MeshInstance3D:
	var mat:=shader(Flow,{"wind":wind,"tint":Color(tint),"clarity":opacity,"flow":speed,"seed":rng.randf_range(-35,35)})
	var center:=p
	center.y=(end_y+p.y)*.5
	return sheet(center,w,p.y-end_y,mat,yaw,31)

func beam(a:Vector3,b:Vector3,r1:float,r2:float,tint:String,energy:float,bands:=.4,soft:=.15) -> MeshInstance3D:
	var c:=CylinderMesh.new()
	c.top_radius=r1
	c.bottom_radius=r2
	c.height=a.distance_to(b)
	c.radial_segments=24
	c.rings=0
	var obj:=MeshInstance3D.new()
	obj.mesh=c
	var axis:=(a-b).normalized()
	var x:=axis.cross(Vector3.BACK if absf(axis.z)<.88 else Vector3.RIGHT).normalized()
	obj.transform=Transform3D(Basis(x,axis,x.cross(axis)),(a+b)*.5)
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	obj.material_override=shader(Cone,{"start":to_global(a),"end_point":to_global(b),"radii":Vector2(r1,r2),"brightness":energy,"color":Color(tint),"bands":bands,"softness":soft})
	return obj

func spray(p:Vector3,extent:Vector3,n:int,life:float,tint:String,size:Vector2,speed:Vector2,gravity:float,alpha:float,opts:={}) -> GPUParticles3D:
	var particles:=GPUParticles3D.new()
	particles.position=p
	particles.amount=n
	particles.lifetime=life
	particles.preprocess=life
	particles.randomness=.62
	particles.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.fixed_fps=60
	particles.visibility_aabb=AABB(-extent-Vector3.ONE*6,extent*2+Vector3.ONE*12)
	var proc:=ParticleProcessMaterial.new()
	proc.direction=opts.get("direction",Vector3.UP)
	proc.spread=opts.get("spread",58.)
	proc.gravity=opts.get("gravity",Vector3.DOWN*gravity)
	proc.initial_velocity_min=speed.x
	proc.initial_velocity_max=speed.y
	proc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents=extent
	proc.scale_min=.51
	proc.scale_max=1.36
	proc.damping_min=opts.get("drag",.0)
	proc.damping_max=opts.get("drag",.0)
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0,.15,.68,1])
	g.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,alpha),Color(1,1,1,alpha*.67),Color(1,1,1,0)])
	var colors:=GradientTexture1D.new()
	colors.gradient=g
	proc.color_ramp=colors
	particles.process_material=proc
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(tint)
	mat.albedo_texture=disk
	mat.vertex_color_use_as_albedo=true
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD if opts.get("add",true) else BaseMaterial3D.BLEND_MODE_MIX
	var m:=QuadMesh.new()
	m.size=size
	m.material=mat
	particles.draw_pass_1=m
	add_child(particles)
	return particles
