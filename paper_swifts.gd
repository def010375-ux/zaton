extends RefCounted

## Each swallow has a body and two folded wings. The hinge axes pass
## through each of the two scored edges, in the coordinates of the letter.
const NOTE=preload("res://graphics/promise.png")
const STUB=preload("res://graphics/transfer.png")
const PLACES:=[Vector3(-.5901,3.1438,8.2573),Vector3(-.2887,3.1986,8.4833)]
const FORE:=[Vector3(.7634,.1539,.6274),Vector3(.8115,.1372,.568)]
const UP:=[Vector3(-.1189,.9881,-.0977),Vector3(-.1124,.9905,-.0787)]
const ROOTS:=[Vector3(.033,.031,-.0114),Vector3(.033,.031,.0114)]
const SIZES:=[1.058,.602]
const ARC:=[.297,.226]
var birds:=[]
var stowed:=[]
var prepared:=false

func mount(ship,j:int):
	var decor:=ShaderMaterial.new()
	decor.shader=preload("res://shaders/paperfold.gdshader")
	decor.set_shader_parameter("fields",ship.gear.Fields)
	decor.set_shader_parameter("stub",j==1)
	decor.set_shader_parameter("ink",STUB if j==1 else NOTE)
	var parts:Dictionary=ship.gear.library(preload("res://art/origami.glb"),{"paperbird":decor,"penstroke":ship.gear.treatments.pureblack})
	var root:Node3D=ship.pivot(ship,PLACES[j])
	var mount_point:=Basis(FORE[j],UP[j],FORE[j].cross(UP[j])).orthonormalized()
	root.name="Письмо" if j==0 else "Билет"
	root.basis=(mount_point*Basis(Vector3.UP,ARC[j])).scaled(Vector3.ONE*SIZES[j])
	var body=ship.prefab(root,parts.FoldedBird,Vector3.ZERO)
	var wings:=[]
	var axis:=Vector3(-.072,-.005,.0).normalized()
	for i in 2:
		var wing=ship.prefab(root,parts.FoldedNear if i==0 else parts.FoldedFar,ROOTS[i])
		wings.append(wing)
		wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.visible=false
	stowed.append({"base":root.transform,"root":root,"wings":wings,"body":body,"axis":axis,"shade":decor,
		"angle":Vector2(-.363,-.234),"spin":Vector2.ZERO})

# The number of swallows remains undecided until the final choice.
# Prepare both sets of panels before control passes to the player.
func prepare(ship):
	if prepared:return
	for j in 2:mount(ship,j)
	prepared=true

func preview(place:Vector3,warm:bool):
	for j in stowed.size():
		var bird=stowed[j]
		bird.root.visible=warm
		if warm:bird.root.global_position=place+Vector3(-.25+.46*j,1.71,-1.69)
		else:bird.root.transform=bird.base

func install(ship,ticket:bool):
	if not birds.is_empty():return
	prepare(ship)
	for i in (2 if ticket else 1):
		var bird=stowed[i]
		bird.root.transform=bird.base
		bird.root.visible=true
		birds.append(bird)
	var rail:ShaderMaterial=ship.paint.mahogany
	rail.set_shader_parameter("aboard",birds.size())
	for i in birds.size():
		var which:="first_" if i==0 else "second_"
		rail.set_shader_parameter(which+"bird",birds[i].root.position)
		rail.set_shader_parameter(which+"axis",birds[i].root.basis.x.normalized())

func breeze(ship,t:float,dt:float):
	var flow:Vector3=ship.ribbons.previous
	var gust:=smoothstep(5.436,6.038,t)*(1.-smoothstep(6.32,7.127,t))
	# A damp crease resists the wind. The smaller ticket has a shorter
	# lever arm. Each wing springs back at its own rate as the gust drops.
	for j in birds.size():
		var bird=birds[j]
		var z:=t*(1.+j*.216)-j*.543
		var strength:float=clampf((flow.length()-.3)/3.3,.19,1.)
		var pressure:float=flow.dot(bird.base.basis.z.normalized())
		var puff:=.062*sin(z*3.783)+.028*cos(z*12.296+.531)+.017*sin(z*16.966)
		var stress:=strength*puff+.029*pressure
		var lean:=.0043*sin(t*4.391+j+.227)+gust*.0081
		bird.root.basis=bird.base.basis*Basis(Vector3.RIGHT,lean)
		for i in 2:
			var target:float=-.371+stress-.116*gust if i==0 else -.183+stress*.842-.213*gust
			target+=.044*sin(i*1.897+z*2.519)+.018*cos(z*9.137+j+3.*i)
			var stiffness:=159.47+j*116.78+i*35.74
			bird.spin[i]+=((target-bird.angle[i])*stiffness-bird.spin[i]*(6.439+j*1.734))*dt
			bird.angle[i]=clampf(bird.angle[i]+dt*bird.spin[i],-.563,.212)
			bird.wings[i].basis=Basis(bird.axis,bird.angle[i])
