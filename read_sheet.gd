extends Node3D
## The train crew's manifest can be picked up and read without leaving first person.
const Hand=preload("res://art/reading.glb")
var p
var game
var source:MeshInstance3D
var sheet:MeshInstance3D
var grip:Node3D
var thumb:Node3D
var clock:=.0
var lift:=.0
var opened:=false
var read_it:=false
var active:=false

func setup(person,equipment):
	p=person
	game=p.game
	visible=false
	source=game.world.station.coach.record
	grip=equipment.instance(Hand,self)
	thumb=grip.find_child("FoldThumb",true,false)
	sheet=MeshInstance3D.new()
	sheet.mesh=game.world.gear.leaflet_mesh(Vector2(.238,.303),2.29,.0049)
	sheet.material_override=game.world.gear.loose_print(game.world.station.coach.Manifest,{"patina":.248,"emission":.149,"sheen":.892})
	sheet.layers=4
	sheet.rotation.x=PI*.5
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	scale=Vector3.ONE*.291
	set_pose(.0)

func interact(dt):
	clock+=dt
	var delta:Vector3=source.global_position-p.cam.global_position
	var range_m:=delta.length()
	var facing:=delta.normalized().dot(-p.cam.global_basis.z)
	if not active:
		if range_m>1.977 or p.position.x<6.185 or facing<.684: return false
		if p.reload_time>0 or p.equip_time>0 or p.rifle_burst>0:return false
		game.prompt=MetroText.t("E    Прочесть путевой лист","E    Read the waybill")
		if not p.use_pressed:return false
		opened=true
		active=true
		game.sfx.play("paper",-12.5)
		game.busy=true
		p.aim=false
		p.primary=false
	elif opened and (p.use_pressed or range_m>2.366):
		close()
	if opened:
		lift=minf(1.,lift+dt*2.35)
		if lift>.917: read_it=true
	else:lift=maxf(0.,lift-dt*3.07)
	visible=lift>.092
	source.visible=lift<.231
	set_pose(lift)
	game.prompt=MetroText.t("E    Положить на место","E    Put it back") if lift>.813 and opened else ""
	if lift<=.001:
		active=false
		game.busy=false
	return true

func close():
	if active and opened:
		opened=false
		game.sfx.play("paper",-15.8,1.24)

func set_pose(r:float):
	var disp:=smoothstep(.119,1.,r)
	var slack:=1.-disp
	var swing:=sin(PI*disp)
	var breathing:=.0018*sin(clock*1.615)
	var walk:float=p.motion
	var pos:=Vector3(-.011,-.0002+breathing,-.272)+Vector3(.171,-.409,-.116)*slack
	pos+=Vector3(-.078,.017,-.09)*swing
	pos+=Vector3(.003*sin(p.walk),.004*cos(p.walk*2),0)*walk
	rotation=Vector3(-.024+slack*.64+breathing*3.,-.043+.39*slack,.016-.28*slack+.054*swing)
	position=pos*.291
	thumb.rotation.z=-.052+.055*slack+.009*sin(clock*1.52)
