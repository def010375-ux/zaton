extends RefCounted

## Each pair of doors and its fixed panes share a single local environment.
## The maps are static. Only the viewpoint, sheet orientation and broken edge
## change while playing.
const COUNT:=10
const RES:=640
var images:=[]
var panes:=[]
var cars:=0

func compose(pool,places:Dictionary):
	for car in pool.fleet:
		var photo:=cars
		var coach:=photo>=8
		var origin:Vector3=car.to_global(Vector3(.0,2.273,.163) if coach else Vector3(0,1.161,0))
		var map1=load("res://materials/angle%02d.webp"%photo)
		images.append(map1)
		for key in places[car]:
			var pane=places[car][key]
			var kind:=1
			if coach:
				kind=5 if key.begins_with("Screen") else 4
			elif key=="FrontPane":kind=2
			elif key=="RearPane":kind=3
			pane.mat.set_shader_parameter("vehicle",kind)
			pane.mat.set_shader_parameter("vantage",origin)
			pane.mat.set_shader_parameter("skyline",map1)
			panes.append(pane)
		cars+=1

func install(w):
	if OS.has_feature("editor") and "--survey-only" in OS.get_cmdline_user_args():return
	compose(w.wrecks,w.wrecks.panes)
	compose(w.transit,w.transit.glass)
