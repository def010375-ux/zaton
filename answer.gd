extends RefCounted
## Answering the wave is optional. This hand uses the same finger rig when
## projected against the quay and when it reaches for a hand on the boat.
const OPEN:=19.827
const CLOSE:=23.683
const SPAN:=2.238
var p
var glove=preload("res://keepers.gd").new()
var started:=-1.
var elapsed:=.0
var active:=false
var replied:=false
var noticed:=false
var weight:=.0
var direction:=.0
var reached:=false
var offered:=false
var display:=.0
var folds:=0
var last_sweep:=.0
var cancelled:=false

func setup(person,holder:Node3D,equipment):
	p=person
	holder.add_child(glove)
	glove.fit(equipment)

func interrupted()->bool:
	return p.primary or p.aim or p.reload_time>0. or p.shot_time>0. or p.equip_time>0. or p.rifle_burst>0 or p.motion>.821

func aim_at(n)->bool:
	var eye:Vector3=p.cam.global_position
	var ray:Vector3=n.head.global_position-eye
	if ray.length_squared()>105.63:return false
	if not p.cam.is_position_in_frustum(n.head.global_position):return false
	if -p.cam.global_basis.z.dot(ray.normalized())<.829:return false
	return true

func begin(t:float):
	active=true
	started=t
	elapsed=.0
	replied=true
	p.game.sfx.play("gloveshift",-14.97,.986)

func react(n,t:float):
	offered=false
	if t<OPEN or t>CLOSE and display<.001 and not active or replied and not active and display<.001:return
	var near:bool=aim_at(n)
	var clear:=not interrupted()
	for c in p.game.enemies:
		if c.state!=c.DEAD:clear=false
	if not replied and t<CLOSE and near and clear:
		offered=true
		if p.use_pressed:
			begin(t)
			offered=false
	display=move_toward(display,1. if offered else .0,.103)
	if not active:return
	elapsed=t-started
	if not clear or not near or elapsed>=SPAN:
		if elapsed<SPAN-.04:cancelled=true
		glove.visible=false
		active=false
		weight=.0
		return
	if elapsed>.367 and not noticed:
		noticed=true
		n.answered=t
	pose(elapsed)

func pose(time:float):
	var rise:=smoothstep(.049,.593,time)
	var drop:=smoothstep(1.634,SPAN,time)
	weight=rise*(1.-drop)
	var spread:=smoothstep(.061,.512,time)*(1.-smoothstep(1.616,2.184,time))
	var envelope:=smoothstep(.29,.64,time)*(1.-smoothstep(1.467,1.914,time))
	var swing:=sin(6.473*(time-.465)+.167*sin(3.66*time))
	swing+=.113*sin(12.961*(time-.465))
	direction=envelope*swing
	var d:=.536-.029*direction-.077*(1.-weight)
	var aspect:float=p.cam.get_viewport().get_visible_rect().size.aspect()
	var field:=d*tan(deg_to_rad(p.cam.fov)*.5)
	var at:=Vector2(-.464,.402)
	at.y=lerpf(2.117,.395,weight)+.047*direction
	at.x-=.113*(1.-weight)+.047*direction
	var target:=Vector3(at.x*field*aspect,-at.y*field,-d)
	var hand_size:=minf(1.177,field*4.682)
	# With a narrow angle of view, keep the wrist on the same side of the
	# image. A little forearm lag lets the fingers lead the motion.
	var elbow:=target+Vector3(-.171,-.346,.281)*hand_size
	var dorsal:=Vector3(-.173,.169,1.)
	var swing_basis:=Basis.from_euler(Vector3(.096+.053*direction,.128*direction-.158,
		.157+.292*direction-.263*(1.-weight)))
	var facing:=swing_basis*Basis(Vector3.BACK,PI)
	var bend:=lerpf(.396,.091,spread)+.048*direction
	glove.pose(target,elbow,dorsal,facing,bend,spread,hand_size,p.hp,.447*direction)
	if not reached and weight>.894:reached=true
	if absf(direction)>.374:
		if last_sweep*direction<.0:folds+=1
		last_sweep=direction

