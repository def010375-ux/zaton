extends "res://geo.gd"
## Landing Three. The lamp, cap, lever and their collision shapes share
## local pivots. A red flash fired through the bore calls the last ferry.
const Metal=preload("res://shaders/enamel.gdshader")
const Plates=preload("res://graphics/red_plates.gd")
const Assembly=preload("res://art/dispenser.glb")
const BASE:=Vector3(29.074,7.708,-142.22)
const YAW:=.523
const HINGE:=Vector3(.1745,1.3951,-.151)
const SEAT:=Vector3(.0,.936,.338)
const LAMP:=Vector3(.0,1.163,.375)
const LIP:=Vector3(-.0561,1.3812,-.1499)
const REST:=.313
const DOWN:=1.199
const KNOB:=Vector3(.0,.0,.166)
var w
var gear
var paint:={}
var parts:Dictionary
var cap:MeshInstance3D
var handle:MeshInstance3D
var cap_hit:CollisionShape3D
var lever_hit:CollisionShape3D
var pilot:OmniLight3D
var prism:ShaderMaterial

func enamel(hex:String,span:float,offset:Vector2,chip:=.952,rough:=.35)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Metal
	var data={"finish_map":preload("res://materials/t17_enamel.png"),
		"beads":preload("res://materials/beads.png"),"corrosion":gear.Oxide,"fields":gear.Fields,
		"tint":Color(hex),"span":span,"offset":offset,"chip":chip,"rough":rough}
	for key in data:mat.set_shader_parameter(key,data[key])
	return mat

func materials():
	paint.scarlet=enamel("ac2b16",.757,Vector2(.726,.76))
	paint.saffron=enamel("e19629",.494,Vector2(.64,.374),.798,.392)
	for a in [
		["oldbolt","795037",.409,.61,.831,.67,.491],
		["phenol","292021",.267,.106,.019,.272,.361],
		["sooty","221c1a",.625,.326,.171,.633,.366],
		["marine","463e32",.611,.09,.13,.255,.231],
		["bakedivory","f1d8ac",.315,.166,.231,.573,.381],
		["dullbrass","b4753a",.356,.616,.473,.74,.281]]:
		paint[a[0]]=gear.finish(a[0],a[1],a[2],a[3],a[4],a[5],a[6],gear.Bluing,
			{"grain":.632,"gloss":.471,"break_up":.216,"edge_metal":Color("d9b786")})
	prism=gear.finish("amberprism","ff850f",.211,.042,.0,.195,.242,gear.Bluing,
		{"lit":6.831,"grain":.311,"gloss":.417})
	paint.amberprism=prism

func populate(world):
	w=world
	gear=w.gear
	name="Красный сигнал"
	position=BASE
	rotation.y=YAW
	mats=w.mats
	gear.sources.append(Plates)
	materials()
	parts=gear.library(Assembly,paint)
	for key in parts:
		if key in ["SignalCap","LaunchLever"]:continue
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	handle=prefab(self,parts.LaunchLever,SEAT,Vector3(REST,.0,.0))
	handle.name="Рукоять"
	lever_hit=bullet_mesh(self,parts.LaunchLever,SEAT,handle.rotation)
	cap=prefab(self,parts.SignalCap,HINGE)
	cap.name="Крышка"
	cap.basis=lid_pose(.0)
	cap_hit=bullet_mesh(self,parts.SignalCap,HINGE,cap.rotation)
	gear.label(self,"lifeline",Vector3(.0,1.042,.3171),.282,.093,Vector3.ZERO,
		{"patina":.656,"sheen":.421,"emission":.071})
	pilot=point(self,LAMP+Vector3(.0,.018,.112),"ff7018",.066,2.978)
	pilot.omni_attenuation=1.114
	pilot.light_specular=.119
	pilot.light_volumetric_fog_energy=2.49
	pilot.light_size=.089
	walking_block(self,Vector3(.0,.531,.0),Vector3(.807,1.137,.57))
	walking_block(self,Vector3(.0,.702,.28),Vector3(.461,1.264,.35))
	walking_block(self,Vector3(-.038,1.134,-.092),Vector3(.437,.52,.426))

func lid_pose(jolt:float)->Basis:
	return Basis.from_euler(Vector3(-.1379,.0036,.052))*Basis(Vector3.BACK,-2.631+jolt)

func grip()->Vector3:
	return handle.to_global(KNOB)

func muzzle()->Vector3:
	return to_global(LIP)


const LIGHT_TIME:=.682
var launched:=false
var pulled:=false
var engaged:=false
var grip_eye:Vector3
var started:=false

func reachable(eye:Vector3,direction:Vector3)->bool:
	var p:=to_local(eye)
	var ray:=to_global(Vector3(.0,1.076,.371))-eye
	if p.z<.346 or ray.length_squared()>1.774*1.774:return false
	if direction.dot(ray.normalized())<.317:return false
	var test:=PhysicsRayQueryParameters3D.create(eye,grip(),1|8)
	return get_world_3d().direct_space_state.intersect_ray(test).is_empty()

func begin(avatar):
	started=true
	grip_eye=grip()
	auto_look=not avatar.aim and avatar.game.panel.look
	start_look=Vector2(avatar.rotation.y,avatar.pitch)
	avatar.rifle_burst=0

func lean(avatar,t:float):
	if not started or t>1.184:return
	var weight:=smoothstep(.0,.347,t)*(1.-smoothstep(.56,1.128,t))
	var eye:Vector3=avatar.head.global_position
	var ray:=grip_eye-eye
	var amount:=clampf(ray.length()-.81,.0,.564)
	var offset:=ray.normalized()*amount
	# Stop short of the mechanism even if the player keeps walking.
	var facing:float=clampf(-avatar.cam.global_basis.z.dot(ray.normalized()),.0,1.)
	avatar.head.global_position=eye+weight*facing*(offset+Vector3.DOWN*.058)

func animate(t:float,dt:float):
	if t>2.166:return
	var push:=smoothstep(.311,.554,t)
	var cam_lag:=smoothstep(.31,.442,t)*(1.-smoothstep(.44,.542,t))
	var bounce:=maxf(.0,t-.534)
	var friction:=.047*cam_lag+.033*exp(-bounce*17.)*sin(bounce*51.)
	handle.rotation.x=lerpf(REST,DOWN,push)-friction
	lever_hit.global_transform=handle.global_transform
	if not engaged and t>=.272:
		engaged=true
		w.game.sfx.at("pawl",grip_eye,-6.43,1.)
	if t>=.537:pulled=true
	var red:=smoothstep(.518,.584,t)
	pilot.light_energy=lerpf(.066,.0,red)
	prism.set_shader_parameter("lit",lerpf(6.831,.06,red))
	var age:=maxf(.0,t-LIGHT_TIME)
	var jolt:=.151*exp(-age*5.87)*sin(age*28.)
	cap.basis=lid_pose(jolt)
	cap_hit.global_transform=cap.global_transform
	if not launched and t>=LIGHT_TIME:
		launched=true
		w.game.sfx.play("launch",-5.44)
		w.game.player.shake=maxf(w.game.player.shake,.023)
		w.game.player.kick+=.023
		w.flare.visible=true


var start_look:=Vector2.ZERO
var auto_look:=false
var attention:=.0
var landing_fov:=34.
# Only help a still player look up after the pull. A turn, a step, a shot
# or aiming takes ownership immediately, without a return to the start pose.
func glance(avatar,t:float):
	if not auto_look:return
	attention+=avatar.look.length()
	if attention>3. or avatar.reload_time>0. or avatar.equip_time>0. or avatar.aim or avatar.primary or avatar.press or avatar.velocity.length_squared()>2.43 and t>.18:
		auto_look=false
		return
	if t<.402:return
	var ray:=Vector3(26.63,19.96,-197.)-Vector3(avatar.position)
	var yaw:=wrapf(atan2(-ray.x,-ray.z)-start_look.x,-PI,PI)
	if absf(yaw)>1.38:
		auto_look=false
		return
	var angle:float=atan2(ray.y-1.63,Vector2(ray.x,ray.z).length())
	var a:=smoothstep(.402,.935,t)
	var b:=smoothstep(1.663,4.42,t)
	avatar.rotation.y=start_look.x+yaw*a-.052*b
	avatar.pitch=lerpf(start_look.y,angle,a)-b*.133
	if t>4.42:
		var ferry=w.ferry
		var right:=smoothstep(14.381,19.934,t)
		var mark:=Vector3(-.386,3.813,1.311).lerp(Vector3(-2.324,2.819,ferry.ENTRY+.022),right)
		var open:=smoothstep(24.786,27.563,t)
		mark=mark.lerp(Vector3(-2.569,2.428,ferry.ENTRY+.069),open)
		var sight:Vector3=ferry.to_global(mark)-avatar.position-Vector3.UP*1.63
		var target:=atan2(-sight.x,-sight.z)
		var slope:=atan2(sight.y,Vector2(sight.x,sight.z).length())
		if t>24.572:
			# Show the moving steps under the door and leave room over her
			# cap. The two edges are at different distances from the eye.
			var eye:Vector3=avatar.position+Vector3.UP*1.63
			var top:Vector3=ferry.to_global(Vector3(-2.528,3.319,ferry.ENTRY))-eye
			var foot:Vector3=ferry.to_global(Vector3(-3.925,.671,ferry.ENTRY))-eye
			var high:=atan2(top.y,Vector2(top.x,top.z).length())
			var low:=atan2(foot.y,Vector2(foot.x,foot.z).length())
			landing_fov=clampf(rad_to_deg(high-low)+3.116,23.571,55.171)
			slope=lerpf(slope,(high+low)*.5,smoothstep(24.673,27.927,t))
		var weight:=smoothstep(5.3,11.31,t)
		avatar.rotation.y=lerp_angle(avatar.rotation.y,target,weight)
		avatar.pitch=lerpf(avatar.pitch,slope,weight)
