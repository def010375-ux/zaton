extends Node3D
## Keel offset is in bird space. Thrust comes from the wrist closing on
## the inward stroke. The primary tips follow at a different phase.
const Model=preload("res://art/hirundo.glb")
const Vanes=preload("res://shaders/plumage.gdshader")
const Detail=preload("res://materials/fields.png")
const Foot:=Vector3(.0,-.033,-.005)
const Sides:=["L","R"]
var links=preload("res://posed_rig.gd").new()
var animal:Node3D
var feathers:MeshInstance3D
var frost:=ShaderMaterial.new()
var nest:=-1
var side:=1.
var size:=1.
var wing:=.0
var opened:=.0
var tip:=[Vector3.ZERO,Vector3.ZERO]
var tail:=[Vector3.ZERO,Vector3.ZERO]
var gasp:=.0
var flight:=.0
var flutter:AudioStreamPlayer3D

func attach(i:int):
	animal=Model.instantiate()
	add_child(animal)
	var skeleton:Skeleton3D=animal.find_children("*","Skeleton3D",true,false)[0]
	links.bind_skeleton(skeleton)
	feathers=animal.find_children("*","MeshInstance3D",true,false)[0]
	feathers.layers=1|32
	feathers.lod_bias=2.16
	feathers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	feathers.extra_cull_margin=.356
	frost.shader=Vanes
	frost.set_shader_parameter("fields",Detail)
	frost.set_shader_parameter("tint",1.17 if i==0 else .927)
	frost.set_shader_parameter("light",.129)
	feathers.material_override=frost
	size=1.169 if i==0 else 1.091
	animal.scale=Vector3.ONE*size
	animal.position=-Foot*size
	nest=feathers.find_blend_shape_by_name("Nest")
	if nest<0:push_error("Missing primary feather fold")
	side=1. if i==0 else -1.

func pose(t:float,age:float,song:float):
	var motion:=smoothstep(-.075,.088,age)
	var push:=smoothstep(-.143,-.052,age)*(1.-smoothstep(-.052,.086,age))
	var wind:=smoothstep(-.023,.113,age)
	opened=motion
	feathers.set_blend_shape_value(nest,1.-motion)
	var wave:=sin(t*6.37+side)
	var rhythm:=t*.816+1.191*side
	var turn:=.681*sin(rhythm*1.13)-.141*side
	var listen:=smoothstep(.061,.149,fposmod(t+.13*side,2.426))*(1.-smoothstep(.66,.813,fposmod(t+.13*side,2.426)))
	turn+=.638*side*listen
	var settle:=1.-wind
	var bob:=.00164*wave*settle-.006*push
	var neck:=.091*push+.11*song
	var back:=Vector3(.326*settle+.152*push+.016*wave,.0,.054*side*settle)
	var keel:=Basis.from_euler(back)
	var root:=Vector3(.0,bob,.0)
	var a:=maxf(.0,age)
	var cycle:=TAU*(a*(8.92+.452*side)+.04*side+.343*sin(1.75*a))
	var climb:=smoothstep(1.697,2.373,a)
	var coast:=smoothstep(.382,.657,a)*(1.-smoothstep(1.172,1.81,a))
	var amplitude:float=(1.-coast*.902)*wind
	flight=amplitude
	wing=sin(cycle+.637)*amplitude
	root.y+=.0046*amplitude*sin(cycle+.672)
	links.put("Keel",root,keel)
	links.bend("Skull",Basis.from_euler(Vector3((-.289+.094*listen+.07*wave)*settle+neck,turn*settle,.146*listen*side*settle)))
	gasp=song
	links.bend("Jaw",Basis(Vector3.RIGHT,-.596*song-.041*wind))
	links.bend("Tail",Basis.from_euler(Vector3(-.097*settle-.227*push+.05*wing+.22*climb,.124*sin(6.76*t)*motion,.071*wave)))
	for i in 2:
		var s:float=-1. if not i else 1.
		var tag:String=Sides[i]
		var trim:=.028*s*sin(a*7.19+.362)*wind
		var beat:=.887*wing+.12*motion+.248*push+.021*wave*settle
		var wrist:=.628*sin(cycle-.107)*amplitude+.131*motion
		var quill:=.511*sin(cycle-.494)*amplitude+.063*motion
		var fold:=.383*amplitude*smoothstep(-.5,.81,cos(cycle))
		links.bend("Arm"+tag,Basis.from_euler(Vector3(-trim,.0,s*beat)))
		links.orient("Elbow"+tag,Basis.from_euler(Vector3(trim+.076*amplitude,-.27*s*fold,s*(beat*.646+wrist*.344))))
		links.orient("Wrist"+tag,Basis.from_euler(Vector3(trim-.347*fold,-.736*s*fold,s*wrist)))
		links.orient("Tip"+tag,Basis.from_euler(Vector3(-.386*fold,-.942*s*fold,s*quill)))
		links.bend("Fork"+tag,Basis.from_euler(Vector3(.026*wave,.204*s*settle+.033*wing,s*.107*motion)))
		var leg:Vector3=links.warp("Keel",links.bind_points["Shin"+tag])
		var grip:Vector3=links.bind_points["Toe"+tag]
		var carry:=Vector3(s*.009,-.017,.017)
		var released:=smoothstep(-.006,.193,age)
		var end:=grip.lerp(carry,released)
		var rotation:=Basis(Quaternion((grip-links.bind_points["Shin"+tag]).normalized(),leg.direction_to(end)))
		links.put("Shin"+tag,leg,rotation)
		links.put("Toe"+tag,end,Basis(Vector3.RIGHT,-1.343*released))
		# Outermost primary at the same vertex in Basis and Nest (tools/art/hirundo).
		var flat:=Vector3(.18502787*s,-.00602579,.04408912)
		var tucked:=Vector3(.00068483*s,-.01427905,.09659784)
		var weight:float=feathers.get_blend_shape_value(nest)
		tip[i]=animal.to_global(links.warp("Tip"+tag,flat.lerp(tucked,weight)))
		tail[i]=animal.to_global(links.warp("Fork"+tag,Vector3(.042*s,-.004,.137)))
