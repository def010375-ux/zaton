extends "res://geo.gd"
## Street lighting belongs to the emergency circuit. The contact wires of
## route seven have gone slack where a pair of span cables snapped.
const Fixtures=preload("res://art/boulevard.glb")
const Plates=preload("res://graphics/supply_labels.gd")
const Luminaire=preload("res://lantern.gd")
const LEVEL:=7.72
const POST_XZ:=[Vector2(41.29,-45.14),Vector2(41.29,-59.96),Vector2(41.29,-67.676),
	Vector2(25.55,-78.814),Vector2(25.55,-90.881),Vector2(25.55,-103.816),Vector2(25.55,-114.511)]
const ROTATION:=[Vector3(-.007,-.021,-.017),Vector3(-.012,.133,-.061),Vector3(.026,-.036,.013),
	Vector3(.011,.081,-.037),Vector3(-.038,-.131,-.073),Vector3(.004,.045,.009),Vector3(.028,-.078,-.027)]
const BEYOND:=Vector3(40.247,6.03,-74.52)
var w
var gear
var parts:Dictionary
var diffuser:ConcavePolygonShape3D
var street:Node3D
var posts:Array[Node3D]=[]
var lamps:=[]
var drops:=[]
var contacts:=0
var hangers:=[]

func populate(world):
	w=world
	gear=world.gear
	mats=world.mats
	name="Городские сети"
	rng.seed=173245
	gear.sources.append(Plates)
	gear.treatments.pedestal=gear.treatments.clinker
	gear.treatments.porcelain=gear.treatments.insulator
	gear.finish("petrol","48635d",.445,.356,.744,.855,.673,gear.Paint,{"gloss":.479,"break_up":.7})
	gear.finish("sodium","ffac45",.155,.054,.014,.149,.456,gear.Paint,{"grain":.218,"lit":7.41})
	basic("filament","2f2a22",.566,.527)
	basic("contact","695143",.437,.622)
	parts=gear.library(Fixtures)
	diffuser=parts.Diffuser.create_trimesh_shape()
	diffuser.backface_collision=true
	street=pivot(self,Vector3.UP*LEVEL)
	cell_span=Vector3(25,18,24)
	baking=true
	for i in POST_XZ.size():plant(i)
	feeders()
	overhead()
	flush()
	loose_end(hangers[0],2.443,.836)
	loose_end(hangers[1],1.389,-.231)
	loose_end(hangers[2],2.61,-.614)

func plant(i:int):
	var at:=Vector3(POST_XZ[i].x,.0,POST_XZ[i].y)
	at.y=w.street.grade(at)-LEVEL
	var post:=pivot(street,at,ROTATION[i])
	posts.append(post)
	prefab(post,parts.Pole,Vector3.ZERO)
	bullet_mesh(post,parts.Pole,Vector3.ZERO)
	walking_block(post,Vector3(0,2.96,0),Vector3(.317,6.481,.317))
	walking_block(post,Vector3(.0,1.291,.221),Vector3(.339,.53,.291))
	draw_layers=2
	max_range=21.4
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prefab(post,parts.CutOut,Vector3.ZERO)
	bullet_mesh(post,parts.CutOut,Vector3.ZERO)
	gear.label(post,"hazard",Vector3(.0,1.32,.37),.186,.177,Vector3.ZERO,{"patina":.503}).visibility_range_end=21.4
	gear.label(post,"lamp"+str(i),Vector3(.0,1.902,.156),.216,.123,Vector3.ZERO,{"patina":.348}).visibility_range_end=21.4
	draw_layers=1
	max_range=.0
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var pt:=Vector3(2.534,6.321,.0)
	var orient:=Vector3(.116 if i==3 else .011,.034,-.04 if i!=4 else -.338)
	prefab(post,parts.Reflector,pt,orient)
	bullet_mesh(post,parts.Reflector,pt,orient)
	var lamp:=Luminaire.new()
	lamp.position=pt
	lamp.rotation=orient
	post.add_child(lamp)
	lamp.install(w,parts.Diffuser,diffuser,i,i in [0,1,5])
	lamps.append(lamp)
	if i==4:
		lamp.bowl.hide()
		lamp.collision_layer=0
		lamp.shattered=true

func here(i:int,p:Vector3)->Vector3:
	return posts[i].transform*p

func guy(a:Vector3,b:Vector3,sag:float,radius:=.015,key:="filament",n:=14):
	cable(street,a,b,sag,radius,key,n)

func curve(a:Vector3,b:Vector3,sag:float,t:float)->Vector3:
	return a.lerp(b,t)-Vector3.UP*(sag*4.*t*(1.-t))

func eye(p:Vector3,angle:float)->Vector3:
	prefab(street,parts.Eye,p,Vector3(.0,angle,.0))
	return p+Vector3.BACK.rotated(Vector3.UP,angle)*.129

func feeders():
	# Two stacked porcelain crossarms. The lower lines are missing by the bend.
	for sign1 in [-1,1]:
		var y:float=6.044 if sign1==-1 else 5.338
		var tap:=Vector3(.0,y,.234*sign1)
		var prev:=eye(Vector3(41.51+tap.z,y+.63,-29.994),PI)
		for j in posts.size():
			var top:=here(j,tap)
			if j==3:
				var tie:=eye(BEYOND-Vector3.UP*(.61 if sign1==1 else .0),PI*.5)
				guy(prev,tie,.243)
				prev=tie
			if sign1<0 or j not in [1,2,4]:
				guy(prev,top,.226 if j<3 else rng.randf_range(.476,1.063),.019 if sign1<0 else .015)
			prev=top
		guy(prev,eye(Vector3(23.312+tap.z,y+.173,-119.794),.0),.576)
	# Support arm anchored to the corner panel on the approach to the quay.
	beam(street,Vector3(39.293,6.142,-73.448),BEYOND,.061,.084,"iron")
	beam(street,Vector3(39.34,5.382,-73.46),BEYOND,.051,.056,"steel")

func crossing(index:int,track:float,east:float,land_y:=5.986,drift:=.0)->Array:
	var a:=here(index,Vector3(.168,5.651,.0))
	var b:=eye(Vector3(east,land_y,POST_XZ[index].y+drift),-PI*.5)
	var sag:=.213 if index<3 else .341
	guy(a,b,sag,.017,"filament",26)
	for edge in [.096,.914]:
		var anchor:=curve(a,b,sag,edge)
		var towards:=curve(a,b,sag,edge+.014)
		prefab(street,parts.Strain,anchor,axial(anchor,towards).get_euler())
	var pair:=[]
	for sign1 in [-1.,1.]:
		var t:float=(track+sign1*.323-a.x)/(b.x-a.x)
		var q:=curve(a,b,sag,t)
		var angle:float=.168 if index==4 else .0
		prefab(street,parts.Hanger,q,Vector3(0,angle,0))
		pair.append(q-Vector3.UP*.304)
	return pair

func underslung(z:float,x:float)->Array:
	var pair:=[]
	for sign1 in [-1,1]:
		var p:=Vector3(x+sign1*.323,4.697,z)
		prefab(street,parts.Harness,p)
		pair.append(p-Vector3.UP*.26)
	return pair

func overhead():
	var span:=[]
	var dead:=[]
	for p in [47.548,48.194]:
		dead.append(eye(Vector3(p,5.357,-29.974),PI))
	span.append(dead)
	span.append(crossing(0,47.875,61.91,6.271,-.515))
	span.append(underslung(-48.,47.926))
	span.append(crossing(1,48.214,61.91,6.294,.579))
	span.append(underslung(-65.462,46.224))
	span.append(crossing(2,45.52,61.91,6.353,-.231))
	span.append(crossing(3,43.107,49.24,5.973,.13))
	span.append(crossing(4,42.594,49.24,5.929,-.774))
	var a:=eye(Vector3(16.74,5.786,-97.336),PI*.5)
	var b:=eye(Vector3(49.24,6.137,-94.948),-PI*.5)
	guy(a,b,.733,.019,"filament",32)
	var turn:=[]
	for t in [.651,.671]:
		var p:=curve(a,b,.733,t)
		prefab(street,parts.Hanger,p,Vector3(.0,.68,.0))
		turn.append(p-Vector3.UP*.304)
	hangers=[turn[1],span[2][0],span[6][0]]
	span.append(turn)
	span.append(crossing(5,35.712,49.24,5.917,.477))
	span.append(crossing(6,35.141,49.24,6.271,-.199))
	span.append([eye(Vector3(34.612,5.31,-119.501),.0),eye(Vector3(35.258,5.31,-119.501),.0)])
	for j in range(1,span.size()):
		for i in 2:
			if j==9 and i==1:continue
			var start:Vector3=span[j-1][i]
			var end:Vector3=span[j][i]
			var sag:=clampf(start.distance_to(end)*(.016+.004*i),.063,.192)
			if j in [2,3,4,5]:sag=minf(sag,.082)
			if j==7 and i==0:sag=.511
			guy(start,end,sag,.017,"contact",16)
			contacts+=1
	# Frayed service loop caught on the last span.
	guy(span[7][0],span[8][0],1.614,.014,"filament",21)

func loose_end(p:Vector3,h:float,angle:float):
	var top:=pivot(street,p)
	var toe:=Vector3(0,-h,0)
	rod(top,Vector3.ZERO,toe,.014,"filament",7)
	prefab(top,parts.Strain,toe)
	bend(top,toe-Vector3.UP*.074,toe+Vector3.DOWN*.277,toe+Vector3(.174,-.337,-.083),.013,"contact",5)
	drops.append([top,h,angle])

func _process(_dt):
	if not is_visible_in_tree() or w.game.mode!=w.game.PLAY:return
	var time:float=w.game.elapsed
	for row in drops:
		var hanger:Node3D=row[0]
		var phase:float=row[2]
		var period:=sqrt(9.81/float(row[1]))
		hanger.rotation=Vector3(.059*sin(time*period+phase),phase,.094*cos(time*period*.966-phase)-.019)
