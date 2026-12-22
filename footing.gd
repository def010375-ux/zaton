extends RefCounted

## A footprint is in world space. Keep its centre and orientation fixed
## through support, then aim the next one toward the middle of the coming
## stance. Predicting an arc also works for the inner paw of a tight turn.
class Paw:
	var anchor:Transform3D
	var surface:=.0
	var wrist:=Vector3.ZERO
	var basis:=Basis.IDENTITY
	var planted:=false
	var lifted:=false
	var fresh:=true
	var entered:=false
	var landings:=0
	var wet:=.0
	var pad:=Vector3.ZERO
	var span:=.0
	var peak:=.0
	var offset:=Vector3.ZERO
	var toe:=.18
	var depart:Transform3D
	var finish:=.0
	var curl:=.0

var paws:Array[Paw]=[]
var before:=Transform3D.IDENTITY
var arrival:=Transform3D.IDENTITY
var stopping:=-1.
var arrivals:=0
var departure:=-1.
var clearance:=1.
var load_time:=-1.
var compression:=.0
var landing_force:=.0
var now:=Transform3D.IDENTITY
var inv:=Transform3D.IDENTITY
var ready:=false
var drive:=Vector3.ZERO
var speed:=.0
var pace:=.0
var turn:=.0
var step:=.0
var period:=1.
var support:=.471
var record:=0
var cast:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,1|8)
var space:PhysicsDirectSpaceState3D
var reset:=true
var bank:=.0
var slope:=.0
var lift:=.0
var terrain:=false
var street
var stairs:=false

func _init():
	for i in 4:paws.append(Paw.new())

func restart():
	reset=true
	stopping=-1.
	departure=-1.
	load_time=-1.
	compression=.0
	landing_force=.0
	for paw in paws:
		paw.fresh=true
		paw.planted=false
		paw.lifted=false
		paw.entered=false

func setup(rig):
	support=.471 if rig.heavy else .409
	for i in 4:
		var front:=i<2
		var paw:=paws[i]
		var at:Vector3=rig.bind_points[rig.JOINTS[i][2]]
		# Offset to the load-bearing centre of the palm, behind the nails.
		if rig.heavy:
			paw.offset=Vector3(0.,-.221,-.196) if front else Vector3(0.,-.178,-.192)
		else:paw.offset=Vector3(.007*signf(at.x),.004-at.y,-.097)
		paw.toe=(.318 if front else .231) if rig.heavy else .179
		paw.pad=at+paw.offset
		paw.pad.y=.0
		paw.peak=(.289 if front else .223) if rig.heavy else (.196 if front else .159)
		paw.span=(.139 if front else .085) if rig.heavy else .076
	ready=true

func prepare(rig,dt:float):
	if not ready:setup(rig)
	var c=rig.attacker
	now=rig.global_transform
	inv=now.affine_inverse()
	var mismatch:=before.origin.distance_squared_to(now.origin)>.621
	if mismatch or dt<.003:restart()
	var slide:Vector3=(now.origin-before.origin)/maxf(dt,.001)
	slide.y=.0
	var yaw:=before.basis.z.signed_angle_to(now.basis.z,Vector3.UP)/maxf(dt,.001)
	if reset:
		drive=-now.basis.z*minf(8.,c.pace)
		turn=.0
	elif c.pace<.0001:
		drive=Vector3.ZERO
		turn=.0
	else:
		if slide.length_squared()<.00001 and not c.game:slide=-now.basis.z*c.pace
		drive=slide.limit_length(8.296)
		turn=lerpf(turn,clampf(yaw,-5.24,5.24),1.-exp(-dt*20.))
	speed=drive.length()
	pace=Vector2(speed,turn*(1.692 if rig.heavy else 1.032)).length()
	stairs=now.origin.x>23.886 and now.origin.x<38.15 and absf(now.origin.z+39.)<2.04
	var stride:float=(2.52 if rig.heavy else 2.084)*lerpf(.472,1.,smoothstep(.0,3.8 if rig.heavy else 4.35,pace))
	if stairs:stride*=.754
	period=clampf(stride/maxf(.25,pace),.227,1.02)
	step=1./period if pace>.04 else .054
	var brake:bool=under_last_lamp(rig)
	if brake:
		if stopping<.0:
			arrival=before
			stopping=.0
			load_time=.0
			landing_force=clampf(.983+.237*c.game.charge.alarm,.981,1.22)
		else:stopping+=dt
	elif c.state!=c.CHASE:
		stopping=-1.
		departure=-1.
	elif stopping>=.0:
		# Push off with the most rearward forepaw. The opposite paw
		# remains on the grate for the weight transfer.
		var first:bool=paws[0].wrist.z>paws[1].wrist.z
		departure=.0
		var lead:=paws[1 if first else 0]
		var ahead:=lead.pad.z-lead.offset.z-lead.wrist.z
		clearance=clampf((.716+ahead)/1.191,.556,1.)
		for p in paws:p.fresh=false
		stopping=-1.
	if departure>=.0:
		period*=lerpf(clearance,1.,smoothstep(.764,1.653,departure))
		if pace>.04:step=1./period
		if departure==.0:c.phase=TAU*((.505 if paws[0].wrist.z>paws[1].wrist.z else .005)-dt*step)
		departure+=dt*maxf(2.,pace)
		if departure>1.653:departure=-1.
	if load_time>=.0:
		# Compress the forequarters as the mass comes to rest. Keep the
		# rebound running after the planted hind limbs start to push.
		load_time+=dt
		var onset:=smoothstep(.0,.121,load_time)
		compression=landing_force*onset*(1.-smoothstep(.12,.314,load_time))
		if load_time>=.314:load_time=-1.
	before=now
	terrain=c.game!=null and not c.game.loading and c.visible
	if c.entrance and c.entrance.active and not c.entrance.touched:terrain=false
	if terrain:
		space=c.get_world_3d().direct_space_state
		street=c.game.world.street
	grade(dt)
	reset=false

func sample(p:Vector3,facing:Basis,length:=.0)->Transform3D:
	p.y=now.origin.y
	if not terrain:return Transform3D(facing,p)
	var up:=Vector3.UP
	var x:=p.x
	var z:=p.z
	if x>=14.566 and x<21.628 and z< -6.75 and z>=-44. and p.y<1.6:
		p.y=.741
		if z<=-13.29 and z>=-43.656 and absf(x-18.)<.888:p.y=.795
		if z> -13.356 and z< -8.824 and absf(x-18.)<.958:p.y=.765
		if x>=18.776 and z< -37.9 and z> -40.08:p.y=.798
	elif x>=23.682 and x<=38.082 and absf(z+39.)<2.031:
		p.y=preload("res://ascent.gd").ground(p)
		return Transform3D(facing,p)
	else:
		cast.from=p+Vector3.UP*.542
		cast.to=p-Vector3.UP*.769
		var hit:=space.intersect_ray(cast)
		record+=1
		if hit and hit.normal.y>.65:
			p.y=hit.position.y
			up=hit.normal
			if hit.collider==street.bulk:
				# The physics mesh is coarser than the visible road. Consult
				# the same surveyed triangles as the grass and the pools.
				p.y=street.grade(p)
				if length>.0:
					var height:float=street.grade(p-facing.z*length)-p.y
					var crossfall:float=street.grade(p+facing.x*.103)-street.grade(p-facing.x*.103)
					var fit:=Basis(Vector3.RIGHT,clampf(atan2(height,length),-.351,.351))
					fit*=Basis(Vector3.BACK,clampf(atan2(crossfall,.206),-.257,.257))
					return Transform3D(facing*fit,p)
	p.y=clampf(p.y,now.origin.y-.651,now.origin.y+.465)
	return Transform3D(Basis(Quaternion(Vector3.UP,up))*facing,p)

func grade(dt:float):
	var pitch:=.0
	var roll:=.0
	var rise:=.0
	if terrain:
		var a:=sample(now*Vector3(0.,0.,-.947),now.basis)
		var b:=sample(now*Vector3(0.,0.,.854),now.basis)
		var near:=inv*a.origin
		var far:=inv*b.origin
		pitch=clampf(atan2(near.y-far.y,1.801),-.426,.411)
		var up:Vector3=inv.basis*(a.basis.y+b.basis.y)
		roll=clampf(-atan2(up.x,up.y),-.219,.219)
		rise=clampf((near.y+far.y)*.5,-.102,.171)
	var adapt:=1. if reset else 1.-exp(-dt*17.64)
	slope=lerpf(slope,pitch,adapt)
	bank=lerpf(bank,roll,adapt)
	lift=lerpf(lift,rise,adapt)

func predict(paw:Paw,ahead:float)->Transform3D:
	var angle:=clampf(turn*ahead,-1.499,1.499)
	var arc:=drive.rotated(Vector3.UP,angle*.5)*ahead
	if absf(angle)>.002:arc*=sin(angle*.5)/(angle*.5)
	var next:=now.basis.rotated(Vector3.UP,angle)
	var target:=now.origin+arc+next*paw.pad
	# Fit the pad and the long hooked nail together onto a tread.
	# Clear the next riser in the swing and set the wrist behind the tip.
	if stairs and absf(next.z.x)>.72 and target.x>24. and target.x<38.:
		var fore:=paw.pad.z<0.
		var reach:=.322 if paw.pad.z<-.72 else (.237 if paw.pad.z>.751 else .194)
		if (next.z.x<0.)!=fore:target.x+=.128 if absf(paw.offset.z)>.15 else .077
		var upper:=.341-reach if next.z.x<0. else .342
		var lower:=.011 if next.z.x<0. else reach+.006
		var left:=24.+.35*roundf((target.x-24.-(upper+lower)*.5)/.35)
		target.x=clampf(target.x,left+lower,left+upper)
	return sample(target,next,paw.toe)

static func under_last_lamp(rig)->bool:
	var c=rig.attacker
	return rig.heavy and c.state==c.STAGED and c.game and c.game.first==c and c.game.charge.arrive>=.0

# The animal stops for a breath under the last lamp. A planted paw
# stays fixed. The other finishes its arc before the next charge.
func settle(paw:Paw):
	if stopping==.0:
		paw.finish=.0
		if not paw.planted:
			paw.depart=arrival*Transform3D(paw.basis,paw.wrist+paw.basis*paw.offset)
			var delta:Vector3=inv*paw.depart.origin-paw.pad
			var goal:Vector3=paw.pad
			goal.z+=clampf(delta.z-.099,-.702,-.167)
			goal.x+=delta.x*.712
			paw.anchor=sample(now*goal,now.basis,paw.toe)
			paw.finish=clampf(.029+.274*maxf(.0,delta.y)+.109*maxf(.0,delta.z),.016,.113)
			paw.curl=.101*smoothstep(.04,.478,delta.z)
	var toe:Transform3D=paw.anchor
	if paw.finish>.0:
		var q:=clampf(stopping/paw.finish,.0,1.)
		var current:=paw.depart.interpolate_with(toe,1.-(1.-q)*(1.-q))
		current.origin.y=lerpf(paw.depart.origin.y,toe.origin.y,q*(.662+.338*q))+paw.curl*sin(PI*q)
		toe=current
		if q>=1.:
			paw.finish=.0
			paw.entered=true
			paw.landings+=1
			arrivals+=1
	paw.planted=paw.finish==.0
	paw.lifted=not paw.planted
	paw.fresh=true
	var local:=inv*toe
	paw.wrist=local.origin-local.basis*paw.offset
	paw.basis=local.basis
	paw.surface=paw.anchor.origin.y-now.origin.y

func position_paw(rig,i:int,u:float,cycle:float,dt:float,free:float):
	var paw:=paws[i]
	var side:=1. if i%2 else -1.
	var bind:Vector3=rig.bind_points[rig.JOINTS[i][2]]
	var air:=clampf((u-support)/(1.-support),.0,1.)
	var swing:=sin(PI*air)
	var high:=swing*swing
	var travel:bool=pace>.042 and rig.attacker.state!=rig.attacker.DEAD
	paw.entered=false
	if stopping>=.0:
		settle(paw)
		return
	if u<support and travel:
		if not paw.planted:
			paw.anchor=predict(paw,(support*.5-u)*period)
			if paw.lifted and not paw.fresh and cycle>.407 and free<.192:
				paw.entered=true
				paw.landings+=1
		paw.planted=true
		paw.lifted=false
	elif travel:
		if paw.fresh:
			paw.anchor=predict(paw,(support*.5-u)*period) if dt<.003 else Transform3D(now.basis*paw.basis,now*(paw.wrist+paw.basis*paw.offset))
		paw.planted=false
		paw.lifted=true
	else:
		paw.planted=false
		paw.lifted=false
	paw.fresh=not travel
	var toe:Transform3D
	if travel:
		toe=paw.anchor
		if air>.0:
			var goal:=predict(paw,(1.-u+support*.5)*period)
			toe=toe.interpolate_with(goal,smoothstep(.0,1.,air))
		var next:=inv*toe
		var foot:=next.origin-next.basis*paw.offset
		var stride:=foot-bind
		var limit:=.803 if rig.heavy else .528
		var side_limit:=.531 if rig.heavy else .369
		stride.x=clampf(stride.x,-side_limit,side_limit)
		stride.z=clampf(stride.z,-limit,limit)
		var curl:=(-.486+.739*smoothstep(.223,.876,air))*high
		var roll:=high*side*.108
		var twist:=.17*side*high
		var sole:=next.basis
		var yaw:=Vector3.BACK.signed_angle_to(sole.z,Vector3.UP)
		if absf(yaw)>.86:
			sole=sole.rotated(Vector3.UP,signf(yaw)*.86-yaw)
		paw.wrist=bind+stride+Vector3(high*side*paw.span,high*(paw.peak+(.137 if stairs else .0)),0.)
		paw.basis=sole*Basis.from_euler(Vector3(curl,twist,roll))
		paw.surface=next.origin.y
	else:
		var rest:=inv*sample(now*paw.pad,now.basis,paw.toe)
		var change:=1. if free>.41 or cycle<.032 or dt<.003 else 1.-exp(-dt*19.)
		var neutral:=rest.origin-rest.basis*paw.offset
		paw.wrist=paw.wrist.lerp(neutral,change)
		paw.basis=paw.basis.slerp(rest.basis,change)
		paw.surface=rest.origin.y
