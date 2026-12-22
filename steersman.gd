extends RefCounted
## Helm and trim for a single-screw river launch. The turn is made before
## the lateral motion dies away. The fenders line up with the end of the pier.
const Run=preload("res://terrain/berth.gd")
const ALONG:=5.437
const BEAM:=2.215
const FINISH:=Run.ARRIVAL+8.891
const LEVEL:=7.06
const INITIAL:=Vector3(26.47,LEVEL,-221.2)
const LAST:=Vector3(35.23,LEVEL,-148.265)
var height:=.0
var heave:=.0
var tilt:=Vector2.ZERO
var motion:=Vector2.ZERO
var velocity:=Vector3.ZERO
var speed:=.0
var thrust:=.0
var yaw_rate:=.0
var underway:=false
var running_time:=.0
var rudder:=.0
var screw:=.0
var heading:=Vector2(.07493,.99718)
var load_ratio:=.0
var heel:=.0
var finish_t:=.0

static func helm(t:float)->Vector4:
	var end:=Run.COURSE.size()-1
	var f:=clampf(t/Run.ARRIVAL,.0,1.)*end
	var i:=mini(end-1,floori(f))
	var q:Vector4=Run.COURSE[i]
	var a:Vector4=Run.COURSE[1 if not i else i-1]
	var b:Vector4=Run.COURSE[i+1]
	var c:Vector4=Run.COURSE[end-1 if i+2>end else i+2]
	var v:=q.cubic_interpolate(b,a,c,f-i)
	# Speed is tangent to the acceleration curve, not the position curve.
	v.w=lerpf(q.w,b.w,f-i)
	return v

func pose(boat:Node3D,water,t:float,age:float,dt:float):
	var now:=helm(t)
	var before:=helm(t-.104)
	var after:=helm(t+.104)
	follow(boat,water,t,age,dt,now,before,after,true)

func follow(boat:Node3D,water,t:float,age:float,dt:float,now:Vector4,before:Vector4,after:Vector4,arriving:bool):
	running_time=t
	underway=t>=.0
	finish_t=maxf(.0,t-Run.ARRIVAL)
	speed=maxf(.0,now.w)
	yaw_rate=(after.z-before.z)/.208
	velocity=Vector3(after.x-before.x,.0,after.y-before.y)/.208
	var acceleration:float=(after.w-before.w)/.208
	rudder=lerpf(rudder,clampf(yaw_rate*1.713,-.66,.66),1.-exp(-dt*3.732))
	var centre:=Vector2(now.x,now.y)
	heading=Vector2(sin(now.z),cos(now.z))
	var port:=Vector2(heading.y,-heading.x)
	# Five sample points around the centre of flotation. Long waves lift
	# the hull. Short ripples cancel out between stations.
	var fore:float=water.swell(centre+heading*ALONG,age).y
	var aft:float=water.swell(centre-heading*ALONG,age).y
	var left:float=water.swell(centre+port*BEAM,age).y
	var right:float=water.swell(centre-port*BEAM,age).y
	var middle:float=water.swell(centre,age).y
	var crest:float=(fore+aft+(left+right)*1.31+middle*1.461)/6.081
	var forward_trim:float=(aft-fore)/(2.*ALONG)-speed*speed*.000423-acceleration*.00374
	var rolling:float=(left-right)/(2.*BEAM)+yaw_rate*speed*.0451
	var cushion:=1.-.518*smoothstep(Run.ARRIVAL-1.071,Run.ARRIVAL+.35,t) if arriving else 1.
	# Different natural periods for heave, pitch and roll.
	heave+=((crest-height)*21.977-heave*5.137)*dt
	height+=heave*dt
	motion.x+=((forward_trim-tilt.x)*11.776-motion.x*3.296)*dt
	motion.y+=((rolling*cushion-tilt.y)*7.679-motion.y*2.321)*dt
	tilt+=motion*dt
	heel=maxf(heel,absf(tilt.y))
	boat.position=Vector3(now.x,LEVEL+height,now.y)
	boat.rotation=Vector3(tilt.x,now.z,tilt.y)
	load_ratio=clampf(speed*.139+maxf(.0,acceleration)*.286+absf(rudder)*.297,.0,1.)
	var backing:=smoothstep(15.217,16.169,t)*(1.-smoothstep(19.2,20.56,t)) if arriving else .0
	thrust=lerpf(thrust,lerpf(load_ratio,-.427,backing),1.-exp(-dt*3.173))
	screw+=dt*(2.144+absf(thrust)*4.3)
