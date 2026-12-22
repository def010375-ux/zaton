extends RefCounted

## Independent clocks for water in the bore and the old switchgear.
const FALL:=Vector3(-.78,.13,-3.31)
const TRACKS:=[Vector3(-1.571,.084,7.33),Vector3(1.433,.084,5.86),
	Vector3(-1.394,.084,2.117),Vector3(.191,.084,-.086),
	Vector3(-1.068,.084,-3.11),Vector3(-.577,.084,-3.364),Vector3(.488,.084,-8.746)]
const GALLERY:=[Vector3(16.427,.778,-15.73),Vector3(19.434,.778,-18.54),
	Vector3(16.663,.778,-25.271),Vector3(19.313,.778,-32.414),Vector3(16.717,.778,-39.275)]
var rng:=RandomNumberGenerator.new()
var fall:AudioStreamPlayer3D
var mains:AudioStreamPlayer3D
var ring:=.0
var last:=-1
var contacts:=0
var strikes:=0
var current:=.0
var near:=.0
var damp:=.0
var next:=.546
var stream_at:=Vector3.ZERO
var last_pool:=-1
var reservoir:=-1

func _init():
	rng.seed=34118261

func setup(sfx,w):
	fall=sfx.source("cascade",FALL,-15.5,3.54,26.16)
	fall.bus=sfx.RAIL_BUS
	fall.attenuation_filter_cutoff_hz=5411.
	fall.attenuation_filter_db=-19.
	mains=sfx.source("ironhum",w.relay.face_point,-22.87,1.53,16.3)
	mains.bus=sfx.VAULT_BUS
	mains.volume_db=-80.

func drip(sfx,g,at:Vector3,rail:bool):
	var array:Array=TRACKS if rail else GALLERY
	var options:=[]
	for i in array.size():
		if at.distance_squared_to(array[i])<92. and (i!=last_pool or reservoir!=int(rail)):
			options.append(i)
	if not options.size():return
	last_pool=options[rng.randi_range(0,options.size()-1)]
	reservoir=int(rail)
	var where:Vector3=array[last_pool]+Vector3(rng.randf_range(-.076,.076),.0,rng.randf_range(-.084,.084))
	var i:=rng.randi_range(0,4)
	if i==last:i=(last+1+rng.randi_range(0,3))%5
	last=i
	stream_at=where
	contacts+=1
	var gain:=rng.randf_range(-10.189,-7.647)
	sfx.at("droplet"+str(i),where,gain,rng.randf_range(.832,1.23),3.7)
	g.world.water.ripple(where,rng.randf_range(.069,.129))


func tick(sfx,outside:float):
	var g=sfx.get_parent()
	if not g or g.loading or not g.player or g.mode!=g.PLAY:return
	var w=g.world
	if not fall:setup(sfx,w)
	var at:Vector3=g.player.global_position
	var dt:float=g.get_physics_process_delta_time()
	# The coach side and the bank of pipes cut off the open shaft.
	var coach:=smoothstep(5.844,6.418,at.x)
	var hall:=smoothstep(8.613,12.481,at.x)
	var low:=smoothstep(.0,1.,outside)
	var mute:=minf(1.,.317*coach+.659*hall+.89*low)
	damp=lerpf(damp,mute,1.-exp(-dt*7.311))
	near=1.-smoothstep(1.687,13.43,at.distance_to(FALL))
	var powered:bool=w.relay.connected
	var aim:=1.-low if powered else .0
	current=move_toward(current,aim,dt*(3.46 if powered else 6.18))
	var heat:float=current*(1.-smoothstep(4.971,15.371,at.distance_to(mains.position)))
	mains.volume_db=-28.13+linear_to_db(maxf(.001,heat))
	var indoors:float=1.-outside
	var air:float=indoors*(1.-near*.221)*(1.-.096*hall)
	sfx.vault.volume_db=linear_to_db(.127*maxf(.001,air))
	fall.volume_db=-15.61-27.43*damp
	if indoors<.01:return
	var rail:=at.x<8.731 and at.y<2.31 and at.z> -14.1
	if rail and near>.148:
		ring-=dt
		if ring<.0:
			ring=rng.randf_range(.138,.439)
			var pos:=FALL+Vector3(rng.randf_range(-.163,.169),.0,rng.randf_range(-.229,.114))
			w.water.ripple(pos,rng.randf_range(.131,.248))
			strikes+=1
	next-=dt
	if next<=.0:
		next=rng.randf_range(.582,1.774) if rail else rng.randf_range(1.031,2.351)
		if rail or (at.x>13.41 and at.z< -10.56 and at.y<1.726 and g.stage!=g.POWER):
			drip(sfx,g,at,rail)
