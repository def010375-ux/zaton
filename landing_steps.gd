extends RefCounted
## Sliding gangway of ferry 087. Coordinates are in the frame attached to
## the gunwale. The centre of the bottom shoe follows the timber deck.
const Model=preload("res://art/landing_steps.glb")
const BASE:=Vector3(-2.817,1.142,-5.104)
const SPAN:=.864
const PARK:=-.957
const RUNOUT:=.097
const SHOE:=Vector3(.0,-.084,.047)
const OFFSET:=.041
const SLIDE:=25.191
const LOWER:=26.304
const LAND:=27.628
var boat
var root:Node3D
var carriage:Node3D
var side:Node3D
var return_link:Node3D
var feet:Node3D
var treads:Array[Node3D]=[]
var contacts:={}
var parts:Dictionary
var deployed:=false
var running:=false
var slope:=.0
var slide:=PARK
var floor_y:=7.72
var foot:=Vector3.ZERO
var rattle:AudioStreamPlayer3D

func attach(body:Node3D,part:Mesh,at:=Vector3.ZERO)->Node3D:
	var mesh:MeshInstance3D=boat.prefab(body,part,at)
	var shape:CollisionShape3D=boat.bullet_mesh(body,part,at)
	contacts[shape]=mesh
	return mesh

func install(ferry):
	boat=ferry
	for group in [
		["stepedge","c85918",.379,.512,.614],
		["stepmark","d5ca95",.477,.28,.698],
		["safetygrate","48483e",.342,.693,.391],
		["safetyiron","565850",.364,.751,.512]]:
		boat.paint[group[0]]=boat.gear.finish(group[0],group[1],group[2],group[3],group[4],.521,.478,
			boat.gear.Bluing,{"grain":.861,"break_up":.72,"luma":.074,"edge_metal":Color("bfaa88")})
	parts=boat.gear.library(Model,boat.paint)
	root=boat.pivot(boat,BASE,Vector3(.0,-PI*.5,.0))
	root.name="Сходни"
	attach(root,parts.StairFrame)
	carriage=boat.pivot(root,Vector3(.0,.0,PARK))
	carriage.name="Выдвижная рама"
	attach(carriage,parts.StairHead)
	side=attach(carriage,parts.StairSide)
	return_link=attach(carriage,parts.StairReturn,-Vector3.UP*OFFSET)
	for i in 4:
		var step:=attach(carriage,parts.StairTread,Vector3.BACK*(i*SPAN/3.))
		treads.append(step)
	feet=attach(treads[3],parts.StairShoe)
	sync()

func sync():
	# Collision is a sibling of the visual model in the common StaticBody.
	for shape in contacts:
		var mesh:Node3D=contacts[shape]
		shape.global_transform=mesh.global_transform

func take_soundings():
	var space:PhysicsDirectSpaceState3D=root.get_world_3d().direct_space_state
	var height:=.0
	var count:=0
	for s in [-.347,.347]:
		var place:=root.to_global(Vector3(s,.0,RUNOUT+.764+SHOE.z))
		var ray:=PhysicsRayQueryParameters3D.create(place,place-Vector3.UP*.733,16)
		ray.exclude=[boat.details.get_rid()]
		var touch:=space.intersect_ray(ray)
		if touch and touch.collider==boat.w.pontoon.details:
			height+=touch.position.y
			count+=1
	if count:floor_y=height/count

func contact_angle()->float:
	# Solve for the last axle height in world space, including trim, roll
	# and the thickness of the two rubber cushions.
	var q:=root.to_global(Vector3.BACK*RUNOUT+SHOE)
	var v:=Vector2(root.global_basis.y.y,root.global_basis.z.y)
	var dip:=(q.y-floor_y)/(SPAN*v.length())
	return v.angle()+asin(clampf(dip,.193,.741))

func move(t:float):
	if t<SLIDE:return
	if not running:
		running=true
		take_soundings()
		rattle=boat.w.game.sfx.at("ladder",feet.global_position,-7.703,1.,7.14)
	var theta:=contact_angle()
	var fraction:=smoothstep(LOWER,LAND,t)
	var raised:=smoothstep(SLIDE,LOWER+.147,t)
	slope=theta*fraction
	# Keep the shoe inside the deck stop even at the outermost crest.
	var first:=lerpf(PARK,-.074,raised)
	var end:=RUNOUT+SPAN*cos(theta)
	slide=lerpf(first+SPAN,end,fraction)-SPAN*cos(slope)
	carriage.position.z=slide
	var tibia:=Basis(Vector3.RIGHT,slope)
	side.basis=tibia
	return_link.basis=tibia
	for i in 4:treads[i].position=tibia.z*(SPAN*i/3.)
	foot=feet.to_global(SHOE)
	sync()
	if t>=LAND and not deployed:
		deployed=true
		boat.w.game.sfx.at("boardtouch",foot,-8.92,.971,7.253)
	if is_instance_valid(rattle):rattle.global_position=feet.global_position

func first_step()->Vector3:
	return feet.to_global(Vector3(.0,.053,.0))
