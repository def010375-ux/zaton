extends RefCounted

## Passage through the navigable gap. The pilot has already turned
## upstream. He brings the boat out into the current on falling revs.
const FIRST:=Vector2(25.47,-154.816)
const END:=20.772
const SPEED:=1.526
const BOOST:=.563
var thrust:=.0

# Primitive of smoothstep, linear after the upper knot.
static func ramp(t:float,a:float,b:float)->float:
	var f:=clampf((t-a)/(b-a),.0,1.)
	return (b-a)*f*f*f*(1.-.5*f)+maxf(.0,t-b)

static func helm(t:float)->Vector4:
	var speed:=SPEED+BOOST*smoothstep(.04,4.23,t)
	speed-=(SPEED+BOOST)*smoothstep(5.61,END,t)
	var run:=SPEED*t+BOOST*ramp(t,.04,4.23)-(SPEED+BOOST)*ramp(t,5.61,END)
	var x:=FIRST.x+.053*run-.224*sin(run*.138)
	var slope:=.053-.224*.138*cos(.138*run)
	var z:=FIRST.y-run
	var heading:=PI-atan(slope)
	# At idle the ebb and the idling propeller oppose each other.
	var rest:=smoothstep(END-3.,END+6.,t)
	var u:=t-END
	x+=rest*(.173*sin(u*.223)+.084*cos(u*.368))
	z+=rest*(.258*sin(u*.251-.381)+.064*cos(u*.357))
	heading+=rest*(.0142*sin(u*.273)+.0074*cos(u*.393))
	return Vector4(x,z,heading,maxf(.0,speed)*sqrt(1.+slope*slope))

var papers=preload("res://paper_swifts.gd").new()
var flypast=preload("res://overflight.gd").new()
var active:=false
var underway:=.0
var ready_at:=.0
var speed_peak:=.0
var helm_angle:=.0
var ticket:=false
var music

func cast_off(game):
	if active:return
	active=true
	var p=game.player
	var ship=game.world.ferry
	var water=game.world.water
	ticket=p.arms.fare.taken
	papers.install(ship,ticket)
	music=game.sfx.play("last_run",-10.64)
	ready_at=game.elapsed
	underway=.0
	p.arms.visible=false
	p.torch.visible=false
	game.boarding.glove.visible=false
	ship.daughter.visible=false
	ship.range_light=.0
	ship.source.visible=false
	ship.door.move(ship.door.PRESS)
	ship.steps.move(ship.steps.SLIDE)
	ship.steps.deployed=false
	ship.pilot.rudder=.0
	ship.pilot.thrust=.212
	ship.mooring=true
	ship.welcomed=true
	ship.ribbons.resting=true
	ship.lamp.rotation=Vector3(.191,.0,.0)
	ship.pivot_hit.global_transform=ship.lamp.global_transform
	if water.wash:water.wash.change_course()
	water.last_water_tick=-1.
	position_hull(game,.0,1./60.)
	frame_view(p.cam,ship,.0)
	p.cam.reset_physics_interpolation()
	ship.reset_physics_interpolation()

func position_hull(game,t:float,dt:float):
	var water=game.world.water
	var ship=game.world.ferry
	var pilot=ship.pilot
	var seconds:float=ready_at+t
	var age:float=water.timer if water.ready_tex else seconds
	pilot.follow(ship,water,t,age,dt,helm(t),helm(t-.104),helm(t+.104),false)
	thrust=pilot.thrust
	speed_peak=maxf(speed_peak,pilot.speed)
	helm_angle=maxf(helm_angle,absf(pilot.yaw_rate))
	ship.swinging(age,dt)
	ship.moving_rig(seconds,dt)
	papers.breeze(ship,t,dt)
	ship.soundtrack(28.+t,dt)
	if water.wash:water.wash.feed(t,self)

func frame_view(camera:Camera3D,ship,t:float):
	# A person leans on the starboard plank, then looks up through the
	# two halves of the ironwork. The body absorbs part of the roll.
	var rest:=smoothstep(3.71,10.36,t)
	var rise:=smoothstep(.535,3.966,t)
	var breath:=sin(1.48*t)+.21*sin(2.694*t+.391)
	var eye:=Vector3(-.337,3.51,7.648)
	eye+=Vector3(.053,.027,-.058)*rise
	eye+=Vector3(-.018,-.029,-.076)*rest
	eye+=Vector3(.009*sin(.73*t),.0042*breath,.007*cos(.931*t+.37))
	eye.y+=sin(28.3*t)*.00057
	var look:=Vector3(-.354,1.392,18.555)
	look.y+=rise*.935+.44*rest
	look.x-=.351*rest
	look.x+=.094*sin(t*.636)+.037*sin(t*.941)
	var at:Vector3=ship.to_global(eye)
	var target:Vector3=ship.to_global(look)
	var up:Vector3=Vector3.UP.slerp(ship.global_basis.y,.42)
	var view:=Transform3D(Basis.IDENTITY,at).looking_at(target,up)
	camera.global_transform=view
	camera.fov=65.77+4.781*rise+1.356*rest

func tick(game,dt:float):
	if not active:cast_off(game)
	underway=game.state_t
	position_hull(game,underway,dt)
	frame_view(game.player.cam,game.world.ferry,underway)
	flypast.tick(game.world,underway)
