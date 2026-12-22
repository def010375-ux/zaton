extends Node3D
## A letter on the counter can be opened in either direction of travel.
const Sheet=preload("res://letter_stock.gd")
const Hand=preload("res://art/reading.glb")
const PLACE:=Vector3(-.391,1.043,.472)
const SCALE:=.301
var p
var game
var source
var paper
var thumb:Node3D
var glove:Node3D
var cuff:Node3D
const TAIL:=Vector3(.148,-.245,.146)
var desk:Node3D
var lift:=.0
var active:=false
var opened:=false
var finished:=false
var lifted:=false
var elapsed:=.0
var contact:=Vector3.ZERO
var reach_factor:=1.
var contact_basis:=Basis.IDENTITY
var unfold:=.0

func setup(person,equipment):
	p=person
	game=p.game
	desk=game.world.terminal.hall.booking.desk
	visible=false
	source=Sheet.new()
	source.name="Папе"
	desk.add_child(source)
	source.setup(game.world,false)
	source.position=PLACE
	source.rotation=Vector3(-PI*.5,-.043,.0)
	for obj in [source.top,source.core,source.foot]:obj.layers=1|64
	glove=equipment.instance(Hand,self)
	glove.position=Vector3(.0,.012,.0)
	cuff=glove.find_child("PageCuff",true,false)
	thumb=glove.find_child("FoldThumb",true,false)
	paper=Sheet.new()
	add_child(paper)
	paper.setup(game.world,true)
	scale=Vector3.ONE*SCALE
func nearby()->bool:
	var eye:Vector3=p.cam.global_position
	if eye.distance_squared_to(source.global_position)>3.317:return false
	var local:=desk.to_local(eye)
	var glance:float=eye.direction_to(source.global_position).dot(-p.cam.global_basis.z)
	return local.z>.577 and local.y>1.177 and glance>.841
func interact(dt:float)->bool:
	if not active:
		if not nearby():return false
		if p.reload_time>0 or p.equip_time>0 or p.rifle_burst>0 or p.primary or p.shot_time>.0:return false
		game.prompt=MetroText.t("E    Развернуть письмо","E    Unfold the letter")
		if not p.use_pressed:return false
		opened=true
		active=true
		lifted=false
		game.busy=true
		p.aim=false
		p.primary=false
		contact=p.cam.to_local(source.global_position)
		reach_factor=minf(1.,.713/maxf(.1,contact.length()))
		contact*=reach_factor
		contact_basis=p.cam.global_basis.inverse()*source.global_basis
		elapsed=.0
	elif opened and (p.use_pressed or p.sprint or p.wound>.74 or p.cam.global_position.distance_squared_to(source.global_position)>6.25):
		close()
	elapsed+=dt
	if opened:
		lift=minf(1.,lift+dt*1.014)
		if lift>=.256 and not lifted:
			lifted=true
			game.sfx.play("paper",-13.1,.926)
	else:lift=maxf(.0,lift-dt*1.94)
	if opened and lift>.947:finished=true
	visible=lift>.002
	source.visible=lift<.256
	paper.visible=not source.visible
	pose()
	game.prompt=MetroText.t("E    Положить на место","E    Put it back") if lift>.91 and opened else ""
	if lift<=.0001:
		game.busy=false
		active=false
	return true

func close():
	if active and opened:
		opened=false
		if lifted:game.sfx.play("paper",-14.7,1.267)
func pose():
	var grip:=smoothstep(.0,.246,lift)
	var slack:=1.-grip
	var hold:=smoothstep(.259,.863,lift)
	var arc:=sin(PI*hold)
	var breath:=.0026*sin(elapsed*1.94)
	var near:=Vector3(-.012,.003+breath,-.276)
	var yaw:=sin(elapsed*1.457)*.014
	near+=Vector3(.003*sin(p.walk),.004*cos(p.walk*2),0)*p.motion
	var carry:=Vector3(.025,.028,.0)+Vector3(-.057,.027,.059)*arc
	var loc:=contact.lerp(near,hold)+carry*arc+Vector3(.274,-.822,.006)*slack
	position=loc*SCALE
	var twist:=Basis.from_euler(Vector3(-.02+breath*1.84,-.023+yaw,.015+arc*.069))
	basis=contact_basis.slerp(twist,hold).scaled(Vector3.ONE*SCALE)
	# The elbow remains below the frame, while the forearm follows the wrist.
	var framing:=lerpf(reach_factor,1.,smoothstep(.275,.827,lift))
	paper.scale=Vector3.ONE*framing
	glove.position.x=(framing-1.)*.113
	var elbow:Vector3=glove.to_local(p.cam.to_global(Vector3(.32,-.419,-.13)*SCALE))
	var toward:=elbow-cuff.position
	var nominal:=TAIL.normalized()
	var roll:=nominal.cross(Vector3.UP).normalized()
	var rest:=Basis(roll,nominal.cross(roll),nominal)
	var joint:=Basis(Quaternion(nominal,toward.normalized()))*rest
	cuff.basis=joint.scaled_local(Vector3(1.,1.,clampf(toward.length()/TAIL.length(),.833,3.8)))*rest.inverse()
	thumb.rotation.z=-.064-.204*slack+.013*sin(elapsed*1.64)
	unfold=smoothstep(.486,.967,lift)
	paper.fold(unfold,elapsed)
