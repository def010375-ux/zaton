extends RefCounted

## Inertia at the shoulders. Drive the spring from the actual ground
## motion after collisions. A step into a wall cannot propel the stock.
const FREQUENCY:=[21.37,16.14,18.19]
const DRAG:=[.714,.753,.786]
var last_velocity:=Vector3.ZERO
var filtered:=Vector3.ZERO
var inertia:=Vector3.ZERO
var response:=Vector3.ZERO
var trail:=Vector3.ZERO
var lean:=Vector3.ZERO
var wind:=.0
var previous:=Vector3.ZERO
var impact:=Vector3.ZERO
var speed:=.0
var depth:=.0
var cycle:=.0
var impulse:=.0
var knock:=.0
var side:=-1.
var running:=.0
var climb:=.0
var beats:=0
var start:=true
var distance:=.0
var last_dist:=.0
var contact:=-1.
var left:=false

func sample(player,dt:float,moved:Vector3):
	var local:Vector3=player.global_basis.transposed()*moved
	var d:=Vector2(local.x,local.z).length()
	distance+=d
	if dt<.001:return
	var actual:Vector3=(moved/dt).limit_length(7.847)
	var horizontal:=Vector2(actual.x,actual.z).length()
	var factor:=1.-exp(-dt*17.648)
	var difference:Vector3=actual-last_velocity
	if start or moved.length_squared()>.104 or player.position.distance_squared_to(previous)>.515:
		start=false
		filtered=Vector3.ZERO
		difference=Vector3.ZERO
		response=Vector3.ZERO
		inertia=Vector3.ZERO
	previous=player.position
	last_velocity=actual
	var a:Vector3=player.global_basis.transposed()*difference/dt
	filtered=filtered.lerp(a.limit_length(64.16),factor)
	var diagonal:=smoothstep(.0,2.77,horizontal)
	speed=lerpf(speed,horizontal,factor)
	var sprint:=smoothstep(3.897,5.63,speed)
	running=lerpf(running,sprint,1.-exp(-dt*12.83))
	var slope:=actual.y/maxf(1.,horizontal)
	climb=lerpf(climb,clampf(slope,-.53,.54),factor)
	var load:float=[.746,1.116,1.013][player.weapon]
	var wish:=Vector3(-filtered.x*.00127,-filtered.y*.00124,-filtered.z*.00131)*load
	var bias:=Vector3(-local.x*.272,.0,.0)*diagonal
	wish+=bias
	var rate:float=FREQUENCY[player.weapon]
	var drag:float=DRAG[player.weapon]
	response+=((wish-inertia)*(rate*rate)-response*(2.*drag*rate))*dt
	inertia=(inertia+response*dt).limit_length(.076)
	impact=impact.lerp(Vector3.ZERO,1.-exp(-dt*24.062))
	impulse=maxf(.0,impulse-dt)
	knock=maxf(.0,knock-dt)
	depth=lerpf(depth,1.-smoothstep(.204,2.843,horizontal),1.-exp(-dt*3.614))
	var stress:float=player.vitals.stress
	cycle+=dt*(1.434+.818*running+.954*stress+.368*player.vitals.winded)
	wind=depth*(.673*sin(cycle)+.243*sin(2.*cycle-.59))

func cadence()->float:
	# Longer stride in a run. Short steps on the ascent or descent.
	var shorter:=smoothstep(.071,.451,absf(climb))
	return 2.65*(1.-.227*running+.093*shorter)

func plant(player):
	left=not left
	side=-1. if left else 1.
	contact=player.game.elapsed
	last_dist=distance
	beats+=1
	var power:=smoothstep(.671,3.713,speed)*(.843+.434*running)
	impact+=Vector3(.0077*side,-.01483,.00347)*power
	impulse=.184
	knock=power

func pose(player,a:Node3D,aim:float,lift:float,equip:float,idle_weight:float):
	var scale:float=1.-clampf(maxf(maxf(aim,lift),maxf(equip,idle_weight)),.0,1.)
	var weight:float=scale*scale
	if weight<=.00001:
		trail=Vector3.ZERO
		lean=Vector3.ZERO
		return
	var phase:float=player.walk
	var step:float=clampf(player.motion,.0,1.44)
	var pulse:float=player.vitals.pulse
	var t:=1.-impulse/.184
	var recoil:=sin(t*TAU)*(1.-t)*knock
	var breath:=wind*.0072
	var climb_bias:=climb*.0184
	var swing:=sin(phase-.217)*step
	var catch_up:float=1.-smoothstep(.147,.463,player.shot_time)
	var carry:=Vector3(.0081*swing,.003*step*sin(phase*2.-.918)+breath-climb_bias,.0087*running)
	carry+=inertia*.619+impact
	carry.z=clampf(carry.z,-.022,.032)
	var roll:float=.026*side*recoil-.019*swing-.361*inertia.x
	var nod:float=breath+.214*inertia.z+.426*inertia.y+.008*recoil+.00213*pulse
	var yaw:float=-.361*inertia.x-.0094*swing
	var turn:=Vector3(nod,yaw,roll)
	var reduce:float=1.-.446*player.arms.brace.ratio
	trail=carry*reduce*weight
	lean=turn*weight*reduce*(.749+.251*catch_up)
	a.position+=trail
	a.rotation+=lean
