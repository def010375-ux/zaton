extends Node3D
## A low moving fog bank, clipped by terrain, ferry and wake.
const N:=128
const SIZE:=Vector3(712.,9.7,218.)
const SOURCE="res://terrain/vapor.bin"
const Program=preload("res://shaders/reed_fog.gdshader")
var fog:=ShaderMaterial.new()
var density:ImageTexture3D
var sheet:MeshInstance3D
var count:=0
var active:=false

func populate(w):
	name="Позёмка над водой"
	var stream:=FileAccess.open(SOURCE,FileAccess.READ)
	if not stream or stream.get_length()!=N*N*N:
		push_error("Missing mist volume")
		return
	count=stream.get_length()
	if DisplayServer.get_name()=="headless":
		stream.close()
		return
	var slices:Array[Image]=[]
	for i in N:
		slices.append(Image.create_from_data(N,N,false,Image.FORMAT_R8,stream.get_buffer(N*N)))
	stream.close()
	density=ImageTexture3D.new()
	if density.create(Image.FORMAT_R8,N,N,N,false,slices)!=OK:
		push_error("Unable to create fog")
		return
	fog.shader=Program
	fog.render_priority=-92
	fog.set_shader_parameter("vapor",density)
	fog.set_shader_parameter("extent",SIZE*.5)
	fog.set_shader_parameter("sunlight",w.sun.global_basis.z)
	var bounds:=BoxMesh.new()
	bounds.size=SIZE
	sheet=MeshInstance3D.new()
	sheet.mesh=bounds
	sheet.material_override=fog
	sheet.position=Vector3(30.,7.031+SIZE.y*.5,-132.122-SIZE.z*.5)
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	active=not OS.get_cmdline_user_args().has("--no-river-fog")
	sheet.visible=active

func drift(t:float,pilot:Vector3,lamp:Vector4):
	if not active:return
	fog.set_shader_parameter("wind_time",t)
	fog.set_shader_parameter("pilot",pilot)
	fog.set_shader_parameter("flare",lamp)
