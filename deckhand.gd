extends "res://posed_rig.gd"
## Metric pose controls for the mechanic, including the point above the
## skull joint where her eyes sit. All targets in the actor's local space.
const Costume=preload("res://art/outfit.glb")
const Gloves=preload("res://art/deckhands.glb")
const Footwear=preload("res://art/portboots.glb")
const EYES=Vector3(.0,1.604,.040)
var actor
var pelvis_offset:=Vector3.ZERO
var pelvis_angles:=Vector3.ZERO
var withdrawal:=.0
var balance:=Vector2.ZERO

func install(subject):
	actor=subject
	var body:Node3D=Costume.instantiate()
	subject.add_child(body)
	subject.paint(body)
	bind_skeleton(body.find_children("*","Skeleton3D",true,false)[0])
	for part in body.find_children("*","MeshInstance3D",true,false):
		part.extra_cull_margin=.947
	attach(Gloves)
	attach(Footwear)
	actor.head.position=EYES

func attach(asset:PackedScene):
	# Independently modelled garments use a common set of named bind
	# poses. The pieces become meshes on a single, live skeleton.
	var model:=asset.instantiate()
	actor.paint(model)
	for part in model.find_children("*","MeshInstance3D",true,false):
		part.owner=null
		part.get_parent().remove_child(part)
		rig.add_child(part)
		part.skeleton=part.get_path_to(rig)
		part.extra_cull_margin=.947
	model.free()

func look(head_turn:Basis):
	bend("Neck",Basis.IDENTITY.slerp(head_turn,.376))
	bend("Skull",Basis.IDENTITY.slerp(head_turn,.624))
	actor.head.position=warp("Skull",EYES)
	actor.head.basis=pose.Skull.basis


const DIGITS=["Index","Middle","Ring","Little","Thumb"]
func fingers(suffix:String,curl:float,spread:float,roll:=.0):
	var sign_x:=1. if suffix=="R" else -1.
	for index in 5:
		var splay:float=([.186,.026,-.087,-.214,.343][index]*spread+.033*roll)*sign_x
		var amount:=curl*(.911+index*.077)+.027*sin(roll*1.7+.86*index)
		for j in 3:
			var turn:=Vector3.ZERO
			if index<4:
				turn.x=amount*[.796,1.311,.821][j]
				if j==0:
					turn.z=splay
					turn.y=sign_x*(index-1.42)*.028*amount
			else:
				turn.x=amount*[.51,.037,.42][j]
				turn.z=splay*(.813 if j==0 else .19)-amount*[.171,.341,.62][j]*sign_x
				turn.y=amount*[.369,.074,.319][j]*sign_x
			bend(DIGITS[index]+suffix+str(j),Basis.from_euler(turn))


static func aim(direction:Vector3,plane:Vector3)->Basis:
	var z:=direction.normalized()
	var x:=(plane-z*plane.dot(z)).normalized()
	if x.length_squared()<.9:
		x=Vector3.RIGHT.cross(z).normalized()
	return Basis(x,z.cross(x).normalized(),z)

static func solve(a:Vector3,b:Vector3,c:Vector3,base:Vector3,target:Vector3,pole:Vector3)->Array:
	# Two rigid lengths with a preferred bending plane. Neither contact nor
	# cloth can move the limb past its extension limit.
	var upper:=a.distance_to(b)
	var lower:=b.distance_to(c)
	var d:=base.direction_to(target)
	var dist:=clampf(base.distance_to(target),absf(upper-lower)+.014,upper+lower-.002)
	var along:=(upper*upper-lower*lower+dist*dist)/(2.*dist)
	var plane:=(pole-d*d.dot(pole)).normalized()
	var y:=sqrt(maxf(.000001,upper*upper-along*along))
	var elbow:=base+d*along+plane*y
	var tip:=base+d*dist
	var n0:=(b-a).cross(c-b).normalized()
	var n1:=(elbow-base).cross(tip-elbow).normalized()
	var high:=aim(elbow-base,n1)*aim(b-a,n0).transposed()
	var low:=aim(tip-elbow,n1)*aim(c-b,n0).transposed()
	return [elbow,tip,high,low]

func arm(sd:String,goal:Vector3,bend_pole:Vector3,hand:Basis):
	var h:="Humerus"+sd
	var e:="Elbow"+sd
	var t:="Twist"+sd
	var w:="Wrist"+sd
	var a:Vector3=bind_points[h]
	var b:Vector3=bind_points[e]
	var c:Vector3=bind_points[w]
	var base:=warp("Collar"+sd,a)
	var ik:=solve(a,b,c,base,goal,bend_pole)
	var p:Vector3=ik[0]
	var q:Vector3=ik[1]
	var lower:Basis=ik[3]
	var spin:=p.direction_to(q)
	var ref:Vector3=lower.x
	var guide:Vector3=hand.x
	var axis0:=(ref-spin*ref.dot(spin)).normalized()
	var axis1:=(guide-spin*guide.dot(spin)).normalized()
	var turn:=axis0.signed_angle_to(axis1,spin)
	var twist:=Basis(spin,turn*.837)*lower
	put(h,base,ik[2])
	put(e,p,Basis(spin,turn*.103)*lower)
	put(t,p+lower*(bind_points[t]-b),twist)
	put(w,q,hand)


func stand(lift:float,sweep:float,open:float,breathing:=.0,lean:=.0,turn:=.0):
	# A bent wrist leads the movement. The forearm follows through while
	# the palm turns towards the berth and the fingers open.
	var core:Vector3=bind_points.Pelvis
	put("Pelvis",core+pelvis_offset,Basis.from_euler(pelvis_angles))
	bend("Lumbar",Basis.from_euler(Vector3(.067*lean,-.021*lift,.023*lift)))
	bend("Thorax",Basis.from_euler(Vector3(.091*lean-.013*breathing,turn-.103*lift,.047*lift)))
	bend("Radio",Basis.from_euler(Vector3(-.051*lift,.0,.017*breathing)))
	bend("Pigtail",Basis.from_euler(Vector3(-.019*lean,.011*breathing,.0)))
	bend("Endlock",Basis.from_euler(Vector3(.051*lean,.0,.014*lift)))
	bend("CollarL",Basis.from_euler(Vector3(.0,.017*lift+.099*balance.x,.029*breathing+.077*balance.y)))
	bend("CollarR",Basis.from_euler(Vector3(.0,.219*lift+.189*balance.x,-.131*lift-.024*breathing-.131*balance.y)))
	var wave:=sweep*lift
	var relax:=Vector3(-.259,.896,.087)
	var rise:=Vector3(-.331,1.049,.239)
	var extend:=Vector3(-.273,1.343,.273)
	var destination:=Vector3(-.216+.022*wave,1.463+.006*wave,.331)
	var wrist:=relax.bezier_interpolate(rise,extend,destination,lift)+pelvis_offset
	wrist+=Vector3(.013*lean,.0026*breathing,.037*lean-withdrawal)
	wrist+=Vector3(-.071*balance.y,.093*balance.y,.196*balance.x)
	var pole:=Vector3(-.316,-.057,-1.).lerp(Vector3(-.673,-1.,-.316),smoothstep(.0,.891,lift))
	var twist:=-1.333*(1.-smoothstep(.15,.915,lift))
	var supine:=Basis(Vector3.RIGHT,-.323-2.833*lift)*Basis(Vector3.UP,twist)
	var hand:=Basis.from_euler(Vector3(.131*lift,.033+.038*wave,-.058*lift-.213*wave))*supine
	hand=Basis.from_euler(Vector3(-.54*balance.x,.416*balance.y,-.333*balance.y))*hand
	arm("R",wrist,pole,hand)
	fingers("R",lerpf(.288,.054,open)+.026*wave,lerpf(-.106,.868,open),.217*wave)
	var left:=Vector3(.249,.906,.091+.058*lean+.032*lift)+pelvis_offset
	left+=Vector3(.034*balance.y,.051*balance.y,-.134*balance.x)
	var glove:=Basis(Vector3.RIGHT,-.359+.282*balance.x)*Basis(Vector3.UP,1.303)
	arm("L",left,Vector3(.417,-.096,-1.),glove)
	fingers("L",.341,-.163,.041)


func leg(sd:String,heel:Vector3,angle:float,yaw:float,toe:float):
	var side:=1. if sd=="L" else -1.
	var h:="Femur"+sd
	var k:="Knee"+sd
	var f:="Ankle"+sd
	var t:="Toe"+sd
	var a:Vector3=bind_points[h]
	var b:Vector3=bind_points[k]
	var c:Vector3=bind_points[f]
	var base:=warp("Pelvis",a)
	var basis:=Basis.from_euler(Vector3(angle,yaw,.0))
	var pivot:=Vector3(.0,-c.y,.198 if angle>.0 else -.052)
	var dest:=c+heel+pivot-basis*pivot
	var ik:=solve(a,b,c,base,dest,Vector3(side*.174,.041,1.))
	put(h,base,ik[2])
	put(k,ik[0],ik[3])
	put(f,ik[1],basis)
	bend(t,Basis(Vector3.RIGHT,toe))

# A flat palm grip. Fingers extend along the other person's heel and the
# thumb rests across its far edge. Mirrored for the keeper's left hand.
func support(side:String,reach:float,hold:float):
	if reach<.001:return
	var sx:=1. if side=="R" else -1.
	for index in 5:
		var parent:Basis=pose["Wrist"+side].basis
		var amount:float=[.17,.138,.169,.219,.0][index]
		if side=="L":amount*=.849
		var curl:=lerpf(.061,amount,hold)
		for j in 3:
			var key:String=DIGITS[index]+side+str(j)
			var original:Basis=pose[key].basis
			var turn:=Vector3.ZERO
			if index<4:
				turn.x=curl*[.711,1.227,.721][j]
				if j==0:turn.z=sx*(.027-.017*index)
			else:
				var seek:Vector3=[Vector3(.357,.083,.281),Vector3(.193,-.061,.014),Vector3(.067,.091,-.193)][j]
				var grasp:Vector3=[Vector3(.733,.197,.34),Vector3(.249,.203,-.243),Vector3(.506,.486,-.87)][j]
				if side=="L":
					grasp=[Vector3(.597,.164,.297),Vector3(.122,.221,-.376),Vector3(.177,.214,-.652)][j]
				turn=seek.lerp(grasp,hold)*Vector3(1.,sx,sx)
			var basis:Basis=(parent.transposed()*original).orthonormalized()
			bend(key,basis.slerp(Basis.from_euler(turn),reach))
			parent=original
