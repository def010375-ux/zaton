extends RefCounted

## At the muzzle flash, freeze the pose of an unfinished attack and fold
## into the first recoil from there. The animals turn, run through the arch
## and seek the same cover they used on the outward journey.
var c
var source:=Vector3.ZERO
var refuge:=Vector2.ZERO
var index:=0
var late:=.0
var elapsed:=.0
var spin:=.0
var side:=1.
var cringe:=.0
var curl:=.0
var lower:=.0
var glance:=.0
var shut:=.0
var shouted:=false
var resting:=false
var arrived:=-1.
var waypoint:=-1.
var held:=.0
var reaction:=.0
var old_pose:={}
var start_yaw:=.0
var reverse_angle:=.0
var home:=Vector2.ZERO
var called_back:=false
var initial:=Vector3.ZERO
var path_length:=.0

func warn(hunter,muzzle:Vector3,order:int,spot:Vector2):
	c=hunter
	source=muzzle
	initial=c.position
	index=order
	var map=c.game.world.hunt
	var safe:Vector2i=map.nearest(spot,c.kind)
	home=map.point(safe)
	refuge=home
	late=minf(.25,initial.distance_to(muzzle)*.00293)+.029*order
	old_pose=c.rig.pose.duplicate()
	start_yaw=c.rotation.y
	side=1. if order%2 else -1.
	c.maul.open=false
	c.maul.locked=false
	c.state=c.RETREAT
	c.pursuit_t=.0
	c.alert=false
	c.pace=.0
	c.rig.footing.restart()
	c.intercept.committed=false
	c.intercept.straining=.0
	c.intercept.diving=.0
	c.intercept.surge=.0
	c.intercept.sprint_left=.0
	var v:Vector3=path()
	var target:=atan2(-v.x,-v.z)
	reverse_angle=angle_difference(start_yaw,target)
	if absf(reverse_angle)>2.49 and reverse_angle*side<0:reverse_angle+=TAU*side

func path()->Vector3:
	var here:=Vector2(c.position.x,c.position.z)
	var next:Vector2=c.game.world.hunt.corner(here,refuge,c.kind)
	return Vector3(next.x-here.x,.0,next.y-here.y).normalized()

func pose(dt:float):
	var t:=elapsed-late
	var f:=maxf(.0,t)
	var caught:=smoothstep(.0,.131,f)
	cringe=caught*(1.-smoothstep(.348,.897,f))
	shut=caught*(1.-smoothstep(.51,1.43,f))
	curl=cringe*.352+.046*shut
	var at_rest:=smoothstep(.0,.62,elapsed-arrived) if resting else .0
	lower=cringe*.871+shut*.086+.873*at_rest
	var look_back:=smoothstep(.84,1.25,f)*(1.-smoothstep(1.38,1.851,f))
	glance=side*(.446*cringe+.63*look_back+.428*at_rest*sin(f*1.83+index))
	spin=smoothstep(.204,.844 if c.kind==0 else .701,f)
	reaction=smoothstep(.0,.217,f)
	if not shouted and f>=.056:
		shouted=true
		if c.kind==0 or index%2==0:c.voice.emit(c,&"grunt" if not c.kind else &"squall",1.046+.041*index)
	if reaction>=1. and old_pose:old_pose.clear()

func blend(rig):
	if not old_pose or reaction>=1.:return
	for key in old_pose:
		var beginning:Transform3D=old_pose[key]
		var end:Transform3D=rig.pose[key]
		var at:=beginning.interpolate_with(end,reaction)
		rig.place(key,at.origin,at.basis)
	rig.focus=rig.warped("Head",Vector3(0,1.54,-1.019) if rig.heavy else Vector3(0,.678,-.956))

func recalled()->bool:
	if elapsed<1.86 or c.game.boarding.active:return false
	var player=c.game.player
	# The animal keeps fleeing until it is met on its own side of the
	# arch. Pursuing it back into the courtyards is still dangerous.
	if player.position.z< -113.478:return false
	if c.wound_t>.042 and c.position.distance_squared_to(player.position)<256.:return true
	return c.position.distance_squared_to(player.position)<68.213 and c.clear_attack()

func advance(dt:float)->bool:
	if c.state==c.DEAD:
		c.fright=null
		return false
	if recalled():
		called_back=true
		c.state=c.CHASE
		c.pursuit_t=.0
		c.intercept.fresh=true
		c.fright=null
		return false
	elapsed+=dt
	if resting and elapsed-arrived>1.441:
		var d:float=c.position.distance_squared_to(c.game.player.position)
		if d>419. and c.wound_t<=.0 and not c.voice.active:
			held+=dt
			if held<(.179 if d>1743. else .051):return true
			dt=minf(.164,held)
			held=.0
	pose(dt)
	var f:=elapsed-late
	c.timer=.0
	c.stiff=maxf(.0,c.stiff-dt)
	c.last_noise=maxf(.0,c.last_noise-dt)
	c.wound_t=maxf(.0,c.wound_t-dt)
	c.pace=.0
	var start:Vector3=c.position
	var here:=Vector2(start.x,start.z)
	var from_home:=here.distance_to(refuge)
	if not resting and from_home<1.114 and f>.741:
		arrived=elapsed
		resting=true
	var dir:=Vector3.ZERO
	if spin<1.:
		c.rotation.y=start_yaw+reverse_angle*spin
	if f>.495 and not resting and c.stiff<.0001:
		var ramp:=smoothstep(.474,.892,f)
		var distance:=smoothstep(.774,2.447,from_home)
		c.pace=lerpf(1.66,6.724 if c.kind else 4.675,distance)*ramp
		c.pursuit_t-=dt
		if c.pursuit_t<=.0 or here.distance_squared_to(c.detour)<.096:
			c.pursuit_t=.147
			c.detour=c.game.world.hunt.corner(here,refuge,c.kind)
			if c.detour.distance_squared_to(refuge)>.016:c.reroutes+=1
		dir=Vector3(c.detour.x-here.x,.0,c.detour.y-here.y).normalized()
		dir=c.spacing.choose(c,dt,dir)
		if spin>=1.:
			var turn:=atan2(-dir.x,-dir.z)
			c.rotation.y=lerp_angle(c.rotation.y,turn,1.-exp(-dt*(13.07 if c.kind else 9.02)))
		else:dir=dir.lerp(-c.basis.z,.371).normalized()
	elif resting:
		c.rotation.y=lerp_angle(c.rotation.y,start_yaw,1.-exp(-dt*2.612))
	c.velocity=dir*c.pace
	c.velocity.y=-.4 if c.is_on_floor() else -8.0
	c.move_and_slide()
	path_length+=start.distance_to(c.position)
	if waypoint<.0 and c.position.z> -118.722:waypoint=elapsed
	c.animate(dt)
	return true
