extends RefCounted

## Each wheel drives a packing-gland jet across the aisle. Gas can
## interrupt the charge but cannot damage or kill the animal.
const Pressure=preload("res://shaders/overpressure.gdshader")
const Fields=preload("res://materials/fields.png")
const Valve=preload("res://strikable.gd")
const PACKETS:=112
const REACH:=3.385
var jets:=MultiMesh.new()
var vents:=[]
var rng:=RandomNumberGenerator.new()
var game
var impacts:=0
var released:=0
var catches:=0
var active:=0
var clock:=-1.
var sway:=.0
var weight:=.0
var knock:=.0
var cast:ConcavePolygonShape3D
var last
var latest:=Vector3.ZERO
var contact:=-1.
var interrupted:=0

class Stopcock:
	var location:Vector3
	var tip:Vector3
	var normal:Vector3
	var rim:MeshInstance3D
	var valve:StaticBody3D
	var steam:MultiMeshInstance3D
	var material:=ShaderMaterial.new()
	var age:=-1.
	var speed:=.0
	var rest:=.0
	var pilot:=-1.
	var milestone:=1
	var charge:=.0
	var struck:=false
	var hits:=0
	var rattle:AudioStreamPlayer3D
	var glow:Material

func ready():
	rng.seed=743927
	jets.transform_format=MultiMesh.TRANSFORM_3D
	jets.use_custom_data=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	jets.mesh=quad
	jets.instance_count=PACKETS
	for i in PACKETS:
		jets.set_instance_transform(i,Transform3D.IDENTITY)
		jets.set_instance_custom_data(i,Color((i+rng.randf())/PACKETS,rng.randf(),rng.randf(),rng.randf()))
	jets.custom_aabb=AABB(Vector3(-REACH-1.6,-1.34,-1.49),Vector3(REACH+3.06,5.75,2.98))

func fit(g,unit:Node3D):
	if vents.is_empty():
		game=g.w.game
		ready()
	var vent:=Stopcock.new()
	vent.location=unit.to_global(Vector3(-.801,0,0))
	vent.normal=-unit.global_basis.x
	vent.tip=unit.to_global(Vector3(-.647,.095,.065))
	vent.rim=unit.find_child("Handwheel*",true,false)
	if not cast:
		cast=vent.rim.mesh.create_trimesh_shape()
		cast.backface_collision=true
	vent.valve=Valve.new()
	vent.valve.name="Маховик"
	vent.valve.collision_layer=16
	vent.valve.collision_mask=0
	vent.valve.lockout=.206
	unit.add_child(vent.valve)
	var shape:=CollisionShape3D.new()
	shape.shape=cast
	vent.valve.add_child(shape)
	vent.valve.cylinder(Vector3(-.788,.0,.0),.043,.135,Vector3(0,0,PI*.5))
	vent.valve.struck.connect(hit.bind(vent))
	var trunk:MeshInstance3D=unit.find_child("Sluice*",true,false)
	g.bullet_mesh(trunk,trunk.mesh,Vector3.ZERO)
	vent.material.shader=Pressure
	vent.material.set_shader_parameter("fields",Fields)
	vent.material.set_shader_parameter("phase",.129+vents.size()*1.34)
	vent.material.set_shader_parameter("reach",REACH)
	vent.material.render_priority=4
	vent.steam=MultiMeshInstance3D.new()
	vent.steam.layers=1
	vent.steam.multimesh=jets
	vent.steam.position=unit.to_local(vent.tip)
	vent.steam.material_override=vent.material
	vent.steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vent.steam.visible=false
	unit.add_child(vent.steam)
	vent.glow=g.gear.treatments.valve.duplicate()
	vent.glow.set_shader_parameter("tint",Color("c64019"))
	vent.milestone=1 if vent.location.z< -27. else (2 if vent.location.z< -18. else 3)
	vent.glow.set_shader_parameter("rust",.399)
	for i in vent.rim.mesh.get_surface_count():
		if vent.rim.mesh.surface_get_material(i).resource_name=="valve":vent.rim.set_surface_override_material(i,vent.glow)
	vents.append(vent)

func preview(on:bool):
	if vents.size()<3:return
	var v:Stopcock=vents[2]
	v.material.set_shader_parameter("age",.391 if on else .0)
	v.steam.visible=on

func hit(point:Vector3,n:Vector3,direction:Vector3,gun:int,v:Stopcock):
	impacts+=1
	last=v
	latest=point
	game.scatter.sparks(point,n,14 if gun!=1 else 21,false)
	var torque:=v.normal.dot((point-v.location).cross(direction))
	v.speed=clampf(-torque*34.8,-11.1,11.1)
	if absf(v.speed)<3.7:v.speed=3.7 if torque<0. else -3.7
	if v.rest>.0:
		game.sfx.at("ding",point,-9.6,rng.randf_range(.917,1.115),6.49)
		return
	v.hits+=1
	released+=1
	v.steam.visible=true
	v.material.set_shader_parameter("age",.0)
	v.age=.0
	v.struck=false
	v.rest=3.162
	v.charge=.934 if gun==2 else 1.
	v.material.set_shader_parameter("charge",v.charge)
	v.rattle=game.sfx.at("escape",v.tip,-5.414,rng.randf_range(.824,1.016),11.53)

func push(v:Stopcock,c):
	if clock>=.0 or v.struck or c.state==c.DEAD:return
	if c.state==c.RECOVER or (c.state==c.WINDUP and c.maul.spent):return
	var chest:Vector3=c.position+Vector3.UP*1.14-c.basis.z*.673
	var gap:=chest-v.tip
	var axial:=gap.dot(v.normal)
	var dst:=REACH*(1.-exp(-5.83*v.age))*v.charge
	if axial<.0 or axial>dst+.616:return
	if absf(gap.z)>.987+.135*axial or absf(gap.y)>.879:return
	clock=.0
	v.struck=true
	sway=-v.normal.x
	catches+=1
	contact=game.elapsed
	c.tilt=sway
	c.wound_t=maxf(c.wound_t,.192)
	c.last_noise=.57
	c.hood.duration=minf(c.hood.duration,c.hood.age)
	c.hood.recovering=maxf(1.83,c.hood.recovering)
	c.voice.emit(c,&"grunt",.861)
	if c.state==c.WINDUP:
		c.maul.spent=true
		c.maul.open=false
		c.attack_count+=1
		c.state=c.RECOVER
		c.timer=1.164
		interrupted+=1
	c.stiff=maxf(c.stiff,1.153)
	var below:=Vector3(chest.x,.77,chest.z)
	game.world.water.ripple(below,.398)
	game.scatter.splash(below,29,1.14)

func prime(v:Stopcock,dt:float):
	if v.pilot<.0 and game.world.lit_count>=v.milestone and game.stage==game.POWER:
		v.pilot=.0
	if v.pilot<.0 or v.pilot>4.167:return
	v.pilot+=dt
	var fed:float=smoothstep(.0,.161,v.pilot)*(1.-smoothstep(2.07,4.157,v.pilot))
	var heat:float=fed*(.169+.067*cos(v.pilot*8.371)) if v.rest<=.0 else .0
	v.glow.set_shader_parameter("lit",heat)

func tick(dt:float):
	active=0
	for v:Stopcock in vents:
		prime(v,dt)
		if absf(v.speed)>.006:
			v.rim.rotation.x+=v.speed*dt
			v.valve.rotation.x=v.rim.rotation.x
			v.speed*=exp(-4.291*dt)
		if v.rest>.0:v.rest=maxf(.0,v.rest-dt)
		if v.age<.0:continue
		v.age+=dt
		v.material.set_shader_parameter("age",v.age)
		if v.age>2.317:
			v.age=-1.
			v.steam.visible=false
			continue
		active+=1
		if v.age>.051 and v.age<.873 and game.first and game.stage in [game.POWER,game.ASSAULT]:
			push(v,game.first)
	if clock<.0:return
	clock+=dt
	weight=smoothstep(.0,.211,clock)*(1.-smoothstep(.616,1.131,clock))
	knock=smoothstep(.0,.116,clock)*(1.-smoothstep(.231,.551,clock))
	if clock>=1.273:clock=-1.

func speed()->float:
	if clock<.0:return 1.
	return 1.-.937*smoothstep(.0,.173,clock)*(1.-smoothstep(.752,1.19,clock))
