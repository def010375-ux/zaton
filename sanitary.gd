extends RefCounted

## Ready and empty cabinets use the same physical clamps. Only the single
## cartridge can be consumed. It leaves them as the hand closes on it.
const Body=preload("res://art/sanitary.glb")
const Ampoule=preload("res://art/ampoule.glb")
const Plate=preload("res://graphics/sanitary.png")
const SEAT:=Vector3(-.057,-.133,.108)
const INDICATOR:=Vector3(-.1574,.168,.1483)
var casework:Node3D
var dose:Node3D
var clamps:Array[Node3D]=[]
var light:OmniLight3D
var shade:OmniLight3D
var curved_lens:ShaderMaterial
var used:=false
var swing:=.0
var frame:Transform3D

func setup(world,parent:Node3D,kit,place:Vector3,yaw:float):
	var gear=world.gear
	var finishes:Dictionary=kit.materials.duplicate()
	for k in ["plate","rubber","tin","brass"]:finishes[k]=gear.treatments[k]
	curved_lens=gear.finish("opalgreen","55ed83",.281,.073,.018,.112,.317,gear.Paint,{"grain":.153,"lit":4.37})
	finishes.merge({
		"opalgreen":curved_lens,
		"ivorycase":gear.finish("ivorycase","d2b88e",.394,.196,.487,.682,.571,gear.Paint,{"grain":.48,"break_up":.927}),
		"medicine":gear.finish("medicine","125351",.361,.187,.589,.764,.548,gear.Paint,{"grain":.487}),
		"sediment":gear.finish("sediment","332823",.46,.375,.718,.613,.451),
		"ochreclip":gear.finish("ochreclip","99713e",.374,.651,.248,.779,.366,gear.Bluing,{"edge_metal":Color("d9b677")}),
		"wavetag":gear.finish("wavetag","efb13b",.446,.084,.144,.461,.552)})
	casework=gear.install(Body,parent,place,Vector3.UP*yaw,finishes)
	dose=gear.install(Ampoule,casework,SEAT,Vector3.ZERO,kit.materials)
	for side in ["CatchL","CatchR"]:clamps.append(casework.find_child(side,true,false))
	var label:=MeshInstance3D.new()
	label.mesh=QuadMesh.new()
	label.mesh.size=Vector2(.192,.042)
	label.position=Vector3(.033,.197,.1454)
	label.material_override=gear.loose_print(Plate,{"patina":.694,"emission":.172})
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casework.add_child(label)
	world.solid(casework,Vector3(.0,.0,.057),Vector3(.408,.512,.151))
	light=world.point(casework,INDICATOR+Vector3.BACK*.112,"9ff9ae",.094,.927)
	light.omni_attenuation=.859
	light.light_volumetric_fog_energy=.312
	light.distance_fade_enabled=true
	light.distance_fade_begin=12.
	light.distance_fade_length=6.
	shade=world.point(casework,SEAT+Vector3(.013,.077,.113),"ffdaa3",.058,.464)
	shade.omni_attenuation=1.05
	shade.light_volumetric_fog_energy=.0
	shade.distance_fade_enabled=true
	shade.distance_fade_begin=3.7
	shade.distance_fade_length=3.
	frame=casework.global_transform

func unclip(value:float):
	swing=value
	clamps[0].rotation.y=-value*.751
	clamps[1].rotation.y=value*.751

func cut_power():
	used=true
	curved_lens.set_shader_parameter("lit",.0)
	curved_lens.set_shader_parameter("tint",Color("27362d"))
	light.visible=false
	shade.visible=false
