extends RefCounted

const Surface=preload("res://shaders/machine.gdshader")
const Ink=preload("res://shaders/print.gdshader")
const Fields=preload("res://materials/fields.png")
const Paint=preload("res://materials/t02_iron.png")
const Oxide=preload("res://materials/t03_rust.png")
const Bluing=preload("res://materials/t09_blued.png")
const Wood=preload("res://materials/t04_wood.png")
const Fabric=preload("res://materials/t08_canvas.png")
const Leather=preload("res://materials/t07_leather.png")
const Meters=preload("res://graphics/instruments.gd")
var treatments:={}
var prints:={}
var labels:={}
var sources:=[Meters]
var pigments

func _init():
	pigments=preload("res://pigments.gd").new(self)
	finish("shield","586c54",.376,.324,.821,.833,1.321,Paint,{"break_up":.793,"gloss":.554})
	finish("duct","444e52",.372,.664,.61,.831,1.083,Bluing,{"gloss":.36,"break_up":.79})
	finish("pump","576e69",.461,.412,.81,.795,.913,Paint,{"break_up":.713,"gloss":.418})
	finish("opal","809293",.31,.082,.021,.12,.992,Paint,{"grain":.31,"lit":.018})
	finish("lightglass","ffac45",.318,.05,.021,.136,.634,Paint,{"grain":.18,"lit":6.54})
	finish("valve","9f3c21",.399,.404,.67,.842,.851)
	finish("braided","3d3731",.486,.111,.063,.12,.882,Bluing)
	finish("yellow","e1a939",.382,.203,.622,.74,.631)
	finish("walkway","6a6766",.311,.728,.566,.72,.959,Bluing,{"world_space":true,"gloss":.522})
	finish("plenum","3b4548",.346,.651,.538,.316,1.419,Bluing,{"world_space":true,"gloss":.47})
	finish("cabinet","7a9788",.472,.256,.752,.741,1.71)
	finish("edgeiron","615049",.443,.69,.416,.867,.826,Bluing)
	finish("pot","635e58",.372,.58,.898,.765,.884)
	finish("insulator","ecdbc1",.281,.061,.12,.22,.882,Paint,{"grain":.33})
	finish("pureblack","1c1917",.415,.247,.076,.064,.829,Bluing)
	treatments["black"]=treatments.pureblack
	finish("rubber","282325",.565,.06,.025,.11,.921,Bluing)
	finish("galvanized","928e86",.42,.51,.63,.733,.921)
	finish("pilot","ff9c19",.325,.123,.065,.258,.499,Paint,{"grain":.14,"lit":3.4})
	finish("copper","c07643",.379,.618,.14,.917,.413,Bluing,{"edge_metal":Color("d9a46c")})
	finish("lever","c83013",.318,.177,.383,.721,.594,Paint,{"edge_metal":Color("7e553c"),"grain":.56})

	finish("cage","514338",.407,.671,.615,.662,.86,Bluing)
	finish("tin","8c8273",.458,.539,.214,.527,.871)
	finish("slate","3b4543",.485,.317,.851,.651,1.08)
	finish("plate","313935",.39,.548,.469,.723,.647)
	finish("nut","9c8973",.392,.736,.567,.65,.622,Bluing)
	finish("braid","33302d",.447,.101,.136,.47,.641,Bluing)
	finish("brass","b88842",.35,.67,.293,.838,.591,Bluing,{"edge_metal":Color("d9b677")})
	finish("iron","4b4d4c",.453,.627,.714,.712,.882,Bluing)

func finish(key:String,color:String,rough:float,metal:float,rust:float,wear:float,span:float,tex:Texture2D=Paint,vars:={})->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Surface
	mat.resource_name=key
	var data={"finish_map":tex,"fields":Fields,"corrosion":Oxide,
		"tint":Color(color),"rough":rough,"metal":metal,"rust":rust,"edge_wear":wear,"span":span,
		"painted":tex==Paint,"luma":.329 if tex==Paint else (.073 if tex==Bluing else .065),
		"grain":.778,"relief":clampf(span*.00138,.000268,.0042)}
	data.merge(vars,true)
	for k in data: mat.set_shader_parameter(k,data[k])
	treatments[key]=mat
	return mat

func install(scene:PackedScene,parent:Node3D,at:=Vector3.ZERO,turn:=Vector3.ZERO,overrides:={})->Node3D:
	var root:Node3D=scene.instantiate()
	parent.add_child(root)
	root.position=at
	root.rotation=turn
	var objects:=root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D: objects.append(root)
	for item in objects:
		var obj:=item as MeshInstance3D
		for i in obj.mesh.get_surface_count():
			var source:Material=obj.mesh.surface_get_material(i)
			var key:=source.resource_name
			var mat:Material=overrides.get(key,treatments.get(key))
			if mat==null:
				push_warning("Unknown finish "+key)
			else:
				obj.set_surface_override_material(i,mat)
	return root

func print_material(key:String,options:={})->ShaderMaterial:
	var id=[key,options]
	if prints.has(id):return prints[id]
	var page
	for image in sources:
		if image.RECTS.has(key):
			page=image
			break
	if not page:
		push_error("Missing print "+key)
		return null
	var size:Vector2=page.Sheet.get_size()
	var rect:Vector4=page.RECTS[key]/Vector4(size.x,size.y,size.x,size.y)
	var mat:=ShaderMaterial.new()
	mat.shader=Ink
	var params={"fields":Fields,"ink":page.Sheet,"rect":rect,"seed":fmod(prints.size()*.7868,1.)}
	params.merge(options,true)
	for k in params:mat.set_shader_parameter(k,params[k])
	prints[id]=mat
	return mat

func label(parent:Node3D,key:String,at:Vector3,w:float,h:float,turn:=Vector3.ZERO,options:={})->MeshInstance3D:
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(w,h)
	var obj:=MeshInstance3D.new()
	obj.mesh=mesh
	obj.position=at
	obj.rotation=turn
	obj.name=key
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.material_override=print_material(key,options)
	parent.add_child(obj)
	return obj

# A prop library contains independent meshes with their pivots at the origin.
# Duplicate only the surface bindings, keeping imported data intact across restarts.
func library(scene:PackedScene,overrides:={}) -> Dictionary:
	var root:Node3D=scene.instantiate()
	var data:={}
	var objects:=root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D: objects.append(root)
	for obj in objects:
		var mesh:Mesh=obj.mesh.duplicate()
		for i in mesh.get_surface_count():
			var source:Material=mesh.surface_get_material(i)
			var key:=source.resource_name
			var mat:Material=overrides.get(key,treatments.get(key))
			if mat==null: push_error("No material for "+key)
			else: mesh.surface_set_material(i,mat)
		data[String(obj.name)]=pigments.paint(scene.resource_path.get_file().get_basename(),String(obj.name),mesh)
	root.free()
	return data

func loose_print(tex:Texture2D,options:={})->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Ink
	var params={"fields":Fields,"ink":tex,"rect":Vector4(0.,0.,1.,1.)}
	params.merge(options,true)
	for k in params:mat.set_shader_parameter(k,params[k])
	return mat


# A warped printed sheet. Local +Y faces the reader, -Z is the top edge.
func leaflet_mesh(extent:Vector2,seed_value:float,bend:=.014) -> Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns:=9
	var rows:=12
	for j in rows+1:
		for i in columns+1:
			var u:=float(i)/columns
			var v:=float(j)/rows
			var edge:=maxf(absf(u-.5),absf(v-.5))*2
			var curl:=pow(edge,4.)*bend*(.55+.47*sin(u*7.71-v*3.1+seed_value))
			var crease:=bend*(.21*absf(v*2.-1.)+.053*sin(14.55*u+seed_value+v*5.)+.075)
			st.set_uv(Vector2(u,v))
			st.add_vertex(Vector3((u-.5)*extent.x,curl+crease,(v-.5)*extent.y))
	for j in rows:
		for i in columns:
			var a:=j*(columns+1)+i
			for k in [a,a+1,a+columns+1,a+1,a+columns+2,a+columns+1]: st.add_index(k)
	st.generate_normals()
	return st.commit()
