extends RefCounted

## Each hand has a shaped grip in the imported mesh. Slide the grip along
## the steel as the magazine passes the lip, then rotate back around the
## contact point. At the end of a dry change keep a finger on the bolt.
const BOX:=Vector3(.0,-.056,-.123)
const PALM:=Vector3(.0,-.109,.0)
const FORE:=Vector3(.0,-.042,-.374)
const WRAP:=Vector3(PI*.5,.38,.0)
var rifle:=false
var mag:Node3D
var glove:Node3D
var shells:Array[Node3D]=[]
var pieces:Array[MeshInstance3D]=[]
var at:=0
var cup:Vector3
var base:Vector3
var shown:=-1
var close:=.0
var desired:Vector3
var draw:=.0
var hooked:=.0
var extended:=.0

func _init(big:bool,hand:Node3D,clip:Node3D):
	rifle=big
	mag=clip
	glove=hand
	base=BOX if big else Vector3.ZERO
	cup=FORE if big else PALM
	shells.append(mag.find_child("Charge",true,false))
	for i in 3:shells.append(mag.find_child("Witness"+str(i),true,false))
	for obj in hand.find_children("*","MeshInstance3D",true,false):
		if obj.get_blend_shape_count()==0:continue
		at=obj.find_blend_shape_by_name("Clasp")
		if at>=0:pieces.append(obj)

func fingers(fraction:float):
	if is_equal_approx(fraction,close):return
	close=fraction
	for o in pieces:o.set_blend_shape_value(at,close)

func rounds(count:int):
	if shown==count:return
	shown=count
	var need:=[1,9,18,27] if rifle else [1,3,6,10]
	for j in 4:shells[j].visible=count>=need[j]

func turn(slot:Node3D,lift:float,swap):
	if not swap.active:return
	var lever:float=swap.action_hand()
	if rifle:
		slot.position+=Vector3(-.097,.136,-.061)*lift
		slot.rotation+=Vector3(-.139,.021,-.233)*lift
		slot.rotation.z+=lever*.877
		slot.position+=Vector3(-.052,-.026,-.111)*lever
	else:
		slot.position+=Vector3(-.061,.124,-.031)*lift
		slot.rotation+=Vector3(-.093,.165,-.294)*lift
		slot.rotation.z+=.293*lever
		slot.position+=Vector3(.0,.017,-.035)*lever

	# The weight comes off the holding hand, then a short push against
	# the magazine well gives the replacement a positive stop.
	var r:float=swap.motion
	var unloading:=smoothstep(.187,.351,r)*(1.-smoothstep(.422,.645,r))
	var cant:=smoothstep(.414,.54,r)*(1.-smoothstep(.573,.686,r))
	var u:=maxf(.0,(r-.638)*60.)
	var force:=sin(u)*exp(-u*.601)
	if not swap.rack_only:
		slot.position+=Vector3(.013,.009,-.008)*unloading+Vector3(.024,.043,-.021)*force
		slot.rotation+=Vector3(.041,-.019,.051)*unloading+Vector3(-.052,.067,-.043)*cant
		slot.rotation.x+=.057*force
	if swap.dry:
		var tug:=smoothstep(.754,.866,r)*(1.-smoothstep(.871,.931,r))
		slot.position.z+=tug*(.013 if rifle else .006)
		slot.rotation.z+=tug*(.072 if rifle else -.027)

func magazine(swap):
	var r:float=swap.motion
	draw=.0
	var offset:=Vector3.ZERO
	var tilt:=Vector3.ZERO
	if swap.active and not swap.rack_only:
		var old:=r<.4
		var t:=smoothstep(.19,.355,r) if old else 1.-smoothstep(.461,.653,r)
		var lower:=smoothstep(.27 if rifle else .288,.399,r) if old else 1.-smoothstep(.403,.542 if rifle else .521,r)
		var free:=smoothstep(.18,.751,t)
		var bow:=sin(t*PI)
		draw=t
		if rifle:
			offset=Vector3(-.037,-.317,-.097)*t+Vector3(.349,-.258,.128)*lower
			tilt=Vector3(.321,-.328,-.217)*free
			tilt+=Vector3(-.231,.591,.11)*bow if old else Vector3(.496,-.535,.128)*free*bow
			offset.x+=.107*bow if old else -.029*bow
		else:
			offset=Vector3(.0,-.302,.083)*t+Vector3(.443,-.241,-.041)*lower
			tilt=Vector3(.083,.022,.217)*free
			tilt+=(Vector3(-.146,.421,-.196) if old else Vector3(.67,-.412,-.248))*free*bow
			offset+=Vector3(.025,.0,-.031)*bow if old else Vector3(-.018,.0,-.011)*bow
	mag.transform=Transform3D(Basis.from_euler(tilt),base+offset)

func pose(p,bolt:Node3D)->float:
	var swap=p.magazines
	var n:float=swap.grip_amount()
	var f:float=swap.action_hand()
	var r:float=swap.motion
	magazine(swap)
	rounds(swap.round_count(p))
	fingers(n)
	hooked=f
	extended=maxf(n,f)
	desired=cup
	if extended<.00001:
		glove.transform=Transform3D.IDENTITY
		return .0
	var grasp:Vector3
	var basis:Basis
	if rifle:
		grasp=Vector3(.0,-.156,-.023)
		basis=Basis(Vector3.RIGHT,.29)*Basis.from_euler(WRAP)
	else:
		var side:=smoothstep(.044,.36,draw)
		grasp=Vector3(.0,-.211,.022).lerp(Vector3(.0,-.151,.017),side)
		basis=Basis(Vector3.RIGHT,-.079)*Basis(Vector3.UP,1.759)
	var track:=mag.transform*grasp
	var curve:=Vector3(-.121,-.059,.028) if rifle else Vector3(-.08,-.034,.028)
	if r>.5 and swap.dry:curve=Vector3(-.113,-.035,.051)
	var holding:=Basis.IDENTITY.slerp(mag.basis*basis,n)
	desired=cup.lerp(track,n)+curve*sin(PI*n)
	if f>.0:
		var target:Vector3
		var angle:Basis
		if rifle:
			target=Vector3(-.008,.097,-.013+bolt.position.z)
			angle=Basis.from_euler(Vector3(.283,-1.92,2.839))
		else:
			target=PALM+Vector3(-.027,.023,.011+bolt.position.z*.16)
			angle=Basis.from_euler(Vector3(.117,.284,-.159))
		var middle:=Vector3(-.079,.023,.01) if rifle else Vector3(-.018,.004,.0)
		desired=desired.lerp(target,f)+middle*sin(f*PI)
		holding=holding.slerp(angle,f)
	glove.transform=Transform3D(holding,desired-holding*cup)
	return extended
