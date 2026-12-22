extends Node3D
## Continuous ground around the backwater. The woods are grouped in cells.
## Beyond the estate the individual branches are below a pixel in width.
const Land=preload("res://shaders/upland.gdshader")
const Wood=preload("res://shaders/riverwoods.gdshader")
const Fur=preload("res://materials/crown_haze.png")
var w
var cells:={}
var ground:ShaderMaterial
var count:=0
var stand:Mesh
var enabled:=true

func populate(world):
	w=world
	name="Высокий берег"
	position.y=7.06
	enabled=not OS.get_cmdline_user_args().has("--no-uplands")
	var file:=FileAccess.open("res://terrain/uplands.bin",FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="BAY2":
		push_error("Missing shore elevations")
		return
	var patches:=file.get_32()
	count=file.get_32()
	ground=ShaderMaterial.new()
	ground.shader=Land
	ground.set_shader_parameter("soil",preload("res://materials/t18_loam.png"))
	ground.set_shader_parameter("fields",w.gear.Fields)
	for i in patches:
		fold(file)
	var record:=file.get_buffer(count*36).to_float32_array()
	file.close()
	if enabled:scatter(record)
func fold(file:FileAccess):
	var nv:=file.get_32()
	var ni:=file.get_32()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=file.get_buffer(nv*12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=file.get_buffer(nv*12).to_vector3_array()
	a[Mesh.ARRAY_INDEX]=file.get_buffer(ni*4).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,ground)
	var patch:=MeshInstance3D.new()
	patch.mesh=mesh
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)

func crossed()->ArrayMesh:
	var brush:=ShaderMaterial.new()
	brush.shader=Wood
	brush.set_shader_parameter("needles",Fur)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(brush)
	for j in 3:
		var theta:=PI*j/3.
		var along:=Vector3(cos(theta),0,sin(theta))*.5
		var up:=Vector3.UP*(1.-.031*j)
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv)
			st.set_normal(Vector3.UP)
			st.add_vertex(along*(uv.x*2.-1.)+up*(1.-uv.y))
	return st.commit()

func scatter(rows:PackedFloat32Array):
	stand=crossed()
	for i in range(0,rows.size(),9):
		var cell:=Vector2i(floori(rows[i]/86.),floori(rows[i+2]/86.))
		if not cells.has(cell):cells[cell]=[]
		cells[cell].append(i)
	for group in cells.values():
		var foliage:=MultiMesh.new()
		foliage.mesh=stand
		foliage.transform_format=MultiMesh.TRANSFORM_3D
		foliage.use_custom_data=true
		foliage.instance_count=group.size()
		for j in group.size():
			var i:int=group[j]
			var origin:=Vector3(rows[i],rows[i+1],rows[i+2])
			var width:=rows[i+4]
			var axis:=Basis(Vector3.UP,rows[i+6]).scaled_local(Vector3(width,rows[i+3],width))
			foliage.set_instance_transform(j,Transform3D(axis,origin))
			foliage.set_instance_custom_data(j,Color(rows[i+5]/7.,rows[i+7],rows[i+8],1.))
		var brush:=MultiMeshInstance3D.new()
		brush.multimesh=foliage
		brush.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(brush)
	cells.clear()
