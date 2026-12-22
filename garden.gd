extends "res://masonry.gd"
## Small fenced garden seen directly through the daylight arch.
const Fence=preload("res://art/park.glb")
const Autumn=preload("res://autumn.gd")
const TOP:=7.72
var w
var gear
var parts:Dictionary
var leaves
var centre:Node3D
var time:=.0

func populate(world):
	w=world
	mats=w.mats
	gear=w.gear
	rng.seed=5628803
	gear.finish("fence","425047",.443,.561,.773,.713,.728,gear.Paint,{"gloss":.482,"break_up":.936})
	parts=gear.library(Fence)
	baking=true
	var start:=Vector3(47.374,TOP-.041,-44.008)
	centre=pivot(self,start,Vector3(0,-1.647,0))
	boundary(centre,[1,0,1,0,2])
	var ret:=pivot(self,start,Vector3(0,-.076,0))
	boundary(ret,[1,2],true)
	surround()
	flush()
	litter()

func boundary(p:Node3D,bays:Array,skip_first:=false):
	for j in bays.size()+1:
		var pos:=Vector3(2.45*j,-.011,.0)
		if j>0 or not skip_first:
			var rot:=Vector3(rng.randf_range(-.047,.18),rng.randf_range(-.019,.021),rng.randf_range(-.055,.052))
			if j==0:rot=Vector3.ZERO
			prefab(p,parts.ParkPier,pos,rot)
			bullet_mesh(p,parts.ParkPier,pos,rot)
			walking_block(p,pos+Vector3.UP*.933,Vector3(.302,1.936,.302),rot)
		if j==bays.size():continue
		var place:=pos+Vector3(1.225,-.021,.0)
		var rot1:=Vector3(.043 if bays[j]==1 else .018,.0,.0)
		var bay:Mesh=parts[["ParkBay","ParkBow","ParkBreach"][bays[j]]]
		prefab(p,bay,place,rot1)
		bullet_mesh(p,bay,place,rot1)
		walking_block(p,place+Vector3.UP*.162,Vector3(2.226,.347,.267))
		walking_block(p,place+Vector3.UP*.734,Vector3(2.156,1.469,.105),rot1)
		if j%2==0:
			var pos1:=pos+Vector3(.597,1.424,.063)
			prefab(p,w.trees.samples["Climber"+str(j%3)],pos1,Vector3(.0,.0,.083),Vector3(.67,.879,1.))
			var wire:=pos+Vector3(.0,1.71,.123)
			cable(p,wire,wire+Vector3(2.482,-.354,.192),.506,.008,"jacket")

func surround():
	# A broken rectangle of curb around the roots of the weeping willow.
	var trunk:=Vector3(42.002,TOP-.018,-35.718)
	for j in 4:
		var turn:=Vector3(.0,(PI*.5)*j+.064,.0)
		var frame:=pivot(self,trunk,turn)
		for k in 3:
			if j==2 and k==1:continue
			var x:float=(k-1)*.882-.067
			var p:=Vector3(x,.104,1.379)
			var r:=Vector3(rng.randf_range(-.142,.231),rng.randf_range(-.065,.047),rng.randf_range(-.072,.048))
			box(frame,p,Vector3(.859,.213,.162),"stone",false,r)
			box(frame,p+Vector3.UP*.103,Vector3(.851,.03,.164),"slate",false,r)
	oval(self,trunk,Vector3(1.565,.179,1.42),"mud",Vector3(.0,.322,.0),19)

func ground(p:Vector3)->float:
	var offset:=Vector2(p.x-42.002,p.z+35.718)
	var dirt:=.175*sqrt(maxf(.0,1.-offset.length_squared()/(1.529*1.529)))
	return maxf(w.street.grade(p),TOP+dirt-.018)+.005

func litter():
	leaves=Autumn.new()
	add_child(leaves)
	leaves.setup(1831,ground,Vector3(-1.28,-.183,.223),.329)
	for i in 12:
		var z:=rng.randf_range(-44.1,-31.8)
		leaves.windrow(Vector3(47.374-(z+44.)*.076-.282,TOP,z),Vector2(.767,1.392),rng.randi_range(38,88),.525,2,.173)
	for j in 12:
		var angle:=j*TAU/12
		var pos:=Vector3(42.+cos(angle)*1.626,TOP,-35.72+sin(angle)*1.586)
		leaves.windrow(pos,Vector2(.754,.613),rng.randi_range(43,76),.619,3,.214)
	for j in 4:
		leaves.windrow(Vector3(38.911+j*.883,TOP,-37.186),Vector2(1.146,.649),54,.416,3,.228)
		leaves.windrow(Vector3(38.668+j*.63,TOP,-40.869),Vector2(1.11,.619),44,.426,1,.174)
	for i in 273:
		var p:=Vector3(rng.randf_range(38.217,46.368),TOP+.014,rng.randf_range(-41.119,-38.037))
		leaves.settle(p,rng.randf()*TAU,rng.randf_range(.086,.203),rng.randi_range(0,3),rng.randf_range(.327,.913))
	leaves.pack()
	leaves.scatter(AABB(Vector3(40.872,10.719,-40.685),Vector3(3.128,2.185,4.264)),AABB(Vector3(38.092,7.63,-43.273),Vector3(9.371,6.919,10.817)),43,7.64,3,.19)

func _physics_process(dt:float):
	if not is_visible_in_tree() or not w.game.player or w.game.mode!=w.game.PLAY:return
	var p:Vector3=w.game.player.position
	if p.z< -67. or p.x<21.:return
	time+=dt
	leaves.tick(dt,p,w.game.player.velocity)
