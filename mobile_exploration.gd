extends Node3D
## Separate, non-combat mobile exploration entry point.
## It deliberately does not instantiate main.gd, player.gd, creature.gd, or combat modules.

const World = preload("res://mobile_world.gd")
const WALK_SPEED := 3.15
const GRAVITY := 18.0
const TOUCH_LOOK_SENSITIVITY := 0.0036
const MOUSE_LOOK_SENSITIVITY := 0.0024

var mobile_exploration := true
var PLAY := 0
var mode := 0
var elapsed := 0.0

var world
var actor: CharacterBody3D
var camera: Camera3D

var ui_layer: CanvasLayer
var ui_root: Control
var joystick_base: Panel
var joystick_knob: Panel
var interact_button: Button
var pause_button: Button
var prompt_label: Label
var message_label: Label
var pause_panel: PanelContainer
var graphics_button: Button
var language_button: Button

var _move_touch_id := -1
var _look_touch_id := -1
var _move_origin := Vector2.ZERO
var _move_axis := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _paused := false
var _quality_high := false
var _message_time := 0.0
var _current_interactable: Area3D
var _last_view_size := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_install_input_map()
	_build_environment()
	_build_actor()
	_build_interactables()
	_build_ui()
	_layout_ui()


func _build_environment() -> void:
	world = World.new()
	world.name = "MobileExplorationWorld"
	add_child(world)
	world.setup(self)
	world.build_service()
	world.build_street()
	world.build_houses()
	world.set_physics_process(false)
	world.outdoors.visible = false
	if world.gallery:
		world.gallery.set_barrier(1.0)
	if world.latch:
		world.latch.disabled = true
	if world.gate:
		world.gate.position.y = 4.18
	if world.exit_light:
		world.exit_light.light_energy = 3.82
	if world.exit_sign:
		world.exit_sign.shaded = false
		world.exit_sign.modulate = Color("81ffaf")

	# Mobile-only quality defaults. Desktop/original project settings are untouched.
	world.env.ssao_enabled = false
	world.env.glow_enabled = false
	world.env.volumetric_fog_enabled = false
	world.env.fog_enabled = true
	world.env.fog_density = 0.006
	world.env.ambient_light_energy = 0.52
	world.sun.shadow_enabled = false
	world.sun.directional_shadow_max_distance = 32.0


func _build_actor() -> void:
	actor = CharacterBody3D.new()
	actor.name = "ExplorationWalker"
	actor.position = Vector3(6.1, 1.57, 10.5)
	actor.floor_snap_length = 0.28
	actor.safe_margin = 0.002
	actor.collision_layer = 1
	actor.collision_mask = 1
	add_child(actor)

	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.29
	shape.height = 1.68
	capsule.shape = shape
	actor.add_child(capsule)

	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.position = Vector3(0.0, 0.61, 0.0)
	camera.fov = 76.0
	camera.near = 0.06
	camera.current = true
	actor.add_child(camera)


func _build_interactables() -> void:
	_add_interactable(
		Vector3(6.1, 1.65, -8.45),
		"РАСПИСАНИЕ",
		"Станция «Затонская».\nСтарое расписание осталось на стенде.\nПохоже, последний рейс давно отменён."
	)
	_add_interactable(
		Vector3(0.0, 1.8, -14.65),
		"ЗАТВОР 07",
		"Сервисный затвор № 07.\nМеханизм неподвижен. На металле видны следы долгой эксплуатации."
	)


func _add_interactable(at: Vector3, title: String, description: String) -> void:
	var area := Area3D.new()
	area.name = "Inspect_" + title.replace(" ", "_")
	area.position = at
	area.collision_layer = 2
	area.collision_mask = 0
	area.monitoring = true
	area.monitorable = true
	area.set_meta("inspect_title", title)
	area.set_meta("inspect_text", description)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.05
	collision.shape = sphere
	area.add_child(collision)
	world.add_child(area)

	var sign := Label3D.new()
	sign.text = title
	sign.position = at + Vector3(0.0, 0.7, 0.0)
	sign.font_size = 56
	sign.pixel_size = 0.012
	sign.modulate = Color("e6c58e")
	sign.outline_size = 5
	sign.outline_modulate = Color("11191a")
	world.add_child(sign)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	joystick_base = Panel.new()
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_theme_stylebox_override("panel", _round_style(Color(0.06, 0.10, 0.11, 0.42), Color(0.78, 0.65, 0.43, 0.58), 90))
	ui_root.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.add_theme_stylebox_override("panel", _round_style(Color(0.82, 0.69, 0.47, 0.52), Color(0.96, 0.84, 0.63, 0.82), 50))
	joystick_base.add_child(joystick_knob)

	pause_button = Button.new()
	pause_button.text = "Ⅱ"
	pause_button.add_theme_font_size_override("font_size", 25)
	pause_button.pressed.connect(_toggle_pause)
	ui_root.add_child(pause_button)

	interact_button = Button.new()
	interact_button.text = "Осмотреть"
	interact_button.add_theme_font_size_override("font_size", 18)
	interact_button.visible = false
	interact_button.pressed.connect(_interact)
	ui_root.add_child(interact_button)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 17)
	prompt_label.add_theme_color_override("font_color", Color("f1dfbf"))
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(prompt_label)

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 18)
	message_label.add_theme_color_override("font_color", Color("f3e5cc"))
	message_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	message_label.add_theme_constant_override("shadow_offset_x", 2)
	message_label.add_theme_constant_override("shadow_offset_y", 2)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.visible = false
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(message_label)

	pause_panel = PanelContainer.new()
	pause_panel.custom_minimum_size = Vector2(300, 300)
	pause_panel.size = Vector2(300, 300)
	pause_panel.visible = false
	pause_panel.add_theme_stylebox_override("panel", _round_style(Color(0.035, 0.055, 0.06, 0.96), Color("b18b54"), 14))
	ui_root.add_child(pause_panel)

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 14)
	pause_panel.add_child(menu)

	var heading := Label.new()
	heading.text = "ЗАТОН  /  ПАУЗА"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	menu.add_child(heading)

	var resume := Button.new()
	resume.text = "Продолжить"
	resume.pressed.connect(_toggle_pause)
	menu.add_child(resume)

	graphics_button = Button.new()
	graphics_button.text = "Графика: экономная"
	graphics_button.pressed.connect(_toggle_graphics)
	menu.add_child(graphics_button)

	language_button = Button.new()
	language_button.text = "Язык: русский"
	language_button.pressed.connect(_toggle_language)
	menu.add_child(language_button)


func _round_style(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _layout_ui() -> void:
	if not is_instance_valid(ui_root):
		return
	var view := get_viewport().get_visible_rect().size
	_last_view_size = view
	var base_size := Vector2(164.0, 164.0)
	joystick_base.size = base_size
	joystick_base.position = Vector2(26.0, view.y - base_size.y - 28.0)
	joystick_knob.size = Vector2(62.0, 62.0)
	joystick_knob.position = (base_size - joystick_knob.size) * 0.5
	pause_button.position = Vector2(view.x - 94.0, 22.0)
	pause_button.size = Vector2(72.0, 56.0)
	interact_button.position = Vector2(view.x - 174.0, view.y - 112.0)
	interact_button.size = Vector2(154.0, 72.0)
	prompt_label.position = Vector2(view.x * 0.24, view.y - 66.0)
	prompt_label.size = Vector2(view.x * 0.52, 36.0)
	message_label.position = Vector2(view.x * 0.15, view.y - 174.0)
	message_label.size = Vector2(view.x * 0.70, 76.0)
	pause_panel.position = (view - pause_panel.size) * 0.5


func _install_input_map() -> void:
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_right", KEY_RIGHT)
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_forward", KEY_UP)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_back", KEY_DOWN)


func _add_key_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_toggle_pause()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_E and not _paused:
			_interact()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ENTER and not _paused and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and not _paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative * MOUSE_LOOK_SENSITIVITY)

	if event is InputEventScreenTouch:
		var view := get_viewport().get_visible_rect().size
		if event.pressed:
			if _paused:
				return
			if event.position.x > view.x - 112.0 and event.position.y < 94.0:
				return
			if event.position.x > view.x - 190.0 and event.position.y > view.y - 140.0:
				return
			if event.position.x < view.x * 0.43 and event.position.y > view.y * 0.48 and _move_touch_id == -1:
				_move_touch_id = event.index
				_move_origin = event.position
				_update_joystick(event.position)
			elif _look_touch_id == -1:
				_look_touch_id = event.index
		else:
			if event.index == _move_touch_id:
				_move_touch_id = -1
				_move_axis = Vector2.ZERO
				_reset_joystick()
			if event.index == _look_touch_id:
				_look_touch_id = -1

	if event is InputEventScreenDrag and not _paused:
		if event.index == _move_touch_id:
			_update_joystick(event.position)
		elif event.index == _look_touch_id:
			_apply_look(event.relative * TOUCH_LOOK_SENSITIVITY)


func _update_joystick(at: Vector2) -> void:
	var radius := 68.0
	var offset := at - _move_origin
	if offset.length() > radius:
		offset = offset.normalized() * radius
	_move_axis = offset / radius
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset


func _reset_joystick() -> void:
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5


func _apply_look(delta: Vector2) -> void:
	_yaw -= delta.x
	_pitch = clampf(_pitch - delta.y, -1.18, 1.18)
	actor.rotation.y = _yaw
	camera.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if _paused or not is_instance_valid(actor):
		return
	elapsed += delta
	var axis := _move_axis
	if axis.length_squared() < 0.0025:
		axis = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -actor.global_basis.z
	var right := actor.global_basis.x
	var direction := (right * axis.x + forward * -axis.y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var velocity := actor.velocity
	if actor.is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	actor.velocity = velocity
	actor.move_and_slide()
	_update_world_visibility()


func _update_world_visibility() -> void:
	if not is_instance_valid(actor) or not is_instance_valid(world):
		return
	var p := actor.global_position
	var feet_y := p.y - 0.84
	world.station.visible = p.x < 22.5 and p.z > -18.7 and feet_y < 3.0
	world.indoors.visible = (p.x > 1.3 or p.z < -3.2) and p.z > -57.0
	world.outdoors.visible = feet_y > 1.3
	world.river.visible = false


func _process(delta: float) -> void:
	if _last_view_size != get_viewport().get_visible_rect().size:
		_layout_ui()
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			message_label.visible = false
	if _paused or not is_instance_valid(camera):
		return
	_update_interaction_target()


func _update_interaction_target() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_basis.z * 3.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, 2)
	query.collide_with_areas = true
	query.exclude = [actor.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target: Area3D
	if not hit.is_empty() and hit.collider is Area3D:
		target = hit.collider as Area3D
	if target != _current_interactable:
		_current_interactable = target
	interact_button.visible = is_instance_valid(_current_interactable)
	prompt_label.text = "E  /  Осмотреть" if is_instance_valid(_current_interactable) else ""


func _interact() -> void:
	if not is_instance_valid(_current_interactable):
		return
	var title := String(_current_interactable.get_meta("inspect_title", ""))
	var description := String(_current_interactable.get_meta("inspect_text", ""))
	message_label.text = title + "\n" + description
	message_label.visible = true
	_message_time = 5.5


func _toggle_pause() -> void:
	_paused = not _paused
	pause_panel.visible = _paused
	get_tree().paused = _paused
	if not _paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _toggle_graphics() -> void:
	_quality_high = not _quality_high
	world.env.ssao_enabled = _quality_high
	world.env.glow_enabled = _quality_high
	world.env.volumetric_fog_enabled = false
	world.sun.shadow_enabled = _quality_high
	world.sun.directional_shadow_max_distance = 48.0 if _quality_high else 28.0
	graphics_button.text = "Графика: высокая" if _quality_high else "Графика: экономная"


func _toggle_language() -> void:
	MetroText.english = not MetroText.english
	TranslationServer.set_locale("en" if MetroText.english else "ru")
	language_button.text = "Language: English" if MetroText.english else "Язык: русский"


func _exit_tree() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
