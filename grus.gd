extends Node3D
## A crane from the reed beds. The body looks down -Z. The wing poses
## are absolute, so the wrist can lag behind a reversing upstroke and the
## outermost long feathers can flex without distorting the leading edge.
const Model=preload("res://art/grus.glb")
const Vanes=preload("res://shaders/plumage.gdshader")
const Detail=preload("res://materials/fields.png")
const Sides:=["L","R"]
var bones=preload("res://posed_rig.gd").new()
var juvenile:=false
var cloth:ShaderMaterial
var armature:Skeleton3D
var feathers:MeshInstance3D
var phase:=.0
var lift:=.0
var amplitude:=.0
var opened:=.0
var airborne:=.0
var glide:=.0
var toe:=[Vector3.ZERO,Vector3.ZERO]
var tip:=[Vector3.ZERO,Vector3.ZERO]
var toe_hint:=[Vector3.ZERO,Vector3.ZERO]
var frame_time:=.0

func make(youth:bool,tone:float):
	juvenile=youth
	var animal:Node3D=Model.instantiate()
	add_child(animal)
	armature=animal.find_children("*","Skeleton3D",true,false)[0]
	bones.bind_skeleton(armature)
	feathers=animal.find_children("*","MeshInstance3D",true,false)[0]
	feathers.extra_cull_margin=1.171
	feathers.layers=1|32
	feathers.lod_bias=2.26
	feathers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	cloth=ShaderMaterial.new()
	cloth.shader=Vanes
	cloth.set_shader_parameter("fields",Detail)
	cloth.set_shader_parameter("young",1. if juvenile else .0)
	cloth.set_shader_parameter("tint",tone)
	feathers.material_override=cloth

static func frame(along:Vector3,normal:Vector3)->Basis:
	var x:=along.normalized()
	var z:=x.cross(normal).normalized()
	return Basis(x,z.cross(x).normalized(),z)

func baked(first:String,second:String,aim:Vector3,guide:Vector3)->Basis:
	var rest:Vector3=bones.bind_points[second]-bones.bind_points[first]
	return frame(aim,guide)*frame(rest,Vector3.UP).transposed()

func wing(j:int):
	var s:float=j*2.-1.
	var suffix:String=Sides[j]
	var a:="Humerus"+suffix
	var b:="Ulna"+suffix
	var c:="Carpus"+suffix
	var m:="Manus"+suffix
	var beat:=phase+.034*s+.017*sin(frame_time*6.41)
	var flap:=sin(beat)*amplitude
	var raising:=maxf(.0,cos(beat-.15))*amplitude
	var lift0:=.087+.676*flap-.142*cos(beat+.061)*amplitude
	var lift1:=.04+.977*sin(beat-.456)*amplitude+.089*glide
	var lift2:=.139+1.141*sin(beat-.755)*amplitude-.143*glide
	# A shorter, higher beat keeps the primary tips clear of the water.
	var avoid:=(1.-airborne)*opened
	# Thrust shortens the downstroke rather than raising the entire wing.
	var thrust:=.587+.413*smoothstep(-.31,.739,-flap)
	lift0+=.527*avoid*thrust
	lift1+=.679*avoid*thrust
	lift2+=.781*avoid*thrust
	var back:=.317*raising+.061*flap+.081*glide
	var upper:=Basis.from_euler(Vector3(.083-.163*flap,-back*s,lift0*s))
	var lower:=Basis.from_euler(Vector3(.019+.2*cos(beat-.41)*amplitude,(.11+.28*raising)*s,lift1*s))
	var wrist:=Basis.from_euler(Vector3(.464*cos(beat-.719)*amplitude,-.31*raising*s,lift2*s))
	var last:=wrist*Basis(Vector3.BACK,-.114*s*cos(beat-.513)*amplitude)
	if opened<.99999:
		# In repose the elbow lies by the thigh, with the wrist folded
		# forward over the shoulder and the fan pointing back to the tail.
		var guard:=Vector3(s,.179,.0)
		var home:=baked(a,b,Vector3(.048*s,.029,.26),guard)
		var elbow:=baked(b,c,Vector3(.016*s,-.013,-.282),guard)
		var tucked:=baked(c,m,Vector3(-.028*s,.013,.93),guard)
		upper=home.slerp(upper,opened)
		lower=elbow.slerp(lower,opened)
		wrist=tucked.slerp(wrist,opened)
		last=tucked.slerp(last,opened)
	bones.orient(a,upper)
	bones.orient(b,lower)
	bones.orient(c,wrist)
	bones.orient(m,last)
	for k in 10:
		var ratio:=float(k)/9.
		var root:="Fan"+str(k)+suffix
		var point:="Remex"+str(k)+suffix
		var spread:float=(.023+.102*raising+.041*glide)*(ratio-.46)
		var latch:float=([1.37,1.226,1.115,.953,.799,.632,.453,.323,.187,.041][k])*(1.-opened)
		var trim:=.011*sin(2.15*k+frame_time*5.131)
		bones.bend(root,Basis(Vector3.UP,(spread+trim+latch)*s))
		var limit:=.117+.281*ratio
		var return_stroke:=-cos(beat-.835-.231*ratio)*limit*amplitude*opened
		var feather:=.028+.131*glide*ratio+.039*flap*sin(.647*k)
		bones.bend(point,Basis(Vector3.BACK,(return_stroke+feather)*s))
	tip[j]=bones.warp("Remex8"+suffix,Vector3(1.147*s,-.077,-.082))

# Same tip positions as Tools/art/cranes.py, in bind space.
const OUTER:=[Vector2(.761,.193),Vector2(.827,.186),Vector2(.906,.166),Vector2(.986,.141),
	Vector2(1.056,.118),Vector2(1.097,.081),Vector2(1.134,.034),Vector2(1.151,-.016),
	Vector2(1.147,-.082),Vector2(1.115,-.139)]

func primary(side:int,index:int)->Vector3:
	var xz:Vector2=OUTER[index]
	var vertex:=Vector3(xz.x*(2.*side-1.),-.054-.031*index/9.+.011*sin(2.07*index),xz.y)
	return to_global(bones.warp("Remex"+str(index)+Sides[side],vertex))

func neck(time:float,straight:float,sound:float,notice:float):
	var stand:=1.-straight
	var turn:=.14*sin(time*1.781)+.091*cos(time*2.16)
	var scan:=.459*sin(.611*time+.431)*stand
	var raise:=(.911+.299*notice)*stand+.051*lift
	var slope:=.121*sin(time*2.17)*stand
	bones.orient("Cervical",Basis.from_euler(Vector3(raise*1.23+slope,.071*stand,.0)))
	bones.orient("Column",Basis.from_euler(Vector3(1.219*stand+raise*.258,turn*.176+scan*.367,.0)))
	bones.orient("Nape",Basis.from_euler(Vector3(.817*stand+.061*lift+slope,turn*.57+scan*.69,.0)))
	bones.orient("Skull",Basis.from_euler(Vector3(-.263*stand+.103*notice+.157*sound+.038*lift,turn*.431+scan,.043*sin(1.8*time))))
	bones.bend("Gape",Basis(Vector3.RIGHT,-.149*sound))

func legs(j:int,period:float,rest_height:float,stride:float,fold:float):
	var suffix:String=Sides[j]
	var s:float=j*2.-1.
	var hip:="Hip"+suffix
	var knee:="Knee"+suffix
	var hock:="Hock"+suffix
	var toes:="Toes"+suffix
	var first:=period+PI*j
	var q:=sin(first)
	var lifted:=maxf(.0,cos(first))*stride
	var angle:=(2.071+.39*stride*q-.53*lifted)*(1.-fold)+.016*sin(.941*period+s)*fold
	bones.orient(hip,Basis(Vector3.RIGHT,angle))
	var a:Vector3=bones.bind_points[knee]
	var b:Vector3=bones.bind_points[hock]
	var c:Vector3=bones.bind_points[toes]
	var k:Vector3=bones.warp(hip,a)
	var goal:=Vector3(.056*s,-rest_height+.021+.171*lifted,.016-.217*q*stride)
	toe_hint[j]=goal
	var upper:float=b.distance_to(a)
	var lower:float=c.distance_to(b)
	var delta:=goal-k
	var d:=clampf(delta.length(),.082,upper+lower-.002)
	var mid:=(upper*upper-lower*lower+d*d)/(2.*d)
	var hinge:=k+delta.normalized()*mid+Vector3.RIGHT.cross(delta).normalized()*(-sqrt(maxf(.0,upper*upper-mid*mid)))
	var end:=k+delta.normalized()*d
	var ha:=Basis(Quaternion((b-a).normalized(),(hinge-k).normalized()))
	var hb:=Basis(Quaternion((c-b).normalized(),(end-hinge).normalized()))
	var drift:=.034*sin(.417*period+.73*j)+.038*lift
	bones.orient(knee,ha.slerp(Basis(Vector3.RIGHT,.095+drift),fold))
	bones.orient(hock,hb.slerp(Basis(Vector3.RIGHT,.036+drift),fold))
	var foot:=Basis.from_euler(Vector3(2.942-1.42*lifted,-.115*s,.0))
	bones.orient(toes,foot.slerp(Basis(Vector3.RIGHT,.031+drift),fold))
	toe[j]=bones.pose[toes].origin

func pose(time:float,beat:float,spread:float,force:float,straight:float,fold:float,step:float,
		stride:float,height:float,sound:float,attention:float):
	phase=beat
	frame_time=time
	opened=spread
	cloth.set_shader_parameter("tucked",1.-smoothstep(.0,.762,opened))
	amplitude=force
	airborne=fold
	glide=spread*(1.-force)
	lift=sin(beat)*force
	bones.put("Keel",Vector3.ZERO,Basis.IDENTITY)
	bones.bend("Tail",Basis.from_euler(Vector3(.061+.146*lift-.13*(1.-fold),.073*sin(.647*time),.031)))
	neck(time,straight,sound,attention)
	for j in 2:
		wing(j)
		legs(j,step,height,stride,fold)
