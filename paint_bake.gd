extends RefCounted
## Editor-only generation of the bundled mesh table. Retain the renderer's
## existing adaptive triangle thresholds across the combined material pass.
const DEST:="res://painted/"
static func lod_list(mesh:Mesh,surface:int,offset:int)->Dictionary:
	var data:Dictionary=RenderingServer.mesh_get_surface(mesh.get_rid(),surface)
	var lods:={}
	var small:bool=data.vertex_count<=65536
	for lod in data.get("lods",[]):
		var raw:PackedByteArray=lod.index_data
		var sel:=PackedInt32Array()
		sel.resize(raw.size()/(2 if small else 4))
		for k in sel.size():
			sel[k]=(raw.decode_u16(k*2) if small else raw.decode_u32(k*4))+offset
		lods[lod.edge_length]=sel
	return lods

static func coalesce(clusters:Array,unique:Dictionary)->Dictionary:
	var steps:=unique.keys()
	steps.sort()
	var result:={}
	var last:=.0
	for k in steps.size():
		var length1:float=steps[k]
		if k<steps.size()-1 and length1<last*1.83:continue
		var out:=PackedInt32Array()
		for group in clusters:
			var slots:Dictionary=group[1]
			var indices:PackedInt32Array=group[0]
			for l in slots:
				if l<=length1:indices=slots[l]
			out.append_array(indices)
		result[length1]=out
		last=length1
	return result

static func assemble(mesh:Mesh,mapped:Array)->ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colours:=PackedColorArray()
	var draw:=PackedInt32Array()
	var all:=[]
	var original:=[]
	var cutoffs:={}
	var sizes:=[]
	var packed:=ArrayMesh.new()
	for i in mesh.get_surface_count():
		sizes.append(mesh.surface_get_array_len(i))
		if i not in mapped:
			original.append(i)
			continue
		var offset:=vertices.size()
		var items:=mesh.surface_get_arrays(i)
		var c:PackedColorArray=items[Mesh.ARRAY_COLOR]
		var ind:PackedInt32Array=items[Mesh.ARRAY_INDEX]
		var channel:=float(mapped.find(i))/255.
		for j in c.size():c[j].a=channel
		for j in ind.size():ind[j]+=offset
		vertices.append_array(items[Mesh.ARRAY_VERTEX])
		normals.append_array(items[Mesh.ARRAY_NORMAL])
		colours.append_array(c)
		draw.append_array(ind)
		var slices:=lod_list(mesh,i,offset)
		for edge in slices:cutoffs[edge]=true
		all.append([ind,slices])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_INDEX]=draw
	packed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],coalesce(all,cutoffs))
	for i in original:
		var list:=mesh.surface_get_arrays(i)
		packed.add_surface_from_arrays(mesh.surface_get_primitive_type(i),list,[],lod_list(mesh,i,0))
	packed.set_meta("paints",mapped)
	packed.set_meta("direct",original)
	packed.set_meta("sources",mesh.get_surface_count())
	packed.set_meta("vertices",sizes)
	packed.resource_name=mesh.resource_name
	return packed

static func save_book(stored:Dictionary)->bool:
	if not OS.has_feature("editor"):return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	var text:="extends RefCounted\n# Generated from the project meshes by paint_bake.gd\nconst STOCK:={\n"
	var keys:=stored.keys()
	keys.sort()
	var before:=0
	var after:=0
	for id in keys:
		var target:String=DEST+id+".res"
		var mesh:Mesh=stored[id]
		var error:=ResourceSaver.save(mesh,target,ResourceSaver.FLAG_COMPRESS)
		if error!=OK:return false
		before+=mesh.get_meta("sources")
		after+=mesh.get_surface_count()
		text+="\t\"%s\":preload(\"%s\"),\n"%[id,target]
	text+="}\n"
	var file:=FileAccess.open("res://paint_book.gd",FileAccess.WRITE)
	if not file:return false
	file.store_string(text)
	file.close()
	print("PIGMENTS ",keys.size()," groups. Surface count ",before," -> ",after)
	return true


static func matches(original:Mesh,batch:Mesh)->bool:
	var materials:Array=batch.get_meta("paints")
	var others:Array=batch.get_meta("direct")
	if not batch.get_surface_count()==others.size()+1:return false
	if original.get_surface_count()!=materials.size()+others.size():return false
	for i in batch.get_surface_count():
		var selection:Array=materials if i==0 else [others[i-1]]
		var result:=batch.surface_get_arrays(i)
		var coordinates:PackedVector3Array=result[Mesh.ARRAY_VERTEX]
		var draw:PackedInt32Array=result[Mesh.ARRAY_INDEX]
		var base:=0
		var ix:=0
		var colour:PackedColorArray
		if i==0:colour=result[Mesh.ARRAY_COLOR]
		for s in selection.size():
			var items:=original.surface_get_arrays(selection[s])
			var vertices:PackedVector3Array=items[Mesh.ARRAY_VERTEX]
			var indices:PackedInt32Array=items[Mesh.ARRAY_INDEX]
			var count:=vertices.size()
			if base+count>coordinates.size() or ix+indices.size()>draw.size():return false
			# Surface order can change. Every triangle must keep its exact vertex order in the group.
			if coordinates.slice(base,base+count)!=vertices:return false
			if i==0:
				if colour.size()<base+count:return false
				for v in count:
					if roundi(colour[base+v].a*255.)!=s:return false
			for j in indices.size():
				if indices[j]+base!=draw[ix+j]:return false
			base+=count
			ix+=indices.size()
		if coordinates.size()!=base or ix!=draw.size():return false
		var levels:=lod_list(batch,i,0)
		var previous:=draw.size()
		for q in levels.values():
			if q.size()>previous or q.size()%3!=0:return false
			for index in q:
				if index<0 or index>=base:return false
			previous=q.size()
	return true
