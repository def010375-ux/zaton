extends RefCounted

## Each attack has a committed direction and one damaging arc. Follow the
## exact joints driving the mesh. Test relative motion so a fast sideways
## step cannot slip between physics frames and a dodge can clear the arc.
const SCATTER:=.241
const CLAW_Z:=-1.204
const PLAYER_BOTTOM:=Vector3.UP*.33
const PLAYER_TOP:=Vector3.UP*1.50
const BODY_RADIUS:=.32
var previous:=PackedVector3Array()
var present:=PackedVector3Array()
var radii:=PackedFloat32Array()
var open:=false
var spent:=false
var locked:=false
var heading:=.0
var at:=Vector3.ZERO
var touch:=Vector3.ZERO
var separation:=INF
var location:=Vector3.ZERO
var clip:=Vector3.ZERO
var relative:=Vector3.ZERO
var key:=&""
var attempts:=0
var contacts:=0
var dodges:=0
var samples:=0
var deflected:=0
var early:=.0
var closest:=INF
var whoosh:=false
var passes:=0
var air:AudioStreamPlayer3D
var phase_at:=1.
var whoosh_at:=Vector3.ZERO

func begin(c):
	open=true
	whoosh=false
	locked=false
	spent=false
	at=c.game.player.position
	heading=c.rotation.y
	key=&"HandL" if c.attack_count%2==0 else &"HandR"
	if c.kind!=0:key=&"Jaw"
	attempts+=1
	previous.clear()
	present.clear()
	separation=INF
	closest=INF
	early=.0

func follow(c,desired:float)->float:
	var commit:=.286 if c.kind==0 else .271
	if not locked and c.timer>commit:
		heading=lerp_angle(c.rotation.y,desired,1.-exp(-(c.timer-commit)*.764-.052))
	else:
		locked=true
	return heading

func sample(point:Vector3,radius:float):
	present.append(point)
	radii.append(radius)

func paw(rig):
	var s:float=-1. if key==&"HandL" else 1.
	for j in [-1,0,1]:
		var nail:=Vector3(.93*s+SCATTER*j,.001,CLAW_Z+.072*absf(j))
		var knuckle:=Vector3(.93*s+.168*j,.174,-.96+.045*absf(j))
		sample(rig.warped(key,nail),.038)
		sample(rig.warped(key,knuckle.lerp(nail,.57)+Vector3(.0,.053,-.046)),.063)
		sample(rig.warped(key,knuckle),.081)
	sample(rig.warped(key,Vector3(.93*s,.179,-.781)),.147)
	sample(rig.warped(key,Vector3(.93*s,.224,-.69)),.139)
	var arm:=&"ForeL" if key==&"HandL" else &"ForeR"
	var a:Vector3=rig.joint_at(arm)
	var b:Vector3=rig.joint_at(key)
	sample(b.lerp(a,.27),.156)
	sample(b.lerp(a,.53),.187)
	sample(b.lerp(a,.81),.217)

func teeth(rig):
	for side in [-1.,1.]:
		sample(rig.warped(&"Head",Vector3(.068*side,.598,-1.329)),.055)
		sample(rig.warped(&"Head",Vector3(.126*side,.594,-1.214)),.048)
		sample(rig.warped(&"Head",Vector3(.152*side,.612,-1.046)),.059)
		sample(rig.warped(&"Jaw",Vector3(.069*side,.597,-1.308)),.048)
		sample(rig.warped(&"Jaw",Vector3(.118*side,.586,-1.144)),.057)
	sample(rig.warped(&"Head",Vector3(.0,.625,-1.338)),.056)
	sample(rig.warped(&"Jaw",Vector3(.0,.588,-1.304)),.044)

func tick(c):
	if not open:return
	var active:bool=c.state==c.WINDUP
	if not active and c.state!=c.RECOVER:
		open=false
		return
	var delay:float=-c.timer if active else ((1.05 if c.kind==0 else .96)-c.timer)
	if delay>=(-.154 if c.kind==0 else -.132):cut_air(c,delay)
	if delay>(.108 if c.kind==0 else .148):
		if not spent:dodges+=1
		open=false
		return
	if delay<-.164 or spent:return
	inspect(c,delay)

func cut_air(c,delay:float):
	var rig=c.rig
	var point:Vector3=rig.warped(&"Head",Vector3(.0,.651,-1.238)) if c.kind else rig.warped(key,Vector3(-.93 if key==&"HandL" else .93,.046,-1.002))
	whoosh_at=rig.to_global(point)
	if not whoosh:
		whoosh=true
		passes+=1
		phase_at=delay
		var style:int=(2 if c.kind else 0)+((attempts-1)%2 if c.kind else (1 if key==&"HandR" else 0))
		air=c.game.sfx.at("rush"+str(style),whoosh_at,-13.271 if c.kind else -10.14,1.-.068*c.tilt,1.437)
	elif is_instance_valid(air):
		air.global_position=whoosh_at

func inspect(c,delay:float):
	var rig=c.rig
	var player=c.game.player
	var current:Vector3=player.position
	var motion:=current-at
	present.clear()
	radii.clear()
	if c.kind==0:paw(rig)
	else:teeth(rig)
	var tr:Transform3D=rig.global_transform
	var a:=current+PLAYER_BOTTOM
	var b:=current+PLAYER_TOP
	var best:=INF
	var slot:=-1
	var strike:=Vector3.ZERO
	var border:=Vector3.ZERO
	var speed:=Vector3.ZERO
	for i in present.size():
		var end:=tr*present[i]
		var begin:=previous[i]+motion if previous.size()==present.size() else end
		var pair:=Geometry3D.get_closest_points_between_segments(begin,end,a,b)
		var d:=pair[0].distance_to(pair[1])-BODY_RADIUS-radii[i]
		samples+=1
		present[i]=end
		if d>=best:continue
		best=d
		slot=i
		strike=pair[0]
		border=pair[1]
		speed=end-begin
	previous=present.duplicate()
	at=current
	closest=minf(closest,best)
	if best>.0 or slot<0:return
	# A piece of wall, car or intact pane can still shield the player even
	# when the tip of a long limb would mathematically overlap the body.
	if not c.clear_attack():
		deflected+=1
		return
	var origin:Vector3=rig.to_global(rig.joint_at(&"Head" if c.kind else (&"ArmL" if key==&"HandL" else &"ArmR")))
	var q:=PhysicsRayQueryParameters3D.create(origin,border,1|4|8|16,[c.get_rid()])
	q.hit_from_inside=true
	var obstacle:Dictionary=c.get_world_3d().direct_space_state.intersect_ray(q)
	if obstacle:
		deflected+=1
		clip=obstacle.position
		return
	contacts+=1
	early=delay
	touch=strike
	location=border+(strike-border).normalized()*BODY_RADIUS
	relative=speed*60.
	spent=true
	separation=best
	player.take_damage(30 if c.kind==0 else 18,c.position,self)


## Project only the incoming component against the front of a live animal.
## A sliding step stays free and all displacement passes through normal
## character motion, including when the player's back is against a wall.
static func separate(player,dt:float):
	if player.game.enemies.is_empty():return
	for c in player.game.enemies:
		if not c.visible:continue
		if c.state==c.DEAD:
			c.collapse.skirt(c,player,dt)
			continue
		var offset:Vector3=player.position-c.position
		if absf(offset.y)>1.52:continue
		offset.y=.0
		var length:=offset.length()
		if length>2.267 or length<.001:continue
		var axis:=offset/length
		var facing:float=-c.basis.z.dot(axis)
		var shield:=smoothstep(.275,.99,facing)
		var clearance:=lerpf(1.05,2.014,shield) if c.kind==0 else lerpf(.781,1.796,shield)
		var approach:float=player.velocity.dot(axis)
		var cap:=minf((clearance-length)/maxf(dt,.001),2.665)
		if approach>=cap:continue
		if not c.clear_attack():continue
		player.velocity+=axis*(cap-approach)


## During the downswing bend the elbow as the wrist passes the front of
## the player's face. Let the swipe finish below the chin. Reuse the same
## landmarks as the damage pass so the rendered hand and its path agree.
func clearance(rig)->float:
	var face:Vector3=rig.to_local(rig.attacker.game.player.cam.global_position)
	if absf(face.x)>.979 or face.z>-.842:return .0
	present.clear()
	radii.clear()
	paw(rig)
	var shift:=.0
	for j in 11:
		var s:=present[j]-face
		var radius:=radii[j]+.102
		var planar:=Vector2(s.x,s.y).length()
		var falloff:=1.-smoothstep(radius,radius+.246,planar)
		var gap:=sqrt(maxf(.0,radius*radius-planar*planar))
		var limit:=maxf(.031,gap)
		shift=maxf(shift,falloff*(limit-s.z))
	return clampf(shift,.0,.89)

## At a dead end the player can be unable to yield even by one centimetre.
## Limit the last part of the leap against the eye, including the upper
## muzzle and nasal ridges above the tooth row. The paws remain independent.
func muzzle(rig)->float:
	var face:Vector3=rig.to_local(rig.attacker.game.player.cam.global_position)
	if absf(face.x)>.743 or face.z>-.748 or face.z< -2.146:return .0
	present.clear()
	radii.clear()
	teeth(rig)
	for s in [-1,1]:
		sample(rig.warped(&"Head",Vector3(.058*s,.658,-1.301)),.084)
		sample(rig.warped(&"Head",Vector3(.076*s,.67,-1.166)),.107)
		sample(rig.warped(&"Head",Vector3(.084*s,.699,-.98)),.138)
		sample(rig.warped(&"Jaw",Vector3(.066*s,.543,-1.29)),.078)
	var recoil:=.0
	for i in present.size():
		var v:=present[i]-face
		var r:=radii[i]+.107
		var d:=Vector2(v.x,v.y).length()
		var ease:=1.-smoothstep(r,r+.236,d)
		var room:=sqrt(maxf(.00188,r*r-.566*d*d))
		recoil=maxf(recoil,(room-v.z)*ease)
	return clampf(recoil,.0,.761)
