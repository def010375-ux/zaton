extends RefCounted
## Absolute positions and rotation deltas from a skeletal bind pose, in model space.
var rig:Skeleton3D
var bones:={}
var bind_points:={}
var rest:={}
var pose:={}

func bind_skeleton(skeleton:Skeleton3D):
	rig=skeleton
	for k in rig.get_bone_count():
		var key:=rig.get_bone_name(k)
		bones[key]=k
		var trs:=rig.get_bone_global_rest(k)
		rest[key]=trs
		bind_points[key]=trs.origin
		pose[key]=Transform3D(Basis.IDENTITY,trs.origin)


func rest_pose():
	rig.reset_bone_poses()
	for key in bones:pose[key]=Transform3D(Basis.IDENTITY,bind_points[key])

func put(key:String,at:Vector3,rotation_delta:Basis):
	pose[key]=Transform3D(rotation_delta,at)
	rig.set_bone_global_pose(bones[key],Transform3D(rotation_delta*rest[key].basis,at))

func warp(key:String,p:Vector3)->Vector3:
	var t:Transform3D=pose[key]
	return t*(p-bind_points[key])

func bend(key:String,rotation_delta:Basis):
	var parent:=rig.get_bone_parent(bones[key])
	var from:=rig.get_bone_name(parent)
	var r:Transform3D=pose[from]
	put(key,warp(from,bind_points[key]),r.basis*rotation_delta)


func orient(key:String,delta:Basis):
	var name:=rig.get_bone_name(rig.get_bone_parent(bones[key]))
	put(key,warp(name,bind_points[key]),delta)
