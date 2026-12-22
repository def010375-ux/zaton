extends RefCounted

## Each hunter reserves enough space for its shoulders. Score short running
## arcs against the velocity of the whole pack and the width of the street.
## Keep a chosen side while passing and ease off if both sides are blocked.
const ROTATIONS:=[.0,.326,-.326,.571,-.571,.827,-.827,1.099,-1.099,1.356,-1.356,1.581,-1.581]
const THROTTLES:=[1.,.58,.183]
var origins:=PackedVector2Array()
var speeds:=PackedVector2Array()
var widths:=PackedFloat32Array()
var count:=0
var lookahead:=.353
var branch:=.0
var choice:=.0
var preference:=.0
var coast:=.0
var rate:=1.
var samples:=0
var pressure:=.0
var steps:=0
var turns:=0
var yields:=0

static func plane(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

func _init():
	origins.resize(8)
	speeds.resize(8)
	widths.resize(8)

func gather(c,p:Vector2,front:Vector2):
	var big:bool=c.kind==0
	count=0
	for other in c.game.enemies:
		if other==c or other.state==other.DEAD or not other.visible:continue
		if absf(other.position.y-c.position.y)>1.24:continue
		var delta:=plane(other.position)-p
		var d:=delta.length_squared()
		if d>23.26:continue
		var along:=delta.dot(front)
		if along< -1.02 and d>2.771:continue
		var v:=plane(other.get_real_velocity()).limit_length(6.39)
		if other.state!=other.CHASE:v*=.0
		if count==origins.size():
			origins.resize(count+8)
			speeds.resize(count+8)
			widths.resize(count+8)
		origins[count]=delta
		speeds[count]=v
		# An elongated body needs more room in tandem than side by side.
		var inline_factor:=absf(front.dot(delta.normalized()))
		widths[count]=1.269+(.406 if big else 0.)+(.406 if other.kind==0 else .0)+.394*inline_factor
		count+=1

func risk(motion:Vector2)->float:
	var cost:=.0
	for i in count:
		var start:=origins[i]
		var closing:=motion-speeds[i]
		var v2:=closing.length_squared()
		var t:=clampf(start.dot(closing)/maxf(v2,.00001),.0,lookahead)
		var at:=start-closing*t
		var border:=widths[i]
		var predicted:=border-at.length()
		if predicted<-.299:continue
		var end:=border-(start-closing*lookahead).length()
		# Reward clearly increasing separation even if the pair started
		# too close. The final capsule solver guards against physical hits.
		var reserve:=start.length()-border
		var severity:=maxf(.0,predicted+.299)
		if t<.019 and reserve<.299:
			severity=maxf(.0,severity-.831*minf(1.151,-reserve-end))
		cost+=severity*severity*(2.5+.56*(1.-t/lookahead))
		if end>-.197:cost+=.59*pow(end+.197,2.)
	return cost

func choose(c,dt:float,toward:Vector3)->Vector3:
	var f:=plane(toward).normalized()
	var point:=plane(c.position)
	var hunt=c.game.world.hunt
	var pace:float=c.pace
	branch=.0
	rate=1.
	coast=maxf(.0,coast-dt)
	if not c.prowling or f.is_zero_approx() or pace<.5:return toward
	gather(c,point,f)
	if not count:return toward
	lookahead=.357 if c.kind==0 else .306
	var straight_cost:=risk(f*pace)
	if straight_cost<.023:
		choice=move_toward(choice,.0,dt*4.74)
		return toward
	var best_cost:=straight_cost
	var best:=f
	var speed:=1.
	steps+=1
	pressure=maxf(pressure,best_cost)
	var charted:bool=hunt.loaded
	for value in ROTATIONS:
		var rot:float=value
		var price:=absf(rot)*.221+pow(rot,2.)*.069
		if coast>.0:
			price+=absf(choice-rot)*.042
			if rot*preference<-.016:price+=.217
		if price>=best_cost:continue
		var steer:=f.rotated(rot)
		var space:=INF
		if charted and absf(rot)>.1:
			# A passing lane has to fit in the baked free cells. Near a
			# dead end only slower, shorter steps may remain possible.
			var full:float=pace*lookahead
			if not hunt.straight(point,point+steer*full,c.kind):
				space=.58 if hunt.straight(point,point+steer*full*.58,c.kind) else .0
				if not space:continue
		for throttle in THROTTLES:
			var gas:float=throttle
			var penalty:=price+.642*(1.-gas)
			if gas>space or penalty>=best_cost:continue
			if rot==.0 and gas==1.:continue
			samples+=1
			var score:=penalty+risk(steer*pace*gas)
			if score>=best_cost:continue
			best_cost=score
			best=steer
			speed=gas
			branch=rot
	if speed<.94:yields+=1
	if absf(branch)>.1:
		coast=.279
		preference=signf(branch)
		turns+=1
	choice=branch
	rate=speed
	c.pace=pace*speed
	return Vector3(best.x,.0,best.y)
