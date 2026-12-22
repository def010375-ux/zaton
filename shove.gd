extends RefCounted

## A compact two-handed guard. All poses are in camera metres, ahead of the
## common perspective scale. Keep both original grips and both elbows on the
## same slot. A fresh key press is needed for every effort.
const CHAMBER:=[Vector3(.269,-.061,-.347),Vector3(.303,-.106,-.286),Vector3(.281,-.113,-.285)]
const DRAW:=[Vector3(.253,.673,-.394),Vector3(.067,1.228,-.249),Vector3(.134,.801,-.346)]
const EXTEND:=[Vector3(.081,-.022,-.674),Vector3(.386,-.067,-.669),Vector3(.126,-.094,-.578)]
const FRONT:=[Vector3(.122,.623,-.561),Vector3(.044,1.298,-.092),Vector3(.142,.897,-.32)]
const TEMPO:=[1.168,.916,1.011]
const END:=.735
const PUSH_START:=.129
const PEAK:=.309
var requested:=false
var moving:=false
var index:=-1
var elapsed:=.0
var rest:=.0
var weight:=.0
var wind:=.0
var force:=.0
var advance:=.0
var blow:=.0
var efforts:=0
var checks:=0
var pressed:=0
var touches:=0
var knocked:=0
var rebuffed:=0
var panes:=0
var last_point:=Vector3.ZERO
var last_part:=&""
var first:=-1.
var struck:=-1.
var waiting:=-1
var air:=false
var stiffness:=.0
var at_contact:=.0

func want(p):
	if p.game.busy or p.game.boarding.active or p.game.stage==p.game.RESCUE:return
	if p.reload_time>.0 or p.rifle_burst>0 or p.equip_time>.0 or p.pump_time>.0:return
	if p.shot_time>.115 or p.primary or p.press or p.hp<=.0:return
	if moving or rest>.0:return
	requested=true

func enter(p):
	previous.clear()
	first=p.game.elapsed
	efforts+=1
	index=p.weapon
	moving=true
	elapsed=.0
	weight=.0
	struck=-1.
	last_part=&""
	air=false
	stiffness=.0
	at_contact=.0
	blow=.0
	advance=.0
	waiting=-1
	p.use_pressed=false

func step(p,dt:float):
	give_ground(dt)
	rest=maxf(.0,rest-dt)
	if requested:
		if not p.game.busy and p.reload_time<=.0 and p.equip_time<=.0 and p.rifle_burst==0 and not p.press and not p.primary:
			enter(p)
		requested=false
	if not moving:return
	elapsed+=dt*TEMPO[index]
	wind=smoothstep(.0,.176,elapsed)
	force=smoothstep(PUSH_START,PEAK,elapsed)*(1.-smoothstep(.341,.694,elapsed))
	weight=wind*(1.-smoothstep(.364,END,elapsed))
	advance=.0 if struck<.0 else maxf(.0,elapsed-struck)
	blow=smoothstep(.0,.038,advance)*(1.-smoothstep(.042,.267,advance))
	if stiffness>.0:
		# Brake and recoil against a solid surface. Keep following through
		# when the frame gives way, as it does on a glass strike.
		var brake:=smoothstep(.0,.046,advance)*stiffness
		force=minf(force,lerpf(1.,maxf(.0,at_contact-.315),brake))
		weight*=1.-stiffness*smoothstep(.102,.381,advance)
	if not air and elapsed>.096:
		air=true
		whoosh(p)
	if elapsed>=END:
		moving=false
		rest=.16
		weight=.0
		if waiting>=0:p.select_weapon(waiting)
		waiting=-1

func view(p):
	if not moving:return
	var tilt:=weight*(.051*force-.044)
	p.head.rotation.x+=weight*(.032-.062*force)+blow*.043
	p.cam.rotation.y+=tilt*.54+blow*.024
	p.cam.rotation.z+=weight*(.041-.068*force)+blow*.047

func pose(p,a:Node3D):
	if not moving:return
	var lift:Vector3=CHAMBER[index].lerp(EXTEND[index],force)
	var lean:Vector3=DRAW[index].lerp(FRONT[index],force)
	var bow:=sin(PI*smoothstep(.108,.332,elapsed))
	var settle:=weight*smoothstep(.321,.571,elapsed)
	lift+=Vector3(.024,-.061,-.049)*settle
	lean+=Vector3(-.311,-.321,-.162)*settle
	lift+=Vector3(.011,.017,.106)*blow+Vector3(-.026,.061,.0)*bow
	lean+=Vector3(.138,-.178,-.18)*blow+Vector3(-.03,.099,-.187)*bow
	var guard:=Transform3D(Basis.from_euler(lean),lift)
	a.transform=a.transform.interpolate_with(guard,weight)
	if elapsed>.174 and elapsed<.379 and struck<.0:probe(p,a)

func whoosh(p):
	var db:float=[-13.31,-11.762,-12.482][index]
	var pitch:=.997+.058*cos(7.434*efforts)-.034*sin(3.21*efforts)
	p.game.sfx.play("thrust"+str(index*2+efforts%2),db,pitch)

func knock(p,mode:int):
	# A glancing scrape stays high and quick. A direct stop against
	# bone or a kicking limb brings the wood and sling back into the mix.
	var id:=mode*3+index
	var solid:=smoothstep(.156,.302,struck)
	var angle:float=absf(report.dir.dot(report.normal))
	var amount:=solid*(.69+.31*angle)
	var hard:=mode==2
	if not hard:amount=clampf(amount*report.scale,.16,1.)
	var pitch:=1.154-.246*amount+.113*sin(efforts*1.715+float(id)*1.33)
	var db:=(-6.19 if not hard else -7.46)-4.31*(1.-amount)
	var sound=p.game.sfx.at("check"+str(id),last_point,db,pitch,3.217)
	if sound:sound.max_distance=42.
	if not hard and report.collider.state==report.collider.WINDUP and not report.collider.maul.spent:
		var tug:float=clampf(.96+.127*cos(efforts*1.243)+.117*(1.-amount),.811,1.22)
		p.game.sfx.play("strapboot"+str((index+efforts)%4),-16.47,tug)
		if amount>.783:p.game.sfx.play("coat_settle",-20.6,1.37-.219*amount)

const WALL:=1|16
const CONTACTS:=[
	[Vector3(.022,.02,-.249),Vector3(-.037,-.015,-.16),Vector3(-.043,-.102,-.081),Vector3(-.041,-.044,-.21),Vector3(.022,.068,-.16)],
	[Vector3(.0,.018,-.53),Vector3(.0,.024,-.79),Vector3(.0,.029,-.27),Vector3(.008,-.081,-.468),Vector3(.046,.016,-.074)],
	[Vector3(.003,.022,-.432),Vector3(.02,.022,-.681),Vector3(.0,.051,-.292),Vector3(.02,-.056,-.442),Vector3(.02,.065,-.136)]]
var previous:=PackedVector3Array()
var aim:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.FORWARD,WALL)
var sampled:=0
var farthest:=.0
var strength:=.0
var report:={}

# Sweep several points along the actual fore-end, depending on the weapon.
# A thin ray from the eye to each point also protects against striking
# through a pane or a door reveal in the middle of a fast turn.
func sweep(p,origin:Vector3,target:Vector3,limit:float)->Dictionary:
	var delta:=target-origin
	var length:=delta.length()
	if length<.001:return {}
	var dir:=delta/length
	length=minf(length,limit)
	aim.from=origin
	aim.to=origin+dir*length
	aim.hit_from_inside=true
	var impact:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(aim)
	var current:=origin.distance_to(impact.position) if impact else length
	for beast in p.game.enemies:
		if beast.state==beast.DEAD or not beast.visible:continue
		if beast.position.distance_squared_to(p.position)>16.:continue
		var point:Dictionary=beast.zones.ray(beast.rig,origin,dir,current)
		sampled+=1
		if point:
			current=origin.distance_to(point.position)
			impact=point
	checks+=1
	if not impact:return {}
	impact.dir=dir
	impact.depth=current
	return impact

func probe(p,slot:Node3D):
	var axis:Basis=p.cam.global_basis
	var eye:Vector3=p.cam.global_position
	var mat:=Transform3D(axis,eye)*slot.transform
	var best:=INF
	var found:={}
	var chain:=PackedVector3Array()
	var thrust:=smoothstep(.162,.287,elapsed)
	var padding:=lerpf(.044,.27,thrust)
	var points:Array=CONTACTS[index]
	for i in points.size():
		var marker:Vector3=mat*points[i]
		var outgoing:=eye.direction_to(marker)
		var guard:=marker+outgoing*.073-axis.z*padding
		farthest=maxf(farthest,eye.distance_to(guard))
		chain.append(guard)
		# The front face is always visible to the player. A line to
		# the contact is mandatory, even during sideways movement.
		var hit:=sweep(p,eye,guard,best)
		if hit and hit.depth<best:
			best=hit.depth
			found=hit
		if i>=previous.size():continue
		var prev:=previous[i]
		if prev.distance_squared_to(guard)<.0044:continue
		var side:=sweep(p,prev,guard,1.53)
		if side and eye.distance_squared_to(side.position)<best*best:
			var end:Vector3=side.position
			var occlusion:=sweep(p,eye,end+eye.direction_to(end)*.031,1.451)
			if not occlusion:continue
			if eye.distance_squared_to(occlusion.position)>best*best:continue
			best=occlusion.depth
			found=occlusion
	previous=chain
	if found:contact(p,found)

var victim
var travel:=Vector3.ZERO
var shove_t:=.0
var backward:=.0
var shifted:=.0

func give_ground(dt:float):
	if not is_instance_valid(victim):return
	if victim.state==victim.DEAD or victim.state==victim.STAGED or shove_t>.256:
		victim=null
		return
	var f:=smoothstep(.0,.247,shove_t)
	shove_t+=dt
	var g:=smoothstep(.0,.247,shove_t)
	var at:Vector3=victim.position
	var bump=victim.move_and_collide(travel*(g-f))
	var change:Vector3=victim.position-at
	shifted+=change.length()
	backward+=change.dot(travel.normalized())
	if bump:victim=null

func contact(p,hit:Dictionary):
	struck=elapsed
	pressed+=1
	last_point=hit.position
	report=hit
	var body=hit.collider
	var world=p.game
	at_contact=force
	if body.has_method("wound"):
		stiffness=.538 if body.kind==0 else .293
		last_part=hit.part
		knock(p,1 if hit.plate else 0)
		var forward:Vector3=hit.dir
		var impact:float=[25.,38.,32.][index]*lerpf(.72,1.,smoothstep(.139,.264,struck))
		strength=impact*clampf(hit.scale,.813,1.26)
		hit.force=strength
		var arriving:bool=body.state==body.WINDUP and not body.maul.spent
		body.wound(hit,forward)
		world.impact(hit,forward,true,true)
		touches+=1
		world.hit_time=.146
		if body.state==body.DEAD:
			knocked+=1
			return
		if body.state==body.STAGED or body.entrance and body.entrance.active:return
		if arriving:
			body.maul.spent=true
			body.maul.open=false
			body.attack_count+=1
			body.state=body.RECOVER
			body.timer=.947 if body.kind else .815
			body.intercept.committed=false
			body.intercept.lunge=false
			rebuffed+=1
		var away:Vector3=body.position-p.position
		away.y=.0
		if away.length_squared()<.045:return
		if body.state not in [body.WINDUP,body.RETREAT]:
			body.stiff=maxf(body.stiff,.337 if body.kind else .277)
			victim=body
			shove_t=.0
			travel=away.normalized()*(.592 if body.kind else .246)
			if not arriving:travel*=.724
	elif body.has_method("fracture"):
		last_part=&"glass"
		knock(p,2)
		body.fracture(hit.position,hit.dir,false)
		panes+=1
	else:
		stiffness=1.
		last_part=&"wall"
		knock(p,2)
