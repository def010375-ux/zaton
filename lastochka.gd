extends "res://geo.gd"
## Motor ferry Lastochka, station Zaton. The origin of the hull sits on
## the design waterline. Local +Z points forward, port is +X.
const Body=preload("res://art/swallow.glb")
const Helm=preload("res://art/wheelhouse.glb")
const House=preload("res://art/bulkheads.glb")
const Interior=preload("res://art/pursers.glb")
const Crystal=preload("res://shaders/cabin_glass.gdshader")
const Sheer=preload("res://shaders/freeboard.gdshader")
const Marks=preload("res://graphics/swallow_type.gd")
const FenderZ:=[-6.397,-3.537,-.584,2.696]
const FenderX:=[2.854,2.943,2.943,2.928]
const FenderHeight:=[.799,.757,.837,.781]
const LEVEL:=7.06
const SIDE:=2.234
var w
var gear
var paint:={}
var parts:Dictionary
var tyres:Array[Node3D]=[]
var wheels:Array[CollisionShape3D]=[]
var pilot=preload("res://steersman.gd").new()
var daughter=preload("res://nadya.gd").new()
var ribbons=preload("res://red_tie.gd").new()
var exhaust=preload("res://exhaust.gd").new()

func plating(key:String,hex:String,roughness:float,metal:float,decay:float,span:float,light:=.023)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Sheer
	var values={"streaks":preload("res://materials/t24_redwater.png"),
		"scabs":preload("res://materials/t17_enamel.png"),"rust":gear.Oxide,"fields":gear.Fields,
		"stain":w.surfaces.Patina,"pigment":Color(hex),"rough":roughness,"metallic":metal,
		"decay":decay,"span":span,"level":LEVEL,"bounce":light}
	mat.resource_name=key
	for k in values:mat.set_shader_parameter(k,values[k])
	paint[key]=mat
	return mat

func finishes():
	paint=w.pontoon.paint.duplicate()
	plating("petrol","20434a",.418,.346,.679,2.316,.071)
	plating("waterband","ad301a",.467,.288,.603,2.751)
	plating("whitespar","efdfc3",.441,.183,.617,2.423,.089)
	plating("smokestack","252828",.451,.481,.421,2.83)
	for a in [
		["rubrail","2c3131",.369,.433,.533,.719,1.752],
		["latch","695346",.455,.618,.673,.751,.618],
		["hullbare","4c443f",.408,.629,.716,.767,.498],
		["sailingbrass","c98549",.312,.619,.471,.731,.351],
		["saltflake","c4ae83",.491,.511,.613,.691,.462],
		["rivets","744728",.399,.582,.617,.786,.424],
		["fender","292724",.533,.017,.024,.314,.987],
		["hawk","463127",.614,.047,.03,.196,.796]]:
		paint[a[0]]=gear.finish(a[0],a[1],a[2],a[3],a[4],a[5],a[6],gear.Bluing,
			{"grain":.693,"gloss":.469,"break_up":.537,"edge_metal":Color("bfaa88")})
	paint.hawser=paint.towline
	paint.dockwood=gear.finish("dockwood","78442a",.434,.022,.1,.414,2.171,
		preload("res://materials/t25_wharf.png"),{"grain":.661,"gloss":.658,"luma":.133})
	paint.portlight=gear.finish("portlight","e0823e",.212,.139,.035,.174,.391,gear.Bluing,{"lit":.628})
	paint.ferryname=gear.print_material("ferry_hull",{"patina":.817,"sheen":.51,"emission":.134})
	
func populate(world):
	w=world
	gear=w.gear
	name="Ласточка"
	mats=w.mats
	gear.sources.append(Marks)
	rng.seed=6054
	finishes()
	cabin_paint()
	parts=gear.library(Body,paint)
	parts.merge(gear.library(House,paint))
	parts.merge(gear.library(Interior,paint))
	parts.merge(gear.library(Helm,paint))
	for key in ["SwallowHull","SwallowSides","SwallowRails","SwallowRivets","SwallowName","Tethers"]:
		if key in ["SwallowRivets","SwallowName"]:shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if key in ["SwallowRivets","Tethers"]:max_range=62.
		else:max_range=.0
		prefab(self,parts[key],Vector3.ZERO)
		if key in ["SwallowHull","SwallowSides","SwallowRails","Tethers"]:
			bullet_mesh(self,parts[key],Vector3.ZERO)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	max_range=.0
	for s in [-1,1]:
		for i in 4:
			var anchor:=Vector3(s*FenderX[i],FenderHeight[i],FenderZ[i])
			var angle:=Vector3(rng.randf_range(-.47,.36),s*(.225 if i==0 else .015),s*-.064)
			tyres.append(prefab(self,parts.FenderRing,anchor,angle))
			wheels.append(bullet_mesh(self,parts.FenderRing,anchor,angle))
	forecastle()
	mooring_rope()
	ribbons.create(self)
	passenger_house()
	door.install(self)
	steps.install(self)
	control_room()
	position=world.FERRY_INITIAL
	rotation.y=pilot.helm(.0).z
	add_child(exhaust)
	exhaust.install(w)
	add_child(daughter)
	daughter.install()
	motors()


const WINDOW:=[3.4675,2.4205,1.3735,.3265,-.7205,-1.7675,-2.8145,-3.8615]
const ENTRY:=-5.104
var portals:=[]
var portals_hit:=[]
var latches:Array[Node3D]=[]
var latch_hits:Array[CollisionShape3D]=[]
var steps=preload("res://landing_steps.gd").new()
var door=preload("res://threshold.gd").new()
var lamps:=[]
var filament:ShaderMaterial
var fittings:Array[OmniLight3D]=[]
func cabin_paint():
	var mat:=ShaderMaterial.new()
	mat.shader=Crystal
	mat.set_shader_parameter("fields",gear.Fields)
	mat.set_shader_parameter("patina",w.surfaces.Patina)
	mat.set_shader_parameter("beads",preload("res://materials/beads.png"))
	paint.seaglass=mat
	paint.shipglass=mat.duplicate()
	paint.shipglass.set_shader_parameter("heat",.083)
	paint.shipglass.set_shader_parameter("smoke",.173)
	for a in [
		["stainedwood","713c2b",.116,.453,.268],["walnutpanels","9b5934",.117,.433,.413],
		["lining","d6ae72",.144,.583,.471],["lacquer","37211c",.102,.282,.134]]:
		paint[a[0]]=gear.finish(a[0],a[1],a[3],.056,.025,.514,1.446,gear.Wood,
			{"luma":a[2],"lit":a[4],"grain":.693,"gloss":.364,"edge_metal":Color("bf9563")})
	for a in [["plush","9f2715",.191],["trunk","72422e",.117],["oat","f8ce9a",.284],["ficus","4b6027",.093],
			["brownleather","734329",.192]]:
		paint[a[0]]=gear.finish(a[0],a[1],.666,.018,.021,.166,.613,
			gear.Fabric if a[0] in ["plush","oat","ficus"] else gear.Leather,
			{"grain":.49,"luma":.174,"lit":a[2],"edge_metal":Color("946542")})
	filament=gear.finish("portbeam","ffb844",.233,.024,.021,.137,.617,gear.Bluing,
		{"lit":9.613,"grain":.157,"gloss":.31})
	paint.portbeam=filament
	navigation_lights()

func passage(at:Vector3,yaw:float):
	var turn:=Vector3(.0,yaw,.0)
	var base:=at-Basis.from_euler(turn).x*.459
	var hinge:=pivot(self,base,turn)
	hinge.name="Тамбур"+str(portals.size()+1)
	portals.append(hinge)
	prefab(hinge,parts.SwallowDoor,Vector3.ZERO)
	var spindle:=pivot(hinge,door.AXLE)
	spindle.name="Ручка"
	latches.append(spindle)
	prefab(spindle,parts.SwallowHandle,Vector3.ZERO)
	latch_hits.append(bullet_mesh(spindle,parts.SwallowHandle,Vector3.ZERO))
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pane=prefab(hinge,parts.DoorLite,Vector3.ZERO)
	if portals.size()==1:
		var wiped:ShaderMaterial=paint.seaglass.duplicate()
		wiped.set_shader_parameter("porthole",true)
		wiped.set_shader_parameter("smoke",.139)
		wiped.set_shader_parameter("heat",.074)
		wiped.set_shader_parameter("salt",.537)
		pane.material_override=wiped
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	portals_hit.append([bullet_mesh(hinge,parts.SwallowDoor,Vector3.ZERO),bullet_mesh(hinge,parts.DoorLite,Vector3.ZERO)])
	if portals.size()==1:
		gear.label(hinge,"route_087",Vector3(.455,1.967,.051),.224,.139,Vector3.ZERO,
			{"emission":.172,"patina":.28})

func mooring_rope():
	paint.jute=gear.finish("jute","78583d",.718,.042,.163,.189,.063,gear.Fabric,
		{"luma":.147,"grain":.943,"gloss":.266,"lit":.113,"edge_metal":Color("c5ab86")})
	parts.merge(gear.library(preload("res://art/casting.glb"),paint))
	prefab(self,parts.BowCleat,Vector3.ZERO)
	bullet_mesh(self,parts.BowCleat,Vector3.ZERO)
	max_range=21.
	prefab(self,parts.CastingLine,Vector3.ZERO)
	max_range=.0

func forecastle():
	plating("washboard","dac9a3",.516,.181,.817,.701,.094)
	paint.washboard.set_shader_parameter("washboard",true)
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://shaders/teak.gdshader")
	var texture_set={"streaks":preload("res://materials/t25_wharf.png"),
		"hardwood":gear.Wood,"fields":gear.Fields,"beads":preload("res://materials/beads.png"),
		"blemish":w.surfaces.Patina}
	for k in texture_set:finish.set_shader_parameter(k,texture_set[k])
	paint.mahogany=finish
	paint.swiftbrass=gear.finish("swiftbrass","b67a35",.253,.812,.663,.648,.162,gear.Bluing,
		{"luma":.157,"grain":.886,"edge_metal":Color("ffcd74"),"lit":.027,"gloss":.524})
	paint.garnet=gear.finish("garnet","b02516",.713,.021,.022,.126,.112,gear.Fabric,
		{"luma":.124,"lit":.132,"grain":.657})
	parts.merge(gear.library(preload("res://art/caprail.glb"),paint))
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	max_range=.0
	for key in ["NoseCapping","NoseStem"]:
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	max_range=26.
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prefab(self,parts.NoseBolts,Vector3.ZERO)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	max_range=.0

func passenger_house():
	for key in ["SwallowSaloon","SwallowAft","SwallowCanopy","SwallowGlobes","SwallowGlass"]:
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key=="SwallowGlass" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for s in [-1,1]:
		passage(Vector3(s*2.258,1.508,ENTRY),s*PI*.5)
		var cord:=Vector3(s*2.475,2.013,5.86)
		var tilt:=Vector3(.0,s*1.212,-.034)
		prefab(self,parts.SwallowLife,cord,tilt)
		bullet_mesh(self,parts.SwallowLife,cord,tilt)
	passage(Vector3(.0,1.508,4.405),.0)
	passage(Vector3(.0,1.508,-6.233),PI)
	gear.label(self,"registry",Vector3(-2.241,1.734,-4.002),.539,.112,Vector3(.0,-PI*.5,.0),
		{"emission":.148,"patina":.47})
	gear.label(self,"ferry_board",Vector3(-2.734,3.83,-.93),2.153,.495,Vector3(.0,-PI*.5,.0),
		{"emission":.164,"patina":.437,"sheen":.51})
	box(self,Vector3(-2.677,3.829,-.93),Vector3(.103,.513,2.176),"iron")
	inside()

func inside():
	baking=true
	cell_span=Vector3(26.,14.,26.)
	prefab(self,parts.SwallowCabin,Vector3.ZERO)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1,1]:
		for i in WINDOW.size():
			var z:float=WINDOW[i]
			var key:="Drape"+str([0,2,2,1,0,1,2,0][i])
			max_range=52.
			prefab(self,parts[key],Vector3(s*SIDE,2.687,z),Vector3(.0,s*PI*.5,.0))
			var slug:=1.363
			var turn:=.0 if i%2==0 else PI
			prefab(self,parts.SwallowSeat,Vector3(s*1.16,slug,z-.042 if turn==.0 else z+.052),Vector3(.0,turn,.0))
			if i in [0,4,6]:
				prefab(self,parts.PotPlant,Vector3(s*1.579,1.952,z-.048))
			if (i+int(s))%3==0:
				prefab(self,parts.Parcel,Vector3(s*1.211,1.91,z+.136),Vector3(.0,.121*i,.0))
			max_range=.0
			if i%2==0:
				var p:=Vector3(s*1.198,3.743,z-.141)
				prefab(self,parts.Pendant,p)
				lamps.append(p-Vector3.UP*.357)
	flush()
	for z in [-5.142,-2.944,-.871,1.286,3.356]:
		var aim:=Vector3(.0,2.988,z)
		var light:=point(self,aim,"ffab47",2.117,3.064)
		light.omni_attenuation=1.124
		light.light_volumetric_fog_energy=.032
		light.light_size=.526
		light.light_specular=.322
		fittings.append(light)
	for s in [-1,1]:
		var aim:=Vector3(s*1.663,3.29,4.803)
		var light:=point(self,aim,"ffae4d",.533,2.723)
		light.light_specular=.33
		light.light_volumetric_fog_energy=.132
		fittings.append(light)


const HEAD:=Vector3(.0,6.127,3.376)
var lamp:Node3D
var pivot_hit:CollisionShape3D
var source:SpotLight3D
var lens:ShaderMaterial
var pennant:MeshInstance3D
var silk:ShaderMaterial
var nav:=[]
func navigation_lights():
	for a in [["portnav","ff200a",6.361],["starboardlight","1df283",5.272],["condenser","ffc872",11.861]]:
		paint[a[0]]=gear.finish(a[0],a[1],.203,.048,.0,.064,.276,gear.Bluing,
			{"lit":a[2],"grain":.33,"gloss":.21})
	lens=paint.condenser

func control_room():
	for key in ["SwallowHelm","SwallowWheel","SwallowNav","SwallowStack","SwallowMast","HelmGlass"]:
		shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key=="HelmGlass" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		prefab(self,parts[key],Vector3.ZERO)
		bullet_mesh(self,parts[key],Vector3.ZERO)
	shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	lamp=pivot(self,HEAD)
	lamp.name="Прожектор"
	prefab(lamp,parts.SearchLamp,Vector3.ZERO)
	pivot_hit=bullet_mesh(self,parts.SearchLamp,HEAD)
	source=spot(lamp,Vector3(.0,.0,.336),Vector3(.0,.0,8.),"ffdf9a",19.,58.,10.,false)
	source.spot_attenuation=1.38
	source.spot_angle_attenuation=1.84
	source.light_volumetric_fog_energy=2.576
	source.light_specular=.46
	lamp.rotation.x=.218
	pivot_hit.global_transform=lamp.global_transform
	for s in [-1,1]:
		var m:=point(self,Vector3(1.553*s,5.844,3.539),"ff2921" if s>0 else "1dfa91",.12,1.396)
		m.light_volumetric_fog_energy=.22
		nav.append(m)
		gear.label(self,"pipe_star",Vector3(.585*s,5.123,-3.491),.494,.379,Vector3(.0,s*PI*.5,.0),
			{"emission":.118,"patina":.264})
	var glow:=point(self,Vector3(.0,4.943,2.38),"ffbc71",2.117,2.572)
	glow.light_size=.388
	glow.omni_attenuation=1.274
	glow.light_volumetric_fog_energy=.18
	fittings.append(glow)
	gear.label(self,"route_087",Vector3(-.867,4.383,3.657),.465,.266,Vector3(-.152,-.041,.051),
		{"emission":.287,"patina":.27})
	sew_flag()

func sew_flag():
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		for j in 23:
			var uv:=Vector2(j/22.,i/10.)
			st.set_uv(uv)
			st.set_normal(Vector3.RIGHT)
			st.add_vertex(Vector3(.0,.0,-.071)+Vector3(.0,-uv.y*.73,-uv.x*1.616))
	for i in 10:
		for j in 22:
			var a:=i*23+j
			for k in [a,a+1,a+23,a+1,a+24,a+23]: st.add_index(k)
	var rig:=st.commit()
	silk=ShaderMaterial.new()
	silk.shader=preload("res://shaders/pennant.gdshader")
	var size:Vector2=Marks.Sheet.get_size()
	silk.set_shader_parameter("ink",Marks.Sheet)
	silk.set_shader_parameter("rect",Marks.RECTS.ensign/Vector4(size.x,size.y,size.x,size.y))
	silk.set_shader_parameter("cloth",gear.Fabric)
	rig.surface_set_material(0,silk)
	pennant=prefab(self,rig,Vector3(0.,7.914,-.152))
	pennant.extra_cull_margin=.826
	pennant.rotation.y=.648

func sail(t:float,dt:float):
	var age:float=w.water.timer if w.water.ready_tex else w.game.elapsed
	pilot.pose(self,w.water,t,age,dt)
	door.move(t)
	steps.move(t)
	if w.game.player:daughter.greeting(t,w.game.player.cam.global_position,pilot.tilt)
	scan(t,age,dt)
	swinging(age,dt)
	soundtrack(t,dt)
	if w.water.wash:w.water.wash.feed(t,pilot)

func _physics_process(dt:float):
	if not is_visible_in_tree() or not w or w.game.mode!=w.game.PLAY:return
	var time:float=w.game.elapsed
	if w.game.stage!=w.game.RESCUE and position.distance_squared_to(w.FERRY_INITIAL)<.25:
		sail(-1.,dt)
	elif w.game.stage!=w.game.RESCUE:
		swinging(time,dt)
	moving_rig(time,dt)

func moving_rig(time:float,dt:float):
	ribbons.tick(self,time,dt)
	silk.set_shader_parameter("wind_time",time)
	var draft:=Vector2(-1.811,-2.712)-Vector2(pilot.velocity.x,pilot.velocity.z)
	exhaust.tick(self,time,dt)
	silk.set_shader_parameter("strain",clampf(.119+.074*draft.length(),.27,.83))
	var yaw:=wrapf(atan2(-draft.x,-draft.y)-rotation.y,-PI,PI)
	var flap:=.161*sin(time*1.521)+.089*cos(time*2.664)
	pennant.rotation.y=lerp_angle(pennant.rotation.y,yaw+flap,1.-exp(-dt*5.34))

var range_light:=.0
var aim:=Vector2.ZERO
var wheels_at:Array[Transform3D]=[]
var rocking:=PackedFloat32Array()
var speeds:=PackedFloat32Array()

func scan(t:float,age:float,dt:float):
	var point:=Vector3(24.81,10.821,-173.1)
	# The shaft seeks the bridge, the spent flare, the channel buoy, then the
	# far end of the landing. It never forces the player's view to follow.
	point.x+=6.74*sin(age*.463)
	point.y+=1.331*sin(age*.844)
	var hunt:=Vector3(18.214,7.2,-173.217)
	point=point.lerp(hunt,smoothstep(1.37,5.972,t))
	point=point.lerp(Vector3(29.832,7.538,-151.396),smoothstep(6.141,10.307,t))
	point=point.lerp(Vector3(48.974,7.849,-144.43),smoothstep(10.314,14.863,t))
	point=point.lerp(Vector3(64.213,7.194,-149.711),smoothstep(15.,18.97,t))
	var local:=to_local(point)-HEAD
	var yaw:=wrapf(atan2(local.x,local.z),-PI,PI)
	var pitch:float=atan2(-local.y,Vector2(local.x,local.z).length())
	aim.x=lerpf(aim.x,clampf(pitch,.043,.363),1.-exp(-dt*3.97))
	aim.y=lerpf(aim.y,clampf(yaw,-.704,.704),1.-exp(-dt*3.036))
	var tremor:=sin(age*31.275)*.00074+sin(age*21.49)*.00041
	lamp.rotation=Vector3(aim.x+tremor,aim.y+sin(age*1.52)*.013,.0)
	pivot_hit.global_transform=lamp.global_transform
	var welcome:=smoothstep(.781,1.105,t)
	var reply:=smoothstep(1.781,1.818,t)*(1.-smoothstep(2.233,2.351,t))
	reply+=smoothstep(2.619,2.744,t)*(1.-smoothstep(3.045,3.151,t))
	var full:float=lerpf(.378,1.,welcome)
	range_light=(full+.843*reply)*(1.-.647*smoothstep(15.,18.2,t))*(1.+tremor*12.)
	source.light_energy=24.817*range_light
	source.light_volumetric_fog_energy=2.35
	lens.set_shader_parameter("lit",2.91+12.177*range_light)

func swinging(age:float,dt:float):
	if wheels_at.is_empty():
		for tire in tyres:wheels_at.append(tire.transform)
		rocking.resize(tyres.size())
		speeds.resize(tyres.size())
	var acceleration:float=pilot.thrust-.19*pilot.speed
	for i in tyres.size():
		var origin:=wheels_at[i]
		var radius:=.376
		var sway:=sin(age*1.611+i*3.321)*.043+sin(age*2.412+i*1.667)*.028
		var thrust:float=acceleration*.217+pilot.motion.x*.731
		var axial:float=pilot.motion.y*(.488 if i<4 else -.482)
		speeds[i]+=((sway-thrust+axial-rocking[i])*(19.31+i*.358)-2.11*speeds[i])*dt
		rocking[i]+=speeds[i]*dt
		var pivot:=origin.origin+Vector3.UP*radius
		var turn:=Basis(Vector3.RIGHT,rocking[i])
		var pos:=pivot-turn.y*radius
		var brace:=Transform3D(turn*origin.basis,pos)
		tyres[i].transform=brace
		wheels[i].transform=brace


const PIPES:=Vector3(-1.003,5.948,3.012)
const MACHINERY:=Vector3(.0,.617,-3.872)
const SHAFT:=Vector3(.0,-.415,-7.137)
const FIZZ:=Vector3(.0,.067,6.852)
var diesel:AudioStreamPlayer3D
var whirl:AudioStreamPlayer3D
var surf:AudioStreamPlayer3D
var call:AudioStreamPlayer3D
var welcomed:=false
var mooring:=false
var rev:=.0
var reverse:=.0

func motors():
	var sound=w.game.sfx
	diesel=sound.source("diesel",to_global(MACHINERY),-60.,14.631,121.)
	whirl=sound.source("screw",to_global(SHAFT),-60.,10.488,77.)
	surf=sound.source("parting",to_global(FIZZ),-60.,8.913,69.)
	for v in [diesel,whirl,surf]:
		if not v:continue
		v.max_db=-11.213
		v.panning_strength=.87
		v.attenuation_filter_cutoff_hz=4261.
		v.attenuation_filter_db=-16.

func soundtrack(t:float,dt:float):
	if not w.game.player:return
	var player:Vector3=w.game.player.cam.global_position
	var listener:=to_global(PIPES).direction_to(player)
	var radial:float=pilot.velocity.dot(listener)
	var pitch:=clampf(343./(343.-radial),.966,1.027)
	if not welcomed and t>=1.782+player.distance_to(to_global(PIPES))/343.:
		welcomed=true
		call=w.game.sfx.at("salute",to_global(PIPES),-6.68,pitch,57.)
		if call:
			call.max_distance=327.
			call.attenuation_filter_cutoff_hz=3994.
			call.attenuation_filter_db=-12.3
	if is_instance_valid(call):
		call.global_position=to_global(PIPES)
		call.pitch_scale=pitch
	if t>=20.397 and not mooring:
		mooring=true
		w.game.sfx.at("cushion",to_global(Vector3(-2.914,.687,-3.594)),-5.25,.976,7.37)
		w.game.sfx.at("creak1",w.pontoon.to_global(Vector3(-1.781,-.214,-10.984)),-10.26,.749,5.47)
	if not diesel or not whirl or not surf:return
	# Load rises before the hull accelerates. The engine is put astern to
	# check the forward run. Let the foam continue to hiss until it disperses.
	reverse=lerpf(reverse,smoothstep(.04,.411,-pilot.thrust),1.-exp(-dt*2.7))
	var rpm:float=maxf(absf(pilot.thrust),pilot.load_ratio)
	rev=lerpf(rev,rpm,1.-exp(-dt*1.71))
	var water:float=smoothstep(.081,4.291,pilot.speed)
	diesel.global_position=to_global(MACHINERY)
	diesel.volume_db=-23.67+10.163*rev+1.723*reverse
	diesel.pitch_scale=(.771+.641*rev+.133*reverse)*pitch
	whirl.global_position=to_global(SHAFT)
	whirl.volume_db=linear_to_db(.013+.101*rev+.076*reverse)
	whirl.pitch_scale=(.667+.444*rev+.233*reverse)*pitch
	surf.global_position=to_global(FIZZ)
	surf.volume_db=linear_to_db(.0004+.208*water+.021*reverse)
	surf.pitch_scale=(.87+.263*water)*pitch
