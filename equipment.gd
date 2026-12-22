extends RefCounted

const Equipment=preload("res://shaders/equipment.gdshader")
const Fields=preload("res://materials/fields.png")
const Leather=preload("res://materials/t07_leather.png")
const Canvas=preload("res://materials/t08_canvas.png")
const Steel=preload("res://materials/t09_blued.png")
const Wood=preload("res://materials/t04_wood.png")
const Models=[
	preload("res://art/lotsman.glb"),
	preload("res://art/burun.glb"),
	preload("res://art/boatswain.glb")
]
const Right=preload("res://art/glove_r.glb")
const Left=preload("res://art/glove_l.glb")
const Long=preload("res://art/glove_long.glb")
var materials:={}

func make(k:String,tint:String,roughness:float,metal:float,tex:Texture2D=Steel,influence:=.62,glow:=0.,surface:=0):
	var mat:=ShaderMaterial.new()
	mat.shader=Equipment
	mat.resource_name=k
	var parameters={
		"tint":Color(tint),"metal":metal,"rough":roughness,"emissive":glow,
		"fields":Fields,"details":tex,"grain":influence,"steel":surface==0,"fabric":surface==1,
		"base_luma":.074 if tex==Steel else (.062 if tex==Canvas else (.068 if tex==Wood else .062)),
		"detail_scale":4.1 if tex==Steel else (2.1 if tex==Wood else 2.85),
		"relief":.00027 if surface==0 else .00052}
	for key in parameters: mat.set_shader_parameter(key,parameters[key])
	materials[k]=mat

func _init():
	preload("res://arsenal.gd").new().install(materials)
	make("blue","485768",.392,.62)
	make("iron","31363b",.45,.56)
	make("brass","c48b46",.397,.64)
	make("bronze","a66135",.432,.61)
	make("black","15181d",.53,.39,Steel,.44,.0,2)
	make("polish","aca9a3",.342,.76)
	make("teal","38777c",.46,.42)
	make("orange","ff8d24",.38,.13,Steel,.26,1.66,2)
	make("light","ffd15e",.38,.05,Steel,.18,2.4,2)
	make("red","b33226",.398,.12,Steel,.37,.0,2)
	make("redcloth","b42d1f",.83,.0,Canvas,.84,.0,1)
	make("wood","824227",.413,.083,Wood,.79,.0,2)
	make("darkwood","532e1c",.52,.053,Wood,.63,.0,2)
	make("leather","674332",.52,.033,Leather,.78,.0,1)
	make("sole","3e2e23",.579,.015,Leather,.81,.0,1)
	make("lightleather","75523e",.57,.026,Leather,.7,.0,1)
	make("canvas","48523c",.752,.0,Canvas,.84,.0,1)
	make("strip","333629",.89,.0,Canvas,.83,.0,1)
	make("thread","ac9872",.83,.0,Canvas,.31,.0,1)
	make("seam","9a805d",.69,.0,Canvas,.31,.0,1)
	make("gauge","e2c89b",.63,.036,Steel,.21,.17,2)
	make("rubber","282826",.63,.055,Steel,.21,.0,2)

func instance(scene:PackedScene,parent:Node3D) -> Node3D:
	var root:Node3D=scene.instantiate()
	parent.add_child(root)
	var models:=root.find_children("*","MeshInstance3D",true,false)
	for item in models:
		var obj:=item as MeshInstance3D
		obj.layers=4
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.ignore_occlusion_culling=true
		for i in obj.mesh.get_surface_count():
			var material:Material=obj.mesh.surface_get_material(i)
			var key:=material.resource_name
			if not materials.has(key):
				push_warning("Undefined material %s"%key)
				continue
			obj.set_surface_override_material(i,materials[key])
	return root
