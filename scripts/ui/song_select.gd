extends Control

signal start_requested(slot: int)
signal back_requested
signal navigated

const BUTTON = preload("res://scripts/ui/arcade_button.gd")
const BACKDROP = preload("res://scripts/ui/arcade_backdrop.gd")
const WHEEL = preload("res://scripts/ui/sector_wheel.gd")
const INK := Color("#192f42")
const WINE := Color("#913b55")
const TEAL := Color("#255e68")
var record_accuracy := 0.0
var record_combo := 0
var record_score := 0
var record_rank := "—"
var best_attempt: Dictionary = {}
var last_attempt: Dictionary = {}
var knight_best: Dictionary = {}
var knight_last: Dictionary = {}
var selected := 0
var wheel_angle := 0.0
var wheel_target := 0.0
var rotating := false
var lettering := SystemFont.new()
var start_button: Button
var wheel: Control
var wheel_clip: Control
var rotation_tween: Tween
var swipe_finger := -1
var swipe_start := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	lettering.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	lettering.font_weight = 900
	var background := BACKDROP.new()
	background.z_index = -1
	add_child(background)
	# Only the lower arc of the wheel is visible.
	wheel_clip = Control.new()
	wheel_clip.position = Vector2(48, 0)
	wheel_clip.size = Vector2(1344, 315)
	wheel_clip.clip_contents = true
	wheel_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wheel_clip)
	wheel = WHEEL.new()
	wheel.turn = wheel_target / WHEEL.STEP
	wheel.size = wheel_clip.size
	wheel_clip.add_child(wheel)
	start_button = BUTTON.new()
	start_button.caption = "ИГРАТЬ"
	start_button.centered = true
	start_button.show_pointer = false
	start_button.active = true
	start_button.position = Vector2(412.5, 727)
	start_button.size = Vector2(615, 100)
	start_button.accent = Color("ed6f83")
	start_button.pressed.connect(start_selected)
	add_child(start_button)


func rotate_selection(direction: int) -> void:
	if rotating:
		return
	rotating = true
	wheel.settled = false
	start_button.disabled = true
	wheel_target += signi(direction) * WHEEL.STEP
	var destination := wheel_target / WHEEL.STEP
	rotation_tween = create_tween()
	(
		rotation_tween
		. tween_property(wheel, "turn", destination, 0.38)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN_OUT)
	)
	rotation_tween.finished.connect(
		func():
			selected = posmod(roundi(destination), WHEEL.ENTRIES.size())
			rotating = false
			wheel.settled = true
			start_button.disabled = false
			queue_redraw()
	)
	navigated.emit()


func start_selected() -> void:
	if not rotating:
		start_requested.emit(selected)


func handle_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed and swipe_finger == -1 and wheel_clip.get_rect().has_point(event.position):
			swipe_finger = event.index
			swipe_start = event.position
			return true
		if not event.pressed and swipe_finger == event.index:
			swipe_finger = -1
			var offset: Vector2 = event.position - swipe_start
			if not event.canceled and absf(offset.x) > maxf(50, absf(offset.y)):
				rotate_selection(-1 if offset.x > 0 else 1)
			return true
	if event.is_action_pressed("note_left"):
		rotate_selection(-1)
		return true
	if event.is_action_pressed("note_right"):
		rotate_selection(1)
		return true
	if event.is_action_pressed("confirm"):
		start_selected()
		return true
	return false


func _process(_delta: float) -> void:
	wheel_angle = wheel.turn * WHEEL.STEP
	queue_redraw()


func rank_seal(center: Vector2, rank: String, accent: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var ribbon := PackedVector2Array(
			[Vector2(4, 19), Vector2(21, 18), Vector2(34, 58), Vector2(21, 52), Vector2(14, 63)]
		)
		for i in range(ribbon.size()):
			ribbon[i] = center + Vector2(ribbon[i].x * side, ribbon[i].y)
		draw_colored_polygon(ribbon, accent)
	var edge := PackedVector2Array()
	for i in range(40):
		edge.append(center + Vector2.from_angle(i * TAU / 40) * (45.0 if i % 2 == 0 else 40.0))
	draw_colored_polygon(edge, accent)
	draw_circle(center, 35.0, Color("#fff1bd"), true, -1, true)
	draw_arc(center, 31.5, 0, TAU, 64, accent, 1.5, true)
	var px := 29 if rank.length() > 1 else 36
	var width := lettering.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(
		lettering,
		center + Vector2(-width / 2, px * 0.35),
		rank,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		px,
		accent
	)


func attempt_column(x: float, heading: String, attempt: Dictionary, accent: Color) -> void:
	var font := get_theme_default_font()
	var title := Vector2(x, 483)
	draw_string(lettering, title, heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, accent)
	draw_line(Vector2(x, 502), Vector2(x + 475, 502), accent, 2, true)
	var star := PackedVector2Array(
		[Vector2(x + 471, 502), Vector2(x + 477, 496), Vector2(x + 483, 502), Vector2(x + 477, 508)]
	)
	draw_colored_polygon(star, accent)
	if attempt.is_empty():
		draw_string(
			font, Vector2(x, 589), "Ещё не было попыток", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK
		)
		return
	var status := "Победа" if attempt.get("victory", false) else "Поражение"
	if attempt.get("imported", false):
		status = "Рекорд ранней версии"
	draw_string(
		font, Vector2(x, 542), "Очки   /   " + status, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, accent
	)
	var score := "%06d" % int(attempt.get("score", 0))
	draw_string_outline(
		lettering,
		Vector2(x - 1, 609),
		score,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		57,
		5,
		Color("#fff4cc")
	)
	draw_string(lettering, Vector2(x - 1, 609), score, HORIZONTAL_ALIGNMENT_LEFT, -1, 57, INK)
	rank_seal(Vector2(x + 421, 566), str(attempt.get("rank", "C")), accent)
	draw_string(
		font,
		Vector2(x, 665),
		(
			"Точность %.1f%%     Комбо %d"
			% [float(attempt.get("accuracy", 0)), int(attempt.get("combo", 0))]
		),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		28,
		INK
	)


func centered_text(text: String, y: float, size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2((1440 - width) / 2, y)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	# Fixed pointer, below the bottom of the cropped wheel.
	draw_colored_polygon(
		PackedVector2Array([Vector2(707, 318), Vector2(733, 318), Vector2(720, 304)]),
		Color("9f4055")
	)
	if WHEEL.ENTRIES[selected].practice:
		centered_text("Четыре пробных удара", 427, 43, Color("172331"))
		centered_text("←     ↓     ↑     →", 530, 52, Color("9f4055"))
		centered_text("Нажимай стрелку, когда нота коснётся метки.", 607, 28, Color("435367"))
	else:
		var knight := selected == 2
		centered_text(
			"Щелкунчик VS Ледяной рыцарь" if knight else "Щелкунчик VS Три маленькие мыши",
			369,
			32,
			Color("172331")
		)
		centered_text(
			(
				"СРЕДНИЙ   /   100 BPM   /   4:22   /   УДЕРЖАНИЯ"
				if knight
				else "ЛЁГКИЙ   /   112 BPM   /   1:22   /   НОТ: %d" % SnowChart.PATTERN.size()
			),
			409,
			25,
			Color("435367")
		)
		attempt_column(162, "ЛУЧШАЯ ПОПЫТКА", knight_best if knight else best_attempt, WINE)
		attempt_column(793, "ПОСЛЕДНЯЯ ПОПЫТКА", knight_last if knight else last_attempt, TEAL)
