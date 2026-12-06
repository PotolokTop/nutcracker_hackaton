extends Control

signal retry_requested
signal back_requested

const BUTTON = preload("res://scripts/ui/arcade_button.gd")
const INK := Color("#101632")
const IVORY := Color("#fff6da")
const GOLD := Color("#ffcd50")
const PINK := Color("#ff7398")

var defeat := false
var accent := PINK
var highlight := GOLD
var song := "СНЕЖНЫЙ МАРШ"
var rank: String
var score: String
var accuracy: float
var combo: int
var counts: Dictionary
var record: bool
var display_font := SystemFont.new()
var reveal := 0.0


func _ready() -> void:
	if defeat:
		$Poster.texture = preload("res://game_assets/backgrounds/defeat_poster.png")
		accent = Color("#8ccfee")
		highlight = Color("#c9f6ff")
	display_font.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	display_font.font_weight = 900
	var retry := action(Vector2(754, 763), Vector2(375, 83), "ПОВТОРИТЬ", retry_requested.emit)
	var back := action(Vector2(1146, 763), Vector2(236, 83), "НАЗАД", back_requested.emit)
	retry.focus_neighbor_right = retry.get_path_to(back)
	back.focus_neighbor_left = back.get_path_to(retry)
	retry.grab_focus()
	var tween := create_tween()
	(
		tween
		. tween_method(
			func(value: float):
				reveal = value
				queue_redraw(),
			0.0,
			1.0,
			0.36
		)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


func action(at: Vector2, dimensions: Vector2, caption: String, callback: Callable) -> Button:
	var button := BUTTON.new()
	button.caption = caption
	button.centered = true
	button.position = at
	button.size = dimensions
	button.accent = accent
	button.pressed.connect(callback)
	add_child(button)
	return button


func type_line(value: String, at: Vector2, px: int, color: Color, outlined := false) -> void:
	if outlined:
		draw_string_outline(
			display_font, at + Vector2(2, 4), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, INK
		)
		draw_string_outline(display_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, INK)
	draw_string(display_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	var slide := Vector2((1.0 - reveal) * 65, 0)
	draw_set_transform(Vector2(844, 100) + slide, -0.055)
	type_line(song, Vector2.ZERO, 25, IVORY)
	type_line(
		"ПОРАЖЕНИЕ" if defeat else "ПОБЕДА!",
		Vector2(-49, 115),
		78 if defeat else 102,
		highlight,
		true
	)
	draw_set_transform(slide)
	draw_line(Vector2(813, 257), Vector2(1378, 257), accent, 4, true)
	type_line("РАНГ", Vector2(815, 315), 22, accent)
	type_line(rank, Vector2(800, 427), 99, highlight, true)
	type_line("ОЧКИ", Vector2(1032, 315), 22, accent)
	type_line(score, Vector2(1027, 402), 56, IVORY)
	if record and not defeat:
		type_line("ЛИЧНЫЙ РЕКОРД", Vector2(1034, 437), 18, GOLD)
	type_line("ТОЧНОСТЬ", Vector2(797, 501), 22, accent)
	type_line("%.1f%%" % accuracy, Vector2(793, 565), 49, IVORY)
	type_line("МАКС. КОМБО", Vector2(1094, 501), 22, accent)
	type_line(str(combo), Vector2(1090, 565), 49, IVORY)
	draw_line(Vector2(787, 603), Vector2(1378, 603), Color("#69799e"), 2, true)
	var grades := ["Perfect", "Good", "Bad", "Miss"]
	for i in range(grades.size()):
		var x := 785 + i * 153
		type_line(
			grades[i], Vector2(x, 654), 24, [GOLD, Color("#8ce9e1"), PINK, Color("#bbc9e4")][i]
		)
		type_line(str(counts[grades[i]]), Vector2(x, 708), 35, IVORY)
	draw_set_transform(Vector2.ZERO)
