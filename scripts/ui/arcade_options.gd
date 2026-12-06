extends Control

const BUTTON = preload("res://scripts/ui/arcade_button.gd")
const PAPER = preload("res://game_assets/backgrounds/menu_classic.png")
const KNOB = preload("res://game_assets/notes/slider_knob.svg")
const INK := Color("#18233a")
const CREAM := Color("#fff5d9")
const PINK := Color("#f17d99")
const ICE := Color("#8bdce5")
const COLUMN_WIDTH := 660.0
const COLUMN_LEFT := (1440.0 - COLUMN_WIDTH) / 2
var page := "settings"
var game: Node
var items: Array[Control] = []
var values: Array[Dictionary] = []


func _ready() -> void:
	size = Vector2(1440, 900)
	if page == "paused":
		action("ПРОДОЛЖИТЬ", Rect2(80, 300, 602, 100), game.resume_battle)
		action("ПОВТОРИТЬ", Rect2(80, 424, 560, 100), game.start_battle)
		action("К ВЫБОРУ ПЕСНИ", Rect2(80, 548, 620, 100), game.show_song_select)
	elif page == "settings":
		slider(
			"МУЗЫКА",
			270,
			0,
			1,
			0.01,
			game.data.music,
			"%",
			func(v: float):
				game.data.music = v
				game._apply_volume()
				game.data.store()
		)
		slider(
			"ЭФФЕКТЫ",
			420,
			0,
			1,
			0.01,
			game.data.effects,
			"%",
			func(v: float):
				game.data.effects = v
				game._apply_volume()
				game.data.store()
				game._play_menu_tap()
		)
		action(
			"ИГРОВЫЕ НАСТРОЙКИ",
			Rect2(COLUMN_LEFT, 568, COLUMN_WIDTH, 92),
			game.show_gameplay_settings
		)
		action("НАЗАД", Rect2(540, 683, 360, 83), game.show_menu)
	else:
		var direction := action(
			direction_label(), Rect2(COLUMN_LEFT, 270, COLUMN_WIDTH, 84), toggle_direction
		)
		direction.name = "Direction"
		slider(
			"СКОРОСТЬ НОТ",
			426,
			0.7,
			1.6,
			0.1,
			game.data.scroll_speed,
			"×",
			func(v: float):
				game.data.scroll_speed = v
				game.data.store()
		)
		slider(
			"ЗАДЕРЖКА",
			557,
			-150,
			150,
			5,
			game.data.offset_ms,
			" мс",
			func(v: float):
				game.data.offset_ms = v
				game.data.store()
		)
		action("НАЗАД", Rect2(540, 705, 360, 83), game.show_settings)
	items[0].grab_focus()


func direction_label() -> String:
	return "НОТЫ СВЕРХУ ВНИЗ" if game.data.downscroll else "НОТЫ СНИЗУ ВВЕРХ"


func toggle_direction() -> void:
	game.data.downscroll = not game.data.downscroll
	game.data.store()

	$Direction.caption = direction_label()


func action(caption: String, rect: Rect2, callback: Callable) -> Button:
	var b := BUTTON.new()
	b.caption = caption
	b.centered = true
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(game._play_menu_tap)
	b.pressed.connect(callback)
	add_child(b)
	items.append(b)
	return b


func slider(
	title: String,
	y: float,
	low: float,
	high: float,
	step_value: float,
	initial: float,
	unit: String,
	callback: Callable
) -> void:
	var s := HSlider.new()
	s.position = Vector2(COLUMN_LEFT, y + 17)
	s.size = Vector2(COLUMN_WIDTH, 50)
	s.min_value = low
	s.max_value = high
	s.step = step_value
	s.value = initial
	for style in ["slider", "grabber_area", "grabber_area_highlight"]:
		var box := StyleBoxFlat.new()
		box.bg_color = INK if style == "slider" else Color("#d75c7e")
		box.content_margin_top = 7
		box.content_margin_bottom = 7
		box.set_corner_radius_all(7)
		s.add_theme_stylebox_override(style, box)
	for icon in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(icon, KNOB)
	s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	s.value_changed.connect(
		func(v: float):
			callback.call(v)
			queue_redraw()
	)
	s.focus_entered.connect(queue_redraw)
	s.focus_exited.connect(queue_redraw)
	add_child(s)
	items.append(s)
	values.append({"control": s, "title": title, "y": y, "unit": unit})


func move_focus(step_value: int) -> void:
	var index := items.find(get_viewport().gui_get_focus_owner())
	items[posmod(index + step_value, items.size())].grab_focus()


func words(value: String, p: Vector2, px: int, color: Color) -> void:
	draw_string(game.arcade_font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	var paused := page == "paused"
	if paused:
		draw_rect(Rect2(0, 0, 1440, 900), Color(0.03, 0.05, 0.12, 0.68))
		draw_colored_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(866, 0), Vector2(695, 900), Vector2(0, 900)]),
			INK
		)
		draw_line(Vector2(866, 0), Vector2(695, 900), PINK, 12, true)
		words(game.song_title(), Vector2(81, 106), 30, ICE)
		words("ПАУЗА", Vector2(70, 234), 116, CREAM)
		return
	draw_texture_rect(PAPER, Rect2(0, 0, 1440, 900), false)
	draw_string(
		game.arcade_font,
		Vector2(COLUMN_LEFT, 184),
		"ЗВУК" if page == "settings" else "РИТМ",
		HORIZONTAL_ALIGNMENT_CENTER,
		COLUMN_WIDTH,
		83,
		INK
	)
	draw_line(
		Vector2(COLUMN_LEFT, 209),
		Vector2(COLUMN_LEFT + COLUMN_WIDTH, 209),
		Color("#b85470"),
		4,
		true
	)
	for row in values:
		var s: HSlider = row.control
		var tint := Color("#853753") if s.has_focus() else INK
		var value := (
			"%d%%" % roundi(s.value * 100)
			if row.unit == "%"
			else ("%.1f×" % s.value if row.unit == "×" else "%+d мс" % roundi(s.value))
		)
		words(row.title, Vector2(COLUMN_LEFT, row.y), 30, tint)
		var width: float = (
			game.arcade_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x
		)
		words(value, Vector2(COLUMN_LEFT + COLUMN_WIDTH - width, row.y), 33, tint)
