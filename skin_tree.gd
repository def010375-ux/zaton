extends RefCounted

## Shared geometry taken from the two imported, rigged meshes. A rigid face
## never has to be deformed. Its ray moves into the joint's rest frame.
## For blended triangles, every node stores the minimum weight of each
## contributing joint and a box enclosing resting vertices. The residual
## influence can put a point anywhere in the hull of the transformed boxes.
## Construct those bounds on demand, once per pose and visited node.
const SOURCE:=["res://terrain/zvonar_skin.bin","res://terrain/strizh_skin.bin"]
const STRIDE:=5
const PAD:=.00019
const SCALE:=64.
const HIGH:=Transform3D(Basis(Vector3.RIGHT*SCALE,Vector3.UP*SCALE,Vector3.BACK*SCALE),Vector3.ZERO)
static var library:=[null,null]

class Tile:
	var bone:int
	var tags:PackedByteArray
	var tree:TriangleMesh

class Geometry:
	var bones:Array
	var tissues:Array
	var fixed:Array[Tile]=[]
	var points:PackedVector3Array
	var joints:PackedByteArray
	var weights:PackedFloat32Array
	var faces:PackedInt32Array
	var tags:PackedByteArray
	var rows:PackedInt32Array
	var owners:PackedByteArray
	var common:PackedFloat32Array
	var bounds:Array[AABB]=[]
	var first_pass:=0
	var face_count:=0

	func block(f:FileAccess)->PackedByteArray:
		var count:=f.get_32()
		return f.get_buffer(count) if count else PackedByteArray()

	func read(path:String)->bool:
		var f:=FileAccess.open(path,FileAccess.READ)
		if not f:return false
		var hdr=JSON.parse_string(block(f).get_string_from_utf8())
		if not hdr or hdr.version!=1:return false
		for k in hdr.joints:bones.append(StringName(k))
		for k in hdr.tissues:tissues.append(StringName(k))
		face_count=int(hdr.count)
		for j in bones.size():
			var chunk:=block(f).to_vector3_array()
			var tissue:=block(f)
			if chunk.is_empty():continue
			var tile:=Tile.new()
			tile.bone=j
			tile.tags=tissue
			first_pass+=tissue.size()
			tile.tree=TriangleMesh.new()
			if not tile.tree.create_from_faces(HIGH*chunk):return false
			# The native acceleration structure performs its own bounds test.
			fixed.append(tile)
		points=block(f).to_vector3_array()
		joints=block(f)
		weights=block(f).to_float32_array()
		faces=block(f).to_int32_array()
		tags=block(f)
		rows=block(f).to_int32_array()
		owners=block(f)
		common=block(f).to_float32_array()
		var base:=block(f).to_vector3_array()
		var extents:=block(f).to_vector3_array()
		bounds.resize(base.size())
		for j in base.size():bounds[j]=AABB(base[j],extents[j]).grow(PAD)
		var complete:=f.get_position()==f.get_length()
		f.close()
		return complete and first_pass+tags.size()==face_count and rows.size()==base.size()*STRIDE

var data:Geometry
var matrices:Array[Transform3D]=[]
var inverses:Array[Transform3D]=[]
var base_points:PackedVector3Array
var joints:PackedByteArray
var weights:PackedFloat32Array
var common:PackedFloat32Array
var rows:PackedInt32Array
var faces:PackedInt32Array
var owners:PackedByteArray
var limits:Array[AABB]
var boxes:Array[AABB]=[]
var stamp:=0
var cached:=-1
var points:PackedVector3Array
var ages:PackedInt32Array
var visited:PackedInt32Array
var normals:=Vector3.ZERO
var tissue:StringName
var bone:StringName
var rest:=Vector3.ZERO
var world:=Transform3D.IDENTITY
var local:=Transform3D.IDENTITY
var nearest:=.0
var tested:=0
var transformed:=0
var blended:=false
var traversed:=0
var queries:=0

func open(i:int)->bool:
	if not library[i]:
		var source:=Geometry.new()
		if not source.read(SOURCE[i]):
			push_error("Missing or incomplete skin index "+SOURCE[i])
			return false
		library[i]=source
	data=library[i]
	points.resize(data.points.size())
	ages.resize(points.size())
	ages.fill(0)
	boxes.resize(data.bounds.size())
	visited.resize(boxes.size())
	visited.fill(0)
	matrices.resize(data.bones.size())
	inverses.resize(matrices.size())
	base_points=data.points
	joints=data.joints
	weights=data.weights
	common=data.common
	rows=data.rows
	faces=data.faces
	owners=data.owners
	limits=data.bounds
	return true

func prepare(rig,frame:int):
	if frame==cached:return
	cached=frame
	stamp+=1
	world=rig.global_transform
	local=world.affine_inverse()
	for i in matrices.size():
		var key:StringName=data.bones[i]
		var parent:Transform3D=rig.pose[key]
		matrices[i]=parent.translated_local(-rig.bind_points[key])
		inverses[i]=matrices[i].inverse()

func skin_vertex(i:int)->Vector3:
	if ages[i]==stamp:return points[i]
	ages[i]=stamp
	transformed+=1
	var offset:=i*4
	var vertex:=base_points[i]
	var p:Vector3=matrices[joints[offset]]*vertex*weights[offset]
	if weights[offset+1]>.0:
		p+=matrices[joints[offset+1]]*vertex*weights[offset+1]
		if weights[offset+2]>.0:
			p+=matrices[joints[offset+2]]*vertex*weights[offset+2]
			if weights[offset+3]>.0:p+=matrices[joints[offset+3]]*vertex*weights[offset+3]
	points[i]=p
	return p

func transform_bounds(index:int,k:int)->AABB:
	var start:=rows[k+1]
	var end:=start+rows[k+2]
	var base:=limits[index]
	var opening:=matrices[owners[start]]*base
	if end==start+1:return opening
	var weight:=common[start]
	var total:=weight
	var floor_box:=opening.position*weight
	var extent:=opening.size*weight
	for rod in range(start+1,end):
		var b:=matrices[owners[rod]]*base
		opening=opening.merge(b)
		var w:=common[rod]
		total+=w
		floor_box+=b.position*w
		extent+=b.size*w
	var influence:=maxf(.0,1.-total)
	return AABB(floor_box+opening.position*influence,extent+opening.size*influence)

func contact(rig,origin:Vector3,direction:Vector3,limit:float,frame:int)->Dictionary:
	prepare(rig,frame)
	var a:=local*origin
	var ray:=local.basis*direction
	var end:=a+ray*limit
	bone=&""
	tissue=&""
	nearest=limit
	blended=false
	queries+=1
	for group in data.fixed:
		var j:=group.bone
		if rig.mantle.shed.has(data.bones[j]):continue
		var m:=matrices[j]
		var inv:=inverses[j]
		var hit:=group.tree.intersect_segment((inv*a)*SCALE,(inv*end)*SCALE)
		if hit.is_empty():continue
		var point:Vector3=m*(hit.position/SCALE)
		var distance:=ray.dot(point-a)
		if distance>.001 and distance<nearest:
			end=point
			nearest=distance
			normals=m.basis*hit.normal
			rest=hit.position/SCALE
			tissue=data.tissues[group.tags[hit.face_index]]
			bone=data.bones[j]
	var index:=0
	var last:=-1
	var ray_start:=a*SCALE
	var ray_end:=end*SCALE
	var total:=boxes.size()
	while index<total:
		var k:=index*STRIDE
		traversed+=1
		if visited[index]!=stamp:
			visited[index]=stamp
			boxes[index]=transform_bounds(index,k)
		if not boxes[index].intersects_segment(a,end):
			index=rows[k]
			continue
		index+=1
		var count:=rows[k+4]
		if count==0:continue
		var start:=rows[k+3]
		tested+=count
		for i in range(start*3,(start+count)*3,3):
			var x:=skin_vertex(faces[i])
			var y:=skin_vertex(faces[i+1])
			var z:=skin_vertex(faces[i+2])
			var found=Geometry3D.segment_intersects_triangle(ray_start,ray_end,x*SCALE,y*SCALE,z*SCALE)
			if found==null:continue
			found/=SCALE
			var distance:=ray.dot(found-a)
			if distance>.001 and distance<nearest:
				end=found
				ray_end=end*SCALE
				nearest=distance
				last=i
	if last>=0:
		blended=true
		var i:=faces[last]
		var j:=faces[last+1]
		var l:=faces[last+2]
		var bary:=Geometry3D.get_triangle_barycentric_coords(end,points[i],points[j],points[l])
		var closest:=i if bary.x>=maxf(bary.y,bary.z) else (j if bary.y>=bary.z else l)
		bone=data.bones[joints[closest*4]]
		tissue=data.tissues[data.tags[last/3]]
		normals=(points[j]-points[i]).cross(points[l]-points[i]).normalized()
		rest=base_points[i]*bary.x+base_points[j]*bary.y+base_points[l]*bary.z
	if bone==&"":return {}
	if normals.dot(ray)>.0:normals=-normals
	return {"position":world*end,"normal":world.basis*normals,"part":bone,"tissue":tissue,"rest":rest,"blend":blended,"collider":rig.get_parent()}
