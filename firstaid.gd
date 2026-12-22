extends Node3D
## First person treatment. One physical cartridge moves from the holder
## into the palm. The plunger and pressure gauge share the transfer curve.
const Cabinet=preload("res://sanitary.gd")
const Dial=preload("res://manometer.gd")
const Glove=preload("res://art/paramedic.glb")
const Sleeve=preload("res://sleeves.gd")
const GRAB:=.417
const BEGIN:=1.217
const SEATED:=1.371
const DRAIN:=1.484
const EMPTY:=1.934
const DONE:=2.416
const RECOVERY:=54.
const VIEW_SCALE:=.241
var p
var game
var gear
var units:Array[Cabinet]=[]
var pennant:=preload("res://pennant.gd").new()
var source:Cabinet
var active:=false
var grabbed:=false
var t:=.0
var count:=0
var transferred:=.0
var healing:=.0
var removed:=0
var aborted:=0
var pending:=-1
var right:Node3D
var left:Node3D
var thumb:Node3D
var index:Node3D
var cuff:MeshInstance3D
var reach_slot:=-1
var cuff_end:=Vector3.ZERO
var elbow:=Vector3.ZERO
var wrist:=Vector3.ZERO
var monitor:Dial
var bottle:Node3D
var vial:Node3D
var plunger:Node3D
var start:=Transform3D.IDENTITY
var plug:=Transform3D.IDENTITY
var digits:Array[Node3D]=[]
var screen:=Transform3D.IDENTITY
var docked:=Transform3D.IDENTITY
var meter:Node3D
var brace:Sleeve
var click:=.0
var lean_offset:=Vector3.ZERO
var neutral_dist:=.0
var lean_max:=.0

func setup(person,kit):
	p=person
	game=p.game
	gear=kit
	var world=game.world
	station(world.ascent,Vector3(22.912,2.218,-40.744),.0)
	station(world.heatmain.structures[1],Vector3(40.913,1.523,.632),.0)
	pennant.mount(world,units[1].casework)
	left=gear.instance(gear.Left,self)
	brace=Sleeve.new(left,1)
	var needle:Node3D=left.find_child("Needle",true,false)
	monitor=Dial.new(needle)
	monitor.inlet(gear,brace.from_wrist)
	meter=needle.get_parent()
	right=gear.instance(Glove,self)
	for j in 3:digits.append(right.find_child("Loop"+str(j),true,false))
	thumb=right.find_child("Opposed",true,false)
	index=right.find_child("Push",true,false)
	cuff=right.find_child("Gauntlet",true,false)
	wrist=cuff.position
	reach_slot=cuff.find_blend_shape_by_name("Reach")
	elbow=Vector3(.247,-.126,.231).normalized()
	visible=false

func station(parent:Node3D,at:Vector3,heading:float):
	var unit:=Cabinet.new()
	unit.setup(game.world,parent,gear,at,heading)
	units.append(unit)

func watching(unit:Cabinet,loose:=false)->bool:
	var eye:Vector3=p.cam.global_position
	if unit.used or eye.distance_squared_to(unit.frame.origin)>3.367:return false
	var local:=unit.frame.affine_inverse()*eye
	var shift:=local-Cabinet.SEAT
	if local.z<.209 or absf(local.x)>local.z*1.164 or absf(local.y)>.586:return false
	if shift.length()>(1.642 if loose else 1.283):return false
	var ahead:Vector3=unit.frame.basis.transposed()*(-p.cam.global_basis.z)
	var at:Vector3=local+ahead*((Cabinet.SEAT.z-local.z)/minf(ahead.z,-.01))
	return ahead.z<-.246 and absf(at.x)<(.711 if loose else .317) and absf(at.y)<(.626 if loose else .396)

func interact(dt:float)->bool:
	if active:
		advance(dt)
		return true
	if game.busy or p.equip_time>.0 or p.reload_time>.0 or p.rifle_burst or p.primary or p.shot_time>.0:return false
	for next in units:
		if not watching(next):continue
		if p.hp>=99.999:
			game.prompt=MetroText.t("Здоровье в норме","Already at full health")
			return true
		game.prompt=MetroText.t("E    Воспользоваться аптечкой","E    Use the medkit")
		if p.use_pressed:begin(next)
		return true
	return false

func begin(next:Cabinet):
	source=next
	active=true
	t=.0
	transferred=.0
	healing=.0
	grabbed=false
	visible=true
	right.visible=false
	left.visible=false
	game.busy=true
	game.prompt=""
	p.aim=false
	p.primary=false
	p.press=false
	bottle=source.dose
	vial=bottle.find_child("Dose",true,false)
	plunger=bottle.find_child("Plunger",true,false)
	monitor.point_to(p.hp)
	pending=-1

func lean(dt:float):
	if active:
		# Shift the eye along the unobstructed line to the visible handle.
		# The body stays on the ground. Yaw, pitch and movement are still
		# controlled by the player. Step away or turn early to abort.
		var gap:Vector3=source.frame*Cabinet.SEAT-p.head.global_position
		var amount:=smoothstep(.0,.386,t)*(1.-smoothstep(.46,1.017,t))
		neutral_dist=gap.length()
		var travel:=minf(.491,maxf(.0,neutral_dist-.673))
		lean_offset=gap.normalized()*travel*amount
		lean_max=maxf(lean_max,lean_offset.length())
	elif not lean_offset.is_zero_approx():
		lean_offset=lean_offset.lerp(Vector3.ZERO,1.-exp(-dt*13.9))
		if lean_offset.length_squared()<.000001:lean_offset=Vector3.ZERO
	else:return
	p.cam.position=p.head.global_basis.transposed()*lean_offset

func take():
	grabbed=true
	removed+=1
	source.cut_power()
	start=p.cam.global_transform.affine_inverse()*bottle.global_transform
	game.sfx.at("clip_open",bottle.global_position,-12.14,1.023,1.64)
	bottle.reparent(self,false)
	for item in bottle.find_children("*","MeshInstance3D",true,false):
		item.layers=4
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.ignore_occlusion_culling=true

func close():
	if grabbed:
		count+=1
		bottle.visible=false
	else:
		aborted+=1
		source.unclip(.0)
	bottle=null
	grabbed=false
	active=false
	visible=false
	game.busy=false
	p.primary=false
	p.press=false
	if pending>=0:p.select_weapon(pending)
	pending=-1

func set_grip(r:float,down:float):
	for j in 3:
		digits[j].rotation.y=-(1.-smoothstep(.0,.869+.064*j,r))*(.924-.094*j)
	thumb.rotation.y=-.619*(1.-r)
	thumb.rotation.x=-.267*(1.-r)
	index.rotation.z=.136*down-.472*(1.-r)

func crossed(at:float,dt:float)->bool:
	return t>=at and t-dt<at

func advance(dt:float):
	t+=dt
	if t>=DONE:
		close()
		return
	if t<GRAB and (neutral_dist>1.349 or not watching(source,true)):
		close()
		return
	if not grabbed and t>=GRAB:take()
	if crossed(.102,dt):game.sfx.play("coat_pull",-17.24,.947)
	if crossed(.641,dt):game.sfx.play("coat_settle",-21.31,1.117)
	if crossed(1.322,dt):game.sfx.play("check_seat",-15.31)
	if crossed(1.448,dt):game.sfx.play("pressure",-14.11)
	if crossed(1.962,dt):game.sfx.play("check_free",-14.21)
	if crossed(2.093,dt):game.sfx.play("coat_pull",-19.1,1.136)
	var contact:=smoothstep(.094,.364,t)
	var lift:=smoothstep(.451,.893,t)
	var out:=smoothstep(2.011,DONE,t)
	var slide:=smoothstep(BEGIN,SEATED,t)-smoothstep(1.946,2.067,t)
	var depth:=.00932*slide
	click=smoothstep(1.372,DRAIN,t)-smoothstep(1.898,2.051,t)
	source.unclip(smoothstep(.367,.465,t)*.987-smoothstep(.577,.746,t)*.629)
	var flow:=smoothstep(DRAIN,EMPTY,t)
	if flow>transferred:
		var dose:=minf(100.-p.hp,(flow-transferred)*RECOVERY)
		p.hp+=dose
		healing+=dose
		transferred=flow
	vial.scale.y=maxf(.01,1.-flow)
	vial.visible=flow<.995
	plunger.position.y=.077-.0061*click
	monitor.push(depth)
	monitor.point_to(p.arms.hp_shown)
	set_grip(smoothstep(.248,.414,t),click)
	pose_dial(slide,flow,out)
	pose_glove(contact,lift,out,depth)

func pose_dial(slide:float,flow:float,out:float):
	var shown:=smoothstep(.597,.968,t)*(1.-smoothstep(2.104,2.411,t))
	left.visible=shown>.006
	var n:=monitor.normal
	var from:=-brace.from_wrist.slide(n).normalized()
	var source_axis:=Basis(from,n.cross(from),n)
	var outward:=Vector3(.191,.417,.916).normalized()
	var along:=Vector3(.914,.434,-.152).slide(outward).normalized()
	var facing:=Basis(along,outward.cross(along),outward)
	var shake:=.0026*sin(73.23*t)*sin(PI*flow)
	var release:=.00531*sin(PI*out)
	var push:=.0081*slide+.0043*click
	var b:=facing*source_axis.transposed()
	b=Basis.from_euler(Vector3(-.893*(1.-shown)+push*2.83,-.417*(1.-shown),.268*(1.-shown)+shake*2.7))*b
	var at:=Vector3(-.079,-.067,-.351)
	at+=Vector3(-.079,-.39,.047)*(1.-shown)
	at+=Vector3(.0026*sin(t*4.3),.0029*cos(t*5.2)-push+release,.00371*sin(t*6.37)-.32*push)
	at+=Vector3(shake,.27*shake,.0)+Vector3(-p.sway.x,p.sway.y,.0)*.449
	var center:Vector3=brace.cuff.transform*meter.position
	var local:=Transform3D(b,at-b*center)
	left.transform=view(local)
	plug=local*brace.cuff.transform*meter.transform*monitor.socket.transform
	docked=plug

func view(m:Transform3D,f:=VIEW_SCALE)->Transform3D:
	return Transform3D(m.basis.scaled_local(Vector3.ONE*f),m.origin*f)

func pose_glove(contact:float,lift:float,out:float,depth:float):
	right.visible=contact>.0001
	if not right.visible:return
	var aim:=smoothstep(.899,BEGIN,t)
	var lift_out:=smoothstep(2.046,DONE,t)
	var away:=smoothstep(1.946,2.163,t)
	var rest:=Transform3D(Basis.from_euler(Vector3(.092,-.286,.384)),Vector3(.347,-.649,-.349))
	var target:Transform3D=start if grabbed else p.cam.global_transform.affine_inverse()*bottle.global_transform
	# Lift straight out of the jaws before turning the wrist. The tool
	# stops above the port with its axis already aligned to the check.
	var path:=rest.interpolate_with(target,contact)
	path.origin+=Vector3(.036,.131,.118)*sin(PI*contact)
	var up:=Transform3D(Basis.from_euler(Vector3(.115,-.26,-.153)),Vector3(.133,.059,-.376))
	up.origin+=Vector3(-p.sway.x,p.sway.y,.0)*.618
	var sweep:=path.interpolate_with(up,lift)
	sweep.origin+=path.basis.z*.121*sin(PI*lift)+Vector3(.092,.066,.0)*sin(PI*lift)
	var seat:=plug
	seat.origin+=plug.basis.y*(.0921-depth+.0483*(1.-aim)+.091*away)
	seat.basis=seat.basis*Basis(Vector3.UP,-.093-.084*click)
	screen=sweep.interpolate_with(seat,aim)
	screen.origin+=Vector3(.009,.051,.0)*sin(aim*PI)
	screen=screen.interpolate_with(rest,lift_out)
	screen.origin+=Vector3(.033,.073,.0)*sin(PI*out)
	# Scale position and object by the same fraction behind the camera's
	# near field. This keeps projection continuous on release from the rack.
	var size:=lerpf(1.,VIEW_SCALE,smoothstep(.417,.714,t)) if grabbed else .99
	right.transform=view(screen,size)
	if grabbed:bottle.transform=right.transform
	var joint:=screen*wrist
	var wanted:=Vector3(.418,-.316,-.019)
	if lift<1.:wanted=wanted.lerp(Vector3(.276,-.423,-.052),contact*(1.-lift))
	var dir:=screen.basis.transposed()*joint.direction_to(wanted)
	cuff.quaternion=Quaternion(elbow,dir)
	var length:=joint.distance_to(wanted)
	var extended:=clampf((length-.344)/1.135,.0,1.)
	if reach_slot>=0:cuff.set_blend_shape_value(reach_slot,extended)
	cuff_end=screen*(wrist+cuff.basis*elbow*(.361+extended*1.135))

