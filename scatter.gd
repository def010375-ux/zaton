extends Node3D

# Short-lived glints and tendrils, batched separately by colour.
const Spray=preload("res://shaders/scatter.gdshader")
const MAX_COUNT:=256
enum {WATER,ARC,STEEL,SHAVINGS}
class Fleck:
	var where:Vector3
	var velocity:Vector3
	var start:float
	var ttl:float
	var floor_y:float
	var bounce:bool
	var gain:float
var lists:=[]
var emitters:Array[MultiMesh]=[]
var rng:=RandomNumberGenerator.new()
var clock:=0.

func _ready():
	rng.seed=60513
	create_layer("b4d7da",.022,.021,.015,.97)
	create_layer("ffe5a7",.028,.0094,.024,6.45)
	create_layer("ffb649",.034,.0134,.017,3.8)
	create_layer("ff963e",.009,.00327,.01246,7.19,true)
	glass_pool()

func create_layer(color:String,length1:float,radius:float,speed:float,intensity:float,hot_flake:=false):
	var mat:=ShaderMaterial.new()
	mat.shader=Spray
	mat.set_shader_parameter("tint",Color(color))
	mat.set_shader_parameter("hot_flake",hot_flake)
	mat.set_shader_parameter("height",length1)
	mat.set_shader_parameter("width",radius)
	mat.set_shader_parameter("stretch",speed)
	mat.set_shader_parameter("gain",intensity)
	var shape:=QuadMesh.new()
	shape.size=Vector2.ONE
	shape.material=mat
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=shape
	mesh.instance_count=MAX_COUNT
	mesh.visible_instance_count=0
	mesh.custom_aabb=AABB(Vector3(-30,-14,-243),Vector3(151,64,297))
	var item:=MultiMeshInstance3D.new()
	item.multimesh=mesh
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	lists.append([])
	emitters.append(mesh)

func spawn(k:int,at:Vector3,velocity:Vector3,lifetime:float,floor_y:float,gain:float):
	var pool:Array=lists[k]
	if pool.size()>=MAX_COUNT: pool.pop_front()
	var particle:=Fleck.new()
	particle.start=clock
	particle.where=at
	particle.velocity=velocity
	particle.floor_y=floor_y
	particle.ttl=lifetime
	particle.bounce=k!=WATER
	particle.gain=gain
	pool.append(particle)

func sparks(at:Vector3,axis:Vector3,count:=17,hot:=true):
	var n:=axis.normalized()
	for j in count:
		var v:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.831,1.281),rng.randf_range(-1.,1.))
		v+=n*(.307+rng.randf()*.65)
		spawn(ARC if hot else STEEL,at+v*.039,v*rng.randf_range(.555,2.284),rng.randf_range(.213,.836),.792 if at.y<6.2 else 7.739,rng.randf_range(.66,1.))

func splash(at:Vector3,count:=17,energy:=.95):
	var floor_height:=at.y-.013
	for j in count:
		var d:=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)
		var v:=d*rng.randf_range(.21,1.762)+Vector3.UP*rng.randf_range(.716,2.618)
		var loc:=at+d*rng.randf_range(.052,.185)
		spawn(WATER,loc,v*energy,rng.randf_range(.19,.616),floor_height,rng.randf_range(.34,.83))

func tick(dt:float):
	clock+=dt
	glass_tick(dt)
	for j in lists.size():
		var p:Array=lists[j]
		var mesh:MultiMesh=emitters[j]
		var total:=0
		for i in range(p.size()-1,-1,-1):
			var a:Fleck=p[i]
			var t:float=(clock-a.start)/a.ttl
			a.velocity.y-=dt*(11.413 if j==WATER else 9.81)
			a.where+=a.velocity*dt
			if a.where.y<a.floor_y and a.bounce:
				a.bounce=false
				a.where.y=a.floor_y
				a.velocity*=Vector3(.59,-.426,.59)
			if t>=1. or a.where.y<a.floor_y:
				p.remove_at(i)
				continue
			var amp:float=a.gain*(1.-t*t)
			mesh.set_instance_transform(total,Transform3D(Basis.IDENTITY,a.where))
			mesh.set_instance_custom_data(total,Color(a.velocity.x,a.velocity.y,a.velocity.z,amp))
			total+=1
		if mesh.visible_instance_count!=total: mesh.visible_instance_count=total


const Splinter=preload("res://shaders/flint.gdshader")
const GLASS_COUNT:=384
class Shard:
	var where:Vector3
	var velocity:Vector3
	var orientation:Basis
	var start:float
	var ttl:float
	var floor_y:float
	var axis:Vector3
	var speed:float
	var size:Vector3
	var tint:float
	var bounce:=0
var fragments:Array[Shard]=[]
var splinters:MultiMesh
var break_count:=0
var shards_in_water:=0

func glass_pool():
	var tri:=ArrayMesh.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-.44,-.415,0),Vector3(-.099,.664,0),Vector3(.57,-.166,0)])
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN])
	tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat:=ShaderMaterial.new()
	mat.shader=Splinter
	tri.surface_set_material(0,mat)
	splinters=MultiMesh.new()
	splinters.transform_format=MultiMesh.TRANSFORM_3D
	splinters.use_custom_data=true
	splinters.mesh=tri
	splinters.instance_count=GLASS_COUNT
	splinters.visible_instance_count=0
	splinters.custom_aabb=AABB(Vector3(-30,-14,-243),Vector3(151,64,297))
	var glass:=MultiMeshInstance3D.new()
	glass.multimesh=splinters
	glass.layers=1|32
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)

func shatter(xf:Transform3D,extent:Vector2,dir:Vector3,epicentre:Vector3,ground_y:float,heavy:bool,dirty:bool,boundary:=PackedVector3Array()):

	break_count+=1
	for j in (73 if dirty else 121):
		var a:=Shard.new()
		if fragments.size()>=GLASS_COUNT:fragments.pop_front()
		a.start=clock
		a.ttl=rng.randf_range(1.11,2.184)
		a.floor_y=ground_y
		var point:=Vector3(rng.randf_range(-.461,.457)*extent.x,rng.randf_range(-.421,.441)*extent.y,0)
		if boundary.size()==4:
			var u:=.5+point.x/extent.x
			var v:=.5+point.y/extent.y
			point=boundary[0].lerp(boundary[1],u).lerp(boundary[3].lerp(boundary[2],u),v)
		a.where=xf*point
		var flight:=a.where-epicentre
		var speed:=rng.randf_range(.436,1.67)*clampf(1.1-flight.length(),.37,1.)
		var outward:=flight.normalized()+dir*rng.randf_range(-.523,1.124)
		if j%4==0:outward-=dir*1.485
		a.velocity=outward*speed*(1.897 if heavy else 1.24)+Vector3.UP*rng.randf_range(-.25,1.36)
		a.orientation=xf.basis*Basis(Vector3.BACK,rng.randf()*TAU)
		a.axis=Vector3(rng.randf_range(-.99,.99),rng.randf_range(-1.,1.),rng.randf_range(-.59,1.)).normalized()
		a.speed=rng.randf_range(3.,21.75)
		var s:=rng.randf_range(.018,.138)*(.329 if j%3==0 else .922)
		a.size=Vector3(s,s*rng.randf_range(.427,1.723),s)
		a.tint=rng.randf_range(.331,.95)
		fragments.append(a)

func glass_tick(dt:float):
	if splinters==null:return
	var n:=0
	for i in range(fragments.size()-1,-1,-1):
		var a:Shard=fragments[i]
		var t:=clampf((clock-a.start)/a.ttl,.0,1.)
		if t>=1.:
			fragments.remove_at(i)
			continue
		if a.bounce<3:
			a.velocity.y-=dt*9.81
			a.where+=a.velocity*dt
			a.orientation=a.orientation.rotated(a.axis,a.speed*dt)
			var ground:=a.floor_y
			if ground>7.72 and a.where.y<8.72 and a.where.x>39.0:
				if get_parent().world.transit.on_deck(a.where):ground=8.587
			if a.where.z> -12.1 and a.where.z<.24 and absf(a.where.x-7.51)>.684 and absf(a.where.x-7.51)<1.279:ground=1.214
			if a.where.y<ground:
				if a.where.z< -133. and absf(ground-7.06)<.15:
					# Skipping or sinking glass leaves droplets instead of bouncing on the water.
					shards_in_water+=1
					if a.size.x>.078 and shards_in_water%4==0:
						splash(a.where,3,.317)
						get_parent().world.water.ripple(a.where,.041)
					fragments.remove_at(i)
					continue
				a.where.y=ground+.006
				a.bounce+=1
				a.velocity*=Vector3(.68,-.328,.68)
				a.speed*=-.63
				if a.bounce==3:a.orientation=Basis(Vector3.UP,a.tint*9.71)*Basis(Vector3.RIGHT,-PI*.5)
		splinters.set_instance_transform(n,Transform3D(a.orientation.scaled_local(a.size),a.where))
		splinters.set_instance_custom_data(n,Color(1.-smoothstep(.543,1.,t),a.tint,0.,0.))
		n+=1
	if splinters.visible_instance_count!=n:splinters.visible_instance_count=n
