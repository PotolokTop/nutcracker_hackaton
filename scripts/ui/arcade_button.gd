extends Button

@export var caption := "ИГРАТЬ"
@export var compact := false
@export var centered := false
@export var show_pointer := true
var active := false
var ink := Color("172331")
var accent := Color("ed6f83")
var lettering := SystemFont.new()
var emphasis := 0.0


func _ready() -> void:
	lettering.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	lettering.font_weight = 900
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	text = ""
	mouse_entered.connect(grab_focus)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	emphasis = move_toward(
		emphasis, 1.0 if not disabled and (active or has_focus()) else 0.0, delta * 8
	)
	modulate.a = 0.45 if disabled else 1.0
	queue_redraw()


func _draw() -> void:
	var font_size := 26 if compact else 61
	var text_width := lettering.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if text_width > size.x - 48:
		font_size = int(font_size * (size.x - 48) / text_width)
	var baseline := (size.y + font_size * 0.70) * 0.5
	if compact:
		var box := StyleBoxFlat.new()
		box.bg_color = ink if emphasis < 0.5 else accent
		box.border_color = Color("172331")
		box.set_border_width_all(3)
		box.set_corner_radius_all(8)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
	else:
		var a := 0.12 + emphasis * 0.70
		var points := PackedVector2Array(
			[
				Vector2(7, size.y * 0.20),
				Vector2(size.x - 8, 0),
				Vector2(size.x - 23, size.y * 0.94),
				Vector2(0, size.y)
			]
		)
		draw_colored_polygon(points, Color(accent, a))
	var width := lettering.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x := (size.x - width) / 2 if compact or centered else 27.0 + emphasis * 10
	var p := Vector2(x, baseline)
	var outline := Color("172331") if emphasis > 0.2 or compact else Color("fff7df")
	var fill := Color("fffaf1") if emphasis > 0.2 or compact else ink
	draw_string_outline(
		lettering,
		p + Vector2(1, 5),
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		12 if not compact else 7,
		ink
	)
	draw_string_outline(
		lettering,
		p,
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		8 if not compact else 5,
		outline
	)
	draw_string(lettering, p, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)
	if show_pointer and not compact and emphasis > 0.1:
		draw_colored_polygon(
			PackedVector2Array([Vector2(-12, 26), Vector2(8, 42), Vector2(-12, 58)]), ink
		)
