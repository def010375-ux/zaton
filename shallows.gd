extends "res://strikable.gd"
## Short entry jets in the flooded station and the relay hall. Each slug
## carries its own ring, but several pellets share one sound and impulse.
var water
var game
var rng:=RandomNumberGenerator.new()
var reports:=0
var jets:=0
var seconds:=-100.
var scattered:=0
var point:=Vector3.ZERO
var impacts:=[0,0]
const DEPTH:=.028

func setup(context):
	name="Затопленный путь"
	water=context
	game=water.game
	rng.seed=40115116
	collision_layer=64
	collision_mask=0
	lockout=.0
	plane(Vector3(.0,water.TRACK,.05),Vector2(6.7,34.))
	plane(Vector3(18.,water.GALLERY,-28.561),Vector2(7.23,30.22))
	struck.connect(entry)

func plane(at:Vector3,extent:Vector2):
	var shape:=BoxShape3D.new()
	shape.size=Vector3(extent.x,DEPTH,extent.y)
	var rim:=CollisionShape3D.new()
	rim.position=at-Vector3.UP*(.5*DEPTH)
	rim.shape=shape
	add_child(rim)

func entry(at:Vector3,_normal:Vector3,direction:Vector3,gun:int):
	if seconds!=game.elapsed:
		seconds=game.elapsed
		reports+=1
		scattered=0
		game.sfx.at("jet"+str(reports%2),at,-5.743 if gun==1 else -7.14,rng.randf_range(1.11,1.36),4.37)
	if scattered>=5:return
	scattered+=1
	jets+=1
	impacts[0 if at.x<11.15 else 1]+=1
	var dir:=Vector3(direction.x,.0,direction.z)
	dir=dir.normalized() if dir.length_squared()>.00001 else Vector3.FORWARD
	var force:float=[.883,.682,.818][gun]*rng.randf_range(.917,1.19)
	point=at
	water.ripple(point,.282*force)
	game.spoor.crowns.launch(point,dir,force,.032 if gun==1 else .043)
	game.scatter.splash(point+Vector3.UP*.021,6 if gun==1 else 13,.84*force)
