extends RefCounted

## Touch controls for phones and tablets. Coordinates use the game's 1920x1080 canvas.
const JOY_CENTER := Vector2(235.0, 830.0)
const JOY_RADIUS := 126.0
const FIRE_CENTER := Vector2(1690.0, 800.0)
const AIM_CENTER := Vector2(1500.0, 665.0)
const USE_CENTER := Vector2(1285.0, 835.0)
const RELOAD_CENTER := Vector2(1770.0, 985.0)
const MELEE_CENTER := Vector2(1290.0, 1000.0)
const PAUSE_CENTER := Vector2(1830.0, 100.0)
const WEAPON_CENTERS := [Vector2(1450.0, 985.0), Vector2(1570.0, 985.0), Vector2(1690.0, 985.0)]

var game
var enabled := false
var roles: Dictionary = {}
var last_points: Dictionary = {}
var move_vector := Vector2.ZERO

func setup(context) -> void:
	game = context
	enabled = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("web_android") or DisplayServer.is_touchscreen_available()

func canvas_point(screen_position: Vector2) -> Vector2:
	return game.hud.ui.get_global_transform_with_canvas().affine_inverse() * screen_position

func handle(event: InputEvent) -> bool:
	if not enabled or game == null or game.loading or game.player == null:
		return false
	if event is InputEventScreenTouch:
		var point := canvas_point(event.position)
		if event.pressed:
			_begin_touch(event.index, point, event.position)
		else:
			_end_touch(event.index)
		return true
	if event is InputEventScreenDrag:
		var point := canvas_point(event.position)
		_move_touch(event.index, point)
		return true
	return false

func _begin_touch(index: int, point: Vector2, screen_position: Vector2) -> void:
	if game.mode != game.PLAY:
		var mouse := InputEventMouseButton.new()
		mouse.position = screen_position
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = true
		if game.mode == game.PAUSE and game.panel.opened:
			game.panel.pointer(game, mouse)
		else:
			game.dispatch.pointer(game, mouse)
		roles[index] = "menu"
		return
	if _inside(point, PAUSE_CENTER, 58.0):
		game.pause_game(true)
		roles[index] = "pause"
		return
	if point.x < 570.0 and point.y > 535.0:
		roles[index] = "move"
		last_points[index] = point
		_update_move(point)
		return
	if _inside(point, FIRE_CENTER, 94.0):
		roles[index] = "fire"
		game.player.primary = true
		game.player.press = true
		return
	if _inside(point, AIM_CENTER, 72.0):
		roles[index] = "aim"
		game.player.aim = true
		return
	if _inside(point, USE_CENTER, 70.0):
		roles[index] = "use"
		game.player.use_pressed = true
		return
	if _inside(point, RELOAD_CENTER, 58.0):
		roles[index] = "reload"
		game.player.reload()
		return
	if _inside(point, MELEE_CENTER, 62.0):
		roles[index] = "melee"
		game.player.shove.want(game.player)
		return
	for slot in 3:
		if _inside(point, WEAPON_CENTERS[slot], 43.0):
			roles[index] = "weapon"
			game.player.select_weapon(slot)
			return
	if point.x > 620.0:
		roles[index] = "look"
		last_points[index] = point
	else:
		roles[index] = "ignored"

func _move_touch(index: int, point: Vector2) -> void:
	var role: String = str(roles.get(index, ""))
	if role == "move":
		last_points[index] = point
		_update_move(point)
	elif role == "look":
		var previous: Vector2 = last_points.get(index, point)
		var delta := point - previous
		var canvas_scale := 1920.0 / maxf(1.0, float(game.get_window().size.x))
		game.player.look += delta / canvas_scale
		last_points[index] = point

func _end_touch(index: int) -> void:
	var role: String = str(roles.get(index, ""))
	match role:
		"move":
			move_vector = Vector2.ZERO
			_set_move_keys(Vector2.ZERO)
		"fire":
			game.player.primary = false
			game.player.press = false
			game.player.dry = false
		"aim":
			game.player.aim = false
		"use":
			game.player.use_pressed = false
		"menu":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = false
			var screen_position: Vector2 = last_points.get(index, Vector2.ZERO)
			mouse.position = screen_position
			if game.mode == game.PAUSE and game.panel.opened:
				game.panel.pointer(game, mouse)
			else:
				game.dispatch.pointer(game, mouse)
	roles.erase(index)
	last_points.erase(index)

func _update_move(point: Vector2) -> void:
	var offset := point - JOY_CENTER
	move_vector = offset.limit_length(JOY_RADIUS) / JOY_RADIUS
	_set_move_keys(move_vector)

func _set_move_keys(value: Vector2) -> void:
	var p = game.player
	p.keys[KEY_A] = value.x < -0.22
	p.keys[KEY_D] = value.x > 0.22
	p.keys[KEY_W] = value.y < -0.22
	p.keys[KEY_S] = value.y > 0.22
	p.keys[KEY_SHIFT] = value.y < -0.82

func _inside(point: Vector2, center: Vector2, radius: float) -> bool:
	return point.distance_to(center) <= radius

func draw(hud) -> void:
	if not enabled or game == null or game.mode != game.PLAY or game.boarding.active:
		return
	var u: Control = hud.ui
	var soft := Color(0.035, 0.055, 0.060, 0.43)
	var edge := Color(0.91, 0.78, 0.55, 0.66)
	var active := Color(0.96, 0.67, 0.34, 0.68)
	u.draw_circle(JOY_CENTER, JOY_RADIUS, soft)
	u.draw_arc(JOY_CENTER, JOY_RADIUS, 0.0, TAU, 56, edge, 3.0, true)
	var knob := JOY_CENTER + move_vector * (JOY_RADIUS * 0.58)
	u.draw_circle(knob, 49.0, Color(0.10, 0.15, 0.16, 0.66))
	u.draw_arc(knob, 49.0, 0.0, TAU, 40, edge, 2.5, true)
	_draw_button(u, FIRE_CENTER, 91.0, "FIRE", roles.values().has("fire"), active, edge)
	_draw_button(u, AIM_CENTER, 68.0, "AIM", roles.values().has("aim"), active, edge)
	_draw_button(u, USE_CENTER, 66.0, "USE", roles.values().has("use"), active, edge)
	_draw_button(u, RELOAD_CENTER, 54.0, "R", false, active, edge)
	_draw_button(u, MELEE_CENTER, 58.0, "HIT", false, active, edge)
	for slot in 3:
		_draw_button(u, WEAPON_CENTERS[slot], 39.0, str(slot + 1), false, active, edge)
	_draw_button(u, PAUSE_CENTER, 49.0, "Ⅱ", false, active, edge)

func _draw_button(u: Control, center: Vector2, radius: float, caption: String, pressed: bool, active: Color, edge: Color) -> void:
	u.draw_circle(center, radius, active if pressed else Color(0.035, 0.055, 0.060, 0.43))
	u.draw_arc(center, radius, 0.0, TAU, 40, edge, 2.7, true)
	var font := ThemeDB.fallback_font
	var size := 21 if caption.length() > 2 else 25
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	u.draw_string(font, center + Vector2(-width * 0.5, size * 0.36), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.96, 0.91, 0.82, 0.94))
