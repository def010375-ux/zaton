extends RefCounted
## Compact geometry for the crown filaments. Retain the centre line, diameter,
## colour and flexion at every joint. Substantial wood and berries are unchanged.
const FORMAT:=0x3152425a
const DATA:="res://terrain/branchlets.bin"
const Program=preload("res://shaders/branchlets.gdshader")
var fine:={}
var dense:={}
var slots:=[]
var count:=0
var active:=false
var full_faces:=0
var thin_faces:=0
var vines:int=0

func prepare(stock:Dictionary,trees,sun:Vector3)->bool:
	if not FileAccess.file_exists(DATA):return false
	var stream:=FileAccess.open(DATA,FileAccess.READ)
	if not stream or stream.get_32()!=FORMAT:return false
	var n:=stream.get_32()
	if n!=7:return false
	var tone:ShaderMaterial=trees.make("spur",Program,{"sunlight":sun,"hardwood":Color("412f26"),"softwood":Color("463021")})
	for j in n:
		var key:=stream.get_buffer(4).get_string_from_ascii().left(2)+"Sprays"
		var nv:=stream.get_32()
		var ni:=stream.get_32()
		var old:=stream.get_32()
		var size:=nv*48+ni*4
		if nv<4 or nv%2 or ni%6 or size>stream.get_length()-stream.get_position():return false
		if not stock.has(key):return false
		var src:ArrayMesh=stock[key]
		var found:=0
		var extras:=[]
		for k in src.get_surface_count():
			var name:=src.surface_get_material(k).resource_name
			if name in ["kink","fruitwood"]:found+=src.surface_get_array_index_len(k)/3
			elif name=="fruit":extras.append(k)
			else:return false
		if found!=old:return false
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=stream.get_buffer(nv*12).to_vector3_array()
		data[Mesh.ARRAY_NORMAL]=stream.get_buffer(nv*12).to_vector3_array()
		data[Mesh.ARRAY_TEX_UV]=stream.get_buffer(nv*8).to_vector2_array()
		data[Mesh.ARRAY_COLOR]=stream.get_buffer(nv*16).to_color_array()
		data[Mesh.ARRAY_INDEX]=stream.get_buffer(ni*4).to_int32_array()
		var media:=ArrayMesh.new()
		media.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		media.surface_set_material(0,tone)
		for index in extras:
			var lods=preload("res://paint_bake.gd").lod_list(src,index,0)
			media.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src.surface_get_arrays(index),[],lods)
			media.surface_set_material(media.get_surface_count()-1,src.surface_get_material(index))
		var limit:=media.get_aabb().grow(.097)
		if not limit.encloses(src.get_aabb()):return false
		media.resource_name=key
		fine[key]=media
		dense[media]=src
		full_faces+=old
		thin_faces+=ni/3
		vines+=nv/2-ni/6
	if stream.get_position()!=stream.get_length():return false
	print("TWIG species ",n," axes ",vines," triangles ",full_faces," -> ",thin_faces)
	return true

func attach(grove):
	for node in grove.get_children():
		if not node is MultiMeshInstance3D:continue
		var batch:MultiMesh=node.multimesh
		if dense.has(batch.mesh):
			slots.append([batch,batch.mesh,dense[batch.mesh]])
			count+=batch.instance_count
	active=not slots.is_empty()

func swap(enable:bool):
	if enable==active or slots.is_empty():return
	for a in slots:a[0].mesh=a[1] if enable else a[2]
	active=enable

func verify(tree_count:int)->bool:
	if not active or count!=tree_count or fine.size()!=7 or thin_faces>=full_faces*.34:return false
	for m in fine.values():
		var a:Array=m.surface_get_arrays(0)
		var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var dirs:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var widths:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for k in range(0,pts.size(),2):
			if not pts[k].is_finite() or pts[k]!=pts[k+1]:return false
			if not dirs[k].is_finite() or dirs[k].length_squared()<.96:return false
			if widths[k].x>=.0 or not is_equal_approx(widths[k].x,-widths[k+1].x):return false
		for k in ids:
			if k<0 or k>=pts.size():return false
	swap(false)
	for a in slots:
		if a[0].mesh!=a[2]:return false
	swap(true)
	print("TWIG checked ",count," trees, ",slots.size()," static cells, ",vines," axes")
	return vines>6000
