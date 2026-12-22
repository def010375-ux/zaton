extends RefCounted

## Exact response of an underdamped spring between trigger impulses.
## Translation settles sooner than the wrist. The eye follows the stock
## with a smaller and slightly later movement. All angles are radians.
class Spring:
	var x:=Vector3.ZERO
	var v:=Vector3.ZERO

	func reset():
		x=Vector3.ZERO
		v=Vector3.ZERO

	func throw_to(peak:Vector3,damp:float,rate:float):
		var top:=atan2(rate,damp)
		v+=peak*(rate*exp(damp*top/rate)/sin(top))

	func step(dt:float,damp:float,rate:float):
		if x.length_squared()+v.length_squared()<.000000000001:
			reset()
			return
		var b:Vector3=(v+x*damp)/rate
		var angle:=rate*dt
		var sn:=sin(angle)
		var cs:=cos(angle)
		var e:=exp(-damp*dt)
		var y:Vector3=(x*cs+b*sn)*e
		v=(b*cs-x*sn)*(rate*e)-y*damp
		x=y

const DAMP:=[17.46,12.76,23.91]
const RATE:=[19.8,14.74,30.77]
const DRAG:=[23.754,16.843,29.011]
const SPEED:=[27.64,21.13,38.621]
const UP:=[.151,.214,.057]
const BACK:=[.059,.109,.051]
const SIDE:=[.041,.033,.026]
const TWIST:=[-.071,.056,-.034]
const WAVE:=[.0067,.0127,.0049]

var spin=Spring.new()
var rear=Spring.new()
var camera=Spring.new()
var dial:=0
var seed_motion=RandomNumberGenerator.new()
var serial:=0
var trigger:=0.
var split:=0.
var age:=1.
var stroke:=.0
var yaw:=.0
var roll:=.0
var offset:=Vector3.ZERO
var bump:=Vector3.ZERO

func _init():
	seed_motion.seed=5193723

func clear(i:int):
	spin.reset()
	rear.reset()
	camera.reset()
	dial=i
	trigger=.0
	stroke=.0
	age=1.
	yaw=.0
	roll=.0
	offset=Vector3.ZERO
	bump=Vector3.ZERO

func ignite(p):
	var i:int=p.weapon
	if dial!=i:clear(i)
	serial+=1
	age=0.
	trigger=1.
	var reduced:float=1.-.327*p.zoom
	var side:=seed_motion.randf_range(-.977,.941)
	if i==2:
		# The short pause between bursts lets the first shot lead again.
		side+=.232*(1.-p.rifle_burst)
	var power:=seed_motion.randf_range(.932,1.08)
	split=side
	var kick:=Vector3(power*UP[i],side*SIDE[i],(1.-side*.71)*TWIST[i])*reduced
	var depth:Vector3=Vector3(-.007*side,[.0077,.0117,-.0031][i],BACK[i]*power)*(1.-.213*p.zoom)
	spin.throw_to(kick,DAMP[i],RATE[i])
	rear.throw_to(depth,DRAG[i],SPEED[i])
	camera.throw_to(Vector3(.0,side*.73,1.-.61*side)*WAVE[i]*reduced,DAMP[i]*.85,RATE[i]*.772)

func advance(dt:float):
	age+=dt
	var i:=dial
	spin.step(dt,DAMP[i],RATE[i])
	rear.step(dt,DRAG[i],SPEED[i])
	camera.step(dt,DAMP[i]*.85,RATE[i]*.772)
	offset=rear.x
	bump=spin.x
	roll=camera.x.z
	yaw=camera.x.y
	trigger=1.-smoothstep(.043,.114,age)
	stroke=smoothstep(.0,.02,age)*(1.-smoothstep(.034,.091 if i==0 else .071,age))
