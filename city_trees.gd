extends "res://geo.gd"
## Individual street trees. Each axis is the actual low portion of the final
## Blender centre line. The sun sees the main boughs and the crown silhouettes.
const Birch=preload("res://graphics/betula.gd")
const Rowan=preload("res://graphics/sorbus.gd")
# Mesh, world X and Z, yaw about vertical, height scale.
const LOCATION:=[
	["B1",40.981,-43.617,-.764,1.076],["R0",39.876,-45.794,-1.839,.77],
	["B2",48.373,-41.257,2.411,.969],["R2",47.77,-37.911,.32,1.214],
	["B0",45.51,-33.925,2.811,1.12],["B3",50.811,-35.164,-.411,.974],
	["B2",55.947,-39.361,-2.36,1.07],["B1",56.44,-43.664,.7,1.024],
	["R0",53.107,-40.272,3.012,1.276],["B1",58.76,-46.721,-1.621,.831],
	["B0",52.394,-52.981,-1.424,.961],["B2",51.714,-59.843,1.411,.989],
	["R1",51.413,-56.031,.561,.911],["B2",59.448,-53.442,-2.724,1.079],
	["R0",59.18,-59.118,-.533,1.097],["B0",58.611,-64.041,.411,1.053],
	["B1",57.16,-70.86,3.17,.927],["R0",53.712,-71.617,2.47,.968],
	["B2",50.487,-71.583,1.441,1.109],["R2",50.182,-64.131,2.332,1.254],
	["R2",39.241,-49.223,.392,.851],["R2",38.98,-56.881,.411,.824],
	["R1",40.811,-61.989,2.263,.791],["B2",39.788,-63.274,2.412,.831],
	["R2",40.082,-66.422,-2.642,1.081],["B0",40.314,-70.167,-1.861,.981],
	["R1",39.113,-74.643,-.361,.936],["B1",37.34,-74.833,-2.211,1.109],
	["B2",33.961,-75.191,.654,1.077],["R0",31.253,-75.681,-.231,1.213],
	["B0",26.257,-78.286,1.272,.937],["B3",26.173,-83.328,-.839,1.282],
	["B1",20.882,-82.268,-.666,.88],["R1",18.693,-84.493,1.731,.971],
	["B2",19.717,-89.307,-1.227,1.134],["R0",24.671,-92.561,-.637,1.169],
	["B0",26.224,-94.331,2.541,.916],["R2",26.236,-96.446,.67,1.033],
	["B1",21.716,-97.64,1.926,.997],["B2",19.217,-104.194,2.361,1.104],
	["B2",24.797,-104.774,-2.232,.936],["B0",23.884,-111.186,2.369,1.129],
	["R1",26.917,-114.467,1.106,1.134],["B3",20.142,-117.213,-.824,1.346],
	["R2",22.13,-116.337,2.736,.867],["B2",25.339,-119.084,-1.614,.832],
	["R0",36.097,-85.727,-.861,1.164],["B1",39.428,-88.311,.821,.944],
	["B3",46.773,-81.277,-.122,.861],["B0",46.842,-84.182,.91,.918],
	["R1",46.287,-91.81,2.137,1.02],["B0",34.943,-90.417,1.624,1.031],
	["B1",37.392,-91.624,2.787,.886],["R2",37.886,-93.063,-.433,1.027],
	["B2",46.328,-96.721,1.93,.986],["R0",45.231,-104.343,-1.643,.971],
	["B0",39.683,-104.108,-1.117,1.216],["B3",40.985,-102.468,2.27,1.269],
	["R2",35.178,-99.013,1.22,1.225],["B1",34.588,-102.263,-.321,.976],
	["B2",35.621,-108.524,-.217,1.082],["R0",36.874,-109.81,-2.237,1.068],
	["B1",46.066,-112.456,-.719,.884],["B2",44.031,-117.025,-2.231,.812],
	["B2",35.271,-116.466,.916,.939],["R2",34.19,-118.253,-1.312,.911]]
var w
var spots:=[]
var centres:=PackedVector3Array()
var branchlets=preload("res://branchlets.gd").new()
var slim:=false
var leaf_sets=preload("res://leaf_sets.gd").new()
var adaptive:=false
var no_sprays:=false
var no_leaves:=false
var no_crown_shadows:=false

func populate(world):
	w=world
	name="Аллеи"
	mats=w.mats
	var flags:=OS.get_cmdline_user_args()
	if flags.has("--skip-park"):return
	no_sprays=flags.has("--skip-twigs")
	no_leaves=flags.has("--skip-crown")
	no_crown_shadows=flags.has("--skip-crown-shadows")
	w.trees.park(w.sun.global_basis.z)
	if not no_leaves and not flags.has("--raw-blades"):
		adaptive=leaf_sets.prepare(w.trees.samples)
	if not no_sprays and not flags.has("--raw-twigs"):
		slim=branchlets.prepare(w.trees.samples,w.trees,w.sun.global_basis.z)
	walking=StaticBody3D.new()
	walking.collision_layer=8
	walking.collision_mask=0
	add_child(walking)
	cell_span=Vector3(24.,41.,22.)
	baking=true
	for row in LOCATION:
		var pos:=Vector3(row[1],0.,row[2])
		pos.y=w.street.grade(pos)-.026
		set_tree(pos,row[0],row[3],row[4])
	flush()
	if slim:branchlets.attach(self)
	if adaptive:leaf_sets.attach(self)
	for mesh in get_children():
		if mesh is MultiMeshInstance3D:mesh.extra_cull_margin=.436

func set_tree(at:Vector3,key:String,yaw:float,factor:float):
	var turn:=Vector3(.0,yaw,.0)
	var scale3:=Vector3.ONE*factor
	var stock:Dictionary=w.trees.samples
	var core:Mesh=stock[key+"Trunk"]
	draw_layers=1
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	prefab(self,core,at,turn,scale3)
	spots.append(bullet_mesh(self,core,at,turn,scale3))
	centres.append(at)
	var trunk=Birch.SEGMENTS[key] if key[0]=="B" else Rowan.SEGMENTS[key]
	var xf:=Transform3D(Basis.from_euler(turn).scaled_local(scale3),at)
	for part in trunk:
		var a:=xf*Vector3(part[0],part[1],part[2])
		var b:=xf*Vector3(part[3],part[4],part[5])
		var shape:=CylinderShape3D.new()
		shape.radius=maxf(.041,part[6]*factor)
		shape.height=a.distance_to(b)+.113
		var col:=CollisionShape3D.new()
		col.shape=shape
		col.transform=Transform3D(axial(a,b),a.lerp(b,.5))
		walking.add_child(col)
	if not no_leaves:
		if no_crown_shadows:shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var leaves:Mesh=leaf_sets.crowns[key+"Leaves"] if adaptive else stock[key+"Leaves"]
		prefab(self,leaves,at,turn,scale3)
	if not no_sprays:
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw_layers=2
		var sprays:Mesh=branchlets.fine[key+"Sprays"] if slim else stock[key+"Sprays"]
		prefab(self,sprays,at,turn,scale3)
