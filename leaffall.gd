extends Node3D
## Ground cover follows the surveyed triangle normals. Only falling leaves
## and those disturbed by boots need individual integration on the CPU.
const Autumn=preload("res://autumn.gd")
const LEVEL:=7.72
const DRIFTS=[
	[46.38,-41.41,2.25],[42.26,-48.743,3.8],[54.44,-63.61,4.76],
	[43.53,-69.432,3.6],[38.654,-80.213,4.2],[26.637,-89.1,4.33],
	[34.817,-92.631,6.61],[24.763,-103.863,5.291],[35.382,-112.512,5.83]]
var sward
var w
var game
var carpet
var airborne:=[]
var displaced
var at_boot:=0
var count:=0
var moved:=0
var rng:=RandomNumberGenerator.new()
var clock_time:=.0
var step_no:=0
var frame:=0

func populate(parent):
	sward=parent
	w=sward.w
	game=w.game
	name="Листопад"
	rng.seed=820736
	carpet=Autumn.new()
	add_child(carpet)
	carpet.setup(46621,ground,Vector3(-1.28,-.183,.223),.41)
	carpet.carpet.set_shader_parameter("vitality",1.24)
	carpet.carpet.set_shader_parameter("glow",.274)
	carpet.carpet.set_shader_parameter("wind",.133)
	carpet.carpet.set_shader_parameter("roadside",true)
	var f:=FileAccess.open("res://terrain/autumn.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="LEF1":
		push_error("Missing windrow survey")
		return
	var cases:=f.get_32()
	for i in cases:
		var x:=f.get_float()
		var z:=f.get_float()
		var n:=f.get_32()
		var data:=f.get_buffer(n*64).to_float32_array()
		sward.tile(Vector3(x,LEVEL,z),carpet.sheet,carpet.carpet,data,43.,6.)
		count+=n
	for winds in DRIFTS:
		var centre:=Vector3(winds[0],LEVEL,winds[1])
		var span:float=winds[2]
		var fly:=Autumn.new()
		add_child(fly)
		fly.setup(812631+airborne.size(),ground,Vector3(-1.048,-.13,.124),.459)
		var home:=AABB(centre+Vector3(-1.453,3.14,-span),Vector3(4.382,3.191,2.*span))
		var limit:=AABB(centre-Vector3(5.641,.213,span+1.714),Vector3(9.341,7.63,2.*span+4.213))
		fly.scatter(home,limit,23,10.43,-1,.147)
		fly.wind_phase=(centre.x-46.38)*.291-(centre.z+41.41)*.08
		fly.get_child(0).layers=2
		airborne.append([centre,fly])
	displaced=Autumn.new()
	add_child(displaced)
	displaced.setup(716712,ground,Vector3(-.72,.0,.147),.34)
	var box:=AABB(Vector3(13.13,7.412,-131.191),Vector3(53.,9.,111.))
	# Offstage slots stay parked until the player crosses a deposit.
	displaced.scatter(AABB(Vector3(15.,7.737,-32.),Vector3(1.,.112,.145)),box,44,55.,-1,.143)
	displaced.get_child(0).layers=2
	for a in displaced.seeds:
		a.resting=true
		a.life=35.

func ground(p:Vector3)->float:
	return maxf(w.street.grade(p),LEVEL+w.street.reservoir)-.005

func boot(at:Vector3,velocity:Vector3,strength:float):
	if at.y<LEVEL-.131 or at.y>LEVEL+.206 or at.z<=-126.8 or at.z> -31.23:return
	if w.street.pool(at):return
	var stride:=Vector3(velocity.x,.0,velocity.z)
	var along:=stride.normalized()
	var across:=Vector3(-along.z,.0,along.x)
	var sign1:=1. if step_no%2==0 else -1.
	for i in rng.randi_range(1,4):
		var a=displaced.seeds[at_boot]
		at_boot=(at_boot+1)%displaced.seeds.size()
		var spot:=at+across*rng.randf_range(.04,.31)*sign1+along*rng.randf_range(.04,.319)
		spot.y=ground(spot)+.026
		a.location=spot
		a.velocity=stride*rng.randf_range(.321,.671)+across*sign1*rng.randf_range(-.216,.974)+Vector3.UP*strength*rng.randf_range(.611,2.414)
		a.axis=Vector3(.0,rng.randf()*TAU,.0)
		a.spin=Vector3(rng.randf_range(-3.1,5.1),rng.randf_range(-4.2,4.4),rng.randf_range(-2.41,4.8))
		a.life=rng.randf_range(3.49,10.183)
		a.resting=false
		a.disturbed=.57
		moved+=1

func tick(dt:float,p:Vector3,velocity:Vector3):
	clock_time+=dt
	frame+=1
	carpet.carpet.set_shader_parameter("clock",clock_time)
	if game.player.last_step!=step_no:
		step_no=game.player.last_step
		var thick:=maxf(w.street.marsh(p),sward.bristles(p))
		if velocity.length()>1.73 and rng.randf()<.327+.793*thick:
			boot(p,velocity,1.21 if game.player.sprint else .83)
	for pair in airborne:
		var d:float=p.distance_squared_to(pair[0])
		if d>1160.:continue
		if d>419. and frame%3!=0:continue
		pair[1].tick(dt*(3. if d>419. else 1.),p,velocity)
	if moved>0:displaced.tick(dt,p,velocity)
