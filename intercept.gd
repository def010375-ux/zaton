extends RefCounted

## A Strizh approaching a moving body aims for the crossing point. Base
## the estimate on motion in the last few frames. Once its feet leave the
## ground neither a dodge nor a change in direction can retarget the leap.
const BITE_TIME:=.378
const REACH:=1.941
const LAND:=1.846
const PURSUIT:=5.94
var seen:=Vector3.ZERO
var motion:=Vector3.ZERO
var suggest:=Vector3.ZERO
var mark:=Vector3.ZERO
var proposed:=.0
var slide:=.0
var clock:=.0
var drive:=.0
var diving:=.0
var straining:=.0
var fresh:=true
var lunge:=false
var read_ahead:=false
var braking:=false
var cuts:=0
var bounds:=0
var predicted:=0
var covers:=.0
var sprint_count:=0
var surge:=.0
var sprint_left:=.0
var cool:=.0
var alert_at:=-1.
var committed:=false

func observe(c,dt:float):
	var runner=c.game.player
	var current:Vector3=runner.global_position
	var raw:Vector3=runner.get_real_velocity()
	raw.y=.0
	if current.distance_squared_to(seen)>1. or fresh:
		motion=Vector3.ZERO
	elif not committed:
		motion=motion.lerp(raw.limit_length(6.),1.-exp(-dt*12.481))
	fresh=false
	seen=current
	cool=maxf(.0,cool-dt)
	if c.state!=c.WINDUP:
		committed=false
		diving=move_toward(diving,.0,dt*4.54)
		if c.state!=c.CHASE:sprint_left=.0
	if sprint_left>.0:
		sprint_left=maxf(.0,sprint_left-dt)
		surge=smoothstep(.0,.204,1.204-sprint_left)*smoothstep(.0,.212,sprint_left)
	else:surge=move_toward(surge,.0,dt*5.3)
	straining=move_toward(straining,surge,dt*5.44)

func running_speed(c,d:float,ahead:Vector3,course:Vector3)->float:
	var pressure:=motion.dot(ahead)
	var direct:bool=course.dot(ahead)>.974 and -c.basis.z.dot(ahead)>.912
	if not direct or pressure<1.484:
		sprint_left=minf(sprint_left,.176)
	elif cool<=0 and d<10.154 and d>2.116 and pressure>3.113 and c.clear_attack():
		# One short increase in cadence, audible before its peak. A
		# pursuer on the other side of a vehicle cannot use it.
		sprint_left=1.204
		cool=3.679
		sprint_count+=1
		alert_at=c.game.elapsed
		if not c.voice.active:c.voice.emit(c,&"trill",1.117-.064*c.tilt)
	return PURSUIT+1.858*surge

func can_reach(c,gap:float,dir:Vector3)->bool:
	proposed=.0
	read_ahead=false
	braking=false
	if gap>4.299:return false
	var velocity:=motion.length()
	if velocity<2.17:return gap<REACH
	var scale:=smoothstep(2.17,4.234,velocity)
	var offset:=dir*gap
	var aim:=offset+motion*BITE_TIME*scale
	var expected:=aim.length()
	var heading:=aim.normalized()
	var aligned:=heading.dot(dir)
	if expected<1.14 or aligned<.39:return gap<REACH
	var passing:=motion.dot(dir)
	if passing<-.532 and expected<=REACH and gap>=REACH:
		if heading.dot(-c.basis.z)<.631:return false
		read_ahead=true
		braking=true
		suggest=aim
		return true
	if gap>=REACH+.146*surge:return false
	if aligned<.591 or expected<1.225:return gap<REACH
	read_ahead=true
	suggest=aim
	if expected>LAND+.043 and passing>-.684:
		proposed=clampf(expected-LAND,.0,2.489)
		if proposed<.35:proposed=.0
	return true

func begin(c):
	committed=read_ahead
	lunge=committed and proposed>.0
	slide=proposed
	clock=.0
	drive=.0
	covers=.0
	sprint_left=.0
	if not committed:return
	mark=c.global_position+suggest
	if braking:cuts+=1
	if lunge:bounds+=1
	predicted+=1
	alert_at=c.game.elapsed

func face(c,current:float)->float:
	if not committed or c.maul.locked:return current
	var fix:Vector3=mark-c.global_position
	var desired:=atan2(-fix.x,-fix.z)
	var diff:=angle_difference(c.maul.heading,desired)
	# Turn the neck while loading the hind feet. No steering in the air.
	return c.maul.heading+clampf(diff*1.52,-.72,.72)

func arc(t:float)->float:
	# Enter at running speed, load the hind pair briefly, stretch out
	# through contact and plant the leading paws after the jaw has passed.
	var phase:=clampf(t/BITE_TIME,.0,1.12)
	return phase-.049*sin(phase*PI)*sin(phase*PI)

func push(c,dt:float,delta:Vector3):
	if not lunge or not committed or not c.maul.open:return
	var axis:Vector3=-c.basis.z
	var a:=arc(clock)
	clock+=dt
	var b:=arc(clock)
	var step:float=(b-a)*slide
	var offset:=Vector2(delta.x,delta.z)
	var toward:=Vector2(axis.x,axis.z)
	var along:=offset.dot(toward)
	var across:=absf(offset.cross(toward))
	if across<1.639 and along>0.:
		var room:=sqrt(maxf(.0,1.748*1.748-across*across))
		step=clampf(step,.0,maxf(.0,along-room))
	drive=clampf(step/dt,.0,8.162)
	covers+=drive*dt
	diving=smoothstep(.0,.157,clock)*smoothstep(.0,1.701,slide)
	c.pace=drive

func settle(c):
	if c.state==c.DEAD:
		diving=.0
		straining=.0
		committed=false
