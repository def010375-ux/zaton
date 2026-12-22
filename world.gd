extends "res://geo.gd"

const DECK:=.72
const SURFACE:=7.72
const LEVER:=Vector3(19.57,2.1,-13.44)
const Pilot=preload("res://steersman.gd")
const FERRY_INITIAL:=Pilot.INITIAL
const FERRY_LAST:=Pilot.LAST
const SIGNAL:=Vector3(29.322,8.715,-141.79)
const SWITCH_SPOT:=Vector3(18,DECK,-11.70)
const LAMP_Z:=[-34.72,-30.04,-25.36,-20.68,-16.0]
var game
var surfaces
var trees
var garden
var housing
var wrecks
var glazing
var transit
var hunt
var street
var rain
var skylight=preload("res://skylight.gd").new()
var shadowbook=preload("res://penumbra.gd").new()
var sward
var grove
var directions
var heatmain
var overhead
var gear=preload("res://machinery.gd").new()
var relay
var env:Environment
var sun:DirectionalLight3D
var sky:ShaderMaterial
var opening:=-1.
var halo:=-1.
var weather_tick:=-.3
var gallery_lamps:=[]
var gallery
var passage
var lever:Node3D
var panel_light:MeshInstance3D
var gate:Node3D
var exit_light:OmniLight3D
var exit_sign:Label3D
var latch:CollisionShape3D
var dispenser
var red_signal
var flare:Node3D
var ferry
var yard_root:Node3D
var indoors:Node3D
var station
var outdoors:Node3D
var river:Node3D
var bridge
var harbor
var uplands
var water_mist
var drowned
var buoy
var breakwater
var reeds
var migration
var pontoon
var quay
var terminal
var open_t:=0.0
var lit_count:=0
var water
var dark
var pier_birds:=[]
var checkpoints:=[]

func setup(context):
	game=context
	palette()
	basic("glass","263538",.16,.54)
	basic("mud","534e40",.67)
	basic("birch","c7b593",.8)
	basic("building","a29d91")
	basic("coach","245044",.41,.2)
	basic("conduit","392a25",.67,.31)
	basic("pier","533b2c",.52)
	basic("tar","2b3030",.53)
	surfaces=preload("res://surfaces.gd").new(mats)
	surfaces.install()
	trees=preload("res://arboretum.gd").new(gear)
	environment()
	indoors=pivot(self)
	indoors.name="Станция"
	outdoors=pivot(self)
	outdoors.name="Затонская набережная"
	river=pivot(self)
	river.name="Причал"
	station=preload("res://station.gd").new()
	add_child(station)
	station.populate(self)

func build_service():
	batch_target=indoors
	baking=true
	build_gallery()
	if bool(game.get("mobile_exploration")):
		gallery.set_physics_process(false)
		passage.set_physics_process(false)
	build_stairs()
	if bool(game.get("mobile_exploration")):
		ascent.set_physics_process(false)
	flush()

func build_street():
	batch_target=outdoors
	baking=true
	build_yard()
	street=preload("res://roadbed.gd").new()
	outdoors.add_child(street)
	street.populate(self)
	flush()
	garden=preload("res://garden.gd").new()
	outdoors.add_child(garden)
	garden.populate(self)
	if bool(game.get("mobile_exploration")):
		garden.set_physics_process(false)
	rain=preload("res://rain_mirror.gd").new()
	outdoors.add_child(rain)
	rain.setup(self)

func build_houses():
	housing=preload("res://housing.gd").new()
	outdoors.add_child(housing)
	housing.populate(self)
	if bool(game.get("mobile_exploration")):
		housing.set_physics_process(false)

func build_motorpool():
	wrecks=preload("res://wrecks.gd").new()
	outdoors.add_child(wrecks)
	wrecks.populate(self)

func build_depot():
	transit=preload("res://trolley.gd").new()
	outdoors.add_child(transit)
	transit.populate(self)
	if glazing == null:
		glazing=preload("res://streetglass.gd").new()
	glazing.install(self)

func build_gardens():
	sward=preload("res://sward.gd").new()
	outdoors.add_child(sward)
	sward.populate(self)
	grove=preload("res://city_trees.gd").new()
	outdoors.add_child(grove)
	grove.populate(self)

func build_services():
	directions=preload("res://wayfinding.gd").new()
	outdoors.add_child(directions)
	directions.populate(self)
	heatmain=preload("res://heatmain.gd").new()
	outdoors.add_child(heatmain)
	heatmain.populate(self)
	overhead=preload("res://boulevard.gd").new()
	outdoors.add_child(overhead)
	overhead.populate(self)
	rain.finish()
	skylight.setup(self)
	shadowbook.install(self)

func build_river():
	batch_target=river
	baking=true
	build_pier()

var port_screen=preload("res://port_screen.gd").new()
func finish_river():
	flush()
	port_screen.install(self)
	var facades:=preload("res://river_mirror.gd").new()
	river.add_child(facades)
	facades.setup(self)
	update_light(Vector3.ZERO)
	water=preload("res://water.gd").new()
	add_child(water)
	water.setup(game)
	if not bool(game.get("mobile_exploration")) and not OS.get_cmdline_user_args().has("--run=pawprint"):
		hunt=preload("res://hunt_chart.gd").new()
		hunt.prepare()

func environment():
	var w:=WorldEnvironment.new()
	env=Environment.new()
	w.environment=env
	add_child(w)
	sky=ShaderMaterial.new()
	sky.shader=preload("res://shaders/delta.gdshader")
	sky.set_shader_parameter("turbulence",gear.Fields)
	sky.set_shader_parameter("overcast",preload("res://materials/stratus.png"))
	sky.set_shader_parameter("lightbreak",preload("res://materials/t22_thaw.png"))
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b1c6dd")
	env.ambient_light_sky_contribution=0.0
	env.ambient_light_energy=.36
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.0
	env.tonemap_white=4.5
	env.ssao_enabled=true
	env.ssao_radius=1.0
	env.ssao_intensity=2.65
	env.ssao_power=1.66
	env.glow_enabled=true
	env.glow_intensity=.62
	env.glow_bloom=.084
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_density=.009
	env.fog_sky_affect=.1
	env.volumetric_fog_enabled=true
	env.volumetric_fog_length=41.0
	env.volumetric_fog_density=.025
	env.volumetric_fog_albedo=Color("96bbbd")
	env.volumetric_fog_ambient_inject=.23
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-16.75,158.37,0)
	sky.set_shader_parameter("sun_direction",sun.basis.z)
	sun.light_color=Color("ffdbad")
	sun.light_energy=1.5
	sun.shadow_enabled=true
	var flags:=OS.get_cmdline_user_args()
	get_viewport().use_occlusion_culling=not flags.has("--skip-occlusion")
	if flags.has("--long-shadow"):
		sun.directional_shadow_max_distance=138.
	else:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_split_1=.253
		sun.directional_shadow_blend_splits=true
		sun.directional_shadow_max_distance=67.
	sun.light_angular_distance=.14
	sun.shadow_bias=.035
	add_child(sun)

func update_light(pos:Vector3):
	station.visible=pos.x<22.5 and pos.z>-18.7 and pos.y<3.0
	indoors.visible=(pos.x>1.3 or pos.z<-3.2) and pos.z>-57
	var landing:=smoothstep(20.3,25.9,pos.x)*(1.-smoothstep(33.59,39.412,pos.x))*(1.-smoothstep(2.46,6.14,absf(pos.z+39.)))
	outdoors.visible=pos.y>1.3 or landing>.011
	river.visible=pos.z<-60.0
	port_screen.update(pos)
	var out:=smoothstep(2.1,7.3,pos.y)
	var gold:=smoothstep(-2,24,-pos.z-103.0)
	var deep:=smoothstep(7.5,15,pos.x)*(1.0-out)
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if out>.82 else Environment.REFLECTION_SOURCE_DISABLED
	sun.visible=out>.003
	sun.light_energy=out*(1.31+gold*.982)
	sun.light_color=Color("ffebcc").lerp(Color("ffaf64"),gold)
	env.ambient_light_energy=lerpf(.283-.132*deep,.81,out)
	env.ambient_light_color=Color("a6c5dc").lerp(Color("c7c1bc"),gold)
	env.fog_light_color=Color("5d8493").lerp(Color("c8cbd0"),out).lerp(Color("d4a686"),gold)
	env.fog_light_energy=lerpf(.22-.136*deep,.84,out)
	env.fog_density=lerpf(.012,.008,out)-gold*.006
	env.volumetric_fog_density=lerpf(.038-.007*deep,.003,out)-gold*.00157
	if opening!=gold or halo!=landing:
		opening=gold
		halo=landing
		sky.set_shader_parameter("opening",gold)
		sky.set_shader_parameter("threshold_light",landing)
	if out>.7 and absf(game.elapsed-weather_tick)>.177:
		weather_tick=game.elapsed
		sky.set_shader_parameter("breeze",sin(weather_tick*.009)*111.)
	if landing>0.:
		env.fog_light_color=env.fog_light_color.lerp(Color("ffcd95"),landing*.513)
		env.volumetric_fog_density=lerpf(env.volumetric_fog_density,.00768,landing)
		env.volumetric_fog_albedo=Color("96bbbd").lerp(Color("f6d29f"),landing*.876)
	else:
		env.volumetric_fog_albedo=Color("96bbbd")
	# Muted October daylight. Release the cool exterior grade as the river
	# catches the last direct light. The station keeps its lamp exposure.
	var autumn:=out*(1.-gold)
	env.adjustment_enabled=autumn>.0001
	env.adjustment_brightness=1.-.023*autumn
	env.adjustment_contrast=1.+.136*autumn
	env.adjustment_saturation=1.-.219*autumn
	env.ambient_light_energy-=.104*autumn
	env.ambient_light_color=env.ambient_light_color.lerp(Color("cad3e2"),autumn*.38)
	env.fog_density+=.0031*autumn
	env.volumetric_fog_density-=.00056*autumn
	env.fog_light_color=env.fog_light_color.lerp(Color("c3c6c8"),autumn*.67)
	preload("res://haze.gd").shade(self,pos,gold,autumn)
	game.sfx.blend(out)

func build_gallery():
	gallery=preload("res://gallery.gd").new()
	indoors.add_child(gallery)
	gallery.populate(self)
	passage=preload("res://passage.gd").new()
	add_child(passage)
	passage.populate(self)

func power_step(i:int):
	gallery.illuminate(i)

func open_gate():
	latch.set_deferred("disabled",true)
	exit_light.light_energy=3.82
	exit_sign.shaded=false
	exit_sign.modulate=Color("81ffaf")
	game.sfx.at("gate",gate.global_position,-3.5,1.0,14.0)

var ascent

func build_stairs():
	ascent=preload("res://ascent.gd").new()
	add_child(ascent)
	ascent.populate(self)

func build_yard():
	yard_root=pivot(outdoors,Vector3.UP*SURFACE)
	var y:=yard_root
	solid(y,Vector3(62.,3.55,-39.91),Vector3(.426,7.503,13.787))
	solid(y,Vector3(50,5,-30.4),Vector3(25,10,.36))
	solid(y,Vector3(37.94,2.7,-42.39),Vector3(.29,6.42,2.74))
	solid(y,Vector3(37.99,2.7,-33.5),Vector3(.32,6.4,7.04))
	solid(y,Vector3(28.1,2,-73.26),Vector3(23.51,4,.32))
	solid(y,Vector3(54.65,2,-73.26),Vector3(15,4,.32))
	solid(y,Vector3(49.34,2.0,-98.56),Vector3(.4,4,50.7))

func build_pier():
	bridge=preload("res://viaduct.gd").new()
	river.add_child(bridge)
	bridge.populate(self)

func build_port():
	harbor=preload("res://harbor.gd").new()
	river.add_child(harbor)
	harbor.populate(self)
	uplands=preload("res://uplands.gd").new()
	river.add_child(uplands)
	uplands.populate(self)
	water_mist=preload("res://water_mist.gd").new()
	river.add_child(water_mist)
	water_mist.populate(self)

func build_breakwater():
	drowned=preload("res://flooded_rail.gd").new()
	river.add_child(drowned)
	drowned.populate(self)
	buoy=preload("res://bell_buoy.gd").new()
	river.add_child(buoy)
	buoy.populate(self)
	breakwater=preload("res://breakwater.gd").new()
	river.add_child(breakwater)
	breakwater.populate(self)

func build_mooring():
	pontoon=preload("res://pontoon.gd").new()
	river.add_child(pontoon)
	pontoon.populate(self)
	quay=preload("res://quay.gd").new()
	river.add_child(quay)
	quay.populate(self)

func build_terminal():
	terminal=preload("res://terminal.gd").new()
	river.add_child(terminal)
	terminal.populate(self)

func build_reeds():
	reeds=preload("res://reedbeds.gd").new()
	river.add_child(reeds)
	reeds.populate(self)
	baking=false
	dispenser=preload("res://signal_post.gd").new()
	river.add_child(dispenser)
	dispenser.populate(self)
	red_signal=preload("res://red_signal.gd").new()
	river.add_child(red_signal)
	red_signal.populate(self)
	flare=red_signal.body

func build_ferry():
	ferry=preload("res://lastochka.gd").new()
	river.add_child(ferry)
	ferry.populate(self)
	migration=preload("res://migration.gd").new()
	river.add_child(migration)
	migration.populate(self)
	baking=true


func _physics_process(dt:float):
	if game.mode==game.PLAY:trees.tick(dt)
