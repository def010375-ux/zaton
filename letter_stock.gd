extends Node3D
## The two leaves rotate about real transverse folds in a single sheet.
const Letter=preload("res://graphics/promise.png")
const Cover=preload("res://graphics/promise_back.png")
const Stationery=preload("res://shaders/stationery.gdshader")
const W:=.239
const H:=W*1456./1136.
const FOLD:=H*(.5-318./1456.)
var top:MeshInstance3D
var foot:MeshInstance3D
var core:MeshInstance3D
var paper:ShaderMaterial
var hand:=false
func setup(world,held:bool):
	hand=held
	paper=ShaderMaterial.new()
	paper.shader=Stationery
	paper.set_shader_parameter("face",Letter)
	paper.set_shader_parameter("back",Cover)
	paper.set_shader_parameter("grain",world.gear.Fields)
	paper.set_shader_parameter("lamplight",.187 if hand else .311)
	top=strip(FOLD,H*.5,FOLD)
	core=strip(-FOLD,FOLD,.0)
	foot=strip(-H*.5,-FOLD,-FOLD)
	fold(.0,.0)
func strip(y0:float,y1:float,pivot:float)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns:=17
	var rows:=12
	for iy in rows+1:
		var y:=lerpf(y1,y0,float(iy)/rows)
		for ix in columns+1:
			var u:=float(ix)/columns
			var x:=(u-.5)*W
			var v:=.5-y/H
			var collar:=smoothstep(.0,.023,absf(absf(y)-FOLD))
			var flap:=clampf(15.*(absf(y)-FOLD),.0,1.)
			var curl:=.0016*pow(absf(.5-u)*2.,2.)+.0011*sin(x*44.+v*6.66)*sin(y*11.+2.71)
			var height:=.00063*sin(u*7.31+v*14.15)+.00008*cos(46.*u+v*73.)
			var warp:=(height+curl+.00152*flap)*collar
			st.set_uv(Vector2(u,v))
			st.add_vertex(Vector3(x,y-pivot,warp))
	for j in rows:
		for i in columns:
			var a:=j*(columns+1)+i
			for k in [a,a+1,a+columns+1,a+1,a+columns+2,a+columns+1]:st.add_index(k)
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=paper
	node.position.y=pivot
	node.layers=4 if hand else 1
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if hand else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(node)
	return node
func fold(f:float,time:float):
	var settle:=smoothstep(.46,1.,f)
	var turn1:=smoothstep(.0,.816,f)
	var turn2:=smoothstep(.272,.982,f)
	var flex:=.027*cos(time*2.731)
	top.rotation.x=lerpf(2.927,.091,turn1)+settle*flex-.127*sin(PI*turn1)*turn1
	foot.rotation.x=lerpf(-2.976,-.172,turn2)+settle*flex-.2*sin(PI*turn2)
