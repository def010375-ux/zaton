extends RefCounted
## Static depths for the river estate. The main and reflected cameras
## retain the visible materials, LODs, UVs and vertex streams. A changed
## caster signature falls back to the original geometry as a unit.
const PATH:="res://terrain/block_shadow.bin"
const RAW:="res://../QA/shadow_source.bin"
const FORMAT:=0x3344535a
const PRODUCT:=0x3444535a
const CASTER:=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const SHADOWS:=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
const NO_SHADE:=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var groups:=[]
var sources:=[]
var signatures:=PackedInt32Array()
var batches:=[]
var casters:=[]
var before:=0
var after:=0
var total:=0
var reduced:=0
var ready:=false
var inactive:=false
var materials:={}
var safe_programs:={}

static func family(world)->Array:
	return [world.housing,world.housing.rooftop,world.housing.foyer,world.wrecks,world.transit,
		world.heatmain,world.garden,world.overhead,world.directions]

## A caster is eligible only when its silhouette is independent of time,
## camera and texture samples. Keep each surface's front-face convention.
func side(mat:Material)->int:
	if not mat:return BaseMaterial3D.CULL_BACK
	if materials.has(mat):return materials[mat]
	var value:=-1
	if mat is BaseMaterial3D:
		if mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:value=mat.cull_mode
	elif mat is ShaderMaterial and mat.shader:
		if safe_programs.has(mat.shader):return safe_programs[mat.shader]
		var code:String=mat.shader.code
		if not writes.search(code):
			if code.contains("cull_disabled"):value=BaseMaterial3D.CULL_DISABLED
			elif code.contains("cull_front"):value=BaseMaterial3D.CULL_FRONT
			else:value=BaseMaterial3D.CULL_BACK
		safe_programs[mat.shader]=value
	materials[mat]=value
	return value

var writes:=RegEx.new()
func capture(world):
	writes.compile(r"\b(ALPHA|discard|skip_vertex_transform|wind_time)\b|\b(VERTEX|POSITION|MODELVIEW_MATRIX|PROJECTION_MATRIX)\b(\.\w+)?\s*[-+*\/]?=")
	groups=family(world)
	var report:={}
	for index in groups.size():
		var parent=groups[index]
		if not parent:continue
		for part in parent.get_children():
			if not part is MultiMeshInstance3D or not part.has_meta("static_layout"):continue
			if part.cast_shadow!=CASTER or not part.visible:continue
			var mesh:Mesh=part.multimesh.mesh
			if not (mesh is ArrayMesh or mesh is PrimitiveMesh) or mesh.get_surface_count()==0:continue
			var ok:=true
			var faces:=PackedInt32Array()
			var cells:=[index,part.get_meta("static_layout"),part.multimesh.instance_count,part.layers,
				roundi(100.*part.visibility_range_end),part.global_transform,mesh.get_aabb()]
			for j in mesh.get_surface_count():
				if mesh is ArrayMesh and mesh.surface_get_primitive_type(j)!=Mesh.PRIMITIVE_TRIANGLES:
					ok=false
					break
				var mat:Material=part.material_override if part.material_override else mesh.surface_get_material(j)
				var cull:=side(mat)
				if cull<0:
					var tag=mat.shader.resource_path if mat is ShaderMaterial else mat.resource_name
					report[tag]=report.get(tag,0)+mesh.get_surface_count()
					ok=false
					break
				faces.append(cull)
				if mesh is ArrayMesh:
					cells.append(mesh.surface_get_array_len(j))
					cells.append(mesh.surface_get_array_index_len(j))
				else:cells.append(mesh.get_class())
				cells.append(cull)
			if not ok:continue
			signatures.append(hash(cells)&0x7fffffff)
			sources.append([index,part,faces])
			before+=mesh.get_surface_count()
			casters.append(part)
	if OS.get_cmdline_user_args().has("--run=sun_bake"):print("SUN dynamic materials ",report)

func install(world):
	var flags:=OS.get_cmdline_user_args()
	if flags.has("--raw-shadows"):
		inactive=true
		return
	capture(world)
	if flags.has("--run=sun_bake") or not FileAccess.file_exists(PATH):return
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if not file or file.get_32()!=PRODUCT:return
	var n:=file.get_32()
	if n!=signatures.size() or file.get_buffer(4*n).to_int32_array()!=signatures:
		print("SUN static layout differs, rendering original casters (",n," / ",signatures.size(),")")
		return
	total=file.get_32()
	var count:=file.get_32()
	if count<1 or count>before:return
	var records:=[]
	var palette:=[]
	for key in 3:
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=key
		palette.append(mat)
	for j in count:
		var parent_key:=file.get_32()
		var layers:=file.get_32()
		var reach:=file.get_float()
		var side_key:=file.get_32()
		var nv:=file.get_32()
		var ni:=file.get_32()
		var size:=(nv+ni/3)*12
		if side_key>=palette.size() or parent_key>=groups.size() or ni%3 or size<0 or size>file.get_length()-file.get_position():
			return
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(nv*12).to_vector3_array()
		arrays[Mesh.ARRAY_INDEX]=file.get_buffer(ni*4).to_int32_array()
		if arrays[Mesh.ARRAY_INDEX].size()!=ni:return
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		records.append([parent_key,layers,reach,mesh,palette[side_key]])
		reduced+=ni/3
	if file.get_position()!=file.get_length():return
	for record in records:
		var node:=MeshInstance3D.new()
		var parent=groups[record[0]]
		parent.add_child(node)
		node.global_transform=Transform3D.IDENTITY
		node.mesh=record[3]
		node.material_override=record[4]
		node.layers=record[1]
		node.visibility_range_end=record[2]
		node.cast_shadow=SHADOWS
		node.name="Тень "+str(batches.size())
		batches.append(node)
	after=batches.size()
	ready=true
	swap(true)
	print("SUN ",sources.size()," objects, ",before," -> ",after," shadow surfaces, ",total," -> ",reduced," faces")

func swap(on:bool):
	if not ready:return
	for item in casters:item.cast_shadow=NO_SHADE if on else CASTER
	for item in batches:item.visible=on

func survey()->bool:
	if not OS.has_feature("editor") or sources.is_empty():return false
	var out:=FileAccess.open(RAW,FileAccess.WRITE)
	if not out:return false
	out.store_32(FORMAT)
	out.store_32(signatures.size())
	out.store_buffer(signatures.to_byte_array())
	var palette:={}
	for a in sources:
		var item:MultiMeshInstance3D=a[1]
		var mesh:Mesh=item.multimesh.mesh
		if not palette.has(mesh):palette[mesh]=palette.size()
	out.store_32(palette.size())
	for mesh in palette:
		out.store_32(mesh.get_surface_count())
		for j in mesh.get_surface_count():
			var points:=mesh.surface_get_arrays(j) as Array
			var vertices:PackedVector3Array=points[Mesh.ARRAY_VERTEX]
			var draw:=PackedInt32Array()
			if points[Mesh.ARRAY_INDEX]!=null:draw=points[Mesh.ARRAY_INDEX]
			else:draw=PackedInt32Array(range(vertices.size()))
			out.store_32(vertices.size())
			out.store_buffer(vertices.to_byte_array())
			var lods=preload("res://paint_bake.gd").lod_list(mesh,j,0) if mesh is ArrayMesh else {}
			out.store_32(lods.size()+1)
			out.store_float(.0)
			out.store_32(draw.size())
			out.store_buffer(draw.to_byte_array())
			for level in lods:
				out.store_float(level)
				out.store_32(lods[level].size())
				out.store_buffer(lods[level].to_byte_array())
	for a in sources:
		var item:MultiMeshInstance3D=a[1]
		var data:Array=item.get_meta("survey",[])
		if data.size()!=item.multimesh.instance_count:return false
		out.store_32(a[0])
		out.store_32(item.layers)
		out.store_float(item.visibility_range_end)
		out.store_32(palette[item.multimesh.mesh])
		out.store_32(data.size())
		out.store_buffer(a[2].to_byte_array())
		for transform in data:
			var xf:Transform3D=item.global_transform*transform
			out.store_buffer(PackedVector3Array([xf.basis.x,xf.basis.y,xf.basis.z,xf.origin]).to_byte_array())
	print("SUN sampled ",palette.size()," meshes, ",sources.size()," static units, ",before," surfaces, bytes ",out.get_position())
	out.close()
	return true

func verify()->bool:
	if not ready or batches.is_empty() or casters.is_empty():return false
	var seen:=0
	var count:=0
	for part in casters:
		if part.cast_shadow!=NO_SHADE or not part.visible:return false
	for m in batches:
		if m.cast_shadow!=SHADOWS or not m.visible:return false
		if not m.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
		if m.layers not in [1,2,8,9]:return false
		if not m.material_override is StandardMaterial3D:return false
		var b:Array=m.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=b[Mesh.ARRAY_VERTEX]
		var draw:PackedInt32Array=b[Mesh.ARRAY_INDEX]
		if points.size()<3 or draw.is_empty() or draw.size()%3:return false
		var top:=points.size()
		for value in draw:
			if value<0 or value>=top:return false
		seen+=points.size()
		count+=draw.size()/3
	swap(false)
	for part in casters:
		if part.cast_shadow!=CASTER:return false
	for part in batches:
		if part.visible:return false
	swap(true)
	print("SUN checked vertices ",seen," tris ",count," draws ",before," -> ",after)
	return seen>100 and count==reduced and count<=total and after<before
