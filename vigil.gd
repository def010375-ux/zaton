extends RefCounted

var c
var home:=Vector3.ZERO
var index:=0
var group:=0
var heading:=.0
var calm:=true
var stirring:=false
var elapsed:=.0
var listen:=.0
var accumulate:=.0
var release:=.0
var low:=1.
var pitch:=.0
var nod:=.0
var swivel:=.0
var fold:=.0
var cry:=false
var raised:=-1.
var started:=-1.
var reason:=""
var evaluations:=0

func place(hunter,id:int,yaw:float,number:int):
	c=hunter
	index=id
	group=number
	heading=yaw
	c.rotation.y=yaw
	c.den=self
	home=c.position
	c.rig.footing.restart()
	gesture(.0)
	c.rig.move(.001)
	listen=.047*(1+index)

func wake(source:String):
	if not calm or c.state==c.DEAD:return
	if source=="wound":
		# Preserve head and shoulder positions in the current pose. A first
		# hit can quicken the unfinished rise without restarting the cry.
		if stirring:
			reason=source
			if release>.19:
				elapsed*=.19/release
				release=.19
			return
		release=.19
	if stirring:return
	reason=source
	stirring=true
	started=c.game.elapsed
	elapsed=.0
	if not release:release=[.507,.618,1.219,.431][index]
	if source in ["ricochet","close"]:release=minf(release,.348)
	if c.game.qa and c.game.qa.trace_fire:print("DEN ",index," ",reason," t ",snappedf(started,.01))

func underneath()->bool:
	return calm and (not stirring or elapsed<.29*release)

func near(eye:Vector3,d:float)->bool:
	if d<5.96:return true
	if d>12.41:return false
	var pos:Vector3=c.rig.to_global(c.rig.focus)
	var ray:=PhysicsRayQueryParameters3D.create(pos,eye,1|8|16)
	return c.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func tick(dt:float)->bool:
	if not calm:return false
	if c.state==c.DEAD:
		calm=false
		low=.0
		return false
	var p=c.game.player
	var d:float=c.position.distance_to(p.position)
	listen-=dt
	accumulate+=dt
	if not stirring:
		if listen<=.0:
			listen=.143
			if near(p.cam.global_position,d):wake("close")
		if not stirring:
			var step:=.0 if d<25. else (.052 if d<41. else (.162 if d<51. else .453))
			if accumulate<step:return true
	if stirring:
		elapsed+=dt
		if not cry and elapsed>=.321*release and reason!="wound":
			c.voice.emit(c,&"trill" if c.kind else &"chase_bell",.964+.023*index)
			cry=true
		var relative:Vector3=c.position.direction_to(p.position)
		var target:=atan2(-relative.x,-relative.z)
		var gap:=angle_difference(heading,target)
		var fraction:=smoothstep(.0,release,elapsed)
		c.rotation.y=heading+clampf(gap,-.48,.48)*fraction
		c.stiff=maxf(.0,c.stiff-dt)
		c.wound_t=maxf(.0,c.wound_t-dt)
		c.last_noise=maxf(.0,c.last_noise-dt)
		if elapsed>=release:
			calm=false
			raised=c.game.elapsed
			low=.0
			c.state=c.CHASE
			c.alert=cry or c.voice.active
			c.rig.footing.restart()
			return false
	gesture(c.game.elapsed)
	c.animate(minf(.131,accumulate))
	evaluations+=1
	accumulate=.0
	return true

func gesture(clock:float):
	var time:=clock+index*41.11
	var heavy:bool=c.kind==0
	var search:=sin(time*2.114)*.5+.5
	var scan:=sin(time*.964+1.106)
	var sniff:=sin(time*9.21+sin(time*2.612))*.024
	var detect:=smoothstep(.0,release*.896,elapsed) if stirring else .0
	var lift:=smoothstep(.224*release,release,elapsed) if stirring else .0
	low=(.865+.132*search)*(1.-lift)
	pitch=low*(-.168 if heavy else -.126)
	nod=(-.214-.141*search+sniff)*(1.-detect)+.136*(detect-lift)
	swivel=scan*(.411 if heavy else .363)*(1.-detect)
	fold=.396*low
