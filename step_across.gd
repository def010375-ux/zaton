extends RefCounted
## Actor-space movement of a deckhand through a raised coaming. Steps
## lift the toe in advance of the sill and hold it up until the heel is past.
const Door=preload("res://threshold.gd")
const LEAVE:=23.782
const TO_DECK:=.03
const HEELS:=[
	["R",24.879,25.484,-.069,.141,.064,.0],
	["L",25.821,26.714,.069,.701,.253,-TO_DECK],
	["R",26.704,27.529,.141,.768,.246,-TO_DECK]]
var distance:=.0
var shoulder:=.0
var focus:=.0
var grip:=.0
var released:=.0
var reaches:=.0
var near_point:=Vector3.ZERO
var contact:=Vector3.ZERO
var palm:=Vector3.ZERO
var error:=.0
var stamps:=0
var transfer:=.0
var sidestep:=.0
var step_index:=0
var step_height:=.0

static func ramp(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

static func leg_motion(t:float,key:Array)->Vector4:
	var q:=clampf((t-key[1])/(key[2]-key[1]),.0,1.)
	var push:=smoothstep(.0,1.,q) if key[5]<.1 else smoothstep(.089,.912,q)
	var p:=lerpf(key[3],key[4],push)
	var clear:=ramp(q,.0,.283,.717,1.)
	var flight:=sin(q*PI)
	if key[5]<.1:clear=flight*flight
	var height:float=key[5]*clear*(.887+.113*flight)
	height+=key[6]*smoothstep(.617,1.,q)
	var toe:=-.097*ramp(q,.04,.181,.341,.577)
	var pitch:=.127*ramp(q,.0,.166,.243,.46)-.096*ramp(q,.487,.714,.812,1.)
	return Vector4(p,height,pitch,toe)

func cross(n,t:float):
	if t<LEAVE:return
	var weight:=smoothstep(LEAVE,LEAVE+.273,t)
	var a:=leg_motion(t,HEELS[0] if t<HEELS[2][1] else HEELS[2])
	var b:=leg_motion(t,HEELS[1])
	distance=.107*smoothstep(24.734,25.41,t)+.089*smoothstep(25.313,25.926,t)
	distance+=.196*smoothstep(25.884,26.491,t)+.243*smoothstep(26.234,27.113,t)
	distance+=.104*smoothstep(26.953,27.553,t)
	shoulder=ramp(t,24.126,24.908,25.477,26.173)
	focus=ramp(t,23.996,24.622,25.353,25.951)
	sidestep=.049*ramp(t,24.584,25.036,25.172,25.62)
	sidestep-=.061*ramp(t,25.246,25.811,26.036,26.677)
	sidestep+=.061*ramp(t,26.357,26.739,27.116,27.763)
	var letting_go:=ramp(t,25.721,26.576,26.791,27.114)
	var follow:=ramp(t,26.616,27.119,27.289,27.716)
	n.figure.balance=Vector2(letting_go-.531*follow,
		.927*ramp(t,25.683,26.248,27.179,27.797))
	var move:=ramp(t,24.531,25.213,27.531,28.164)
	var body:Vector3=n.presence
	body.x+=sidestep
	body.z+=.039*shoulder-.019*move-.021*smoothstep(25.33,26.193,t)
	var stepup:=.017*smoothstep(25.523,25.856,t)-.029*smoothstep(26.257,26.791,t)
	body.y+=stepup-.018*smoothstep(26.838,27.281,t)
	sidestep+=.019*smoothstep(27.291,28.131,t)
	# At full extension, lower the pelvis just far enough for both heels
	# to retain contact. Use a smooth correction through transfer of weight.
	var d1:=a.x-distance-body.z
	var d2:=b.x-distance-body.z
	var cap1:=a.y-.015-.714*d1*d1
	var cap2:=b.y-.012-.713*d2*d2
	var lowest:=minf(body.y,minf(cap1,cap2))
	body.y=lerpf(body.y,lowest,weight)
	step_height=body.y
	n.presence=body
	n.figure.pelvis_offset=body
	n.figure.withdrawal=.143*ramp(t,23.812,24.859,25.193,25.87)
	n.figure.pelvis_angles+=Vector3(.012*move,.108*shoulder+(.113*(a.x-b.x)),.467*sidestep)
	n.stride+=distance
	n.position.x=-n.VIEW_DISTANCE-distance
	n.walking=move>.07
	n.right=Vector4(a.x+1.028,a.y,a.z,a.w)
	n.left=Vector4(b.x+1.028,b.y,b.z,b.w)
	transfer=move

func sound(n,t:float):
	var boat=n.get_parent()
	if not boat or not boat.get("w"):return
	while step_index<HEELS.size() and t>=HEELS[step_index][2]-.033:
		var shoe:String=HEELS[step_index][0]
		var at:Vector3=n.to_global(n.figure.pose["Ankle"+shoe].origin)
		var clip:="bootleft" if shoe=="L" else "bootright"
		boat.w.game.sfx.at(clip,at,-12.63 if not step_index else -9.127,.931+.083*step_index,6.53)
		step_index+=1

func unlock(n,t:float,device):
	if t<LEAVE:return
	var rig=n.figure
	var axis:Transform3D=device.palm_transform(n)
	var hold:Basis=axis.basis
	# The leather glove passes around the upper side of the lever.
	var grip_centre:=Vector3(.0,-.076,-.041)
	var lock:Vector3=axis.origin-hold*grip_centre
	contact=axis.origin
	var rest:Transform3D=rig.pose.WristL
	var take:=smoothstep(23.917,Door.CATCH,t)
	var leave:=smoothstep(Door.LET_GO,26.457,t)
	var raised:=Vector3(.238,1.139,.119)
	var across:=Vector3(.217,1.129,.274)
	var hand:=rest.origin.bezier_interpolate(raised,across,lock,take)
	var angle:=rest.basis.slerp(hold,take)
	if t<=Door.LET_GO:
		near_point=lock
	else:
		# Use the tangent of the pushed door for the first part of her
		# follow-through. The arm is free after contact breaks.
		var rest_angle:=Basis(Vector3.RIGHT,-1.571)*Basis(Vector3.UP,-.384)
		var follow:=Vector3(.119,1.027,.511)
		var linger:=Vector3(.131,.902,.342)
		hand=near_point.bezier_interpolate(follow,linger,rest.origin,leave)
		angle=release_pose.slerp(rest_angle,smoothstep(Door.LET_GO,25.883,t)).slerp(rest.basis,leave)
	if t<=Door.LET_GO:release_pose=angle
	grip=ramp(t,24.634,Door.CATCH,Door.LET_GO-.052,Door.LET_GO+.134)
	reaches=take*(1.-leave)
	released=leave
	var pole:=Vector3(.417,-.096,-1.).lerp(Vector3(.781,-.711,-.631),reaches)
	rig.arm("L",hand,pole,angle)
	var bend:=lerpf(.341,.121,reaches)+.647*grip
	rig.fingers("L",bend,lerpf(-.163,-.081,reaches),.041)
	palm=rig.warp("WristL",rig.bind_points.WristL+grip_centre)
	error=contact.distance_to(palm)
	if t>=Door.CATCH and t<=Door.LET_GO:stamps+=1
	sound(n,t)

var release_pose:=Basis.IDENTITY
