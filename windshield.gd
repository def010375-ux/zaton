extends RefCounted
## Coach 705, nearside windscreen. The animal is already in the front well
## when the street becomes visible. Space in the shoulder and tail is limited
## by the ticket press, sash and wiper. All key positions below are bus-local.
const LAUNCH:=1.108
const RELEASE:=1.327
const AIR:=.714
const TOUCH:=RELEASE+AIR
const RECOVER:=TOUCH+.274
const AXIS:=Vector3(.274,.0,-4.212)
const EDGE:=Vector3(.378,1.646,-4.692)
const SPEED:=Vector3(.728,.0,-4.301)
const WAIT:=Vector3(.301,.902,-4.036)
var c
var bus:Node3D
var glass
var active:=false
var concealed:=true
var age:=.0
var holding:=true
var struck:=false
var shattered:=false
var touched:=false
var fell_in:=false
var spring:=.0
var ready:=.0
var roll:=.0
var landing:=.0
var crouch:=.0
var fold:=.0
var weight:=1.
var pitch:=.0
var shoulder:=.0
var lift:=.0
var head:=.0
var tuck:=.0
var frame_at:=-1.
var target:Vector3
var yaw:=.0
var gap:=INF
var at_death:=Vector3.ZERO
var death_yaw:=.0
var inside_time:=.0
var mark_in:=Vector3.ZERO
var land_location:=Vector3.ZERO
var ground_y:=.0
var v_up:=.0
var closest_to_player:=INF

func watch(game):
	bus=game.world.transit.fleet[0]
	glass=game.world.transit.glass[bus]["ScreenKerb"]
	c=game.spawn(1,bus.to_global(WAIT),true)
	c.entrance=self
	c.hurt_collider.disabled=true
	c.collision_layer=0
	c.collision_mask=0
	active=true
	target=EDGE+SPEED*AIR
	land_location=bus.to_global(target)
	land_location.y=game.world.street.grade(land_location)-.015
	ground_y=bus.to_local(land_location).y
	v_up=(ground_y-EDGE.y+4.905*AIR*AIR)/AIR
	path()
	c.rig.footing.restart()
	c.rig.move(.001)

func start():
	if not holding or not active:return
	holding=false
	c.game.sfx.at("cavity",c.global_position,-5.7,.962,8.822)
	c.game.world.transit.shiver=.672
	c.game.world.transit.lamp.knock()

func between(mark:float,dt:float)->bool:
	return age>=mark and age-dt<mark

func struck_inside():
	if not active:return
	if holding:start()
	if c.state==c.DEAD and age<LAUNCH+.049:
		fell_in=true
		at_death=bus.to_local(c.position)
		death_yaw=yaw
		active=false

func drop(dt:float):
	if not fell_in:return
	inside_time+=dt
	var h:=smoothstep(.0,.36,inside_time)
	c.position=bus.to_global(at_death.lerp(Vector3(.157,.974,-3.754),h))
	c.rotation.y=bus.rotation.y+lerp_angle(death_yaw,-.029,h)
	c.last_hit=(bus.global_basis*Vector3(.0,.0,.194)).normalized()*.124

func advance(dt:float)->bool:
	if not active:return false
	if holding:
		if glass.clear:start()
		else:
			c.animate(dt)
			return true
	age+=dt
	if between(.238,dt):
		c.game.sfx.at("strap",bus.to_global(Vector3(.16,2.1,-4.22)),-8.7,.846,7.526)
	if between(.402,dt) and c.state!=c.DEAD:c.voice.emit(c,&"trill",.943)
	if shattered and between(frame_at+.447,dt):
		c.game.sfx.at("chinks",bus.to_global(Vector3(.796,.111,-6.152)),-12.1,1.128,7.36)
	if between(LAUNCH+.047,dt):
		c.game.sfx.at("coach0",c.position,-5.24,.728,8.48)
		c.game.world.transit.shiver=.847
	path()
	if age>=TOUCH and not touched:touch()
	if touched and c.state==c.DEAD:
		# Hand off the remaining horizontal velocity before unlinking the vault.
		c.collapse.initialize(c)
		release()
		return false
	if age>=RECOVER:
		release()
		return false
	c.animate(dt)
	if not struck:
		var nose:Vector3=c.rig.to_global(c.rig.warped(&"Head",Vector3(.0,.646,-1.364)))
		var edge:=bus.to_local(nose)
		gap=-5.697-edge.z
		if gap>=-.059:
			struck=true
			frame_at=age
			mark_in=edge
			break_pane(edge)
	return true

func break_pane(edge:Vector3):
	c.game.world.transit.wiper.flip(22.81)
	if glass.clear:return
	edge.z=-5.697
	var v:Vector3=bus.global_basis*SPEED.normalized()
	glass.fracture(bus.to_global(edge),v,true)
	shattered=true
	c.game.sfx.at("burstglass",bus.to_global(edge),-4.8,1.014,9.584)

func path():
	ready=smoothstep(.15,.719,age)
	concealed=age<.433
	crouch=smoothstep(.721,1.031,age)-smoothstep(1.054,RELEASE,age)
	spring=smoothstep(LAUNCH,RELEASE,age)
	var u:=clampf((age-LAUNCH)/(RELEASE-LAUNCH),.0,1.)
	var air:=clampf(age-RELEASE,.0,AIR)
	var glide:=smoothstep(.179,.516,air)
	landing=smoothstep(TOUCH-.173,TOUCH+.018,age)
	var shake:=sin(smoothstep(TOUCH,RECOVER,age)*PI)
	weight=1.-smoothstep(TOUCH,RECOVER,age)
	tuck=smoothstep(.296,.763,age)*(1.-smoothstep(.372,.635,air))
	fold=1.-smoothstep(.471,.727,air)
	var start:=AXIS+Vector3(.0,1.429,.0)
	var pos:=WAIT.lerp(start,ready)
	yaw=-.427+.208*ready
	pos.z+=crouch*.094
	if age>=LAUNCH:
		pos.x=lerpf(start.x,EDGE.x,u*u)
		pos.z=lerpf(start.z+crouch*.094,EDGE.z,u*u)
		yaw=lerpf(-.219,-.168,u*u)
	pos.y+=-.142*crouch+(EDGE.y-start.y)*spring
	if age>=RELEASE:
		pos=EDGE+SPEED*air
		pos.y+=air*(v_up-4.905*air)
		yaw=-.168-1.026*smoothstep(.497,.741,air)
	if touched:
		var f:Vector3=c.global_position.direction_to(c.game.player.global_position)
		yaw=lerp_angle(yaw,wrapf(atan2(-f.x,-f.z)-bus.rotation.y,-PI,PI),.641*(1.-weight))
	pitch=-.092+.226*ready+.084*crouch-.14*spring-.463*glide+.306*landing
	lift=-.102*(1.-ready)-.044*crouch-.161*shake
	head=-.047+.097*ready-.061*spring+.201*glide
	roll=-.067*ready+.071*spring+.176*glide-.206*landing
	shoulder=.037*sin(age*12.)*ready*(1.-spring)
	c.rotation.y=bus.rotation.y+yaw
	c.position=bus.to_global(pos)
	closest_to_player=minf(closest_to_player,c.position.distance_to(c.game.player.position))

func touch():
	touched=true
	var sfx=c.game.sfx
	sfx.at("thump0",c.position,-9.6,1.266,5.327)
	if c.game.world.street.pool(land_location):
		c.game.world.street.wade(land_location,bus.global_basis*SPEED)
	else:
		sfx.at("patter1",c.position,-7.3,.894,4.96)
	c.rig.footing.restart()

func release():
	active=false
	c.rig.footing.restart()
	c.entrance=null
	if c.state==c.DEAD:return
	c.state=c.CHASE
	c.alert=true
	c.pace=.0
	c.collision_layer=4
	c.collision_mask=1|2|4|8
	c.hurt_collider.disabled=false
	c.phase=1.464


func limbs(i:int,neutral:Vector3,rotation:Basis)->Transform3D:
	var front:=i<2
	var s:=1. if i%2 else -1.
	var paw:=Vector3(.229*s,.122,-.541) if front else Vector3(.198*s,.137,.686)
	var toe:=Vector3(.193*s,.396,-.846) if front else Vector3(.177*s,.607,.873)
	var up:=tuck if front else smoothstep(LAUNCH-.062,RELEASE+.073,age)*(1.-smoothstep(.507,.654,age-RELEASE))
	var push:=smoothstep(.417,.64,age-RELEASE)*(1.-smoothstep(TOUCH-.043,RECOVER,age))
	var place:=paw.lerp(toe,up)
	if front:
		place.z-=.127*push
		place.z+=.158*(1.-smoothstep(1.09,1.31,age)) if i==0 else .0
		place.y+=.104*push
		place.x+=s*.064*push
	else:
		var store:=smoothstep(.338,.666,age)-smoothstep(1.158,1.376,age)
		place.y-=store*.221
		place.z-=store*.197
		place.x-=s*.041*store
	var curl:=(.081 if front else .142)*up-.268*push
	var bend:=Basis.from_euler(Vector3(curl,.173*s*up,-.187*s*up))
	return Transform3D(rotation.slerp(bend,weight),neutral.lerp(place,weight))

func tail(j:int,original:Vector3)->Vector3:
	var root:=smoothstep(.16,.416,age-RELEASE)
	var wave:=sin(age*8.9-j*.482)
	var straight:=Vector3(-.052*wave,.034*sin(.67*age+.391*j),.0)
	if j==0:
		straight.y=.065+.139*root
		straight.x=-.181*root+.109*crouch
	straight.x-=.034*smoothstep(.285,.563,age-RELEASE)
	straight.y+=.071*root
	return original.lerp(straight,weight)
