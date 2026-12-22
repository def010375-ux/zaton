extends RefCounted
## The last choice remains with the player. When they accept her hand,
## move from the stationary pier onto the three moving centres of pressure.
const FIRST:=28.347
const VOICE:=27.914
const EDGE:=Vector3(30.247,7.705,-143.997)
const END_TIME:=2.679
const CLASP:=.651
const SIZE:=1.133
var game
var p
var boat
var actor
var ladder
var glove
var ready:=false
var active:=false
var invited:=false
var near:=false
var taken:=false
var elapsed:=.0
var clasp:=.0
var approach:=.0
var start:=Transform3D.IDENTITY
var start_angles:=Vector3.ZERO
var start_fov:=71.
var pressure:=.0
var weight:=.0
var fade:=.0
var first:=false
var second:=false
var third:=false
var skin:=Vector3.ZERO
var catch_error:=.0
var spoke:=false

func setup(context):
	game=context
	p=context.player
	boat=game.world.ferry
	ladder=boat.steps
	actor=boat.daughter
	glove=p.arms.answer.glove

func eligible()->bool:
	var dx:float=p.position.x-EDGE.x
	if absf(dx)>1.071 or p.position.z> -142.973 or p.position.z< -144.289:return false
	if p.reload_time>0. or p.shot_time>0. or p.equip_time>0. or p.primary or p.rifle_burst>0:return false
	var eye:Vector3=p.cam.global_position
	var ray:Vector3=actor.head.global_position-eye
	var slope:Vector3=ladder.first_step()-eye
	var middle:Vector3=actor.offer.contact-eye
	var look:Vector3=-p.cam.global_basis.z
	var center:float=maxf(look.dot(ray.normalized()),look.dot(middle.normalized()))
	center=maxf(center,look.dot(slope.normalized()))
	return center>.621 and look.z<-.112

func tick(t:float,dt:float):
	if t<VOICE:return
	if not invited:
		invited=true
		game.subtitle(MetroText.t("Пап… Давай руку.","Dad… Give me your hand."),2.476,game.dialogue.HAND)
	if not ready and t>FIRST and ladder.deployed:
		ready=true
		game.objective=MetroText.t("Подойдите к трапу «Ласточки»","Go to the gangway of the Lastochka")
		game.objective_t=6.7
	if not ready:return
	if active:
		elapsed+=dt
		boarding(dt)
		return
	near=eligible()
	if near:
		game.prompt=MetroText.t("E    Взять за руку","E    Take her hand")
		if p.use_pressed:begin()
	elif p.position.z> -142.48 and t>FIRST+10. and game.objective_t< -9.74:
		game.objective_t=3.14

func begin():
	active=true
	start=p.global_transform
	start_angles=Vector3(p.head.rotation.x,p.rotation.y,p.cam.rotation.z)
	start_fov=p.cam.fov
	approach=.377+.387*minf(1.47,p.position.distance_to(EDGE))
	clasp=approach+CLASP
	p.clean_input()
	p.velocity=Vector3.ZERO
	p.torch.visible=false
	game.world.dispenser.auto_look=false
	game.prompt=""
	game.objective_t=.0
	game.busy=true

func step(i:int)->Vector3:
	var m:Vector3=ladder.treads[i].global_position
	m.y+=.057
	m.x+=.112
	return m

func boarding(dt:float):
	var age:=elapsed-approach
	var u:=elapsed-clasp
	var leaving:=smoothstep(.0,approach,elapsed)
	var v1:=smoothstep(-.073,.523,age)
	var v2:=smoothstep(.476,1.106,age)
	var v3:=smoothstep(1.036,1.718,age)
	var v4:=smoothstep(2.587,3.376,age)
	var eye:Vector3=start.origin.lerp(EDGE,leaving)
	eye=eye.lerp(step(3),v1).lerp(step(2),v2).lerp(step(1),v3).lerp(step(0),v4)
	p.position=eye
	var shift:=sin(5.34*age)*sin(clampf(age/1.76,.0,1.)*PI)
	var offset:=Vector3(-.031*shift,1.63-.162*actor.pulse(age,.114,.496,.753,1.376)
		-.02*shift,.0)
	var camera:=eye+offset
	var face:Vector3=actor.head.global_position+actor.head.global_basis.z*.076
	var hand:Vector3=actor.offer.contact
	var to_face:float=.517-.289*actor.pulse(u,-.741,-.214,.226,.648)
	to_face=lerpf(to_face,.938,smoothstep(.489,1.164,u))
	var target:Vector3=hand.lerp(face,to_face)
	var gaze:=target-camera
	var yaw:=atan2(-gaze.x,-gaze.z)
	var pitch:=atan2(gaze.y,Vector2(gaze.x,gaze.z).length())
	var blend_in:=smoothstep(.0,approach+.031,elapsed)
	p.rotation.y=lerp_angle(start_angles.y,yaw,blend_in)
	p.pitch=lerpf(start_angles.x,pitch,blend_in)
	p.head.global_position=camera
	p.head.rotation.x=p.pitch
	p.cam.rotation.y=.0
	p.cam.fov=lerpf(start_fov,65.+5.836*actor.pulse(u,-.033,.286,.391,.847)-7.11*smoothstep(.677,1.721,u),blend_in)
	p.cam.rotation.z=lerpf(start_angles.z,.021*shift,blend_in)
	if p.at_rest<.869:
		p.at_rest=move_toward(p.at_rest,1.,dt*5.311)
		p.arms.tick(dt)
	else:p.arms.rig.visible=false
	var end_pulse:float=actor.pulse(u,.951,1.323,1.544,2.009)
	p.cam.rotation.z-=.037*end_pulse
	position_hand(u)
	if age>.398 and not first:
		first=true
		game.sfx.play("bootleft",-10.311,.874)
	if u>.047 and not taken:
		taken=true
		game.sfx.play("holdfast",-7.13)
	if age>.969 and not second:
		second=true
		game.sfx.play("bootright",-12.014,.918)
	if age>1.536 and not third:
		third=true
		game.sfx.play("bootleft",-14.353,.821)
	if not spoke and u>1.164:
		spoke=true
		game.subtitle(MetroText.t("Успели.","We made it."),1.451,game.dialogue.HOME)
	fade=smoothstep(1.74,END_TIME,u)
	if u>END_TIME:game.finish()

func position_hand(u:float):
	if u<-.751:return
	var cam:Camera3D=p.cam
	var hand:Vector3=actor.offer.contact
	var palm:Basis=actor.offer.grip*Basis(Vector3.RIGHT,PI)
	var desired:=cam.global_basis.transposed()*palm
	var target:=cam.to_local(hand)-desired*Vector3(.0,-.071,-.021)*SIZE
	weight=smoothstep(-.751,.0,u)
	pressure=smoothstep(.028,.274,u)
	var loose:=Basis.from_euler(Vector3(-.173,-.33,.137))*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI)
	var motion:=loose.slerp(desired,weight)
	var start_hand:=Vector3(-.211,-.629,-.316)
	var reach:=Vector3(-.319,-.137,-.429)
	var free:=start_hand.bezier_interpolate(reach,target+Vector3(-.018,.123,.064),target,weight)
	var elbow:=Vector3(-.276,-.368,.083)
	var dorsal:=motion.z*.62+Vector3(.0,.453,.211)
	var curl:=.314-.27*weight+.098*pressure
	glove.pose(free,elbow,dorsal,motion,curl,.218-.327*pressure,SIZE,.0+p.hp,.213*pressure)
	glove.joints.support("L",weight,pressure)
	skin=cam.to_global(glove.contact)
	catch_error=skin.distance_to(hand)
	if u>1.418 and cam.unproject_position(skin).y>p.get_viewport().get_visible_rect().size.y*1.393:
		glove.visible=false
