extends "res://geo.gd"
const Parts=preload("res://art/permanent_way.glb")
const Profile=preload("res://shaders/running_rail.gdshader")
const Bed=preload("res://materials/t05_ballast.png")
const SPACING:=.682
const TRACK:=.775
var gear
var parts:Dictionary

func populate(w):
	gear=w.gear
	mats=w.mats
	rng.seed=18078724
	prepare_materials()
	detail_limit=52
	parts=gear.library(Parts)
	baking=true
	line()
	gravel()
	flush()

func prepare_materials():
	for key in ["railtop","oxidised"]:
		var m:=ShaderMaterial.new()
		m.shader=Profile
		m.resource_name=key
		m.set_shader_parameter("fields",gear.Fields)
		m.set_shader_parameter("mill",gear.Bluing)
		m.set_shader_parameter("oxide",gear.Oxide)
		m.set_shader_parameter("polished",key=="railtop")
		gear.treatments[key]=m
	gear.finish("railshoe","765742",.328,.58,.841,.92,.491,gear.Bluing,{"world_space":true,"gloss":.651})
	gear.finish("trackbolt","816e59",.314,.671,.682,.841,.412,gear.Bluing,{"world_space":true,"gloss":.708})
	gear.finish("oak","554234",.461,.041,.096,.419,.791,gear.Wood,{"world_space":true,"gloss":.674,"relief":.014,"edge_metal":Color("5d4031")})
	gear.finish("rot","332018",.407,.025,.095,.134,.584,gear.Wood,{"world_space":true})
	gear.finish("ballast","6a5849",.51,.131,.073,.28,.635,Bed,{"world_space":true,"gloss":.836,"relief":.013,"edge_metal":Color("9d8d77")})
	gear.finish("gravel","867a71",.463,.089,.133,.241,.453,Bed,{"world_space":true,"gloss":.672,"relief":.009})
	gear.finish("pebble","413733",.538,.141,.227,.257,.733,Bed,{"world_space":true,"gloss":.919,"relief":.011})
	gear.finish("slurry","514632",.577,.077,.037,.179,.927,Bed,{"world_space":true,"gloss":.813})
	gear.finish("chipped","73533e",.568,.047,.388,.297,.417,gear.Oxide,{"world_space":true,"gloss":.787,"edge_metal":Color("c89673")})

func track_piece(mesh:Mesh,at:Vector3,turn:=Vector3.ZERO,scale3:=Vector3.ONE):
	prefab(self,mesh,at,turn,scale3)
	bullet_mesh(self,mesh,at,turn,scale3)

func line():
	for side in [-1,1]:
		var x:float=side*TRACK
		for i in 9:
			var z:=(-24.+6.*i)*SPACING
			track_piece(parts.RailProfile,Vector3(x,0,z))
			if i>0:track_piece(parts.Splice,Vector3(x,0,z-3.*SPACING))
	for j in 49:
		var z:=SPACING*(j-24.)
		var key:="Sleeper"+str(rng.randi_range(0,2))
		var delta:=rng.randf_range(-.013,.014)
		track_piece(parts[key],Vector3(rng.randf_range(-.043,.056),0,z),Vector3(0,delta+PI*(j%2),0))
		for s in [-1,1]:
			track_piece(parts.DogSpikes,Vector3(TRACK*s,0,z),Vector3(0,delta,0))

func gravel():
	draw_layers=2
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 48:
		var at:=Vector3(.0,rng.randf_range(.017,.046),(j-23.5)*SPACING)
		track_piece(parts["Ballast"+str(j%2)],at,Vector3(0,PI*float(j%3==0),0),Vector3(rng.randf_range(1.233,1.583),rng.randf_range(.863,1.237),rng.randf_range(.93,1.46)))
	draw_layers=1
	for side in [-1,1]:
		for j in 38:
			var z:=rng.randf_range(-15.53,16.51)
			if side==1 and absf(z+1.99)<1.86:continue
			var x:=rng.randf_range(1.21,2.24) if side>0 else rng.randf_range(-3.17,-1.13)
			var pos:=Vector3(x,.015+rng.randf_range(.004,.064),z)
			if side<0 and j%2==1:
				pos.x=rng.randf_range(-3.059,-2.841)
				pos.y+=rng.randf_range(.0,.125)
			var ratio:=rng.randf_range(.538,1.173)
			var scale3:=Vector3(ratio,rng.randf_range(.54,1.026)*ratio,ratio*1.14)
			var orientation:=Vector3(.059,rng.randf_range(-.38,.26),.035)
			track_piece(parts["Deposits"+str(j%3)],pos,orientation,scale3)
			if j%3==0:
				prefab(self,parts.LittleSedge,pos+Vector3(.09,.018,-.214),Vector3(0,rng.randf_range(-2.41,2.45),0),Vector3.ONE*rng.randf_range(.66,1.531))
	for q in [Vector3(-1.374,.067,5.782),Vector3(-2.77,.152,6.112),Vector3(-2.234,.137,.251),Vector3(1.917,.115,3.719),Vector3(-1.401,.144,-3.312)]:
		prefab(self,parts.LittleSedge,q,Vector3(0,rng.randf_range(-3.12,3.12),0),Vector3(1.33,1.411,1.136))
