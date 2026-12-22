extends Node3D
## The gas flash uses the current barrel transform. Ejected smoke inherits
## its initial velocity and drifts independently in the space of the room.
const Powders=preload("res://materials/eddies.png")
const Flash=preload("res://shaders/flash.gdshader")
const Lace=preload("res://shaders/lace.gdshader")
const CHARGES:=[.057,.069,.048]
const WIDTH:=[.078,.144,.097]
const LENGTH:=[.134,.221,.172]
const POWER:=[3.467,6.311,3.126]
const REACH:=[4.782,6.171,5.25]
const CAST:=[.261,.449,.201]
const LIMIT:=72
var sparks:MultiMesh
var specks=RandomNumberGenerator.new()
var residue:=[]
var kindled:=0
var source:MeshInstance3D
var light:OmniLight3D
var bounce:OmniLight3D
var smoke:MultiMesh
var grains=RandomNumberGenerator.new()
var held:=1.
var size:=1.
var lean:=.0
var blend:=.0
var serial:=0
var hot:=false
var weapon:=-1
var points:=[]
var burnt:=0
var launched:=Vector3.ZERO
var during:=.0
var barrier:=Plane()
var intercept:=INF
var echo_count:=0
var shunted:=0
var clipped:=0
var backdraft:=0
var check:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.FORWARD,1|16)

# Constrain the hot jet to the side of the nearest solid face. Residual
# particles each retain the contact plane of their own shot.
func trace_wall(start:Vector3,front:Vector3):
	check.from=start
	check.to=start+front*.915
	check.hit_from_inside=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(check)
	intercept=INF
	barrier=Plane()
	if hit.is_empty():return
	var normal:Vector3=hit.normal
	if normal.length_squared()<.9:normal=-front
	if normal.dot(front)>.0:normal=-normal
	barrier=Plane(normal,hit.position)
	intercept=start.distance_to(hit.position)
	echo_count+=1

func skim(f):
	if f.wall.normal.length_squared()<.5:return
	var rise:float=f.wall.distance_to(f.travel)
	if rise>.019:return
	var n:Vector3=f.wall.normal
	f.travel+=n*(.019-rise)
	var toward:float=f.velocity.dot(n)
	if toward<.0:
		var outward:Vector3=f.travel-f.point
		outward=outward.slide(n)
		var up:=Vector3.UP.slide(n)
		f.velocity=f.velocity.slide(n)*.674+(.123*n+.148*up+.226*outward.normalized())*(-toward)
		f.wind=f.wind.slide(n)
		backdraft+=1

func reflect(f):
	if f.wall.normal.length_squared()<.5:return
	var rise:float=f.wall.distance_to(f.point)
	if rise>.003:return
	f.point+=f.wall.normal*(.003-rise)
	if f.velocity.dot(f.wall.normal)<0.:
		f.velocity=f.velocity.bounce(f.wall.normal)*.551
		f.gain*=.713
		shunted+=1

class Wisp:
	var wall:=Plane()
	var point:Vector3
	var travel:Vector3
	var velocity:Vector3
	var wind:Vector3
	var age:=.0
	var time:=.0
	var size:=.0
	var seed:=.0
	var density:=.0

func paint(shader:Shader)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("eddies",Powders)
	return mat

func _ready():
	grains.seed=2158023
	source=MeshInstance3D.new()
	var volume:=BoxMesh.new()
	volume.size=Vector3.ONE
	volume.material=paint(Flash)
	source.mesh=volume
	source.layers=4
	source.ignore_occlusion_culling=true
	source.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(source)
	light=lantern(3,"ffab5d",.886)
	bounce=lantern(4,"ffb979",.434)
	bounce.light_specular=.219
	sparkles()
	smoke=MultiMesh.new()
	smoke.transform_format=MultiMesh.TRANSFORM_3D
	smoke.use_custom_data=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=paint(Lace)
	smoke.mesh=quad
	smoke.instance_count=LIMIT
	smoke.visible_instance_count=0
	smoke.custom_aabb=AABB(Vector3(-32.,-9.,-231.),Vector3(144.,61.,288.))
	var plumage:=MultiMeshInstance3D.new()
	plumage.multimesh=smoke
	plumage.layers=4
	plumage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plumage)
	clear()

func lantern(mask:int,color:String,attenuation:float)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.light_cull_mask=mask
	lamp.light_color=Color(color)
	lamp.light_size=.056
	lamp.light_volumetric_fog_energy=.017 if mask==3 else .0
	lamp.omni_attenuation=attenuation
	add_child(lamp)
	return lamp

func clear():
	source.visible=false
	bounce.visible=false
	light.visible=false
	held=1.
	hot=false
	weapon=-1

func warm_up(p:Vector3,show:bool):
	source.visible=show
	smoke.visible_instance_count=1 if show else 0
	if show:
		source.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.2),p)
		source.set_instance_shader_parameter("shot",Vector4(.1,.2,.1,.1))
		smoke.set_instance_transform(0,Transform3D(Basis.IDENTITY,p))
		smoke.set_instance_custom_data(0,Color(.26,.177,.66,.048))
		sparks.set_instance_transform(0,Transform3D(Basis.IDENTITY,p))
		sparks.set_instance_custom_data(0,Color(.06,.0,.0,.06))
	sparks.visible_instance_count=1 if show else 0

func ignite(i:int):
	serial+=1
	weapon=i
	held=.0
	during=CHARGES[i]*grains.randf_range(.932,1.08)
	lean=grains.randf_range(.0,TAU)
	size=grains.randf_range(.84,1.113)
	blend=grains.randf_range(.0,13.)
	hot=true

func plume(at:Vector3,axis:Basis,motion:Vector3):
	launched=at
	var length:float=LENGTH[weapon]
	var big:=weapon==1
	for j in [5,9,4][weapon]:
		var f:=Wisp.new()
		f.wall=barrier
		var jet:bool=j<2
		var amount:=grains.randf_range(.221,1.) if jet else grains.randf_range(.04,.44)
		var scatter:=Vector3(grains.randf_range(-.286,.286),grains.randf_range(-.16,.33),-.893)
		scatter*=amount*length
		f.point=at+axis*scatter
		f.travel=f.point
		f.velocity=axis*(scatter*12.)+motion*.32
		if not jet:f.velocity+=Vector3.UP*.163
		f.wind=Vector3(grains.randf_range(-.036,.123),grains.randf_range(.089,.241),grains.randf_range(-.053,.066))
		f.time=grains.randf_range(.268,.479) if jet else grains.randf_range(.444,.819)
		f.size=grains.randf_range(.037,.062)*(1.361 if big else 1.)
		f.seed=grains.randf_range(.1,22.79)
		f.density=grains.randf_range(.231,.418) if jet else grains.randf_range(.096,.231)
		if points.size()>=LIMIT:points.pop_front()
		points.append(f)
		burnt+=1

func advance(dt:float,a:Node3D,socket:Vector3,motion:Vector3):
	if hot:
		var i:=weapon
		var m:=a.global_basis.orthonormalized()
		var start:=a.to_global(socket)
		trace_wall(start,-m.z)
		if held==.0:
			plume(start,m,motion)
			flick(start,m,motion)
		var age:=clampf(held/during,.0,1.)
		var depth:float=LENGTH[i]*(.721+.33*smoothstep(.0,.48,age))*size
		var radius:float=WIDTH[i]*(.926+.485*age)*size
		if intercept<depth+.087:
			var incidence:=absf(barrier.normal.dot(m.z))
			var tip_margin:=.255*radius*sqrt(maxf(.0,1.-incidence*incidence))/maxf(.14,incidence)
			var front:=maxf(.0017,intercept-.004-tip_margin)
			if front<depth:
				clipped+=1
				radius*=lerpf(.327,1.,smoothstep(.0,depth,front))
				depth=front
		var body:=m*Basis(Vector3.BACK,lean)
		body=body*Basis.from_scale(Vector3(radius,radius,depth))
		source.global_transform=Transform3D(body,start-m.z*(depth*.5))
		source.visible=true
		var fuel:=pow(1.-age,1.63)
		source.set_instance_shader_parameter("shot",Vector4(age,blend,fuel,.91 if i==0 else 1.))
		light.visible=true
		light.global_position=start-m.z*depth*.46
		light.omni_range=REACH[i]
		light.light_energy=POWER[i]*fuel*lerpf(.39,1.,smoothstep(.0,.41,intercept))
		bounce.visible=true
		bounce.global_position=start+m.y*.047
		bounce.omni_range=.554
		bounce.light_energy=CAST[i]*fuel
		held+=dt
		if held>=during:hot=false
	elif weapon>=0:clear()
	vapor(dt)
	glints(dt)

func vapor(dt:float):
	if points.is_empty() and smoke.visible_instance_count==0:return
	var n:=0
	for j in range(points.size()-1,-1,-1):
		var f:Wisp=points[j]
		f.age+=dt
		var t:=f.age/f.time
		if t>=1.:
			points.remove_at(j)
			continue
		f.velocity=f.velocity.lerp(f.wind,1.-exp(-dt*9.41))
		f.travel+=f.velocity*dt
		skim(f)
		var density:=f.density*(1.-smoothstep(.0,1.,t))
		var radius:=f.size*(.521+2.717*sqrt(t))
		smoke.set_instance_transform(n,Transform3D(Basis.IDENTITY,f.travel))
		smoke.set_instance_custom_data(n,Color(radius,t,f.seed,density))
		n+=1
	smoke.visible_instance_count=n


class Mote:
	var wall:=Plane()
	var point:Vector3
	var velocity:Vector3
	var age:=.0
	var life:=.0
	var gain:=.0

func sparkles():
	specks.seed=52787
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/scatter.gdshader")
	mat.set_shader_parameter("tint",Color("ffb762"))
	mat.set_shader_parameter("height",.00372)
	mat.set_shader_parameter("width",.000661)
	mat.set_shader_parameter("stretch",.00841)
	mat.set_shader_parameter("gain",4.13)
	var card:=QuadMesh.new()
	card.size=Vector2.ONE
	card.material=mat
	sparks=MultiMesh.new()
	sparks.transform_format=MultiMesh.TRANSFORM_3D
	sparks.use_custom_data=true
	sparks.mesh=card
	sparks.instance_count=36
	sparks.visible_instance_count=0
	sparks.custom_aabb=AABB(Vector3(-32.,-9.,-231.),Vector3(144.,61.,288.))
	var e:=MultiMeshInstance3D.new()
	e.layers=4
	e.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.multimesh=sparks
	add_child(e)

func flick(at:Vector3,m:Basis,motion:Vector3):
	for j in [5,12,4][weapon]:
		var f:=Mote.new()
		f.wall=barrier
		var speed:=specks.randf_range(3.21,6.214)
		var ray:=Vector3(specks.randf_range(-.56,.56),specks.randf_range(-.413,.51),-1.)
		var v:Vector3=m*ray.normalized()
		f.point=at+v*specks.randf_range(.017,.041)
		f.velocity=v*speed+motion*.32
		f.life=specks.randf_range(.046,.131)
		f.gain=specks.randf_range(.33,.922)
		if residue.size()>=36:residue.pop_front()
		residue.append(f)
		kindled+=1

func glints(dt:float):
	if residue.is_empty() and sparks.visible_instance_count==0:return
	var n:=0
	for j in range(residue.size()-1,-1,-1):
		var f:Mote=residue[j]
		f.age+=dt
		if f.age>=f.life:
			residue.remove_at(j)
			continue
		f.velocity*=exp(-dt*11.)
		f.velocity.y-=9.81*dt
		f.point+=f.velocity*dt
		reflect(f)
		var strength:float=(1.-f.age/f.life)*f.gain
		sparks.set_instance_transform(n,Transform3D(Basis.IDENTITY,f.point))
		sparks.set_instance_custom_data(n,Color(f.velocity.x,f.velocity.y,f.velocity.z,strength))
		n+=1
	sparks.visible_instance_count=n