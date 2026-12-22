extends RefCounted

const Bark=preload("res://shaders/timber.gdshader")
const Crown=preload("res://shaders/salix.gdshader")
const BarkScan=preload("res://materials/t15_cracking_bark.png")
const Moss=preload("res://materials/t12_moss.png")
const Fields=preload("res://materials/fields.png")
const Scans=preload("res://materials/t14_leaf_litter.png")

var materials:={}
var samples:={}
var gear
var time:=0.

func _init(machine):
	gear=machine
	make("bole",Bark,{"skin":BarkScan,"moss_map":Moss,"fields":Fields,"nutrition":.914})
	make("stick",Bark,{"skin":BarkScan,"moss_map":Moss,"fields":Fields,"span":1.391,"nutrition":.24,"tint":Color("b08253")})
	make("salix",Crown,{"leaves":Scans,"yellow":Color("ffb835"),"exposure":1.241})
	make("climber",Crown,{"leaves":Scans,"orange":Color("bc4918"),"yellow":Color("cf773a"),"exposure":.917,"winter":.976})
	samples=gear.library(preload("res://art/woodland.glb"),materials)

func make(key:String,program:Shader,props:Dictionary)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.resource_name=key
	mat.shader=program
	for attr in props:mat.set_shader_parameter(attr,props[attr])
	materials[key]=mat
	return mat

func tick(dt:float):
	time+=dt
	for mat in materials.values():mat.set_shader_parameter("clock",time)

func park(sunlight:Vector3):
	var rind=preload("res://shaders/birch.gdshader")
	var twig=preload("res://shaders/wand.gdshader")
	make("birchskin",rind,{"skin":preload("res://materials/t20_birch.png"),"moss_map":Moss,"fields":Fields,"foot":BarkScan,"sunlight":sunlight})
	make("burr",Bark,{"skin":BarkScan,"moss_map":Moss,"fields":Fields,"span":1.163,"nutrition":.526,"tint":Color("715337")})
	make("rowanwood",Bark,{"skin":BarkScan,"moss_map":Moss,"fields":Fields,"span":1.644,"nutrition":.547,"tint":Color("9d774e")})
	for key in ["lenticel","endgrain","kink","fruitwood","fruit"]:
		var tone:String={"lenticel":"3e342e","endgrain":"be9462","kink":"412f26","fruitwood":"463021","fruit":"de370c"}[key]
		make(key,twig,{"sunlight":sunlight,"pigment":Color(tone),"fruit":key=="fruit"})
	make("birchleaf",Crown,{"leaves":Scans,"yellow":Color("ffb625"),"orange":Color("c16e0f"),"olive":Color("857224"),"exposure":1.171,"winter":.79,"sun_vector":sunlight})
	make("rowanleaf",Crown,{"leaves":Scans,"yellow":Color("ff9616"),"orange":Color("e44308"),"olive":Color("c17611"),"exposure":1.487,"winter":1.524,"sun_vector":sunlight})
	samples.merge(gear.library(preload("res://art/betula.glb"),materials))
	samples.merge(gear.library(preload("res://art/sorbus.glb"),materials))
