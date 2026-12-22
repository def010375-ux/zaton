extends RefCounted
## Editor-only geometry survey for the outdoor skylight calculation.
## Exclude mirrors, leaf cards, translucent panes, decals and dynamic objects.
const REGION:=AABB(Vector3(-7.,6.05,-153.),Vector3(98.,51.,145.))
const FILE:="res://../QA/estate_triangles.bin"
const SKIP:=["salix","wand","wild","herbs","thatch","birchleaf","branchlets","print",
	"lightshaft","vapor","automotive_glass","pennant","infirmary","flint","reed_fog","red_star",
	"cabin_glass","broken_window","bay_reflection","contact_patch","autumn","stationery"]
var cached:={}
var missed:={}
var count:=0
var file:FileAccess

func opaque(m:Material)->bool:
	if not m:return true
	if m is BaseMaterial3D:return m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED
	if m is ShaderMaterial and m.shader:
		var s:String=m.shader.resource_path.get_file().get_basename()
		if s in SKIP or m.shader.code.contains("ALPHA"):return false
		if s=="bedsit" and m.get_shader_parameter("textile"):return false
	return true

func points(mesh:Mesh,surface:Material)->PackedVector3Array:
	if not opaque(surface):return PackedVector3Array()
	if cached.has(mesh):return cached[mesh]
	var out:=PackedVector3Array()
	var full:=true
	for j in mesh.get_surface_count():
		if not opaque(mesh.surface_get_material(j)):
			full=false
			break
	if full:out=mesh.get_faces()
	else:
		for j in mesh.get_surface_count():
			if not opaque(mesh.surface_get_material(j)):continue
			var cells:=mesh.surface_get_arrays(j)
			var pos:PackedVector3Array=cells[Mesh.ARRAY_VERTEX]
			if cells[Mesh.ARRAY_INDEX]!=null:
				var draw:PackedInt32Array=cells[Mesh.ARRAY_INDEX]
				for ix in draw:out.append(pos[ix])
			else:out.append_array(pos)
	cached[mesh]=out
	return out

func store(mesh:Mesh,face:Material,xf:Transform3D):
	if mesh==null or not REGION.intersects(xf*mesh.get_aabb()):return
	var triangles:=points(mesh,face)
	if triangles.is_empty():return
	var scene:PackedVector3Array=xf*triangles
	file.store_buffer(scene.to_byte_array())
	count+=scene.size()/3

func survey(w)->bool:
	if not OS.has_feature("editor"):return false
	file=FileAccess.open(FILE,FileAccess.WRITE)
	if not file:return false
	var sets:=[w.housing,w.wrecks,w.transit,w.heatmain,w.garden,w.directions,w.overhead,
		w.grove,w.ascent,w.terminal,w.street]
	for family in sets:
		var at:=count
		for obj in family.find_children("*","GeometryInstance3D",true,false):
			if not obj.visible or not obj.layers&3:continue
			if obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
			if obj is MeshInstance3D:
				if obj.skin:continue
				store(obj.mesh,obj.material_override,obj.global_transform)
			elif obj is MultiMeshInstance3D:
				var many:MultiMesh=obj.multimesh
				var data:Array=obj.get_meta("survey",[])
				if data.size()!=many.instance_count:
					missed[family.name]=missed.get(family.name,0)+1
					continue
				for tr in data:store(many.mesh,obj.material_override,obj.global_transform*tr)
		print("SKY ",family.name," faces ",count-at)
	file.close()
	print("SKY surveyed ",count," faces, ",cached.size()," meshes, omitted scatters ",missed)
	cached.clear()
	return count>2000000
