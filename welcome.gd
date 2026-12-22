extends Control

const AMBER := Color("f5b560")
const WHITE := Color("f2eadc")
const DARK := Color("091214")
const EDGE := Color("497072")
var card: TextEdit
var showing := false
var started := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var args := OS.get_cmdline_user_args()
	if "--en" in args or "--ru" in args or "qa" in args or "--qa" in args or "--view" in args:
		start("--en" in args)
		return
	card = TextEdit.new()
	card.position = Vector2(220, 96)
	card.size = Vector2(1480, 815)
	card.editable = false
	card.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	card.add_theme_font_size_override("font_size", 22)
	card.visible = false
	add_child(card)
	add_button("1   /   Русский", 566, 519, 380, 92, start.bind(false))
	add_button("2   /   English", 974, 519, 380, 92, start.bind(true))
	add_button("F1   /   Лицензия   •   License", 726, 934, 468, 62, toggle_credits)

func add_button(caption: String, x: int, y: int, w: int, h: int, action: Callable) -> void:
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.text = caption
	b.add_theme_font_size_override("font_size", 36 if h > 70 else 23)
	for key in ["normal", "hover", "pressed", "focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("1d383d") if key != "normal" else Color("102328")
		panel.border_color = AMBER if key != "normal" else EDGE
		panel.set_border_width_all(2)
		panel.set_corner_radius_all(7)
		b.add_theme_stylebox_override(key, panel)
		b.add_theme_color_override("font_color", WHITE)
		b.add_theme_color_override("font_hover_color", AMBER)
	b.pressed.connect(action)
	add_child(b)

func line_of_text(s: String, y: float, size_px: int, tint: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1920, size_px, tint)

func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080), DARK)
	for y in range(0,1080,6):
		draw_line(Vector2(0,y), Vector2(1920,y), Color("77b8c107"))
	for y in [174, 780]:
		draw_line(Vector2(310,y), Vector2(1610,y), EDGE, 2)
		for x in [312,960,1608]:
			draw_circle(Vector2(x,y), 8, AMBER)
	if showing: return
	line_of_text("03    /    24 ЧАСА / 24 H      •      PERSISTENT", 132, 26, AMBER)
	line_of_text("ЗАТОН   /   ПОСЛЕДНИЙ РЕЙС", 326, 69, WHITE)
	line_of_text("ZATON   /   LAST FERRY", 397, 37, AMBER)
	line_of_text("Выберите язык    /    Choose your language", 483, 25, WHITE)
	line_of_text("W A S D     +     E     +     1   2   3", 707, 25, Color("9abbbc"))
	line_of_text("CRYPTOPIY    /    youtube.com/@cryptopiy_", 863, 25, WHITE)
	line_of_text("Godot Engine    •    godotengine.org/license", 899, 20, Color("9abbbc"))

func toggle_credits() -> void:
	if started: return
	showing = not showing
	if showing and card.text.is_empty():
		card.text = FileAccess.get_file_as_string("res://GAME-LICENSE.txt") + "\n\n" + FileAccess.get_file_as_string("res://GODOT-NOTICES.txt")
	for child in get_children():
		if child is Button:
			if child.position.y < 800: child.visible = not showing
			else: child.text = "Esc   /   Назад   •   Back" if showing else "F1   /   Лицензия   •   License"
	card.visible = showing
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not started:
		match event.keycode:
			KEY_F1: toggle_credits()
			KEY_ESCAPE:
				if showing: toggle_credits()
				else: get_tree().quit()
			KEY_1, KEY_KP_1:
				if not showing: start(false)
			KEY_2, KEY_KP_2:
				if not showing: start(true)

func start(english: bool) -> void:
	if started: return
	started = true
	MetroText.english = english
	TranslationServer.set_locale("en" if english else "ru")
	get_window().title = MetroText.t("ЗАТОН   /   ПОСЛЕДНИЙ РЕЙС", "ZATON   /   LAST FERRY")
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")
