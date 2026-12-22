extends RefCounted

## Canvas marker at the outside aid station. Five top vertices are stitched
## to the rings. Rendering, ray tests and punctures use the same positions.
const Cover=preload("res://art/warden.glb")
const Linen=preload("res://shaders/infirmary.gdshader")
const OFFSET:=Vector3(.774,1.733,-.247)
const N:=9
const W:=.097
const M:=N*N
const TEX:=384
var cloth:MeshInstance3D
var mat:ShaderMaterial
var web:=PackedVector3Array()
var prev:=PackedVector3Array()
var pins:=PackedByteArray()
var e1:=PackedInt32Array()
var e2:=PackedInt32Array()
var gain:=PackedFloat32Array()
var rest:=PackedFloat32Array()
var cuts:=PackedVector4Array()
var torn:=PackedByteArray()
var map:ImageTexture
var dirty:=false
var uv:=PackedVector2Array()
var faces:=PackedInt32Array()
var holes:=0
var heard:=-INF
var location:=Vector3.ZERO
var sound
var billow:=.0
var interval:=-1.
var flaps:=0

func mount(w,parent:Node3D):
	var gear=w.gear
	sound=w.game.sfx
	var canopy=gear.install(Cover,parent,Vector3.ZERO,Vector3.ZERO,{
		"staysail":gear.finish("staysail","3a706a",.451,.34,.65,.861,.744,gear.Paint,{"gloss":.514}),
		"gunblack":gear.treatments.pureblack})
	var roof:MeshInstance3D=canopy.find_child("Pavilion",true,false)
	w.heatmain.bullet_mesh(roof,roof.mesh,Vector3.ZERO)
	torn.resize(TEX*TEX)
	mat=ShaderMaterial.new()
	mat.shader=Linen
	mat.set_shader_parameter("sacking",preload("res://materials/t21_heatcloth.png"))
	mat.set_shader_parameter("decay",preload("res://materials/patina.png"))
	var geometry:=ArrayMesh.new()
	var norm:=PackedVector3Array()
	for j in N:
		for i in N:
			var a:=j*N+i
			var edge:=.009*sin(i*1.5514)*smoothstep(5.,8.,j)
			var bend:=.013*j+.014*sin(i*2.311+.7*j)
			web.append(Vector3((i-4)*W,-j*W+edge,bend if j>0 else .0))
			uv.append(Vector2(i,j)*.125)
			norm.append(Vector3.BACK)
			pins.append(int(j==0 and i%2==0))
			if i>0:link(a-1,a,W*1.023)
			if j>0:link(a-N,a,W)
			if j>0 and i>0:
				link(a-N-1,a,W*1.428,.68)
				link(a-N,a-1,W*1.428,.68)
				if (i+j)%2==0:
					faces.append_array(PackedInt32Array([a-N-1,a-N,a-1,a-1,a-N,a]))
				else:
					faces.append_array(PackedInt32Array([a-N-1,a-N,a,a,a-1,a-N-1]))
			if i>=2:link(a-2,a,W*1.983,.076)
			if j>=2:link(a-2*N,a,W*1.983,.052)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=web
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_NORMAL]=norm
	arrays[Mesh.ARRAY_INDEX]=faces
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	prev=web.duplicate()
	mat.set_shader_parameter("sheet",web)
	map=ImageTexture.create_from_image(Image.create_from_data(TEX,TEX,false,Image.FORMAT_R8,torn))
	mat.set_shader_parameter("perforation",map)
	cloth=MeshInstance3D.new()
	cloth.name="Полотнище"
	cloth.mesh=geometry
	cloth.extra_cull_margin=.812
	cloth.material_override=mat
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	cloth.position=OFFSET
	parent.add_child(cloth)
	location=cloth.global_position

func link(a:int,b:int,span:float,stiffness:=.928):
	if pins[a] and pins[b]:return
	e1.append(a)
	e2.append(b)
	rest.append(span)
	gain.append(stiffness if pins[a] or pins[b] else stiffness*.5)

func tick(dt:float,eye:Vector3,t:float):
	if eye.y<4.2 or eye.distance_squared_to(location)>1414.:return
	# Match the wind field used by the branches and hanging lagging.
	var dip:=location.x*.31+location.z*.53
	var travel:=sin(t*1.173+dip)+.72*sin(t*1.72+location.y*.21)
	var pulse:=.53+.43*sin(t*.762-.58*dip)+.751*smoothstep(-.19,1.52,travel)
	var pressure:=.841+smoothstep(-.1,1.48,pulse)*3.736
	for k in M:
		if pins[k]:continue
		var point:=web[k]
		var speed:=(point-prev[k])*.953
		var flap:=sin(9.13*t+1.714*travel+point.x*6.71+point.y*11.3)
		var leech:=cos(t*6.771+point.x*12.69-point.y*4.82)
		var push:=Vector3(-1.572*pulse+flap*1.123,-9.81+1.618*leech,pressure+2.617*flap+1.868*leech)
		prev[k]=point
		web[k]=point+speed+push*dt*dt
	for round_id in 3:
		for j in e1.size():
			var index:=j if round_id!=1 else e1.size()-1-j
			var a:=e1[index]
			var b:=e2[index]
			var delta:=web[b]-web[a]
			var correct:=delta*(gain[index]*(1.-rest[index]/maxf(.001,delta.length())))
			if not pins[a]:web[a]+=correct
			if not pins[b]:web[b]-=correct
		for k in M:
			if pins[k]:continue
			var point:=web[k]
			point.x=maxf(-.476,point.x)
			if point.x<.031 and point.y>-.417+point.x*.613:point.z=maxf(-.008,point.z)
			web[k]=point
	mat.set_shader_parameter("sheet",web)
	var move:=(web[73].z-prev[73].z+web[76].z-prev[76].z+web[79].z-prev[79].z)/(3.*dt)
	var velocity:=maxf(absf(move),absf(web[80].z-prev[80].z)*.727/dt)
	if t>=interval and velocity>.291 and velocity>billow and eye.distance_squared_to(location)<172.:
		var db:=-26.8+8.32*smoothstep(.29,.974,velocity)
		sound.at("canvas"+str(flaps%3),location+web[40],db,1.014+.133*clampf(move,-.92,.94),2.911)
		flaps+=1
		interval=t+1.128+.614*cos(t*4.719)
	billow=velocity

func pierce(start:Vector3,dir:Vector3,length:float,weapon:int,t:float):
	var center:=location+Vector3.DOWN*.359
	if center.distance_squared_to(start+dir*clampf((center-start).dot(dir),.0,length))>1.167:return
	var ray:=start-location
	var end:=ray+dir*length
	var nearby:=INF
	var hit:=Vector3.ZERO
	var thread:=Vector2.ZERO
	for j in range(0,faces.size(),3):
		var a:=faces[j]
		var b:=faces[j+1]
		var c:=faces[j+2]
		var test=Geometry3D.segment_intersects_triangle(ray,end,web[a],web[b],web[c])
		if test==null:continue
		var dist:=ray.distance_squared_to(test)
		if dist>=nearby:continue
		nearby=dist
		hit=test
		var blend:=Geometry3D.get_triangle_barycentric_coords(hit,web[a],web[b],web[c])
		thread=uv[a]*blend.x+uv[b]*blend.y+uv[c]*blend.z
	if nearby==INF:return
	var radius:float=[.0168,.0107,.0213][weapon]
	if opening(thread)>.65:return
	stamp(thread,radius)
	cuts.append(Vector4(thread.x,thread.y,radius,t))
	holes+=1
	for k in M:
		if pins[k]:continue
		var d:=hit.distance_squared_to(web[k])
		if d<.0437:prev[k]-=dir*radius*1.37*exp(-d*113.)
	if t-heard>.073:
		sound.at("ripstop",location+hit,-11.6,1.061+.077*sin(37.1*t),2.713)
		heard=t


func opening(q:Vector2)->float:
	var x:=clampi(floori(q.x*TEX),0,TEX-1)
	var y:=clampi(floori(q.y*TEX),0,TEX-1)
	return torn[y*TEX+x]/255.

func stamp(q:Vector2,radius:float):
	# A cumulative mask keeps earlier damage even when struck by a whole
	# handful of pellets. Write the mask once after the last pellet.
	var c:=q*TEX-Vector2.ONE*.5
	var r:=radius*TEX
	var reach:=r*1.82
	for j in range(maxi(0,floori(c.y-reach)),mini(TEX,ceili(c.y+reach))):
		for i in range(maxi(0,floori(c.x-reach)),mini(TEX,ceili(c.x+reach))):
			var d:=c.distance_to(Vector2(i,j))/r
			var ix:=j*TEX+i
			torn[ix]=maxi(torn[ix],clampi(roundi(255.*(1.43-d*.93)),0,255))
	dirty=true

func upload():
	if not dirty:return
	map.update(Image.create_from_data(TEX,TEX,false,Image.FORMAT_R8,torn))
	dirty=false