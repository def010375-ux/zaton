extends Node3D
## A short reach towards the horizontal grip. The four distal rows curl
## after the knuckles. The shoulder stays attached to the player when turning.
const Hand=preload("res://art/red_grip.glb")
var p
var rig:Node3D
var thumb:Node3D
var knuckles:Array[Node3D]=[]
var tips:Array[Node3D]=[]
var cuff:Node3D
var wrist:Vector3
var stopped:=false
var clasped:=false

func setup(person,materials):
	p=person
	rig=materials.instance(Hand,self)
	thumb=rig.find_child("LatchThumb",true,false)
	for i in 4:
		knuckles.append(rig.find_child("Clasp"+str(i),true,false))
		tips.append(rig.find_child("Hook"+str(i),true,false))
	cuff=rig.find_child("PullCuff",true,false)
	wrist=cuff.position
	visible=false

func operate(post,t:float):
	if stopped:return
	var camera:Transform3D=p.cam.global_transform
	var handle:Vector3=post.grip()
	var relative:=camera.affine_inverse()*handle
	if t>=.913 or relative.z>-.082 or relative.length()>2.13:
		stopped=true
		visible=false
		return
	var touch:=smoothstep(.049,.288,t)
	var away:=smoothstep(.61,.917,t)
	var reach:=touch*(1.-away)
	visible=reach>.001
	if not visible:return
	var push:=smoothstep(.331,.544,t)
	var home:=camera*Vector3(.357,-.692,-.32)
	var socket:=camera*Vector3(.306,-.431,-.107)
	var panel:Basis=post.global_basis
	var pos:=home.lerp(handle,reach)
	pos+=panel*Vector3(.084,.173,.074)*sin(PI*touch)
	pos+=panel*Vector3(.055,.107,.147)*sin(PI*away)
	var turn:=Basis.from_euler(Vector3(-.072-.417*push-.57*(1.-reach),.031+.181*(1.-reach),-.021*push))
	var grasp_scale:=1.066+.133*smoothstep(1.048,1.574,relative.length())
	rig.global_transform=Transform3D((panel*turn).scaled_local(Vector3.ONE*grasp_scale),pos)
	if reach>.995 and push>.78:clasped=true
	var start:=rig.to_global(wrist)
	var delta:=socket-start
	var forward:=delta.normalized()
	var across:=camera.basis.y.cross(forward).normalized()
	var upright:=forward.cross(across).normalized()
	var thickness:=lerpf(1.03,1.269,smoothstep(.552,1.323,delta.length()))
	var frame:=Basis(across*thickness,upright*thickness,forward*maxf(.17,delta.length()/.571))
	cuff.global_transform=Transform3D(frame,start)
	for i in 4:
		var close:=smoothstep(.159+.009*i,.291+.01*i,t)*(1.-smoothstep(.579+.005*i,.706+.007*i,t))
		var curl:=smoothstep(.199+.01*i,.321+.01*i,t)*(1.-smoothstep(.542+.012*i,.653+.008*i,t))
		knuckles[i].rotation.x=(1.-close)*(.651-.037*i)
		tips[i].rotation.x=(1.-curl)*(.873-.061*i)
	thumb.rotation.z=(1.-smoothstep(.202,.349,t)*(1.-smoothstep(.546,.692,t)))*.624
