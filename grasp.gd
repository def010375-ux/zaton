extends Node3D
const Glove=preload("res://art/grasp.glb")
var sleeve:Node3D
var wrist:Vector3
var thumb:Node3D
var digits:Array[Node3D]=[]
var avatar
var right:Node3D
var released:=false

func setup(person,materials):
	avatar=person
	right=materials.instance(Glove,self)
	sleeve=right.find_child("Cuff",true,false)
	wrist=sleeve.position
	for j in 4: digits.append(right.find_child("Finger"+str(j),true,false))
	thumb=right.find_child("Thumb",true,false)
	visible=false

func operate(relay):
	var camera:Transform3D=avatar.cam.global_transform
	var handle:Vector3=relay.ball()
	var t:float=relay.timer
	var local:=camera.affine_inverse()*handle
	if t>.799 or released or local.z>-.079 or local.length()>2.78:
		released=true
		visible=false
		return
	var touch:=smoothstep(.056,.241,t)
	var away:=smoothstep(.528,.792,t)
	var reach:=touch*(1.-away)
	visible=reach>.001
	if not visible:return
	var grip:float=clampf((relay.handle.rotation.x-relay.START)/(relay.END-relay.START),0.,1.)
	var board:Basis=relay.board.global_basis
	var extend:=clampf(local.length()*.951,.88,1.481)
	var elbow:=camera*Vector3(.379,-.372,-.187)
	var home:=camera*Vector3(.51,-.738,-.423)
	var position3:=home.lerp(handle,reach)
	position3+=board*Vector3(.12,.217,.13)*sin(PI*touch)
	position3+=board*Vector3(-.03,.099,.085)*sin(PI*away)
	var rot:=Basis.from_euler(Vector3(.15-.172*grip-.368*(1.-reach),.118+grip*.119,-.107+.044*grip))
	right.global_transform=Transform3D((board*rot).scaled_local(Vector3.ONE*1.142),position3-board.y*.017*reach)
	var centre:=right.to_global(wrist)
	var line:=elbow-centre
	var axis:=line.normalized()
	var across:=camera.basis.y.cross(axis).normalized()
	var y:=axis.cross(across).normalized()
	sleeve.global_transform=Transform3D(Basis(across*extend,y*extend,axis*line.length()/.598),centre)
	for i in 4:
		var close:=smoothstep(.119+.012*i,.239+.007*i,t)*(1.-smoothstep(.505+.011*i,.603+.014*i,t))
		digits[i].rotation.x=(1.-close)*(.681-i*.056)
	thumb.rotation.z=(1.-smoothstep(.169,.281,t)*(1.-smoothstep(.516,.634,t)))*.592
