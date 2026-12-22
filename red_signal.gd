extends "res://geo.gd"
## Signal over the fairway. An impulsive rise followed by a bright break
## and the slower descent of the burning star. The smoke stays in the airflow.
const Plume=preload("res://shaders/wake_smoke.gdshader")
const Star=preload("res://shaders/red_star.gdshader")
const APEX:=1.829
const G:=9.81
const SURFACE:=7.06
const STEP:=1./60.
var w
var body:Node3D
var cloud:MultiMeshInstance3D
var volume:ShaderMaterial
var lamp:OmniLight3D
var bowl:OmniLight3D
var radiance:Array[ShaderMaterial]=[]
var lip:Vector3
var liquid:=false
var exploded:=false
var pressure:=.0
var lit:=.0
var burst:=false
var fired_report:=false
var sizzle:AudioStreamPlayer3D
var clouds:=0
var stars:=0
var flight:=.0
var age:=-1.

func populate(world):
	w=world
	mats=world.mats
	rng.seed=984150
	name="Красная звезда"
	lip=w.dispenser.muzzle()
	body=pivot(self,lip)
	body.name="Ракета"
	body.visible=false
	bowl=point(self,lip+Vector3.UP*.336,"ff491e",0.,6.57)
	bowl.light_specular=.471
	bowl.light_volumetric_fog_energy=.113
	bowl.light_size=.253
	bowl.omni_attenuation=1.351
	lamp=point(body,Vector3.ZERO,"ff220d",8.,19.)
	lamp.omni_attenuation=1.372
	lamp.light_size=.242
	lamp.light_volumetric_fog_energy=.51
	var lo:=APEX
	var hi:=12.
	for i in 18:
		var middle:=(lo+hi)*.5
		if path(middle).y>SURFACE:lo=middle
		else:hi=middle
	flight=(hi+lo)*.5
	for jet in [false,true]:
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE
		var item:=MeshInstance3D.new()
		var mat:=ShaderMaterial.new()
		item.mesh=quad
		mat.shader=Star
		mat.render_priority=68
		mat.set_shader_parameter("jet",jet)
		item.material_override=mat
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.extra_cull_margin=4.
		body.add_child(item)
		radiance.append(mat)
	load_smoke()

func path(t:float)->Vector3:
	var h:=minf(t,APEX)
	var coast:=maxf(.0,t-APEX)
	var brake:=1.-exp(-coast*2.35)
	var height:=G*(APEX*h-.5*h*h)-3.17*(coast-brake/2.35)
	var along:=36.11*(1.-exp(-.547*t))-1.063*(1.-exp(-17.03*t))
	var bank:=9.14*(1.-exp(-.617*t))-.181*(1.-exp(-16.94*t))
	var drift:=sin(coast*2.812)*.413+sin(coast*5.217)*.112
	var wobble:=smoothstep(.0,.394,t)*(1.-smoothstep(.93,1.764,t))
	bank+=.083*wobble*sin(t*21.84)+brake*(drift+.469*coast)
	along+=.096*wobble*cos(t*18.38)+brake*(.288*sin(coast*3.197)-coast*.28)
	return lip+Vector3(-bank,height,-along)

func load_smoke():
	var motes:=[]
	# Separate sparse knots of smoke from the initial muzzle blast.
	for i in 15:
		var t:=rng.randf_range(.001,.236)
		var drift:=Vector3(rng.randf_range(-.283,.206),rng.randf_range(.042,.572),rng.randf_range(-.317,.076))
		motes.append([lip+drift,Color(-t,rng.randf(),rng.randf_range(.129,.257),rng.randf_range(.263,.596))])
	var t:=.0001
	while t<flight:
		var p:=path(t)
		var heading:=path(t+STEP)-p
		var radius:=lerpf(.133,.329,smoothstep(.04,1.698,t))
		var k:=1 if t>.41 else 2
		for i in k:
			var u:=rng.randf()
			var d:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
			var peak:=.735 if t>2.16 else .871
			var mass:=rng.randf_range(.497,1.044)*peak*(1.-smoothstep(flight-.569,flight,t))
			motes.append([p+d*radius*.328,Color(t,u,radius*rng.randf_range(.8,1.64),mass)])
		t+=clampf(.743*radius*STEP/maxf(.001,heading.length()),.0073,.078)
	clouds=motes.size()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	volume=ShaderMaterial.new()
	volume.shader=Plume
	volume.render_priority=-20
	volume.set_shader_parameter("sunlight",w.sun.global_basis.z)
	volume.set_shader_parameter("vapor",w.water_mist.density)
	quad.material=volume
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=clouds
	mm.custom_aabb=AABB(lip+Vector3(-28.,-7.,-51.),Vector3(45.,43.,63.))
	# High and far billows first for transparency at deck height.
	motes.reverse()
	for i in clouds:
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,motes[i][0]))
		mm.set_instance_custom_data(i,motes[i][1])
	cloud=MultiMeshInstance3D.new()
	cloud.name="Дым на ветру"
	cloud.multimesh=mm
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.visible=false
	add_child(cloud)

func fire(t:float,dt:float):
	if age>flight+6.6:return
	age=t
	if t<0:return
	var time:=minf(flight,t)
	var p:=path(time)
	var speed:=(path(time+STEP*.25)-p)*240.
	body.global_position=p
	body.visible=t<flight
	cloud.visible=t<flight+6.5
	if not burst:
		burst=true
		sizzle=w.game.sfx.at("phosphor",p,-16.73,.987,7.77)
		w.game.scatter.sparks(lip,Vector3.UP,53,true)
	if not exploded and t>=APEX-.067:
		exploded=true
		w.game.scatter.sparks(p,Vector3.UP,71,true)
	if is_instance_valid(sizzle):
		sizzle.global_position=p
	if not fired_report and t>=APEX-.067+p.distance_to(w.game.player.cam.global_position)/343.:
		fired_report=true
		w.game.sfx.at("starsplit",p,-6.24,1.,19.)
	if not liquid and t>=flight:
		liquid=true
		w.water.ripple(p,.828)
		w.game.scatter.splash(p+Vector3.UP*.047,32,1.58)
		w.game.sfx.at("brine",p,-9.41,.986,19.)
	pressure=exp(-19.33*t)
	var peak:=exp(-9.27*absf(t-APEX+.067))
	var hot:=(1.-smoothstep(flight-.363,flight,t))
	lit=hot*(.91+.091*sin(t*59.18)+.115*sin(t*16.332)+pressure*.55+peak*2.36)
	bowl.light_energy=3.719*pressure
	lamp.light_energy=(3.47+smoothstep(.0,.32,t)*34.17)*lit
	for mat in radiance:
		mat.set_shader_parameter("luminosity",lit)
		mat.set_shader_parameter("run",t)
		mat.set_shader_parameter("travel",speed)
		mat.set_shader_parameter("spread",1.+peak*.637)
	volume.set_shader_parameter("run",t)
	volume.set_shader_parameter("flame",Vector4(p.x,p.y,p.z,lit))
	if t<flight-.19:
		var count:=2 if t<APEX else 1
		for i in count:
			var drift:=Vector3(rng.randf_range(-.8,.8),rng.randf_range(-.791,.812),rng.randf_range(-.74,.77))
			var v:=speed*rng.randf_range(.124,.612)+drift*1.791
			w.game.scatter.spawn(w.game.scatter.STEEL,p+drift*.112,v,rng.randf_range(.157,.584),SURFACE,.95)
			stars+=1
