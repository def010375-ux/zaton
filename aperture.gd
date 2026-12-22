extends "res://geo.gd"
## Beyond the break is the clock tower of the harbour.
const Ruin=preload("res://art/breach.glb")
const Wild=preload("res://shaders/wild.gdshader")
const Dawn=preload("res://shaders/morning.gdshader")
const Moss=preload("res://materials/t12_moss.png")
const Concrete=preload("res://materials/t01_cement.png")
var gear
var world

func plants(key:String,leaf:String,heart:String,wind:float,energy:float):
	var mat:=ShaderMaterial.new()
	mat.shader=Wild
	var props:={"fields":gear.Fields,"foliage":Color(leaf),"vein":Color(heart),"sway":wind,"lit":energy}
	for k in props:
		mat.set_shader_parameter(k,props[k])
	gear.treatments[key]=mat
	mats[key]=mat

func palette_for_break():
	gear.treatments["arch_mortar"]=mats.stone
	gear.finish("chalk","cac3a9",.71,.017,.24,.135,2.799,Concrete,{"luma":.329,"relief":.047,"gloss":.31,"world_space":true,"lit":.009})
	gear.finish("grout","685d4b",.73,.02,.305,.073,1.187,Concrete,{"luma":.353,"relief":.031,"world_space":true})
	gear.finish("granite","908674",.68,.014,.249,.144,1.623,Concrete,{"luma":.352,"relief":.035,"world_space":true})
	gear.finish("rebar","713b1c",.551,.423,.617,.342,.965,gear.Bluing,{"world_space":true,"gloss":.43})
	gear.finish("silt","493827",.84,.01,.129,.06,.972,gear.Wood,{"world_space":true,"luma":.063,"relief":.02})
	gear.finish("lichen","4a552b",.677,.02,.0,.014,.853,Moss,{"world_space":true,"luma":.065,"relief":.019,"grain":.943,"lit":.048})
	gear.finish("runner","625338",.58,.01,.053,.08,.57,gear.Wood,{"world_space":true,"luma":.066,"relief":.003})
	plants("ivy","516034","b3ae46",.039,.425)
	plants("new_ivy","819145","cdcd5a",.048,.578)
	plants("reed","73863d","9c9b3c",.034,.473)
	plants("dryreed","9b8143","d8b456",.027,.387)

func populate(context):
	world=context
	gear=world.gear
	name="Пролом"
	mats=world.mats
	rng.seed=515865
	palette_for_break()
	gear.install(Ruin,self)
	var sky:=ShaderMaterial.new()
	sky.shader=Dawn
	sky.set_shader_parameter("fields",gear.Fields)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dome:MeshInstance3D=oval(self,Vector3(0,0,-1),Vector3.ONE*105.,sky,Vector3.ZERO,28)
	dome.ignore_occlusion_culling=true
	baking=true
	basic("portland","acc3bd",.84,.0,.723)
	basic("townshade","638489",.83,.0,.386)
	basic("farwindows","436875",.91,.0,.426)
	basic("pinnacle","779393",.84,.0,.64)
	basic("townedge","dfddc3",.91,.0,.84)
	basic("flagred","c5623b",.82,.0,.85)
	clock_tower(Vector3(4.113,17.147,-36.744))
	for j in 17:
		var p:=Vector3(-36.84+4.613*j,17.+rng.randf_range(-4.113,3.83),rng.randf_range(-46.,-40.08))
		apartment(p,rng.randf_range(3.411,7.194))
	flush()
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var key:=spot(self,Vector3(4.09,12.673,-4.538),Vector3(-.2,6.17,-2.474),"d5e7db",6.843,10.447,47.6,false)
	key.light_volumetric_fog_energy=.018
	key.light_specular=.36
	var rim:=point(self,Vector3(1.386,7.693,-2.97),"9ae8ff",6.255,5.117)
	rim.light_volumetric_fog_energy=.562
	rim.light_size=.253

func apartment(p:Vector3,w:float):
	var a:=pivot(self,p,Vector3(0,rng.randf_range(-.29,.21),0))
	box(a,Vector3(0,-6,0),Vector3(w,12,4.117),"townshade")
	box(a,Vector3(.0,.0,0),Vector3(w+.216,.218,4.421),"portland")
	box(a,Vector3(.61,.625,-.66),Vector3(w*.341,1.217,1.13),"pinnacle")
	for i in 5:
		for j in int(w/.96):
			box(a,Vector3(j*1.013-w*.46,-1.082-1.947*i,2.067),Vector3(.493,1.215,.065),"farwindows")
	if rng.randf()<.466:
		var p1:=Vector3(.73,.941,-.17)
		rod(a,p1,p1+Vector3.UP*2.293,.043,"pinnacle")
		for t in [1.43,1.74,2.03]:
			rod(a,p1+Vector3(-.517,t,0),p1+Vector3(.619,t,0),.043,"pinnacle")

func clock_tower(p:Vector3):
	var a:=pivot(self,p,Vector3(.0,-.256,.0))
	box(a,Vector3(0,-3.3,-1.73),Vector3(16.,6.6,4.6),"portland")
	for k in [-.764,-.617,.0,.227]:
		box(a,Vector3(0,k,.161),Vector3(16.33,.132,1.54),"townedge")
	for i in range(-9,10):
		var x:=float(i)*.863
		box(a,Vector3(x,-1.964,.547),Vector3(.481,1.847,.127),"farwindows")
		box(a,Vector3(x-.26,-1.94,.671),Vector3(.081,2.32,.132),"townedge")
	box(a,Vector3(.0,.586,-1.46),Vector3(8.669,.78,3.714),"townshade")
	for x in [-3.23,3.23]:
		box(a,Vector3(x,1.461,-1.38),Vector3(1.087,1.107,1.227),"portland")
		rod(a,Vector3(x,2.,-1.38),Vector3(x,2.68,-1.38),.745,"townshade",5,.035)
		rod(a,Vector3(x,2.577,-1.38),Vector3(x,3.707,-1.38),.036,"townshade",7)
	box(a,Vector3(.0,2.01,-1.33),Vector3(2.454,3.176,2.4),"portland")
	for k in [1.323,1.458,3.324,3.539]:
		box(a,Vector3(0,k,-1.31),Vector3(2.79,.112,2.756),"townedge")
	for i in [-1,1]:
		for j in [-1,1]:
			var q:=Vector3(i*1.109,1.447,-1.29+j*1.15)
			rod(a,q,q+Vector3.UP*1.97,.153,"townedge",12)
			rod(a,q+Vector3.UP*2.02,q+Vector3.UP*2.691,.089,"pinnacle",9)
	var centre:=Vector3(0,2.427,.016)
	rod(a,centre,centre+Vector3.BACK*.063,.667,"farwindows",32)
	ring(a,centre+Vector3.BACK*.071,Vector3.BACK,.691,.068,"townedge",32,7)
	for theta in [.076,2.217]:rod(a,centre+Vector3.BACK*.091,centre+Vector3(sin(theta)*.491,cos(theta)*.491,.091),.051,"portland",7)
	rod(a,Vector3(.0,3.544,-1.29),Vector3(.0,4.873,-1.29),1.826,"pinnacle",4,.373)
	rod(a,Vector3(.0,4.835,-1.29),Vector3(.0,7.114,-1.29),.347,"townshade",8,.017)
	rod(a,Vector3(.0,6.89,-1.29),Vector3(.0,7.731,-1.29),.031,"farwindows",8)
	for h in [4.813,5.136,5.321,6.816]:
		rod(a,Vector3(.0,h,-1.29),Vector3(.0,h+.131,-1.29),.351 if h<6. else .114,"townedge",9)
