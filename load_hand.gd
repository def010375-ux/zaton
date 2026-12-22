extends RefCounted

## Palm and round share a moving grip socket. For the last three rounds the
## hand pulls the red crimp out of a side loop before turning into the gate.
const CUP:=Vector3(.0,-.042,-.374)
const BELT:=Vector3(.208,-.259,-.012)
const GATE:=Vector3(.0,-.081,-.135)
const LOOSE:=Vector3(-.014,-.174,-.086)
const CLEAR:=Vector3(.029,-.186,-.154)
const REST_TILT:=Vector3(.815,.568,.547)
const LOOP_TILT:=Vector3(.865,.129,-.369)
var pieces:Array[MeshInstance3D]=[]
var pockets:Array[Vector3]=[]
var grip:=.0
var reach:=.0
var centre:=CUP
var axis:=Basis.IDENTITY

func setup(hand:Node3D,spares:Array[Node3D]):
	for obj in hand.find_children("*","MeshInstance3D",true,false):
		if obj.get_blend_shape_count()>0 and obj.find_blend_shape_by_name("Parcel")==0:
			pieces.append(obj)
	for spare in spares:pockets.append(spare.position)

func pinch(fraction:float):
	if is_equal_approx(fraction,grip):return
	grip=fraction
	for part in pieces:part.set_blend_shape_value(0,grip)

func collect(left:int)->Vector3:
	if left<=0 or left>3:return BELT
	return pockets[left-1]+Vector3(-.018,-.044,.0)

func pose(p,act:Node3D,palm:Node3D,mag:Node3D,spares:Array[Node3D]):
	var loader=p.loader
	var take:bool=loader.carrying()
	var rounds:int=p.reserve[1]-(1 if take else 0)
	for j in spares.size():spares[j].visible=j<rounds
	mag.visible=take
	var home:=CUP+Vector3.BACK*act.position.z
	reach=loader.hand*(1.-smoothstep(.0,.384 if loader.dry else .86,loader.release))
	if reach<.00001:
		pinch(.0)
		palm.position=Vector3.BACK*act.position.z
		palm.rotation=Vector3.ZERO
		centre=home
		axis=Basis.IDENTITY
		return
	var u:float=loader.phase
	var current:int=p.reserve[1]+loader.fed-mini(loader.maximum-1,floori(loader.loads))
	var loop:=current<=3
	var first:=collect(current)
	var flex:=smoothstep(.0,.107,u)
	var leave:=smoothstep(.636,.923,u)
	var arrive:=smoothstep(.201 if loop else .083,.502,u)
	var advance:=smoothstep(.472,.709,u)
	var next:=collect(current-1) if loader.loads<float(loader.maximum)-.00001 and loader.fed<loader.maximum else CLEAR
	var euler:Vector3=LOOP_TILT if loop else REST_TILT
	var on_belt:=first
	if loop:on_belt+=Vector3(-.016,-.103,.005)*smoothstep(.068,.27,u)
	var point:=on_belt.lerp(LOOSE,arrive)
	euler=euler.lerp(Vector3(.339,.483,.598),arrive)
	point=point.lerp(GATE+Vector3(.0,-.016,.031),advance)
	euler=euler.lerp(Vector3(.128,.309,.434),advance)
	point=point.lerp(next,smoothstep(.71,1.,u))
	euler=euler.lerp(LOOP_TILT if current<=4 and loader.fed<loader.maximum else REST_TILT,smoothstep(.71,1.,u))
	# Curve away from the tube and fore-end on both ends of a load.
	centre=home.lerp(point,reach)+Vector3(-.021,-.077,.0)*sin(PI*reach)
	axis=Basis.from_euler(euler*reach)
	var hold:=.055*reach*(smoothstep(.242,.466,u) if loop else 1.)
	if current==4 and loader.fed<loader.maximum:hold*=1.-smoothstep(.71,1.,u)
	palm.transform=Transform3D(axis,centre-axis*(CUP+Vector3.FORWARD*hold))
	pinch(reach*(.252+.748*flex*(1.-leave)))
	if not take:return
	var push:=smoothstep(.558,.694,u)
	var seat:=GATE+Vector3(.0,.032,-.054)*push
	var goal:=centre.lerp(seat,smoothstep(.471,.68,u))
	var angle:=euler
	if loop:
		var pull:=smoothstep(.068,.27,u)
		var swivel:=smoothstep(.242,.492,u)
		goal=(pockets[current-1]+Vector3.DOWN*.118*pull).lerp(goal,swivel)
		angle=Vector3(-PI*.5,.0,.0).lerp(euler,swivel)
	mag.position=goal
	mag.rotation=angle*(1.-push)
