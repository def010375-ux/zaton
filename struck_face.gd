extends RefCounted

## Collider faces use exactly the same order as the baked triangle mesh.
## Jolt can supply that ordinal with a hit. Primitive boxes use the name of
## their finish, and unlabelled blocking volumes fall back to their owner.
const Machinery=preload("res://machinery.gd")
enum {STONE,STEEL,WOOD}
const NAMES:=["stone","steel","wood"]
var picked:=0
var grouped:=0
var missing:=0
var last:=""
var object:=""
var tie:Node3D
var normal:=Vector3.UP
var axis:=Vector3.UP
var kind:=STONE

func surface(mesh:Mesh,face:int)->Material:
	if face<0:return null
	var index:=face*3
	for i in mesh.get_surface_count():
		var length:int=mesh.surface_get_array_index_len(i) if mesh is ArrayMesh else 0
		if length<=0:
			if not mesh is ArrayMesh:return mesh.surface_get_material(i)
			length=mesh.surface_get_array_len(i)
		if index<length:
			var paint:=mesh.surface_get_material(i)
			if i==0 and mesh.has_meta(&"end_indices") and paint and paint.has_meta(&"recipes"):
				var bounds:PackedInt32Array=mesh.get_meta(&"end_indices")
				for j in bounds.size():
					if index<bounds[j]:
						grouped+=1
						return paint.get_meta(&"recipes")[j]
			return paint
		index-=length
	return null

func classify(key:String,mat:Material=null)->int:
	if key in ["stone","slate","concrete","milk","mural","tilefloor","tunnel","plaster","asphalt","servicewall","cement","brick","granite","ceramic","gravel","slurry","ballast","pebble","chipped","lichen"]:return STONE
	for word in ["wood","oak","plank","timber","board","bark","veneer","birch","stump","lumber","pine","stave","cedar"]:
		if key.contains(word):return WOOD
	if key=="rot":return WOOD
	if key in ["coach","iron","steel","slatecase","enamel","rust","door","edgeiron","turnstile","brass","trunk","galvanized","slats","vent","conduit","shield","plenum","duct","steelwall","red","metal","black","blue","yellow","walkway","cabinet","bore","treadplate","pump","valve","nut","copper","cage","railtop","oxidised","railshoe","trackbolt"]:return STEEL
	if mat is ShaderMaterial and mat.shader==Machinery.Surface:
		var texture=mat.get_shader_parameter("finish_map")
		if texture==Machinery.Wood or texture==Machinery.Fabric or texture==Machinery.Leather:return WOOD
		if float(mat.get_shader_parameter("metal"))>=.163:return STEEL
		if texture in [Machinery.Paint,Machinery.Bluing] and float(mat.get_shader_parameter("rust"))>.151:return STEEL
	return STONE

func pick(report:Dictionary,dir:Vector3)->int:
	normal=report.normal
	if normal.length_squared()<.91:normal=-dir
	normal=normal.normalized()
	if normal.dot(dir)>.0:normal=-normal
	var body:CollisionObject3D=report.collider
	tie=body
	var owner_node=body.get_parent()
	object=""
	if owner_node and owner_node.get_script():
		object=owner_node.get_script().resource_path.get_file().get_basename()
	last=""
	var mat:Material=null
	var i:int=report.get("shape",-1)
	var marked:=false
	var transform:Basis=body.global_basis
	if i>=0:
		var owner=body.shape_owner_get_owner(body.shape_find_owner(i))
		if owner is CollisionShape3D:
			transform=owner.global_basis
			tie=owner
			if owner.has_meta(&"finish"):
				last=String(owner.get_meta(&"finish"))
				marked=true
			if owner.shape and owner.shape.has_meta(&"source_mesh"):
				var mesh:Mesh=owner.shape.get_meta(&"source_mesh")
				mat=surface(mesh,report.get("face_index",-1))
				if mat:
					picked+=1
					marked=true
					last=mat.resource_name.to_lower()
				else:missing+=1
	if not marked or last.is_empty():
		match object:
			"signal_post","coach","gallery","relay","heating","traffic","depot","ferry","lastochka","landing","climb","vehicle_joint":last="steel"
			"city_trees","jetty","pontoon":last="wood"
			_:last="stone"
	kind=WOOD if object=="city_trees" else classify(last,mat)
	axis=transform.y.slide(normal)
	if axis.length_squared()<.1:axis=transform.z.slide(normal)
	if last.begins_with("cedar"):axis=transform.x.slide(normal)
	if axis.length_squared()<.01:axis=transform.x.slide(normal)
	if axis.length_squared()<.01:axis=transform.z.slide(normal)
	axis=axis.normalized()
	return kind
