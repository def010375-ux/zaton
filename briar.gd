extends "res://geo.gd"
## The taller, irregular stems which survive between the mown verge, the
## abutments of the steam main and wet foundations. Beds can be walked through.
const Plants=preload("res://art/briar.glb")
const Stem=preload("res://shaders/herbs.gdshader")
const Patina=preload("res://materials/patina.png")
const SHRUBS=[
	[40.273,-34.413,.949],[45.936,-34.381,1.14],[50.673,-37.32,1.31],
	[47.74,-41.43,1.037],[48.08,-42.192,.791],[52.15,-43.174,1.17],
	[39.071,-42.084,.811],[39.563,-47.18,.896],[39.031,-48.08,.67],
	[40.01,-54.534,.785],[38.856,-57.021,.98],[39.51,-62.427,.781],
	[39.525,-65.672,.913],[39.825,-66.941,.712],[40.88,-71.27,1.328],
	[48.829,-72.19,1.244],[53.937,-71.083,1.31],[52.371,-56.864,.812],
	[59.11,-68.307,1.176],[57.38,-66.472,.935],[58.97,-53.364,1.27],
	[55.58,-49.417,.891],[51.889,-52.913,1.024],
	[38.68,-74.172,.846],[32.08,-75.117,.793],[28.24,-76.213,1.712],
	[26.424,-78.724,.97],[20.038,-81.822,.681],[19.17,-83.428,1.17],
	[26.173,-84.339,1.127],[25.891,-85.36,.713],[23.528,-88.624,.673],
	[21.343,-92.79,.891],[24.886,-95.721,1.035],[19.326,-103.43,1.17],
	[25.418,-104.795,1.209],[23.37,-104.646,.779],[25.972,-112.43,.836],
	[25.24,-116.194,1.37],[22.08,-119.011,1.149],[35.682,-118.611,1.276],
	[36.36,-116.926,.711],[40.201,-109.541,1.216],[36.06,-102.626,1.12],
	[36.983,-102.12,.91],[35.406,-98.838,.823],[36.867,-92.528,.968],
	[40.693,-90.222,.798],[40.713,-85.723,.653],[37.326,-83.832,.73],
	[34.739,-86.478,.881],[38.378,-88.256,1.307],[47.537,-97.474,.892],
	[46.392,-103.636,1.533],[43.018,-110.364,.921]]
const SEEDS=[
	[40.79,-41.97],[40.42,-44.12],[41.153,-47.907],[41.24,-54.106],
	[41.43,-59.262],[41.34,-63.23],[46.302,-54.383],[46.378,-63.716],
	[47.164,-45.772],[52.634,-51.334],[50.962,-62.463],[53.34,-69.584],
	[44.747,-36.533],[46.926,-40.64],[48.928,-44.105],[48.875,-72.724],
	[40.48,-74.797],[39.761,-75.532],[42.15,-72.25],[45.106,-82.086],
	[33.538,-77.26],[37.284,-83.078],[32.81,-86.012],[26.844,-85.706],
	[25.394,-96.324],[26.624,-105.091],[27.637,-112.311],[27.08,-117.832],
	[33.991,-111.122],[34.174,-103.36],[34.303,-98.437],[35.435,-93.789],
	[35.083,-90.394],[39.131,-86.935],[41.142,-91.331],[24.438,-81.268],
	[21.841,-76.434],[23.255,-79.523],[21.965,-84.471],[18.807,-94.331]]
var w
var growth:ShaderMaterial
var parts:Dictionary
var count:=0

func populate(world):
	w=world
	name="Шиповник и сухоцвет"
	mats=w.mats
	rng.seed=45191
	growth=w.trees.make("herbs",Stem,{"patina":Patina,"sunlight":w.sun.global_basis.z,"sway_distance":.361})
	parts=w.gear.library(Plants,{"herbs":growth})
	baking=true
	cell_span=Vector3(12.,18.,12.)
	draw_layers=2
	max_range=49.
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rose in SHRUBS:
		var at:=Vector3(rose[0],.0,rose[1])
		grow(at,"Hip",rose[2])
		bed(at,rng.randi_range(1,4),rng.randf_range(.62,1.09))
	for mark in SEEDS:
		var centre:=Vector3(mark[0],.0,mark[1])
		bed(centre,rng.randi_range(4,9),rng.randf_range(.693,1.13))
	for i in 493:
		var p:=Vector3(rng.randf_range(17.91,60.698),.0,rng.randf_range(-120.32,-31.423))
		if w.sward.bristles(p)<.29:continue
		bed(p,rng.randi_range(1,4),rng.randf_range(.626,1.129))
	flush()

func bed(centre:Vector3,n:int,vigour:float):
	var key:String=["Dock","Thistle","Umbel","Dock","Thistle"][rng.randi()%5]
	for i in n:
		var offset:=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())
		var p:=centre+Vector3(offset.x*.817,.0,offset.y*1.081)
		if w.sward.bristles(p)<.149:continue
		if rng.randf()<.341:
			key=["Dock","Thistle","Umbel"][rng.randi()%3]
		grow(p,key,vigour*rng.randf_range(.631,1.321))

func grow(at:Vector3,kind:String,vigour:float):
	at.y=w.street.grade(at)-.011
	var rot:=Vector3(rng.randf_range(-.136,.132),rng.randf()*TAU,rng.randf_range(-.22,.19))
	var model:Mesh=parts[kind+str(rng.randi()%2)]
	var form:=Vector3(rng.randf_range(.792,1.108),1.,rng.randf_range(.944,1.161))
	prefab(self,model,at,rot,form*vigour)
	count+=1
