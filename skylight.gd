extends RefCounted
## Low-order directional sky visibility sampled from the original district.
## Nearby tarmac has a separate, centimetre-scale contact term.
const PATH:="res://terrain/skylight.bin"
const Road=preload("res://materials/skylight_road.png")
const WIDTH:=224
const HEIGHT:=416
const DEPTH:=60
const STRIDE:=WIDTH*HEIGHT*4
static var light:ImageTexture3D
static var street_level:Image
static var lane:Color
static var porch:Color
static var interior:Color
var strength:=1.
var active:=false

func read_field()->bool:
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="ZSK1":return false
	if file.get_32()!=WIDTH or file.get_32()!=HEIGHT or file.get_32()!=DEPTH:return false
	var size:=file.get_32()
	if size!=file.get_length()-file.get_position():return false
	var data:=file.get_buffer(size).decompress(DEPTH*STRIDE,FileAccess.COMPRESSION_ZSTD)
	if data.size()!=DEPTH*STRIDE:return false
	var planes:Array[Image]=[]
	for j in DEPTH:
		var cut:=data.slice(j*STRIDE,(j+1)*STRIDE)
		planes.append(Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8,cut))
	street_level=planes[10]
	lane=planes[10].get_pixel(128,352)
	porch=planes[10].get_pixel(104,310)
	interior=planes[10].get_pixel(144,292)
	var field:=ImageTexture3D.new()
	if field.create(Image.FORMAT_RGBA8,WIDTH,HEIGHT,DEPTH,false,planes)!=OK:return false
	light=field
	return true

func setup(world):
	var start:=Time.get_ticks_usec()
	if not light and not read_field():
		RenderingServer.global_shader_parameter_set("estate_strength",.0)
		return
	for p in OS.get_cmdline_user_args():
		if p=="--no-skylight":strength=.0
		if p.begins_with("--skylight="):strength=clampf(p.get_slice("=",1).to_float(),.0,1.3)
	world.street.paving.set_shader_parameter("estate_road",Road)
	RenderingServer.global_shader_parameter_set("estate_sky",light)
	RenderingServer.global_shader_parameter_set("estate_strength",strength)
	active=true
	print("SKY ",WIDTH," x ",HEIGHT," x ",DEPTH," intensity ",strength," time ",snappedf((Time.get_ticks_usec()-start)*.001,.01)," ms")

# Street-level sky visibility is also a proxy for the wind that reaches a
# listener under a porch or inside a parked vehicle.
func shelter(p:Vector3)->float:
	if not active or not street_level:return .0
	var x:=floori((p.x-12.)*4.)
	var z:=floori((p.z+129.)*4.)
	if x<0 or x>=WIDTH or z<0 or z>=HEIGHT:return .0
	var clear:=street_level.get_pixel(x,z).a
	return (1.-smoothstep(.404,.661,clear))*smoothstep(-128.82,-126.113,p.z)

func verify()->bool:
	print("SKY lane ",lane," porch ",porch," car ",interior," road ",Road.get_size())
	if not active or not light:return false
	if lane.a<.62 or lane.g<.69 or porch.a>.49 or interior.a>.52:return false
	if Road.get_width()!=1536 or Road.get_height()!=3136:return false
	return light.get_width()==WIDTH and light.get_height()==HEIGHT and light.get_depth()==DEPTH
