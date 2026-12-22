extends Node3D
## Shared kit for metric geometry. Local +Y is up. Materials and simple meshes are shared.
var mats := {}
var meshes := {}
var rng := RandomNumberGenerator.new()
var bulk: StaticBody3D
var batch_data := {}
var batch_target:Node3D
var cell_span:=Vector3(18,16,18)
var max_range:=.0
var baking := false
var survey_reach:=OS.get_cmdline_user_args().has("--run=portview") and DisplayServer.get_name()=="headless"
var surveying:=OS.has_feature("editor") and (OS.get_cmdline_user_args().has("--run=floodchart") or OS.get_cmdline_user_args().has("--run=sun_bake") or OS.get_cmdline_user_args().has("--run=court_survey"))
var material_provider
var draw_layers:=1
var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _init() -> void:
	rng.seed = 225071

func basic(key:String, tint:String, rough:=0.72, metal:=0.0, glow:=0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = Color(tint)
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = glow
	mats[key] = m
	return m

func palette():
	basic("stone","777770")
	basic("plaster","aea894")
	basic("tunnel","42494a")
	basic("slate","353e41")
	basic("tile","2c626a",0.31)
	basic("steel","75716a",0.38,0.78)
	basic("iron","383b3c",0.36,0.74)
	basic("black","161a1c",0.52,0.23)
	basic("brass","b1793e",0.3,0.66)
	basic("rust","83482c",0.64,0.35)
	basic("wood","614030")
	basic("white","d5c9ad")
	basic("blue","457783",0.45,0.22)
	basic("red","ab3926",0.42,0.3)
	basic("yellow","d59839",0.47,0.27)
	basic("moss","524f34")
	basic("leaves","b6621d")
	basic("bark","3c342f")
	basic("wet","283641",0.09,0.41)
	basic("amber","ffbb5a",0.3,0.0,5.5)
	basic("cold","b6fff1",0.3,0.0,4.0)
	basic("flare","ff3516",0.3,0.0,7.0)
	basic("green","57ffc9",0.3,0.0,1.8)
	basic("ink","0c1314")

func material(key):
	if key is Material:
		return key
	if mats.has(key):
		return mats[key]
	if material_provider:
		return material_provider.material(key)
	return basic(key,key)

func pivot(parent:Node3D,p:=Vector3.ZERO,rot:=Vector3.ZERO) -> Node3D:
	var part:=Node3D.new()
	part.position=p
	part.rotation=rot
	parent.add_child(part)
	return part

func render_mesh(parent:Node3D, mesh:Mesh, p:Vector3, scale3:Vector3, key, rot:=Vector3.ZERO):
	var m:Material=material(key) if key!=null else null
	var xf:=Transform3D(Basis.from_euler(rot).scaled_local(scale3),p)
	if baking:
		var gxf:Transform3D=global_transform.affine_inverse() * parent.global_transform * xf
		var cell:=Vector3i((gxf.origin / cell_span).floor())
		var id:=[mesh,m,shadow,cell,draw_layers,max_range]
		if not batch_data.has(id):
			batch_data[id]=[]
		batch_data[id].append(gxf)
		return null
	var obj:=MeshInstance3D.new()
	obj.layers=draw_layers
	obj.visibility_range_end=max_range
	obj.mesh=mesh
	obj.material_override=m
	obj.transform=xf
	obj.cast_shadow=shadow
	parent.add_child(obj)
	return obj

func flush():
	baking=false
	for id in batch_data:
		var boxes:Array=batch_data[id]
		var a:=MultiMesh.new()
		a.transform_format=MultiMesh.TRANSFORM_3D
		a.mesh=id[0]
		a.instance_count=boxes.size()
		for i in boxes.size():
			a.set_instance_transform(i,boxes[i])
		var b:=MultiMeshInstance3D.new()
		b.multimesh=a
		# The headless renderer does not retain every uploaded instance transform.
		if surveying or survey_reach:b.set_meta("survey",boxes)
		if id[2]==GeometryInstance3D.SHADOW_CASTING_SETTING_ON:b.set_meta("static_layout",hash(boxes)&0x7fffffff)
		b.material_override=id[1]
		b.cast_shadow=id[2]
		b.layers=id[4]
		b.visibility_range_end=id[5]
		if batch_target: batch_target.add_child(b)
		else: add_child(b)
	batch_data.clear()

func solid(parent:Node3D,p:Vector3,size:Vector3,rot:=Vector3.ZERO,body=null):
	if body==null:
		if bulk==null:
			bulk=StaticBody3D.new()
			add_child(bulk)
		body=bulk
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	collider.shape=shape
	body.add_child(collider)
	collider.global_transform=parent.global_transform*Transform3D(Basis.from_euler(rot),p)
	return collider

func box(parent:Node3D,p:Vector3,size:Vector3,key,collision:=false,rot:=Vector3.ZERO):
	if not meshes.has("box"):
		meshes.box=BoxMesh.new()
	if collision:
		var shape:CollisionShape3D=solid(parent,p,size,rot)
		if key is String or key is StringName:shape.set_meta(&"finish",key)
	return render_mesh(parent,meshes.box,p,size,key,rot)

func oval(parent:Node3D,p:Vector3,r:Vector3,key,rot:=Vector3.ZERO,n:=16):
	var k:="oval"+str(n)
	if not meshes.has(k):
		var sphere:=SphereMesh.new()
		sphere.radius=1.0
		sphere.height=2.0
		sphere.radial_segments=n
		sphere.rings=maxi(4,n/2)
		meshes[k]=sphere
	return render_mesh(parent,meshes[k],p,r,key,rot)

func axial(a:Vector3,b:Vector3) -> Basis:
	var y:=(b-a).normalized()
	var x:=y.cross(Vector3.BACK if absf(y.z)<0.92 else Vector3.RIGHT).normalized()
	return Basis(x,y,x.cross(y))

func rod(parent:Node3D,a:Vector3,b:Vector3,r:float,key,n:=12,tip:=1.0):
	var k:="tube%d_%.3f"%[n,tip]
	if not meshes.has(k):
		var c:=CylinderMesh.new()
		c.top_radius=tip
		c.bottom_radius=1.0
		c.height=1.0
		c.radial_segments=n
		c.rings=0
		meshes[k]=c
	return render_mesh(parent,meshes[k],(a+b)*0.5,Vector3(r,a.distance_to(b),r),key,axial(a,b).get_euler())

func beam(parent:Node3D,a:Vector3,b:Vector3,w:float,d:float,key,collide:=false):
	return box(parent,(a+b)*0.5,Vector3(w,a.distance_to(b),d),key,collide,axial(a,b).get_euler())

func cable(parent:Node3D,a:Vector3,b:Vector3,sag:float,r:=0.018,key:="black",segments:=12):
	var last:=a
	for n in range(1,segments+1):
		var t:=float(n)/segments
		var q:=a.lerp(b,t)-Vector3.UP*(sag*4.0*t*(1.0-t))
		rod(parent,last,q,r,key,6)
		last=q

func point(parent:Node3D,p:Vector3,tint:String,energy:float,distance:float,casts:=false) -> OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color(tint)
	lamp.position=p
	lamp.light_energy=energy
	lamp.omni_range=distance
	lamp.omni_attenuation=1.1
	lamp.shadow_enabled=casts
	lamp.light_volumetric_fog_energy=0.35
	parent.add_child(lamp)
	return lamp

func spot(parent:Node3D,p:Vector3,target:Vector3,tint:String,energy:float,distance:float,angle:float,casts:=true) -> SpotLight3D:
	var lamp:=SpotLight3D.new()
	lamp.light_color=Color(tint)
	lamp.position=p
	lamp.light_energy=energy
	lamp.spot_range=distance
	lamp.spot_angle=angle
	lamp.spot_angle_attenuation=1.4
	lamp.spot_attenuation=0.92
	lamp.shadow_enabled=casts
	parent.add_child(lamp)
	lamp.look_at(parent.to_global(target),Vector3.FORWARD if absf((target-p).normalized().y)>0.99 else Vector3.UP)
	return lamp

func sign3(parent:Node3D,p:Vector3,words:String,height:float,yaw:=0.0,tint:="e3d6af",lit:=true):
	var l:=Label3D.new()
	l.font_size=96
	l.pixel_size=height/96.0
	l.text=words
	l.modulate=Color(tint)
	l.shaded=lit
	l.outline_size=0
	l.position=p
	l.rotation.y=yaw
	l.double_sided=false
	parent.add_child(l)
	return l

func wall_lamp(base:Node3D,p:Vector3,power:=3.6,radius:=7.0):
	oval(base,p,Vector3(.108,.174,.108),"amber")
	for off in [-.17,.17]:
		rod(base,p+Vector3.UP*(off-.018),p+Vector3.UP*(off+.018),.144,"iron")
	for i in 6:
		var q:=p+Vector3(.118*cos(TAU*i/6),0,.118*sin(TAU*i/6))
		rod(base,q-Vector3.UP*.17,q+Vector3.UP*.17,.009,"black",6)
	return point(base,p,"ffc06d",power,radius)



func ring(parent:Node3D,p:Vector3,normal:Vector3,radius:float,gauge:float,key,n:=24,sides:=7):
	var fraction:=snappedf(clampf(gauge/radius,.001,.98),.005)
	var k:="ring%d.%d.%d"%[n,sides,roundi(fraction*1000)]
	if not meshes.has(k):
		var torus:=TorusMesh.new()
		torus.inner_radius=1.-fraction
		torus.outer_radius=1.+fraction
		torus.rings=n
		torus.ring_segments=sides
		meshes[k]=torus
	return render_mesh(parent,meshes[k],p,Vector3.ONE*radius,key,axial(Vector3.ZERO,normal).get_euler())

func flange(parent:Node3D,p:Vector3,axis:Vector3,r:float,key:="rust",bolts:=8):
	var n:=axis.normalized()
	var orient:=axial(Vector3.ZERO,n)
	rod(parent,p-n*r*.19,p+n*r*.19,r*1.36,key,16)
	rod(parent,p-n*r*.023,p+n*r*.023,r*1.382,"conduit",16)
	for j in bolts:
		var theta:=TAU*j/bolts
		var point:=p+orient*Vector3(cos(theta),0,sin(theta))*r*1.17
		rod(parent,point-n*r*.23,point+n*r*.23,r*.094,"steel",6)
		rod(parent,point+n*r*.19,point+n*r*.27,r*.12,"iron",6)

func valve(parent:Node3D,p:Vector3,axis:Vector3,r:float,key:="red"):
	var p0:=axis.normalized()
	var it:=axial(Vector3.ZERO,p0)
	rod(parent,p-p0*r,p+.145*r*p0,r*.119,"iron",10)
	rod(parent,p-p0*r*.1,p+.123*r*p0,r*.174,"rust",8)
	rod(parent,p+p0*r*.109,p+.176*r*p0,r*.115,"steel",6)
	ring(parent,p,p0,r,.097*r,key,28)
	for i in 5:
		var theta:=TAU*i/5
		var end:=p+it*Vector3(cos(theta),0,sin(theta))*r
		rod(parent,p-p0*r*.07,end,.061*r,key,7)
		oval(parent,end,Vector3.ONE*r*.12,key,Vector3.ZERO,8)

func bend(parent:Node3D,p1:Vector3,control:Vector3,p2:Vector3,r:float,key,steps:=9,n:=12):
	var last:=p1
	for i in range(1,steps+1):
		var t:=i/float(steps)
		var cur:=p1.lerp(control,t).lerp(control.lerp(p2,t),t)
		var ext:=(cur-last).normalized()*minf(.28*r,.078)
		rod(parent,last-ext,cur+ext,r,key,n)
		last=cur

func plate(parent:Node3D,p:Vector3,extent:Vector2,key,rotation3:=Vector3.ZERO,collision:=false,thickness:=.048):
	var holder:=pivot(parent,p,rotation3)
	box(holder,Vector3.ZERO,Vector3(extent.x,extent.y,thickness),key,collision)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var q:=Vector3((extent.x*.5-.053)*sx,(extent.y*.5-.053)*sy,thickness*.5)
			rod(holder,q,q+Vector3.BACK*.015,.015,"steel",6)
	return holder

func bulb(parent:Node3D,p:Vector3,key:="amber",factor:=1.0):
	var base:=pivot(parent,p)
	base.scale=Vector3.ONE*factor
	rod(base,Vector3(0,.134,0),Vector3(0,.18,0),.107,"iron",16)
	rod(base,Vector3(0,.171,0),Vector3(0,.247,0),.105,"conduit",16,.36)
	rod(base,Vector3(0,.151,0),Vector3(0,.192,0),.144,"brass",16,.74)
	oval(base,Vector3.ZERO,Vector3(.09,.162,.09),key)
	for i in 6:
		var a:=TAU*i/6.0
		var offset:=Vector3(.11*cos(a),0,.11*sin(a))
		rod(base,offset-Vector3.UP*.112,offset+Vector3.UP*.159,.0075,"iron",6)
		rod(base,offset-Vector3.UP*.112,-Vector3.UP*.196,.0075,"conduit",6)
	for i in [-.127,-.017,.09]:
		ring(base,Vector3.UP*i,Vector3.UP,.115,.0088,"iron",20,6)
	return base

func rung_rail(parent:Node3D,a:Vector3,b:Vector3,height:=1.01,steps:=5,key:="rust",radius:=.037):
	for t in [.47,1.0]:
		rod(parent,a+Vector3.UP*height*t,b+Vector3.UP*height*t,radius,key,9)
	for i in steps+1:
		var p:=a.lerp(b,float(i)/steps)
		rod(parent,p,p+Vector3.UP*height,radius*1.05,key,9)
		box(parent,p,Vector3(.165,.042,.16),"iron")

func ladder(parent:Node3D,origin:Vector3,height:float,yaw:=0.,width:=.56):
	var p:=pivot(parent,origin,Vector3(0,yaw,0))
	for dx in [-width*.5,width*.5]:
		rod(p,Vector3(dx,0,0),Vector3(dx,height,0),.032,"rust")
		for i in int(height/1.26):
			box(p,Vector3(dx,.26+i*1.26,-.111),Vector3(.054,.072,.285),"iron")
	for i in int(height/.29):
		rod(p,Vector3(-width*.5,.135+.29*i,0),Vector3(width*.5,.135+.29*i,0),.023,"steel",8)

func grill(parent:Node3D,point:Vector3,size:Vector2,rot:=Vector3.ZERO,sx:=.148,sy:=.148,radius:=.009,key:="iron"):
	var frame:=pivot(parent,point,rot)
	var nx:=int(size.x/sx)
	var ny:=int(size.y/sy)
	for i in nx+1:
		box(frame,Vector3(size.x*(float(i)/nx-.5),0,0),Vector3(radius*1.9,size.y,radius*2.7),key)
	for j in ny+1:
		box(frame,Vector3(0,size.y*(float(j)/ny-.5),0),Vector3(size.x,radius*1.86,radius*2.32),key)
	return frame

func quad(parent:Node3D,p:Vector3,size:Vector2,key,rot:=Vector3.ZERO):
	if not meshes.has("quad"):
		var plane:=QuadMesh.new()
		plane.size=Vector2.ONE
		meshes.quad=plane
	return render_mesh(parent,meshes.quad,p,Vector3(size.x,size.y,1),key,rot)


func prefab(parent:Node3D,mesh:Mesh,at:Vector3,turn:=Vector3.ZERO,scale3:=Vector3.ONE):
	return render_mesh(parent,mesh,at,scale3,null,turn)


# Walkers get a smooth collision envelope. Shots use the real openings and
# silhouette, with a single static mesh resource per unique piece of ironwork.
var walking:StaticBody3D
var details:StaticBody3D
var detailed_shapes:={}
var detail_limit:=0

func walking_block(base:Node3D,p:Vector3,size:Vector3,turn:=Vector3.ZERO):
	if not walking:
		walking=StaticBody3D.new()
		walking.collision_layer=8
		walking.collision_mask=0
		add_child(walking)
	return solid(base,p,size,turn,walking)

func bullet_mesh(base:Node3D,mesh:Mesh,at:Vector3,turn:=Vector3.ZERO,scale3:=Vector3.ONE):
	if not details or (detail_limit>0 and details.get_child_count()>=detail_limit):
		details=StaticBody3D.new()
		details.collision_layer=16
		details.collision_mask=0
		add_child(details)
	if not detailed_shapes.has(mesh):
		var bound:ConcavePolygonShape3D=mesh.create_trimesh_shape()
		bound.backface_collision=true
		bound.set_meta(&"source_mesh",mesh)
		detailed_shapes[mesh]=bound
	var shape:=CollisionShape3D.new()
	shape.shape=detailed_shapes[mesh]
	details.add_child(shape)
	shape.global_transform=base.global_transform*Transform3D(Basis.from_euler(turn).scaled_local(scale3),at)
	return shape
