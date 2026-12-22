extends RefCounted

const Surface=preload("res://shaders/surface.gdshader")
const FIELDS=preload("res://materials/fields.png")
const BASE=[
	preload("res://materials/t01_cement.png"),
	preload("res://materials/t02_iron.png"),
	preload("res://materials/t03_rust.png"),
	preload("res://materials/t04_wood.png"),
	preload("res://materials/t05_ballast.png"),
	preload("res://materials/t06_road.png")
]
const CONCRETE=0
const ENAMEL=1
const RUST=2
const WOOD=3
const STONES=4
const ROAD=5
var bank:Dictionary
var generated:=0

func _init(collection:Dictionary):
	bank=collection

func surface(key:String,id:int,color:String,strength:float,span:float,roughness:float,metalness:float,emboss:float,dirt:float,wetness:float,wear:float,mode:=0,options:={}) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Surface
	mat.resource_name=key
	var defaults={
		"base_map":BASE[id],"fields":FIELDS,"tint":Color(color),"value":strength,"scale_m":span,"rough":roughness,"metal":metalness,
		"relief":emboss,"grime":dirt,"damp":wetness,"wear":wear,"surface":mode,
		"offset":fmod(generated*1.413,4.0) if mode not in [2,6,7] else 0.0}
	defaults.merge(options,true)
	for k in defaults: mat.set_shader_parameter(k,defaults[k])
	bank[key]=mat
	generated+=1
	return mat

func install():
	surface("stone",CONCRETE,"c3c0ba",1.01,2.95,.685,.02,.018,.82,.39,.09,0,{"bevel":.019})
	surface("plaster",CONCRETE,"f6ebd4",1.12,2.35,.72,.01,.009,.56,.14,.0,0,{"bevel":.012})
	surface("building",CONCRETE,"edeae0",1.27,5.46,.74,.01,.012,.67,.06,.02,6,{"tile_size":Vector2(3.21,3.04)})
	surface("tunnel",CONCRETE,"8d8e86",.91,2.96,.66,.01,.021,.87,.38,.07,0,{"bevel":.016})
	surface("slate",CONCRETE,"7a8588",1.17,2.21,.61,.025,.014,.82,.6,.0,6,{"tile_size":Vector2(1.75,1.04)})
	surface("tile",CONCRETE,"478592",.96,2.6,.38,.07,.0024,.49,.43,.04,2,{"tile_size":Vector2(.336,.336)})
	enamel("mural","21565e",{"emblem":true,"stripe":Color("2d6264"),"age":.923})
	surface("tilefloor",CONCRETE,"bbb3a0",1.06,2.6,.57,.07,.007,.73,.77,.1,6,{"tile_size":Vector2(.8,.8)})
	surface("steel",ENAMEL,"aab3bb",1.41,.84,.31,.76,.0017,.45,.32,.84,8,{"worn_color":Color("d8cfc4")})
	surface("iron",ENAMEL,"64666b",1.34,1.06,.40,.65,.0025,.54,.49,.69,8,{"worn_color":Color("bab0a6")})
	surface("black",ENAMEL,"353532",.72,1.86,.52,.33,.0016,.49,.1,.3,8)
	surface("brass",ENAMEL,"ce914c",1.6,.95,.32,.68,.001,.34,.23,.91,8,{"worn_color":Color("eac588")})
	surface("rust",RUST,"ffeedd",1.74,1.28,.53,.44,.0046,.42,.49,.67,4)
	surface("conduit",RUST,"aaa6a5",1.1,.96,.45,.51,.0023,.43,.48,.54,4)
	surface("wood",WOOD,"e4c4a5",1.74,2.2,.65,.0,.013,.59,.65,.04,5)
	surface("pier",WOOD,"dbb288",2.01,2.59,.48,.0,.009,.55,.72,.06,5)
	surface("white",ENAMEL,"f9edda",1.22,1.71,.51,.11,.0015,.54,.35,.47,1)
	surface("coach",ENAMEL,"407064",1.04,1.43,.41,.18,.0026,.63,.54,.32,1)
	surface("blue",ENAMEL,"6097a4",1.32,1.58,.44,.29,.0018,.54,.31,.61,1)
	surface("red",ENAMEL,"b2321d",1.52,1.38,.46,.24,.0018,.41,.42,.56,1)
	surface("yellow",ENAMEL,"faaa35",1.35,1.24,.47,.21,.002,.67,.4,.38,1)
	surface("mud",STONES,"c3b9a2",1.53,2.06,.77,.03,.039,.41,.52,.0,3)
	surface("railbed",STONES,"eaddca",1.63,1.85,.67,.06,.033,.42,.81,.0,3)
	surface("tar",ROAD,"f4f4ef",1.32,4.28,.73,.03,.019,.36,.83,.0,3)
	surface("birch",CONCRETE,"ddd4b4",1.09,.75,.73,.0,.01,.84,.11,.0)
	surface("bark",WOOD,"766553",1.02,1.81,.69,.0,.026,.55,.34,.0)


const Patina=preload("res://materials/patina.png")
const Moss=preload("res://materials/t12_moss.png")
const TileShader=preload("res://shaders/faience.gdshader")
func enamel(key:String,glaze:String,opts:={})->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.resource_name=key
	mat.shader=TileShader
	var props:={"brick":BASE[CONCRETE],"fields":FIELDS,"patina":Patina,"moss":Moss,
		"signs":preload("res://graphics/zatonskaya.png"),"porcelain":Color(glaze),"emblem":false}
	props.merge(opts,true)
	for k in props:mat.set_shader_parameter(k,props[k])
	bank[key]=mat
	return mat


func limewash(key:String,colour:String,opts:={})->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.resource_name=key
	mat.shader=preload("res://shaders/limewash.gdshader")
	var props:={"coating":preload("res://materials/t13_peeling.png"),"plaster":BASE[CONCRETE],"fields":FIELDS,"damage":Patina,"moss":Moss,"tint":Color(colour)}
	props.merge(opts,true)
	for k in props:mat.set_shader_parameter(k,props[k])
	bank[key]=mat
	return mat
