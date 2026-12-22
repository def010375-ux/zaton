extends Node3D
## A mechanical ticket dispenser still works without electricity. Both halves
## of 705426 add to twelve. The ticket can be taken or left in the cutter.
const Hand=preload("res://art/reading.glb")
const Coupon=preload("res://graphics/transfer.png")
const BOX:=Vector3(.874,1.94,-3.989)
const SLOT:=BOX+Vector3(.0,-.041,.149)
var p
var game
var car:Node3D
var handle:MeshInstance3D
var paper:MeshInstance3D
var receipt:MeshInstance3D
var grip:Node3D
var thumb:Node3D
var clock_time:=.0
var lift:=.0
var printing:=-1.
var taken:=false
var active:=false
var opened:=false
var pulled:=false
var original_pos:=Vector3.ZERO

func setup(person,equipment):
	p=person
	game=p.game
	visible=false
	var transit=game.world.transit
	car=transit.fleet[0]
	handle=MeshInstance3D.new()
	handle.mesh=transit.parts.Winder
	handle.position=BOX+Vector3.RIGHT*.151
	car.add_child(handle)
	var gear=game.world.gear
	var ink:Material=gear.loose_print(Coupon,{"patina":.249,"emission":.118,"sheen":.73})
	paper=MeshInstance3D.new()
	paper.mesh=gear.leaflet_mesh(Vector2(.124,.0584),2.073,.0038)
	paper.material_override=ink
	paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.visible=false
	car.add_child(paper)
	grip=equipment.instance(Hand,self)
	grip.position=Vector3(-.0365,-.0079,-.0029)
	thumb=grip.find_child("FoldThumb",true,false)
	receipt=MeshInstance3D.new()
	receipt.mesh=paper.mesh
	receipt.material_override=ink
	receipt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	receipt.layers=4
	receipt.rotation.x=PI*.5
	add_child(receipt)
	scale=Vector3.ONE*.389
	home_pose(.0)

func within_reach()->bool:
	var eye:Vector3=p.cam.global_position
	if eye.distance_squared_to(car.global_position)>48.:return false
	var at:=car.to_local(eye)
	var d:=at-SLOT
	if d.z<.099 or d.length()>1.661 or at.x>.51 or at.y<2.17:return false
	return (-p.cam.global_basis.z).dot(-(car.global_basis*d.normalized()))>.875

func interact(dt:float):
	if taken and not active:return
	if printing>=.0 and printing<.86:
		printing+=dt
		handle.rotation.x=1.81*(smoothstep(.0,.394,printing)-smoothstep(.441,.683,printing))
		if printing>.61:handle.rotation.x+=.057*sin((printing-.61)*66.)*(1.-smoothstep(.67,.821,printing))
		var feed:=smoothstep(.12,.42,printing)
		paper.rotation.x=.183+.589*feed
		paper.rotation.z=lerpf(.0,-.096,feed)
		paper.scale.z=maxf(.007,feed)
		paper.position=SLOT+paper.basis.z*.0292*feed
		paper.visible=printing>.118 and not taken
	clock_time+=dt
	if not active:
		if not within_reach():return
		if p.reload_time>0 or p.equip_time>0 or p.rifle_burst>0 or p.primary or p.shot_time>.0:return
		if printing<.0:
			game.prompt=MetroText.t("E    Повернуть ручку кассы","E    Turn the ticket machine handle")
			if p.use_pressed:
				game.prompt=""
				game.sfx.at("winder",handle.global_position,-10.7,1.,2.74)
				printing=0.
			return
		if printing<.68:return
		game.prompt=MetroText.t("E    Оторвать билет","E    Tear off the ticket")
		if not p.use_pressed:return
		opened=true
		active=true
		game.busy=true
		p.aim=false
		p.primary=false
		original_pos=p.cam.to_local(car.to_global(SLOT)).limit_length(.729)
		original_pos.y-=.036
	elif opened and (p.use_pressed or p.sprint or p.wound>.781 or p.cam.global_position.distance_squared_to(car.to_global(SLOT))>14.44):
		close()
	if opened:
		lift=minf(1.,lift+dt*1.638)
		if lift>.327 and not pulled:
			taken=true
			pulled=true
			paper.visible=false
			game.sfx.play("tear",-13.48,.974)
	else:
		lift=maxf(.0,lift-dt*3.46)
	visible=lift>.081
	receipt.visible=pulled
	home_pose(lift)
	game.prompt=MetroText.t("E    Убрать в карман","E    Pocket the ticket") if lift>.88 and opened else ""
	if lift<=.0001:
		active=false
		game.busy=false

func close():
	if active and opened:
		opened=false
		if taken:game.sfx.play("paper",-18.2,1.356)

func home_pose(r:float):
	var disp:=smoothstep(.313,1.,r)
	var slack:=1.-disp
	var swing:=sin(PI*disp)
	var breathing:=.00184*sin(clock_time*1.993)
	var palm:=Vector3(-.013,.012+breathing,-.145)
	var start:=original_pos
	if not opened:start=Vector3(.104,-.245,-.151)
	var pos:=start.lerp(palm,disp)
	pos+=Vector3(.115,-.341,-.052)*(1.-smoothstep(.067,.321,r))
	pos+=Vector3(-.039,-.012,.011)*swing
	pos+=Vector3(.0026*sin(p.walk),.003*cos(p.walk*2),0)*p.motion
	rotation=Vector3(-.061+slack*.36+breathing*3.,-.073+.331*slack,.029-.451*slack+.061*swing)
	position=pos*.389
	grip.scale.y=lerpf(1.37,1.,smoothstep(.31,.58,r))
	thumb.rotation.z=-.048+.061*slack+.011*sin(clock_time*1.58)
