extends "res://geo.gd"
## Minimal world host for the non-combat mobile exploration edition.
## Only the station, pump gallery, ascent, street, garden, and housing modules are loaded.

const DECK := 0.72
const SURFACE := 7.72
const LAMP_Z := [-34.72, -30.04, -25.36, -20.68, -16.0]

var game
var gear = preload("res://machinery.gd").new()
var surfaces
var trees

var env: Environment
var sun: DirectionalLight3D
var station
var indoors: Node3D
var outdoors: Node3D
var river: Node3D
var gallery
var passage
var ascent
var street
var garden
var rain
var housing

var gate: Node3D
var latch: CollisionShape3D
var exit_light: OmniLight3D
var exit_sign: Label3D
var gallery_lamps: Array = []
var lit_count := 0
var water


func setup(context) -> void:
	game = context
	palette()
	basic("glass", "263538", 0.16, 0.54)
	basic("mud", "534e40", 0.67)
	basic("birch", "c7b593", 0.8)
	basic("building", "a29d91")
	basic("coach", "245044", 0.41, 0.2)
	basic("conduit", "392a25", 0.67, 0.31)
	basic("pier", "533b2c", 0.52)
	basic("tar", "2b3030", 0.53)
	surfaces = preload("res://surfaces.gd").new(mats)
	surfaces.install()
	trees = preload("res://arboretum.gd").new(gear)
	_build_environment()

	indoors = pivot(self)
	indoors.name = "Станция и галерея"
	outdoors = pivot(self)
	outdoors.name = "Улицы Затона"
	river = pivot(self)
	river.name = "Причал (позже)"

	station = preload("res://station.gd").new()
	station.name = "Станция"
	add_child(station)
	station.populate(self)


func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	env = Environment.new()
	world_environment.environment = env
	add_child(world_environment)

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101a20")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b1c6dd")
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 0.006
	env.fog_light_color = Color("718b99")
	env.ssao_enabled = false
	env.glow_enabled = false
	env.volumetric_fog_enabled = false

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-16.75, 158.37, 0.0)
	sun.light_color = Color("ffdbad")
	sun.light_energy = 1.25
	sun.shadow_enabled = false
	add_child(sun)


func build_service() -> void:
	gallery = preload("res://gallery.gd").new()
	indoors.add_child(gallery)
	gallery.populate(self)

	passage = preload("res://passage.gd").new()
	add_child(passage)
	passage.populate(self)

	gallery.set_physics_process(false)
	passage.set_physics_process(false)

	ascent = preload("res://ascent.gd").new()
	add_child(ascent)
	ascent.populate(self)
	ascent.set_physics_process(false)


func build_street() -> void:
	batch_target = outdoors
	baking = true
	_build_yard()

	street = preload("res://roadbed.gd").new()
	outdoors.add_child(street)
	street.populate(self)
	flush()

	garden = preload("res://garden.gd").new()
	outdoors.add_child(garden)
	garden.populate(self)
	garden.set_physics_process(false)

	rain = preload("res://rain_mirror.gd").new()
	outdoors.add_child(rain)
	rain.setup(self)


func build_houses() -> void:
	housing = preload("res://housing.gd").new()
	outdoors.add_child(housing)
	housing.populate(self)
	housing.set_physics_process(false)


func _build_yard() -> void:
	var yard_root := pivot(outdoors, Vector3.UP * SURFACE)
	solid(yard_root, Vector3(62.0, 3.55, -39.91), Vector3(0.426, 7.503, 13.787))
	solid(yard_root, Vector3(50.0, 5.0, -30.4), Vector3(25.0, 10.0, 0.36))
	solid(yard_root, Vector3(37.94, 2.7, -42.39), Vector3(0.29, 6.42, 2.74))
	solid(yard_root, Vector3(37.99, 2.7, -33.5), Vector3(0.32, 6.4, 7.04))
	solid(yard_root, Vector3(28.1, 2.0, -73.26), Vector3(23.51, 4.0, 0.32))
	solid(yard_root, Vector3(54.65, 2.0, -73.26), Vector3(15.0, 4.0, 0.32))
	solid(yard_root, Vector3(49.34, 2.0, -98.56), Vector3(0.4, 4.0, 50.7))
