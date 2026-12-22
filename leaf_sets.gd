extends RefCounted
## Each cached crown has an additional intermediate LOD that follows the
## same twig locations and retains the original density before distant LODs.
const PATH:="res://canopy/"
const Book=preload("res://paint_bake.gd")
var crowns:={}
var originals:={}
var slots:=[]
var count:=0
var active:=false

func prepare(stock:Dictionary)->bool:
	for key in stock:
		if not String(key).ends_with("Leaves"):continue
		var path:=PATH+String(key)+".res"
		if not ResourceLoader.exists(path):return false
		var original:ArrayMesh=stock[key]
		var cache:ArrayMesh=load(path)
		if not cache or cache.get_surface_count()!=1:return false
		if not original.get_aabb().is_equal_approx(cache.get_meta("source_shape")):return false
		if original.surface_get_array_len(0)!=cache.surface_get_array_len(0):return false
		if original.surface_get_array_index_len(0)!=cache.surface_get_array_index_len(0):return false
		var m:=cache.duplicate() as ArrayMesh
		m.surface_set_material(0,original.surface_get_material(0))
		crowns[key]=m
		originals[m]=original
	return crowns.size()==7

func attach(grove):
	for node in grove.get_children():
		if not node is MultiMeshInstance3D:continue
		var batch:MultiMesh=node.multimesh
		if originals.has(batch.mesh):
			slots.append([batch,batch.mesh,originals[batch.mesh]])
			count+=batch.instance_count
	active=not slots.is_empty()

func swap(enable:bool):
	if enable==active or slots.is_empty():return
	for a in slots:a[0].mesh=a[1] if enable else a[2]
	active=enable

func verify(tree_count:int)->bool:
	if not active or count!=tree_count:return false
	var leaves:=0
	for m in originals:
		var src:ArrayMesh=originals[m]
		var thresholds:Dictionary=Book.lod_list(m,0,0)
		var base:Dictionary=Book.lod_list(src,0,0)
		if thresholds.size()!=base.size()+1:return false
		for k in base:
			if not thresholds.has(k) or thresholds[k]!=base[k]:return false
		var full:Array=m.surface_get_arrays(0)
		var draws:PackedInt32Array=full[Mesh.ARRAY_INDEX]
		var uv:PackedVector2Array=full[Mesh.ARRAY_TEX_UV2]
		var lod:PackedInt32Array=thresholds[thresholds.keys().min()]
		if lod.size()*2!=draws.size() or lod.size()%6:return false
		for j in range(0,lod.size(),6):
			var found:={}
			for k in 6:
				var pos:=lod[k+j]
				if uv[pos].x>.01 and uv[pos].x<.99:return false
				found[pos]=true
			if found.size()!=4:return false
			var confirm:={}
			for k in 12:
				var id:=draws[2*j+k]
				if uv[id].x<.01 or uv[id].x>.99:confirm[id]=true
			if found!=confirm:return false
			leaves+=1
	swap(false)
	for a in slots:
		if a[0].mesh!=a[2]:return false
	swap(true)
	print("BLADE checked ",leaves," curved blades and all intermediate strip corners for ",count," placements")
	return leaves>22000