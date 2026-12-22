extends Node3D
## Curled wet leaves, collected in patches, and small groups of independent
## leaves carried by gusts. Point coordinates are in world space.
const Leaf=preload("res://shaders/autumn.gdshader")
const Herbarium=preload("res://materials/t14_leaf_litter.png")

class Falling:
	var home:Vector3
	var location:Vector3
	var size:Vector3
	var tint:Color
	var axis:Vector3
	var spin:Vector3
	var velocity:Vector3
	var life:float
	var turn:float
	var mass:float
	var phase:float
	var resting:=false
	var disturbed:=0.
	var on_ground:=.0
	func fold():
		return Transform3D(Basis.from_euler(axis).scaled_local(size),location)

var sheet:Mesh
var carpet:ShaderMaterial
var flight:ShaderMaterial
var patches:={}
var seeds:Array[Falling]=[]
var drifting:MultiMesh
var rng:=RandomNumberGenerator.new()
var clock_time:=0.
var bearing:=Vector3(-1.,0.,.1)
var floor_height:Callable
var constraint:Callable
var bounds:AABB
var max_age:=12.
var count_leaves:=0
var count_aloft:=0
var kicks:=0
var gust:=.0
var wind_phase:=.0
var wind_speed:=1.0

func setup(key:int,ground:Callable,breeze:=Vector3(-1.,0.,.1),sun:=.0,limit:=Callable()):
	rng.seed=key
	sheet=strip()
	carpet=shader(.171,sun*.191)
	flight=shader(.872,sun)
	bearing=breeze.normalized()
	wind_speed=clampf(breeze.length(),.1,4.)
	floor_height=ground
	constraint=limit

func shader(wind_amt:float,sun:float)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Leaf
	mat.set_shader_parameter("herbarium",Herbarium)
	mat.set_shader_parameter("wind",wind_amt)
	mat.set_shader_parameter("glow",sun)
	return mat

func strip()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		for i in 3:
			var u:=float(i)*.5
			var v:=float(j)/3.
			var ridge:=sin(v*PI)*(.034+absf(u-.5)*.11)
			var n:=Vector3((.5-u)*.267,1.,-.091*cos(v*PI)).normalized()
			st.set_uv(Vector2(u,v))
			st.set_normal(n)
			st.add_vertex(Vector3(u-.5,ridge,v-.5))
	for j in 3:
		for i in 2:
			var a:=j*3+i
			for k in [a,a+1,a+3,a+1,a+4,a+3]:st.add_index(k)
	return st.commit()

func pigment(kind:int,lum:float)->Color:
	return Color((kind+.5)/4.,clampf(lum,.002,.999),rng.randf(),rng.randf())

func settle(at:Vector3,angle:float,length:float,kind:int,lum:float,lean:=0.,roll:=0.):
	var id:=Vector3i((at/Vector3(10.,7.,10.)).floor())
	if not patches.has(id):patches[id]=[]
	var scale3:=Vector3(rng.randf_range(.778,1.12)*length,length,length)
	var basis3:=Basis.from_euler(Vector3(lean,angle,roll)).scaled_local(scale3)
	var xf:=Transform3D(basis3,at)
	patches[id].append([xf,pigment(kind,lum)])
	count_leaves+=1

func windrow(centre:Vector3,rad:Vector2,n:int,dry:=.58,species:=-1,span:=.144):
	for j in n:
		var offset:=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())
		var p:=centre+Vector3(offset.x*rad.x,.0,offset.y*rad.y)
		p.y=float(floor_height.call(p))+.003+(.98-offset.length_squared())*rng.randf_range(.0,.032)
		var lum:=dry+rng.randf_range(-.32,.37)
		var kind:=species if species>=0 and rng.randf()>.35 else rng.randi_range(0,3)
		var size:=span*rng.randf_range(.538,1.224)
		settle(p,rng.randf()*TAU,size,kind,lum,rng.randf_range(-.102,.102),rng.randf_range(-.093,.093))

func mesh_group(amount:int,finish:Material,flying:bool)->MultiMesh:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=sheet
	batch.use_custom_data=true
	batch.instance_count=amount
	var obj:=MultiMeshInstance3D.new()
	obj.multimesh=batch
	obj.extra_cull_margin=.51
	obj.material_override=finish
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if flying else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return batch

func pack():
	for entries in patches.values():
		var m:=mesh_group(entries.size(),carpet,false)
		for j in entries.size():
			m.set_instance_transform(j,entries[j][0])
			m.set_instance_custom_data(j,entries[j][1])
	patches.clear()

func random_point(region:AABB)->Vector3:
	var t:=Vector3(rng.randf(),rng.randf(),rng.randf())
	return region.position+region.size*t

func scatter(where:AABB,span:AABB,n:int,age:=11.34,kind:=-1,size:=.163):
	bounds=span
	max_age=age
	drifting=mesh_group(n,flight,true)
	drifting.custom_aabb=bounds.grow(.256)
	for i in n:
		var a:=Falling.new()
		a.home=random_point(where)
		a.mass=rng.randf_range(.74,1.374)
		a.phase=rng.randf()*TAU
		a.turn=rng.randf_range(-1.,1.)*.928
		a.size=Vector3(rng.randf_range(.75,1.134),1.,1.)*size*rng.randf_range(.62,1.38)
		a.tint=pigment(kind if (kind>=0 and rng.randf()>.29) else rng.randi_range(0,3),rng.randf_range(.437,.974))
		respawn(a)
		var u:=rng.randf()
		var base:=float(floor_height.call(a.location))
		a.location+=bearing*u*minf(4.712,(a.location.y-base)*1.122)
		if constraint.is_valid():a.location=constraint.call(a.location)
		base=float(floor_height.call(a.location))
		a.location.y=lerpf(base+.034,a.location.y,clampf(1.34*u,.0,1.))
		a.life=max_age*rng.randf_range(.253,1.28)
		seeds.append(a)
		drifting.set_instance_transform(i,a.fold())
		drifting.set_instance_custom_data(i,a.tint)
	count_aloft=n

func respawn(a:Falling):
	a.location=a.home+Vector3(rng.randf_range(-.317,.35),rng.randf_range(-.312,.046),rng.randf_range(-.511,.521))
	a.velocity=bearing*wind_speed*rng.randf_range(.252,1.183)+Vector3.DOWN*rng.randf_range(.04,.636)
	a.axis=Vector3(rng.randf(),rng.randf()*TAU,rng.randf())
	a.spin=Vector3(rng.randf_range(-1.782,1.752),a.turn*3.114,rng.randf_range(-2.055,2.025))
	a.life=max_age*rng.randf_range(.894,1.327)
	a.resting=false
	a.disturbed=.0
	a.on_ground=.0

func tick(dt:float,person:Vector3,velocity:Vector3):
	clock_time+=dt
	carpet.set_shader_parameter("clock",clock_time)
	flight.set_shader_parameter("clock",clock_time)
	var sample_time:=clock_time+wind_phase
	gust=.67+.36*sin(sample_time*1.173)+.283*sin(sample_time*1.711)
	var wind:=bearing*wind_speed*(.353+gust*1.233)
	var lateral:=Vector3(bearing.z,.0,-bearing.x)
	var full:=clampf(velocity.length(),.0,6.)
	count_aloft=0
	for i in seeds.size():
		var a:Falling=seeds[i]
		var distance:=person.distance_squared_to(a.location)
		var near:=distance<1.702
		var t:=clock_time+a.phase
		a.life-=dt
		a.disturbed-=dt
		if near and distance<.755 and a.disturbed<.0 and full>.946:
			var out:=(a.location-person).normalized()
			a.velocity+=Vector3.UP*(.40+.264*full)+out*.538+velocity*.278
			a.spin+=Vector3(a.turn,1.,.452-a.turn)*(2.1+full)
			a.disturbed=.61
			a.resting=false
			a.life=maxf(1.573,a.life)
			kicks+=1
		if a.life<=.0 or not bounds.has_point(a.location):
			if near:a.life=.52
			else:respawn(a)
		if a.resting:
			a.axis.x=lerp_angle(a.axis.x,0.,dt*16.)
			a.axis.z=lerp_angle(a.axis.z,0.,dt*16.)
			a.on_ground+=dt
			if a.on_ground>1.36 and gust>1.192 and sin(t*2.7)>.812 and a.mass<.974:
				a.resting=false
				a.on_ground=.0
				a.velocity=wind*.326+Vector3.UP*.624
		else:
			count_aloft+=1
			var swirl:=sin(t*3.621+.21*a.location.x)+.511*sin(t*7.138)
			var slip:=lateral*swirl*.651
			var have:=absf(cos(a.axis.x)*cos(a.axis.z))
			var drag:=1.656+have*.759
			var fall:=-1.582*a.mass+.655*have+.639*sin(t*3.73)+.341*gust
			var flow:=wind*(.597+.28*a.mass)+slip+Vector3.UP*fall
			a.velocity=a.velocity.lerp(flow,dt*drag)
			a.location+=a.velocity*dt
			if constraint.is_valid():a.location=constraint.call(a.location)
			var target_spin:=Vector3(swirl*1.617,a.turn*2.751+.631*sin(t*3.71),a.turn*1.417+sin(t*2.893))
			a.spin=a.spin.lerp(target_spin,dt*2.986)
			a.axis+=a.spin*dt
			var base:=float(floor_height.call(a.location))+.012
			if a.location.y<base:
				a.location.y=base
				if absf(a.velocity.y)>.862:
					a.velocity.y=absf(a.velocity.y)*.188
					a.velocity.x*=.485
					a.velocity.z*=.485
				else:
					a.resting=true
					a.velocity=Vector3.ZERO
					a.on_ground=.0
		drifting.set_instance_transform(i,a.fold())
