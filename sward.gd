extends Node3D
## Meadows colonise the embankment, torn pavement and the sheltered wheel arches.
## The rooted shell and the close-up blades both sample the same wind and steps.
const Tufts=preload("res://shaders/thatch.gdshader")
const Blades=preload("res://shaders/straw.gdshader")
const Spikes=preload("res://materials/t19_grass.png")
const LEVEL:=7.72
var w
var game
var briar
var leaves
var heads:ShaderMaterial
var fibres:ShaderMaterial
var plants:Mesh
var stalks:Mesh
var cover:PackedByteArray
var corner:Vector2
var rows:int
var cols:int
var step_size:float
var total:=0
var active:=false
var rng:=RandomNumberGenerator.new()
var footprint:=PackedVector4Array()
var before:=Vector3.ZERO
var stamp:=0
var impulses:=0
var paces:=0
var rustles:=0
var last_rustle:=-.5

func populate(world):
	name="Заросли"
	w=world
	game=w.game
	rng.seed=417085
	heads=ShaderMaterial.new()
	heads.shader=Tufts
	heads.set_shader_parameter("sward",Spikes)
	fibres=ShaderMaterial.new()
	fibres.shader=Blades
	plants=shell()
	stalks=blades()
	footprint.resize(8)
	var f:=FileAccess.open("res://terrain/verge.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="GRA1":
		push_error("Missing grass survey")
		return
	var count:=f.get_32()
	cols=f.get_32()
	rows=f.get_32()
	step_size=f.get_float()
	corner=Vector2(f.get_float(),f.get_float())
	cover=f.get_buffer(rows*cols)
	var image:=Image.create_from_data(cols,rows,false,Image.FORMAT_R8,cover)
	image.generate_mipmaps()
	w.street.paving.set_shader_parameter("roots",ImageTexture.create_from_image(image))
	w.street.paving.set_shader_parameter("density",step_size)
	var flags:=OS.get_cmdline_user_args()
	if flags.has("--no-sward"):return
	heads.set_shader_parameter("sunlight",w.sun.global_basis.z)
	fibres.set_shader_parameter("sunlight",w.sun.global_basis.z)
	for i in count:
		var x:=f.get_float()
		var z:=f.get_float()
		var n:=f.get_32()
		var buf:=f.get_buffer(n*64).to_float32_array()
		var origin:=Vector3(x,LEVEL,z)
		tile(origin,plants,heads,buf,60.)
		if not flags.has("--no-blades"):
			tile(origin,stalks,fibres,buf.slice(0,16*ceili(.932*n)),23.)
		total+=n
	briar=preload("res://briar.gd").new()
	add_child(briar)
	briar.populate(w)
	leaves=preload("res://leaffall.gd").new()
	add_child(leaves)
	leaves.populate(self)
	active=true

func tile(centre:Vector3,mesh:Mesh,finish:Material,data:PackedFloat32Array,dist:float,extent:=5.3):
	var count:=data.size()>>4
	if count==0:return
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=mesh
	m.instance_count=count
	m.buffer=data
	m.custom_aabb=AABB(Vector3(-extent,-.24,-extent),Vector3(2.*extent,1.926,2.*extent))
	var patch:=MultiMeshInstance3D.new()
	patch.multimesh=m
	patch.material_override=finish
	patch.layers=2
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end=dist
	patch.position=centre
	add_child(patch)

func shell()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var angle:=k*1.643
		var forward:=Vector3(sin(angle),0,cos(angle))
		var across:=Vector3(cos(angle),0,-sin(angle))
		for j in 3:
			var v:=j*.5
			for i in 3:
				var u:=i*.5
				st.set_uv(Vector2(u,1.-v))
				st.set_uv2(Vector2(v*(.68+.21*k),.327+k*.386))
				st.set_normal((forward*.39+across*(u-.5)+Vector3.UP).normalized())
				var tip:=forward*((absf(u-.5)*.167+.064)*v-.025)
				st.add_vertex(across*(u-.5)+Vector3.UP*(v-.043)+tip)
		for j in 2:
			for i in 2:
				var first:=j*3+i+k*9
				for a in [0,1,3,1,4,3]:st.add_index(first+a)
	return st.commit()

func blades()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 14:
		var a:=k*2.39+rng.randf_range(-.461,.461)
		var d:=Vector3(cos(a),0,sin(a))
		var h:=Vector3(-d.z,0,d.x)
		var base:=d*rng.randf_range(.006,.137)
		var spread:=rng.randf_range(.163,.628)
		var angle:=rng.randf_range(.511,2.822)
		var slender:=rng.randf_range(.0047,.017)
		var length:=rng.randf_range(.372,1.067)
		var shade:=rng.randf()
		var crooked:=rng.randf_range(-.413,.315)
		var n:=rng.randf_range(.36,1.)
		for j in 5:
			var s:=j*.25
			var warp:=angle*s
			var offset:=d*(1.-cos(warp))*spread/angle
			offset+=Vector3.UP*(sin(warp)/angle-.076)+h*crooked*s*s
			var profile:=(.862+.52*sin(s*PI))*(1.-pow(s,2.38))
			var bend:=h.rotated(Vector3.UP,1.62*crooked*s)
			for i in 2:
				st.set_uv(Vector2(float(i),s))
				st.set_uv2(Vector2(n*s,shade))
				st.set_normal((d.rotated(h,warp)+h*(i-.5)*.629).normalized())
				st.add_vertex(base+offset*length+bend*slender*(i-.5)*profile)
		for j in 4:
			var first:=k*10+j*2
			for i in [0,1,2,1,3,2]:st.add_index(first+i)
	return st.commit()

func bristles(at:Vector3)->float:
	var id:=(Vector2(at.x,at.z)-corner)*step_size
	var i:=roundi(id.x)
	var j:=roundi(id.y)
	if i<0 or j<0 or i>=cols or j>=rows or at.y>LEVEL+.38:return .0
	return cover[j*cols+i]/255.

func brush_beast(at:Vector3,kind:int):
	if game.elapsed-last_rustle<.166:return
	last_rustle=game.elapsed
	game.sfx.at("brush"+str(rustles%2),at,-14.5 if kind==0 else -16.,rng.randf_range(.783,1.128),7.4)
	rustles+=1

func print_at(at:Vector3,strength:float)->Vector4:
	return Vector4(at.x,at.y,at.z,strength)

func _physics_process(dt:float):
	if not active or not is_visible_in_tree() or not game.player or game.mode!=game.PLAY:return
	var p:Vector3=game.player.position
	var i:=5
	for critter in game.enemies:
		if i>=8:break
		if critter.state==critter.DEAD or critter.position.distance_squared_to(p)>358.:continue
		footprint[i]=print_at(critter.position,1.262)
		i+=1
	for k in range(i,8):footprint[k]=Vector4.ZERO
	for k in 4:footprint[k+1].w=maxf(.0,footprint[k+1].w-dt*1.475)
	if before.distance_squared_to(p)>.0961:
		stamp=stamp%4+1
		footprint[stamp]=print_at(before,.659)
		before=p
		impulses+=1
	footprint[0]=print_at(p,1.182)
	leaves.tick(dt,p,game.player.velocity)
	briar.growth.set_shader_parameter("pressure",footprint)
	for m in [heads,fibres]:
		m.set_shader_parameter("pressure",footprint)
		m.set_shader_parameter("clock",w.trees.time)
