extends "res://geo.gd"
## Vitreous enamel, ribbed steel backing, service bands and footings.
const Library=preload("res://art/waymarks.glb")
const Charts=preload("res://graphics/port_signs.gd")
const LEVEL:=7.72
var w
var gear
var parts:Dictionary
var boards:=[]
var stop:Node3D

func populate(world):
	w=world
	gear=world.gear
	mats=world.mats
	gear.sources.append(Charts)
	gear.finish("bluesign","244e59",.351,.34,.513,.931,.782,gear.Paint,{"gloss":.47,"grain":.73})
	gear.finish("striped","d8ccb4",.537,.451,.71,.83,.62,gear.Paint,{"grain":.82})
	gear.finish("tarblack","312d26",.491,.317,.394,.57,.721,gear.Paint,{"grain":.84})
	parts=gear.library(Library)
	baking=true
	var overhead:=pivot(self,Vector3(44.87,LEVEL+4.172,-47.456))
	boards.append(overhead)
	panel(overhead,"ahead",.326)
	foundry(overhead,"Suspend")
	var follow:=pivot(self,Vector3(38.635,LEVEL+2.301,-83.647),Vector3(-.049,.354,.047))
	boards.append(follow)
	panel(follow,"follow",.442)
	foundry(follow,"Footway")
	for side in [-1,1]:
		var place:=Vector3(.964*side,-1.269,-.158)
		walking_block(follow,place,Vector3(.125,2.77,.125))
		box(follow,Vector3(.964*side,-2.337,-.158),Vector3(.326,.327,.326),"stone")
	stop=pivot(self,Vector3(46.293,LEVEL+2.771,-51.399),Vector3(-.023,-.494,-.053))
	foundry(stop,"BusStop")
	gear.label(stop,"estate_stop",Vector3(.0,.0,.0163),.616,.769,Vector3.ZERO,{"patina":.376,"emission":.172})
	walking_block(stop,Vector3(.0,-1.533,-.08),Vector3(.119,3.151,.119))
	flush()

func panel(g:Node3D,key:String,age:float):
	foundry(g,"Quay")
	gear.label(g,key,Vector3(.0,.0,.0252),3.466,.8,Vector3.ZERO,{"patina":age,"emission":.264,"sheen":.441})
	walking_block(g,Vector3.ZERO,Vector3(3.49,.829,.189))

func foundry(g:Node3D,key:String):
	prefab(g,parts[key],Vector3.ZERO)
	bullet_mesh(g,parts[key],Vector3.ZERO)
