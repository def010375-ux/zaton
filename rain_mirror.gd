extends "res://geo.gd"
## In street puddles a three-metre window bay projects to just a handful of pixels.
## Keep its opening, frame and colour as a single face and retain true silhouettes
## of nearby wrecks, tree crowns, doorways, moving glass and living creatures.
const Wall=preload("res://shaders/bay_reflection.gdshader")
const LAYER:=8
const KINDS:=["Double","Narrow","Cellar","Loggia","Blind"]
var w
var cells:={}
var surfaces:ShaderMaterial
var full:=false
var dry:=false

func setup(world):
	w=world
	mats=w.mats
	name="Отражения на улице"
	if bool(w.game.get("mobile_exploration")):
		dry=true
		return
	var flags:=OS.get_cmdline_user_args()
	full=flags.has("--full-puddles")
	dry=flags.has("--no-puddles")
	if full or dry:return
	baking=true
	cell_span=Vector3(26.,38.,25.)
	draw_layers=LAYER
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surfaces=ShaderMaterial.new()
	surfaces.shader=Wall
	surfaces.set_shader_parameter("casting",preload("res://materials/t16_pebbledash.png"))
	surfaces.set_shader_parameter("fields",w.gear.Fields)
	surfaces.set_shader_parameter("sun_position",w.sun.global_basis.z)
	surfaces.set_shader_parameter("sun_tint",w.sun.light_color)

func bay(g:Node3D,p:Vector3,model:String,skin:String):
	if full or dry:return
	var pos:=p+Vector3.UP*1.52
	var xf:=g.global_transform*Transform3D(Basis.IDENTITY,pos)
	var key:=Vector3i((xf.origin/cell_span).floor())
	if not cells.has(key):cells[key]=[]
	var data:=Color(KINDS.find(model)*.25,1. if skin=="Tiled" else .0,.0,1.)
	cells[key].append([xf,data])
	if model=="Loggia":
		box(g,p+Vector3(.0,.53,.746),Vector3(2.954,1.152,1.492),"slate")

func finish():
	if full or dry:return
	var wall:=QuadMesh.new()
	wall.size=Vector2(3.21,3.04)
	wall.material=surfaces
	for positions in cells.values():
		var region:=MultiMeshInstance3D.new()
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=wall
		m.use_custom_data=true
		m.instance_count=positions.size()
		for i in positions.size():
			m.set_instance_transform(i,positions[i][0])
			m.set_instance_custom_data(i,positions[i][1])
		region.multimesh=m
		region.layers=LAYER
		region.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(region)
	cells.clear()
	flush()
	for obj in w.outdoors.find_children("*","GeometryInstance3D",true,false):
		if obj.layers!=1:continue
		if w.housing.is_ancestor_of(obj) and not w.housing.foyer.is_ancestor_of(obj):continue
		if obj.visibility_range_end>0 and obj.visibility_range_end<29.:continue
		if obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and (w.wrecks.is_ancestor_of(obj) or w.transit.is_ancestor_of(obj)):continue
		obj.layers|=LAYER
