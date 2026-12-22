extends RefCounted

## Probe the space a full-length weapon occupies, before perspective
## compensation of the first-person model. The elbow comes in first and
## the muzzle dips past the edge of a partition. Keep both sights at zero
## deflection when shouldered, even at point blank range.
const MAXIMUM:=[.806,1.411,1.266]
const RADIUS:=[.067,.106,.091]
const FOLD:=[Vector3(-.171,.116,-.252),Vector3(-.239,.237,-.329),Vector3(-.217,.226,-.289)]
const DRAW:=[Vector3(.003,-.017,.021),Vector3(.009,-.039,.061),Vector3(.006,-.024,.043)]
const WALK:=1|8|16
var check:=PhysicsShapeQueryParameters3D.new()
var ray:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.FORWARD,WALK)
var ball:=SphereShape3D.new()
var distance:=INF
var fraction:=1.
var load_in:=.0
var ratio:=.0
var portion:=.0
var use_time:=.0
var edge:=.0
var checks:=0
var calls:=0
var extreme:=.0
var high:=.0

func _init():
	check.collision_mask=WALK
	check.shape=ball
	check.margin=.002
	ray.hit_from_inside=true

func probe(p,index:int):
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	var eye:Transform3D=p.cam.global_transform
	var axis:=eye.basis
	var start:Vector3=eye.origin
	# The swept radius follows the hand side of the sight line. An
	# adjacent edge should react before the camera reaches the same edge.
	var k:float=1.-smoothstep(.0,1.,p.zoom)
	var endpoint:Vector3=start-axis.z*MAXIMUM[index]+axis*Vector3(.051*k,-.079*k,.0)
	ball.radius=RADIUS[index]
	check.transform=Transform3D(Basis.IDENTITY,start)
	check.motion=endpoint-start
	var trace:=space.cast_motion(check)
	distance=MAXIMUM[index]*trace[0]+RADIUS[index] if trace.size()==2 else INF
	fraction=clampf(distance/MAXIMUM[index],.0,1.)
	var front:float=1.-smoothstep(.291,.978,fraction)
	var tip:Vector3=axis*(p.arms.MOUNT[index]+Basis.from_euler(p.arms.TILT[index])*p.arms.sockets[index])
	ray.from=start
	ray.to=start+tip
	var hit:=space.intersect_ray(ray)
	if not hit.is_empty():
		distance=minf(distance,start.distance_to(hit.position))
		front=maxf(front,1.-smoothstep(.307,1.,distance/MAXIMUM[index]))
	edge=front
	checks+=1

func fold(p,a:Node3D,dt:float,aim:float,lift:float,equip:float,idle:float)->float:
	if dt<=.0 or p.game.loading:return .0
	var i:int=p.weapon
	probe(p,i)
	if p.shot_time>0. or p.primary or p.rifle_burst>0:use_time=.206
	else:use_time=maxf(.0,use_time-dt)
	var hold:float=1.-maxf(maxf(aim,lift),maxf(equip,idle))
	hold=clampf(hold,.0,1.)
	var response:=1.-exp(-dt*(18.89 if edge>ratio else 12.59))
	ratio=lerpf(ratio,edge,response)
	var will_fire:float=1.-smoothstep(.0,.196,use_time)
	var point:float=lerpf(.206,1.,will_fire)
	var rest:float=hold*point
	var target:=ratio*rest
	portion=move_toward(portion,target,dt*(7.1 if target>portion else 14.74))
	var elbow:float=ratio*.34+portion*.66
	if i==1:elbow=maxf(elbow,ratio*smoothstep(.046,.697,aim))
	var draw:Vector3=DRAW[i]
	var visual:float=portion*hold
	a.position+=Vector3(draw.x,draw.y,.0)*visual+Vector3.BACK*draw.z*elbow*(1.-.91*lift)
	a.rotation+=FOLD[i]*visual
	load_in=visual
	extreme=maxf(extreme,visual)
	high=maxf(high,ratio)
	if visual>.058:calls+=1
	return maxf(visual,elbow*.51)
