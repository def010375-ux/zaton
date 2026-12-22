extends Node3D
## Left gauntlet for first-person actions. Positions and directions in the
## camera basis. The socket is the wrist, separate from the dial hinge.
const Hand=preload("res://art/keepers.glb")
var joints=preload("res://deckhand.gd").new()
var base:=Vector3.ZERO
var rest_axis:=Basis.IDENTITY
var sleeve:Node3D
var wrist:=Vector3.ZERO
var elbow:=Vector3.ZERO
var current:=Basis.IDENTITY
var bend:=.0
var splay:=.0
var hand_scale:=1.
var rigid:=Basis.IDENTITY
var clock:=.0
var contact:=Vector3.ZERO
var index:=Vector3.ZERO

static func frame(y:Vector3,z:Vector3)->Basis:
	y=y.normalized()
	var x:=y.cross(z).normalized()
	if x.length_squared()<.96:x=y.cross(Vector3.RIGHT).normalized()
	return Basis(x,y,x.cross(y))

func fit(equipment):
	name="Ответ"
	var leather={}
	sleeve=equipment.instance(Hand,self)
	for item in sleeve.find_children("*","MeshInstance3D",true,false):
		item.extra_cull_margin=1.816
		item.lod_bias=2.761
		for i in item.mesh.get_surface_count():
			var source:ShaderMaterial=item.get_active_material(i)
			if not source:continue
			if not leather.has(source):
				var cloth:ShaderMaterial=source.duplicate()
				cloth.set_shader_parameter("detail_scale",source.get_shader_parameter("detail_scale")*3.017)
				cloth.set_shader_parameter("relief",source.get_shader_parameter("relief")*.243)
				leather[source]=cloth
			item.set_surface_override_material(i,leather[source])
	var skeleton:Skeleton3D=sleeve.find_children("*","Skeleton3D",true,false)[0]
	joints.bind_skeleton(skeleton)
	base=joints.bind_points.WristL
	rest_axis=frame(joints.bind_points.ElbowL-base,Vector3.BACK)
	visible=false

func pose(goal:Vector3,upper:Vector3,winding:Vector3,orientation:Basis,curl:float,spread:float,size:float,hp:float,roll:=.0):
	visible=true
	wrist=goal
	splay=spread
	bend=curl
	current=orientation
	hand_scale=size
	position=wrist-base*size
	scale=Vector3.ONE*size
	rigid=frame(upper-wrist,winding)*rest_axis.transposed()
	for k in ["ElbowL","TwistL"]:
		joints.put(k,base+rigid*(joints.bind_points[k]-base),rigid)
	joints.put("WristL",base,current)
	joints.fingers("L",bend,splay,roll)
	clock=lerpf(1.27*PI,-.27*PI,clampf(hp*.01,.0,1.))
	joints.bend("Pointer",Basis(rest_axis.z,clock))
	elbow=transform*joints.pose.ElbowL.origin
	contact=transform*joints.warp("WristL",base+Vector3(.0,-.071,-.021))
	index=transform*joints.pose.IndexL2.origin
