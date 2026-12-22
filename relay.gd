extends Node3D

const Cabinet=preload("res://art/switchboard.glb")
const START:=-.949
const END:=.987
const INPUT_DELAY:=.241
const IMPULSE:=.495

var board:Node3D
var handle:Node3D
var lens:MeshInstance3D
var meters:Array[Node3D]=[]
var w
var gear
var feedback:OmniLight3D
var spark:OmniLight3D
var connected:=false
var timer:=0.
var electrical
var face_point:Vector3

func build(world):
	w=world
	gear=world.gear
	board=gear.install(Cabinet,self,world.LEVER,Vector3(0,-.593,0))
	handle=board.find_child("Pull",true,false)
	handle.rotation.x=START
	lens=board.find_child("Pilot",true,false)
	w.solid(board,Vector3(0,-.11,-.249),Vector3(1.19,2.486,.538))
	face_point=board.to_global(Vector3(-.111,-.084,.156))
	for k in 5: meters.append(board.find_child("Meter"+str(k),true,false))
	var dial={"sheen":.412,"patina":.652,"emission":.072}
	gear.label(board,"volts",Vector3(0,.71,.0877),.329,.329,Vector3.ZERO,dial)
	gear.label(board,"amperes",Vector3(-.362,.657,.0877),.232,.232,Vector3.ZERO,dial)
	gear.label(board,"pressure",Vector3(.357,.657,.0877),.232,.232,Vector3.ZERO,dial)
	gear.label(board,"safety",Vector3(-.367,.347,.0657),.202,.142,Vector3.ZERO,dial)
	gear.label(board,"coil",Vector3(-.107,.347,.0657),.202,.142,Vector3.ZERO,dial)
	gear.label(board,"hazard",Vector3(.322,-.106,.003),.302,.287)
	gear.label(board,"relay",Vector3(0,.981,.0201),.746,.078)
	gear.label(board,"breaker",Vector3(-.108,-.492,.0201),.324,.071)
	gear.label(board,"signal",Vector3(.281,.173,.0151),.214,.051)
	gear.label(board,"inventory",Vector3(0,-.694,.0169),.426,.061)
	gear.label(board,"on",Vector3(.153,-.331,.0161),.089,.046)
	gear.label(board,"off",Vector3(.153,.093,.0161),.089,.046)
	feedback=w.point(board,Vector3(.28,.337,.206),"ff8b21",.43,.636)
	feedback.light_volumetric_fog_energy=.13
	spark=w.point(board,Vector3(-.135,-.011,.417),"d9ecff",0.,3.213)
	update_meters(0.)


func update_meters(t:float):
	for i in 5:
		var delay:=i*.037
		var clock:=maxf(0.,t-IMPULSE-delay)
		var pulse:float=1.-exp(-clock*5.672)*cos(clock*14.216)
		var angle:float=[2.251,2.251,.981,.783,.783][i]
		var finish:float=[-1.189,.216,-.683,-.031,-.331][i]
		meters[i].rotation.z=lerpf(angle,finish,pulse)+minf(.022,clock*.084)*sin(t*12.-i*.961)

func set_power(on:bool):
	connected=on
	lens.material_override=w.mats.green if on else null
	feedback.light_color=Color("4bfac6" if on else "ff8b21")
	feedback.light_energy=.55 if on else .481

func ball()->Vector3:
	return handle.to_global(Vector3(0,0,.445))

func tick(dt:float):
	timer+=dt
	var t:=timer
	var pull:=smoothstep(INPUT_DELAY,IMPULSE+.047,t)
	var settle:=maxf(.0,t-IMPULSE)
	handle.rotation.x=lerpf(START,END,pull)+.18*sin(settle*45.)*exp(-settle*15.)
	update_meters(t)
	spark.light_energy=maxf(0.,3.45*(1.-smoothstep(.0,.148,settle))*(.62+.37*cos(settle*163.))) if settle>0.0 else .0
	if t-dt<INPUT_DELAY and t>=INPUT_DELAY:
		w.game.sfx.at("pivotpin",ball(),-7.94,1.,2.853)
	if not connected and t>=IMPULSE:
		set_power(true)
		w.game.sfx.at("contactor",face_point,-2.62,1.,3.1)
		w.game.scatter.sparks(board.to_global(Vector3(-.119,-.311,.155)),board.global_basis.z,23)
		w.game.scatter.sparks(board.to_global(Vector3(-.489,.098,.068)),board.global_basis.z,8)


# Keep a small margin around the natural stopping point in front of the grille.
# The hero must face a clear path to the handle and stand on the working side.
func reachable(eye:Vector3,forward:Vector3)->bool:
	var dest:=ball()
	var ray:=dest-eye
	if ray.length_squared()>2.372*2.372 or ray.length_squared()<.001:return false
	if forward.dot(ray.normalized())<.401 or board.global_basis.z.dot(eye-dest)<-.021:return false
	var query:=PhysicsRayQueryParameters3D.create(eye,dest,1|8)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
