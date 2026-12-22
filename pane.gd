extends StaticBody3D
## A solid pane until its first impact. The sill stays impassable after it shatters.
var context
var width:=1.
var height:=1.
var clear:=false
var mat:ShaderMaterial
var impact_uv:=Vector2.ZERO
var floor_y:=0.
var age:=0.
var dirty:=false

func install(game,where:Vector3,rotation3:Vector3,dims:Vector2,surface:ShaderMaterial,ground_y:float):
	context=game
	position=where
	rotation=rotation3
	width=dims.x
	height=dims.y
	floor_y=ground_y
	var q:=QuadMesh.new()
	q.size=dims
	mat=surface.duplicate()
	dirty=mat.get_shader_parameter("damage")>.49
	var pane:=MeshInstance3D.new()
	pane.mesh=q
	pane.material_override=mat
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(width,height,.015)
	var body:=CollisionShape3D.new()
	body.shape=shape
	add_child(body)
	collision_layer=1
	collision_mask=0
	set_process(false)

func fracture(where:Vector3,direction:Vector3,heavy:=false):
	if clear:return
	clear=true
	collision_layer=8
	var p:=to_local(where)
	impact_uv=Vector2(.5+p.x/width,.5-p.y/height)
	mat.set_shader_parameter("strike",impact_uv)
	mat.set_shader_parameter("rupture",.39 if heavy else .21)
	mat.set_shader_parameter("impact",true)
	set_process(true)
	context.sfx.at("crystal",where,-10.75 if not dirty else -14.41,randf_range(.917,1.173),4.)
	context.scatter.shatter(global_transform,Vector2(width,height),direction,where,floor_y,heavy,dirty)

func _process(dt):
	age+=dt
	var radius:=lerpf(.206,1.,smoothstep(.0,.119,age))
	mat.set_shader_parameter("rupture",radius)
	if age>.14:set_process(false)
