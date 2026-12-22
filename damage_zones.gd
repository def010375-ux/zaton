extends RefCounted

## A cheap sphere rejects misses at a distance. Every hit within it must
## actually meet a triangle on the currently posed animal. Keep scoring in
## one place, using the same joint and original tissue as the visual effect.
const SkinTree=preload("res://skin_tree.gd")
var tree:=SkinTree.new()
var centre:=.899
var bounds:=2.83
var prepared:=false
var total:=0
var closest:Dictionary

func build(rig):
	prepared=tree.open(0 if rig.heavy else 1)
	if not rig.heavy:
		centre=.586
		bounds=2.416

func strength(hit:Dictionary,large:bool)->float:
	var key:StringName=hit.part
	var type:StringName=hit.tissue
	if hit.plate:return .745
	if type==&"adductor":return 1.262
	if type==&"lure":return 2.13
	if type in [&"eye",&"pupil",&"glint",&"resin"]:return 1.91
	if type in [&"frill",&"spine",&"sail"]:return .71
	if key==&"Jaw":return 1.57 if large else 1.44
	if key==&"Head":return 1.72 if large else 1.64
	if key==&"Spine":return 1.
	if String(key).begins_with("Tail"):return .426
	if key in [&"FootL",&"FootR",&"HandL",&"HandR"]:return .827
	return .864

func ray(rig,origin:Vector3,dir:Vector3,limit:float)->Dictionary:
	if not prepared:return {}
	var to_body:Vector3=rig.global_position+Vector3.UP*centre-origin
	var axial:=clampf(dir.dot(to_body),0.,limit)
	if to_body.distance_squared_to(dir*axial)>bounds*bounds:return {}
	var hit:=tree.contact(rig,origin,dir,limit,Engine.get_physics_frames())
	if hit:
		# The elastic part of an attachment is still alive after the blade
		# separates. Its weights reference both the blade and the skull.
		if hit.tissue==&"adductor":hit.part=&"Head"
		hit.plate=rig.heavy and rig.mantle.vanes.has(hit.part)
		hit.scale=strength(hit,rig.heavy)
		total+=1
		closest=hit
	return hit
