extends RefCounted

## Transfer the final stride and the entire volley to the centre of mass.
## Keep the body on the ground the feet used. A window leap hands control
## to this solver only after landing outside. A kill inside stays in 705.
var force:=Vector3.ZERO
var torque:=.0
var frame:=-1
var launched:=false
var held:=false
var sill:=false
var heavy:=false
var drive:=Vector3.ZERO
var flank:=1.
var turning:=.0
var tumble:=Vector3.ZERO
var impulse:=.0
var begins:=Vector3.ZERO
var arrives:=.48
var active:=false
var struck:=false
var obstruction:=false
var splashes:=0
var shifted:=.0
var before:=.0
var sweep:=PhysicsShapeQueryParameters3D.new()
var elevation:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,1|8)
var speed:=.0
var braked:=false
var carried:=Vector3.ZERO

func impulse_at(c,point:Vector3,dir:Vector3,power:float):
	if launched:return
	var now:=Engine.get_physics_frames()
	if now!=frame:
		frame=now
		force=Vector3.ZERO
		torque=.0
	var arm:Vector3=point-c.position
	force+=dir*power
	torque+=arm.cross(dir).y*power

func initialize(c):
	if launched:return
	launched=true
	held=c.entrance and c.entrance.fell_in
	heavy=c.kind==0
	begins=c.position
	drive=c.rig.footing.drive
	if c.entrance and c.entrance.active:
		drive=c.entrance.bus.global_basis*c.entrance.SPEED*c.entrance.weight
	drive.y=.0
	if held:drive=Vector3.ZERO
	speed=drive.length()
	var shot:=force.limit_length(157.)
	shot.y=.0
	impulse=smoothstep(.0,143.,shot.length())
	carried=drive
	# Only the component transmitted through the forequarters moves
	# the whole animal. A planted giant absorbs more in the shoulder.
	var recoil:=lerpf(.0084,.0168,smoothstep(.259,4.,speed)) if heavy else .0289
	drive+=shot*recoil
	# The animal has its shoulders wedged in the pressure door.
	# Its hind feet slip back on the wet sill when its grip fails.
	if heavy and c.position.x<11.784 and absf(c.position.z+9.85)<1.86 and c.position.y<1.6:
		sill=true
		drive.x=maxf(drive.x,4.91*(11.897-c.position.x))
	drive=drive.limit_length(9.46 if heavy else 8.86)
	turning=clampf(torque*(.0167 if heavy else .024),-1.621,1.621)
	flank=1. if c.tilt>=.0 else -1.
	var shove:=Vector3(c.basis.x)
	var across:float=shove.dot(shot)
	if absf(across)>19.:flank=signf(across)
	if heavy and c.position.y<1.6 and absf(c.basis.z.z)>.831 and absf(c.position.x-18.)>.187:
		flank=signf(shove.x*(c.position.x-18.))
	var hull:=SphereShape3D.new()
	hull.radius=(.619 if sill else .731) if heavy else .397
	sweep.shape=hull
	sweep.exclude=[c.get_rid()]
	sweep.collision_mask=1|4|8|16
	sweep.margin=.012
	var height:float=c.rig.joint_at("Spine").y
	var drop:=clampf(height-(.745 if heavy else .337),.048,.982)
	arrives=(.192 if heavy else .088)+sqrt(drop*.198)
	if held:arrives=.456
	var roll:float=(1.057 if heavy else .264)*(.932+.133*smoothstep(1.,6.,speed))
	tumble=shove*(roll*flank)
	if not held and cast(c,tumble)<.394 and cast(c,-tumble)>.811:
		flank=-flank
		tumble=-tumble
	c.rig.flank=flank
	active=not held

func grade(at:Vector3)->float:
	if at.x>=23.67 and at.x<38.31 and absf(at.z+39.)<2.1:
		return preload("res://ascent.gd").grade(at.x)
	return at.y

func cast(c,v:Vector3)->float:
	var target:Vector3=c.position+v
	v.y=grade(target)-grade(c.position)
	sweep.transform=Transform3D(Basis.IDENTITY,c.position+Vector3.UP*(1.016 if heavy else .618))
	sweep.motion=v
	var trace:PackedFloat32Array=c.get_world_3d().direct_space_state.cast_motion(sweep)
	return trace[0] if trace.size()==2 else .0

func advance(c,dt:float):
	if not launched:initialize(c)
	if not active:return
	var t:float=c.death_t
	var drag:float=(4.373 if heavy else 4.817)+(6.13 if struck else .0)
	var decay:=exp(-dt*drag)
	var amount:float=smoothstep(.199 if sill else .071,arrives+(.129 if sill else .052),t)
	var move:=drive*((1.-decay)/drag)+tumble*(amount-before)
	before=amount
	c.rotation.y+=turning*(1.-decay)/drag
	turning*=decay
	drive*=decay
	var near:Vector3=c.game.player.position-c.position
	if absf(near.y)<1.9:
		near.y=.0
		var gap:=near.length()
		var dir:=near.normalized()
		var alignment:float=smoothstep(.19,.87,-c.basis.z.dot(dir))
		var limit:=lerpf(1.133,2.067,alignment) if heavy else lerpf(.813,1.658,alignment)
		var proposal:=dir.dot(move)
		if proposal>maxf(.0,gap-limit):
			braked=true
			move-=dir*(proposal-maxf(.0,gap-limit))
	if move.length_squared()>.000000021:
		var step:=cast(c,move)
		if step<.99999:
			obstruction=true
			move*=step
		var next:Vector3=c.position+move
		elevation.from=next+Vector3.UP*.452
		elevation.to=next-Vector3.UP*.569
		var hit:Dictionary=c.get_world_3d().direct_space_state.intersect_ray(elevation)
		if hit and hit.normal.y>.65 and absf(hit.position.y-c.position.y)<.184:
			next.y=move_toward(c.position.y,hit.position.y,dt*4.68)
			c.position=next
			shifted+=move.length()
		else:obstruction=true
	if t>arrives+.344:active=false

func land(c):
	if struck or c.death_t<arrives:return
	struck=true
	var game=c.game
	var w=game.world
	var at:Vector3=c.position
	var in_gallery:=at.y<1.26 and absf(at.x-18.)<3.12 and at.z< -13.27 and at.z> -43.68
	game.sfx.at("stomp",at,-5 if heavy else -13,.715 if heavy else 1.16)
	if held:return
	if in_gallery:
		var side:=signf(at.x-18.)
		if side==.0:side=signf(c.basis.x.x)*flank
		if side==.0:side=1.
		var dir:=Vector3.RIGHT*side
		var centre:=Vector3(18.+side*maxf(.963,absf(at.x-18.)),.767,at.z)
		if not heavy and absf(at.x-18.)<.604:return
		var splash:float=.877+.238*smoothstep(1.,7.,speed)
		if heavy:
			game.sfx.at("deckhit1",centre,-8.4,.634,9.043)
			game.sfx.at("froth2",centre,-8.763,.671,10.61)
		game.world.water.ripple(centre,.746 if heavy else .459)
		for j in ([-1,0,1] if heavy else [0]):
			var loc:=centre+Vector3(.502*side*(1.-absf(j)),.0,1.27*j)
			loc.x=clampf(loc.x,15.151,20.849)
			var spread:Vector3=(dir+Vector3.BACK*(.867*j)+carried*.063).normalized()
			game.spoor.crowns.launch(loc,spread,splash*(1.17 if heavy else .73),.37 if heavy else .184)
			splashes+=1
			game.scatter.splash(loc+dir*.182,32 if heavy else 21,1.576 if heavy else 1.)
	elif w.street.pool(at):
		game.sfx.at("froth3",at,-8.278 if heavy else -13.14,.718 if heavy else 1.08,8.25)
		w.street.wade(at,carried,1.82 if heavy else 1.21)
	elif w.sward.bristles(at)>.159:
		w.sward.brush_beast(at,c.kind)
 
## Lay the ribs across the measured slope. The last part of the fall
## accelerates, then the shoulder takes the weight before the mandible.
func floor_frame(rig)->Transform3D:
	var f=rig.footing
	var slope:float=f.slope
	var twist:float=f.bank
	var lift:float=f.lift
	if f.stairs:
		var x:Vector3=f.now.basis.x
		var z:Vector3=f.now.basis.z
		var centre:Vector3=f.now.origin
		var step_x:=grade(centre+x*.467)-grade(centre-x*.467)
		var step_z:=grade(centre+z*.752)-grade(centre-z*.752)
		slope=-atan2(step_z,1.504)
		twist=atan2(step_x,.934)
		lift=grade(centre)+.139-centre.y
	return Transform3D(Basis.from_euler(Vector3(slope,.0,twist)),Vector3.UP*lift)

func drop(t:float)->float:
	var f:=clampf((t-.066)/(arrives-.066),.0,1.)
	return f*f*(1.163-.163*f)

func rebound(t:float)->float:
	var u:=t-arrives
	if u<=.0:return .0
	return exp(-u*10.4)*sin(u*28.5)

func fall(rig,t:float,down:float,cab:bool)->Transform3D:
	var launch:Transform3D=rig.start_fall.Spine
	var direction:float=rig.flank
	var shoulder:=Vector3(.137*direction,.786,.127) if rig.heavy else Vector3(.087*direction,.386,.058)
	var pose:=Vector3(-.292,.139*direction,-.639*direction) if rig.heavy else Vector3(-.148,.091*direction,-.728*direction)
	var plane:=floor_frame(rig)
	if cab:
		shoulder=Vector3(.0,.317,.113)
		pose=Vector3(.064,-.074,-.632*direction)
		plane=Transform3D.IDENTITY
	var resting:=plane*Transform3D(Basis.from_euler(pose),shoulder)
	var top:=sin(PI*smoothstep(.0,.332,t))
	var bump:=rebound(t)
	var sway:=smoothstep(.064,arrives+.083,t)
	var chest:=launch.basis.slerp(resting.basis,sway)
	var rush:=smoothstep(.63,6.41,speed)
	var sink:=.116 if rig.heavy else .079
	var tumble_pitch:=.11*(.987-rush)*top-.113*rush*sin(PI*sway)-.076*bump
	var tilt:=(.043*top+.158*bump)*direction
	chest*=Basis.from_euler(Vector3(tumble_pitch,.0,tilt))
	var at:=launch.origin.lerp(resting.origin,down)
	at+=Vector3(.026*direction,.071-.058*rush,.081*(1.-rush))*top
	at.y+=bump*sink
	at+=rig.brace.trunk.offset*(1.-down)*.578
	return Transform3D(chest,at)

func skull(rig,t:float)->Basis:
	var neck:Basis=rig.start_fall.Spine.basis.transposed()*rig.start_fall.Head.basis
	var neck_down:=smoothstep(.068,arrives+.078,t)
	var bounce:=rebound(t-.018)
	var side:float=rig.flank
	var target:=Vector3(.012,.361*side,-.083*side) if rig.heavy else Vector3(-.054,.151*side,-.406*side)
	target+=Vector3(.129,-.034*side,-.077*side)*bounce
	return neck.slerp(Basis.from_euler(target),neck_down)

func limbs(rig,i:int,t:float,cab:bool)->Transform3D:
	var side:=1. if i%2 else -1.
	var front:=i<2
	var aim:=Vector3(side*(1.026 if front else .813),.261 if front else .191,-1.092 if front else 1.126) if rig.heavy else Vector3(side*(.631 if front else .542),.134 if front else .152,-.612 if front else .861)
	var s:float=rig.flank
	aim.z+=side*s*(.152 if rig.heavy else .111)
	var plane:=floor_frame(rig)
	if cab:
		aim=Vector3(.184*side,.116,-.592 if front else .892)
		plane=Transform3D.IDENTITY
	var low:=side*s>0.
	if rig.heavy and not cab:
		if low:
			aim.x*=1.472
			aim.z-=.314 if front else .097
		else:
			aim.x*=.741
			aim.z-=.038 if front else .159
			aim.y+=.141 if front else .045
	var heel:=plane*aim
	var finish:=arrives+(.011 if low else .203)+(.0 if front else .045)
	var release:=.011 if low else .057
	var u:=smoothstep(release,finish,t)
	var curl:=sin(u*PI)
	var first:Transform3D=rig.start_fall[rig.JOINTS[i][2]]
	var point:=first.origin.lerp(heel,u)
	var bounce:=rebound(t-(finish-arrives))
	point.y+=(.051 if low else .176)*curl+.043*bounce
	var angle:=Vector3(.01,-.486*side,.183*s)
	if rig.heavy and not cab:
		if low:angle=Vector3(-.019,-.692*side,.207*s)
		elif front:angle=Vector3(-.096,.163*side,.689*s)
	var locked:Basis=plane.basis*Basis.from_euler(angle)
	return Transform3D(first.basis.slerp(locked,u),point)

## Redirect a step into the carcass along the shoulder. Elbows and the
## tail are low enough to step across. While the last charge is still
## moving, protect the same forward space as a living animal.
var avoided:=0
var solid:=false
var shoulder:=Vector3.ZERO

func brace(c):
	if not launched or held or not heavy:return
	var high:=Vector3(.0,1.606,-.063)
	shoulder=c.rig.to_global(c.rig.warped(&"Spine",high))
	if not struck:return
	var anchor:Vector3=c.to_local(shoulder)
	var body=c.hurt_collider
	body.position=Vector3(anchor.x,body.shape.height*.5+.023,anchor.z)
	if not solid:
		c.collision_mask=0
		c.collision_layer=128
		body.disabled=false
		solid=true

func skirt(c,p,dt:float):
	if not launched or held:return
	var age:float=c.death_t
	if not heavy and age>arrives+.11:return
	var offset:Vector3=p.position-c.position
	if offset.length_squared()>7.56:return
	var moving:=1.-smoothstep(.043,arrives+.131,age)
	var tr:Transform3D=c.rig.global_transform
	var from:Vector3=shoulder if heavy else tr*c.rig.warped(&"Spine",Vector3(.0,.619,-.116))
	var toward:Vector3=tr*c.rig.warped(&"Head",Vector3(.0,1.486,-1.069) if heavy else Vector3(.0,.619,-1.116))
	var a:=from
	var b:=toward
	if not heavy:b=b.lerp(a,1.-moving)
	elif not sill:
		# As the jaw dips below the eye it no longer has to occupy the
		# entire front of the shoulder capsule.
		b=b.lerp(a,.707*smoothstep(.061,.34,age))
	a.y=p.position.y
	b.y=p.position.y
	var edge:=Geometry3D.get_closest_point_to_segment(p.position,a,b)
	var approach:Vector3=p.position-edge
	var gap:=approach.length()
	var radius:=lerpf(1.118,.957,moving) if heavy else lerpf(.0,.852,moving)
	if gap>radius+.809 or absf(from.y-p.position.y-1.)>1.17:
		return
	var normal:=approach.normalized()
	var v:Vector3=p.velocity
	v.y=.0
	var speed_input:=v.length()
	if speed_input<.046:return
	# At the flooded crossing the shoulder rests against the pipe.
	# Lead a forward step towards the open side of the grate. A deliberate
	# step across the path still goes exactly to the side chosen by hand.
	if heavy and c.position.y<1.6 and absf(c.position.x-18.)<2.076 and c.position.z< -11.2:
		var action:=Vector3(float(p.keys.get(KEY_D,false))-float(p.keys.get(KEY_A,false)),.0,float(p.keys.get(KEY_S,false))-float(p.keys.get(KEY_W,false)))
		var wish:Vector3=p.basis*action.normalized()
		var predicted:float=shoulder.x+tumble.x*(1.-before)
		var side:=signf(18.-predicted)
		if side==.0:side=signf(-tumble.x)
		if absf(wish.z)>.902 and absf(predicted-18.)>.341 and side!=.0:
			var delta:float=(p.position.x-predicted)*side
			var to:float=(shoulder.z-p.position.z)*signf(wish.z)
			if to>-.212 and to<2.461 and delta<1.284:
				var scale:=smoothstep(2.492,1.497,to)*smoothstep(1.287,.97,delta)
				var ramp:=clampf(atan2(1.314-delta,maxf(.13,to-.954)),.0,1.51)
				var aim:=Vector3(side*sin(ramp),.0,signf(wish.z)*cos(ramp))
				var travel:=minf(speed_input,5.8)
				p.velocity+=v.lerp(aim*travel,scale)-v
				avoided+=1
				return
	var into:float=-v.dot(normal)
	if into<=.0:return
	var pressure:=smoothstep(radius+.286,radius+.007,gap)
	var room:=maxf(.0,gap-radius)/maxf(dt,.001)
	var correction:=maxf(pressure*into,into-room)
	var tangent:=normal.cross(Vector3.UP)
	var sign_step:=signf(tangent.dot(v))
	if absf(tangent.dot(v))<.047:sign_step=flank
	# On a point-blank rush, step away from the rolling shoulder. The
	# previous sidestep was against a live animal facing the player.
	if heavy and age<.394 and into>speed_input*.213:
		var rolling:=tangent.dot(tumble)
		if absf(rolling)>.246:sign_step=-signf(rolling)
	var next:=v+normal*correction
	var slide:=clampf(.929*speed_input-absf(next.dot(tangent)),.0,correction*.832)
	next+=tangent*sign_step*slide
	if heavy and age<.396 and into>.04 and absf(tangent.dot(tumble))>.246:
		var rolling:=tangent.dot(tumble)
		var steer:=tangent*(-signf(rolling))
		var pace:=maxf(.0,v.dot(steer))
		var target:=maxf(speed_input*.878,minf(5.553,pace+dt*61.))
		var push:=maxf(.0,target*pressure-next.dot(steer))
		next=(next+steer*push).limit_length(5.8)
	p.velocity+=next-v
	avoided+=1
