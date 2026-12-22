extends "res://geo.gd"
## Twin steam and return lines serving the boiler house. The overhead pipe
## is bolted to the two saddle bearings. The low elbow turns behind the signs.
const Parts=preload("res://art/pipeline.glb")
const Concrete=preload("res://shaders/stanchion.gdshader")
const Canvas=preload("res://shaders/lagging.gdshader")
const Jute=preload("res://materials/t21_heatcloth.png")
const Grime=preload("res://materials/patina.png")
const LEVEL:=7.72
const SPAN:=17.462
const PIERS:=[40.913,50.093]
var w
var gear
var parts:Dictionary
var structures:=[]
var ladders:=[]
var clutter:=true

func populate(world):
	w=world
	gear=w.gear
	name="Теплотрасса"
	mats=world.mats
	rng.seed=180833
	materials()
	parts=gear.library(Parts)
	parts.merge(gear.library(preload("res://art/heat_outline.glb")))
	cell_span=Vector3(12.,17.,12.)
	baking=true
	clutter=not OS.get_cmdline_user_args().has("--no-lagging")
	for j in 3:
		var z:float=-48.-(SPAN if j==1 else 0.)
		var g:=pivot(self,Vector3(.0,LEVEL,z))
		structures.append(g)
		draw_layers=8
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		prefab(g,parts["Outline"+str(j)],Vector3.ZERO)
		draw_layers=2
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prefab(g,parts["Main"+str(j)],Vector3.ZERO)
		bullet_mesh(g,parts["Main"+str(j)],Vector3.ZERO)
		if clutter:
			prefab(g,parts["Insulation"+str(j)],Vector3.ZERO)
		draw_layers=1
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if j==2:
			stays(g)
			continue
		for x in PIERS:
			pier(g,x,j)
		if clutter:spoil(g,j)
	flush()
	for inst in get_children():
		if inst is MultiMeshInstance3D:inst.extra_cull_margin=.273

func materials():
	var finish:=ShaderMaterial.new()
	finish.shader=Concrete
	var data={"cement":w.surfaces.BASE[0],"fields":gear.Fields,"moss_map":w.surfaces.Moss,"grime":Grime}
	for k in data:finish.set_shader_parameter(k,data[k])
	gear.treatments["clinker"]=finish
	var props={"sacking":Jute,"decay":Grime,"moss":w.surfaces.Moss,"sway_distance":.166}
	gear.treatments["wrapping"]=w.trees.make("wrapping",Canvas,props)
	props["loose"]=true
	gear.treatments["jute"]=w.trees.make("jute",Canvas,props)
	gear.finish("hotmain","9c745a",.612,.378,.783,.862,1.336,gear.Paint,{"world_space":true,"gloss":.233,"break_up":.834,"grain":.807,"lit":.0098})
	gear.finish("zincstrap","9f937c",.415,.57,.667,.681,.483,gear.Paint,{"world_space":true,"gloss":.413,"break_up":.697})
	gear.finish("oxide","82543d",.59,.38,.741,.681,.721,gear.Paint,{"world_space":true,"grain":.819})

func pier(parent:Node3D,x:float,k:int):
	var at:=Vector3(x,.0,.0)
	var stand:Mesh=parts["Thermal"+str(k)]
	prefab(parent,stand,at)
	bullet_mesh(parent,stand,at)
	walking_block(parent,at+Vector3.UP*2.174,Vector3(.513,4.428,1.247))
	walking_block(parent,at+Vector3.UP*.163,Vector3(.772,.451,1.489))
	if k==0 or x<45.:
		var place:=at+Vector3(.0,2.139,.674)
		box(parent,place,Vector3(.412,.173,.018),"iron")
		gear.label(parent,"heatmark",place+Vector3.BACK*.011,.396,.156,Vector3.ZERO,{"patina":.683,"emission":.039})

func stays(g:Node3D):
	for z in [-3.385,-13.477]:
		var at:=Vector3(54.864,.0,z)
		prefab(g,parts.EastStay,at)
		bullet_mesh(g,parts.EastStay,at)
		walking_block(g,at+Vector3.UP*.977,Vector3(1.034,2.137,.217))
		for s in [-1,1]:
			walking_block(g,at+Vector3(.399*s,.0,.0),Vector3(.383,.406,.487))

func spoil(g:Node3D,j:int):
	draw_layers=2
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [40.798,41.542,42.483,47.253,49.781,50.097]:
		if j==1 and x>42. and x<47.4:continue
		if x>49. and j==0 and rng.randf()>.731:continue
		var b:int=rng.randi_range(0,2)
		var pos:=Vector3(x,5.483,.584 if j==0 else .015)
		var turn:=Vector3(.0,rng.randf_range(-.216,.127),rng.randf_range(-.173,.094))
		prefab(g,w.trees.samples["Climber"+str(b)],pos,turn,Vector3(.75,rng.randf_range(.436,.864),.882))
	for i in 46:
		var x:=rng.randf_range(40.361,50.62)
		if absf(x-43.91)<.84 or absf(x-48.73)<.73:continue
		var p:=Vector3(x,rng.randf_range(5.447,5.543),(.36 if j==0 else -.36)+rng.randf_range(-.166,.164))
		var key:String=["Dock0","Thistle0","Thistle1"][i%3]
		var size:=rng.randf_range(.163,.481)
		prefab(g,w.sward.briar.parts[key],p,Vector3(.0,rng.randf()*TAU,rng.randf_range(-.396,.386)),Vector3.ONE*size)
