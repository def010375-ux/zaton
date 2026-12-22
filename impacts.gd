extends Node3D
## Impressions project along local -Y. A new mark inherits the reference
## frame of the collider so it stays on a sliding door or a moving platform.
const Face=preload("res://struck_face.gd")
const ALBEDO:=[preload("res://materials/strikes/stone0.png"),preload("res://materials/strikes/stone1.png"),
	preload("res://materials/strikes/steel0.png"),preload("res://materials/strikes/steel1.png"),
	preload("res://materials/strikes/wood0.png"),preload("res://materials/strikes/wood1.png")]
const NORMAL:=[preload("res://materials/strikes/stone0_n.png"),preload("res://materials/strikes/stone1_n.png"),
	preload("res://materials/strikes/steel0_n.png"),preload("res://materials/strikes/steel1_n.png"),
	preload("res://materials/strikes/wood0_n.png"),preload("res://materials/strikes/wood1_n.png")]
const TINT:=[Color(.454,.383,.321),Color(.324,.311,.279),Color(.428,.211,.073)]
const SPAN:=[.168,.121,.154]
const KEYS:=["pock","ding","splinter"]
const MARKS:=64
const CHIPS:=136
const DUST:=78
var game
var face:=Face.new()
var rng:=RandomNumberGenerator.new()
var slivers:MultiMesh
var grains:MultiMesh
var shards:=[]
var clouds:=[]
var primes:Array[Decal]=[]
var strikes:=[0,0,0]
var fragments:=0
var sparks:=0
var airborne:=0
var echoes:=0
var most_recent:Decal

class Fragment:
	var at:Vector3
	var move:Vector3
	var size:Vector3
	var spin:Vector3
	var frame:Basis
	var angular:float
	var tint:Color
	var age:=.0
	var time:float
	var steel:float
	var floor_y:float
	var bumped:=false

class Cloud:
	var at:Vector3
	var move:Vector3
	var tint:Color
	var age:=.0
	var time:float
	var seed:float
	var size:float
	var density:float
	var drag:=8.46
	var current:=Vector3(.041,-.027,-.023)

func _ready():
	game=get_parent()
	rng.seed=180639
	slivers=batch(chip(),CHIPS)
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	var program:=ShaderMaterial.new()
	program.shader=preload("res://shaders/grit.gdshader")
	program.set_shader_parameter("eddies",preload("res://materials/eddies.png"))
	mesh.material=program
	grains=batch(mesh,DUST)
	# Keep all pages resident in the decal atlas, including between shots.
	for i in ALBEDO.size():
		var d:=make(i)
		d.visible=false
		add_child(d)
		primes.append(d)

func chip()->ArrayMesh:
	var a:=PackedVector3Array([Vector3(-.57,-.1,-.28),Vector3(-.23,-.27,.41),
		Vector3(.47,-.15,.28),Vector3(.34,-.235,-.343),Vector3(.05,.4,.233)])
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in [0,1,2,2,3,0,1,0,4,2,1,4,3,2,4,0,3,4]:
		mesh.add_vertex(a[j])
	mesh.generate_normals()
	var coat:=ShaderMaterial.new()
	coat.shader=preload("res://shaders/chips.gdshader")
	mesh.set_material(coat)
	return mesh.commit()

func batch(mesh:Mesh,count:int)->MultiMesh:
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=mesh
	m.instance_count=count
	m.visible_instance_count=0
	m.custom_aabb=AABB(Vector3(-60.,-21.,-313.),Vector3(252.,97.,384.))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=m
	node.layers=1
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return m

func warm_up(p:Vector3,show:bool):
	for d in primes:
		d.visible=show
		d.position=p
	for m in [slivers,grains]:
		if show:
			m.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.083),p))
			m.set_instance_color(0,TINT[2])
			m.set_instance_custom_data(0,Color(.252,.14,.53,.27))
		m.visible_instance_count=1 if show else 0

func make(i:int)->Decal:
	var d:=Decal.new()
	d.texture_albedo=ALBEDO[i]
	d.texture_normal=NORMAL[i]
	d.normal_fade=.433
	d.cull_mask=3
	d.upper_fade=.17
	d.lower_fade=.29
	d.distance_fade_enabled=true
	d.distance_fade_begin=22.
	d.distance_fade_length=6.
	return d

func mark(report:Dictionary,dir:Vector3,i:int,parent:Node3D):
	if game.marks.size()>=MARKS:
		var old=game.marks.pop_front()
		if is_instance_valid(old):old.queue_free()
	var k:=face.kind
	var n:=face.normal
	var axis:=face.axis.rotated(n,rng.randf_range(-.054,.054) if k==Face.WOOD else rng.randf()*TAU)
	var skew:=1.-smoothstep(.086,.575,absf(n.dot(dir)))
	if skew>.06 and k!=Face.WOOD:
		axis=dir.slide(n).normalized()
	var diameter:float=SPAN[k]*rng.randf_range(.917,1.112)*[1.,.616,.901][i]
	var deep:=.137 if report.get("face_index",-1)>=0 else .345
	var d:=make(k*2+rng.randi_range(0,1))
	if face.object=="railway":
		deep=.023
		diameter*=.733 if k==Face.STEEL else .831
		if k!=Face.STONE:d.cull_mask=1
	elif face.object=="gallery" and k==Face.STEEL and report.position.y<.815:
		deep=.014
		diameter*=.467
	d.size=Vector3(diameter,deep,diameter*(1.+skew*.691))
	var pose:=Basis(n.cross(axis),n,axis)
	var base:=parent if parent else face.tie
	base.add_child(d)
	d.global_transform=Transform3D(pose,report.position+n*.0023)
	game.marks.append(d)
	most_recent=d

func hit(report:Dictionary,dir:Vector3,loud:bool,parent:Node3D):
	var k:=face.pick(report,dir)
	strikes[k]+=1
	var i:int=game.player.weapon
	var at:Vector3=report.position
	mark(report,dir,i,parent)
	if game.qa and game.qa.trace_fire:
		print("MEDIUM ",face.NAMES[k]," surface ",face.last," in ",face.object," face ",report.get("face_index",-1)," at ",at," span ",most_recent.size)
	if loud:
		game.sfx.at(KEYS[k],at,-7.2 if i==1 else -8.61,rng.randf_range(.841,1.167),8.31)
		echoes+=1
	cascade(at,dir,i==1)

func cascade(at:Vector3,dir:Vector3,pellet:bool):
	var k:=face.kind
	var n:=face.normal
	var grain:=face.axis
	var normal_shot:float=-dir.dot(n)
	var ricochet:=dir.bounce(n)
	var eye:Vector3=game.player.cam.global_position
	if at.distance_squared_to(eye)>55.*55.:return
	var floor_y:=at.y-2.37
	var origin:=at+n*.086
	if n.y>.788:floor_y=at.y
	else:
		var cast:=PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*2.6,1|16)
		var beneath:=get_world_3d().direct_space_state.intersect_ray(cast)
		if beneath:floor_y=beneath.position.y
	var mass:=.689 if pellet else 1.
	if k==Face.STEEL:
		var scale:=1.+.681*(1.-normal_shot)
		for j in (6 if pellet else 26):
			var angle:=rng.randf()*TAU
			var tangent:=grain.rotated(n,angle)
			var v:=tangent*rng.randf_range(.32,1.)+n*rng.randf_range(.04,.475)+ricochet*rng.randf_range(.309,.869)
			var line:=v.normalized()*rng.randf_range(1.28,5.75)*mass*scale
			game.scatter.spawn(game.scatter.SHAVINGS,at+line*.008,line,rng.randf_range(.079,.263),floor_y,rng.randf_range(.376,1.197))
			sparks+=1
	var count:int=([4,1,3] if pellet else [15,6,14])[k]
	for j in count:
		var f:=Fragment.new()
		var outward:=grain.rotated(n,rng.randf()*TAU)
		var v:=outward*rng.randf_range(.236,1.)+n*rng.randf_range(.19,.984)+ricochet*.31
		f.at=at+n*.013+outward*rng.randf_range(.0,.034)
		f.move=v.normalized()*rng.randf_range(1.046,4.542)*mass
		f.floor_y=floor_y
		var sz:=rng.randf_range(.007,.028)*mass
		f.size=Vector3(sz,sz*rng.randf_range(.421,.83),sz*rng.randf_range(.638,1.3))
		if k==Face.WOOD:f.size*=Vector3(.51,.413,1.769)
		elif k==Face.STEEL:f.size*=Vector3(.69,.31,.581)
		f.frame=Basis(n.cross(grain),n,grain)
		f.spin=outward
		f.angular=rng.randf_range(-48.,48.)
		f.tint=TINT[k]*rng.randf_range(.361,1.281)
		f.steel=1. if k==Face.STEEL else .0
		f.time=rng.randf_range(.196,.461)
		if shards.size()>=CHIPS:shards.pop_front()
		shards.append(f)
		fragments+=1
	var wisps:int=([3,1,2] if pellet else [11,5,8])[k]
	for j in wisps:
		var c:=Cloud.new()
		var tangent:=grain.rotated(n,rng.randf()*TAU)
		var v:=tangent*rng.randf_range(.017,1.)+n*rng.randf_range(.29,1.21)+ricochet*.366
		c.at=at+v*.046
		c.move=v*rng.randf_range(.648,2.911)*mass
		c.time=rng.randf_range(.352,.889)
		c.tint=TINT[k]*rng.randf_range(.631,1.258)
		c.seed=rng.randf()*174.
		c.density=rng.randf_range(.432,.794)*mass
		c.size=rng.randf_range(.128,.233)*mass
		if k==Face.STEEL:
			c.density*=.527
			c.time*=.619
		if clouds.size()>=DUST:clouds.pop_front()
		clouds.append(c)
		airborne+=1

func tick(dt:float):
	if clouds.is_empty() and shards.is_empty():return
	var count:=0
	for j in range(shards.size()-1,-1,-1):
		var f:Fragment=shards[j]
		f.age+=dt
		if f.age>=f.time:
			shards.remove_at(j)
			continue
		f.move*=exp(-dt*1.987)
		f.move.y-=dt*9.81
		f.at+=f.move*dt
		f.frame=f.frame.rotated(f.spin,dt*f.angular)
		if f.at.y<f.floor_y:
			if f.bumped:
				shards.remove_at(j)
				continue
			f.bumped=true
			f.at.y=f.floor_y+.003
			f.move*=Vector3(.6,-.341,.64)
			f.angular*=-.361
		var height:=1.-smoothstep(.72,1.,f.age/f.time)
		slivers.set_instance_transform(count,Transform3D(f.frame.scaled_local(f.size*height),f.at))
		slivers.set_instance_color(count,f.tint)
		slivers.set_instance_custom_data(count,Color(f.steel,.0,.0,.0))
		count+=1
	slivers.visible_instance_count=count
	count=0
	for j in range(clouds.size()-1,-1,-1):
		var c:Cloud=clouds[j]
		c.age+=dt
		var progress:=c.age/c.time
		if progress>=1.:
			clouds.remove_at(j)
			continue
		c.move=c.move.lerp(c.current,1.-exp(-dt*c.drag))
		c.at+=c.move*dt
		var alpha:=c.density*(1.-smoothstep(.012,1.,progress))
		var radius:=c.size*(.474+2.128*sqrt(progress))
		grains.set_instance_transform(count,Transform3D(Basis.IDENTITY,c.at))
		grains.set_instance_color(count,c.tint)
		grains.set_instance_custom_data(count,Color(radius,progress,c.seed,alpha))
		count+=1
	grains.visible_instance_count=count
