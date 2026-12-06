extends Control

const ENTRIES := [
	{
		"title": "СНЕЖНЫЙ МАРШ",
		"subtitle": "01  /  ЛЁГКИЙ",
		"practice": false,
		"cover": preload("res://game_assets/mouse_trio/left.png")
	},
	{
		"title": "РЕПЕТИЦИЯ",
		"subtitle": "ОБУЧЕНИЕ",
		"practice": true,
		"cover": preload("res://game_assets/processed/player.png")
	},
	{
		"title": "ЛЕДЯНОЙ ДОЗОР",
		"subtitle": "02  /  СРЕДНИЙ",
		"practice": false,
		"cover": preload("res://game_assets/mouse_knight_slim_v3.png")
	}
]
const STEP := TAU / 8.0
const CENTER := Vector2(672, -590)
const RADIUS := 890.0
var turn := 0.0
var settled := true
var covers: Array[Sprite2D] = []
var font := SystemFont.new()
var small_font := SystemFont.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	font.font_weight = 900
	small_font.font_names = PackedStringArray(["Segoe UI", "Arial"])
	for i in range(7):
		var cover := Sprite2D.new()
		add_child(cover)
		covers.append(cover)


func central_hit(point: Vector2) -> bool:
	if not settled or not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	var offset := point - CENTER
	return offset.length() <= RADIUS and absf(wrapf(offset.angle() - PI / 2, -PI, PI)) < STEP / 2


func _process(_delta: float) -> void:
	var pivot := roundi(turn)
	for i in range(covers.size()):
		var slot := pivot + i - 3
		var art: Texture2D = ENTRIES[posmod(slot, ENTRIES.size())].cover
		covers[i].texture = art
		covers[i].scale = Vector2.ONE * 164.0 / art.get_height()
		var angle := PI / 2 + (turn - slot) * STEP
		covers[i].position = CENTER + Vector2.from_angle(angle) * 725
		covers[i].rotation = angle - PI / 2
		var central := settled and slot == pivot
		covers[i].modulate = Color.WHITE if central else Color(0.58, 0.66, 0.72, 0.65)
	queue_redraw()


func _draw() -> void:
	var pivot := roundi(turn)
	for slot in range(pivot - 3, pivot + 4):
		var angle := PI / 2 + (turn - slot) * STEP
		var active := settled and slot == pivot
		var points := PackedVector2Array([CENTER])
		for j in range(49):
			points.append(CENTER + Vector2.from_angle(angle - STEP / 2 + STEP * j / 48) * RADIUS)
		draw_colored_polygon(points, Color("fff1c5") if active else Color("2c5266"))
		points.append(CENTER)
		draw_polyline(points, Color("142c3c"), 5, true)
		var p := CENTER + Vector2.from_angle(angle) * 845
		draw_set_transform(p, angle - PI / 2)
		var entry: Dictionary = ENTRIES[posmod(slot, ENTRIES.size())]
		var caption: String = entry.title
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		var color := Color("17364b") if active else Color("a6bac3")
		draw_string(font, Vector2(-width / 2, 0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, color)
		var detail: String = entry.subtitle
		var detail_width := small_font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(
			small_font,
			Vector2(-detail_width / 2, 29),
			detail,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			22,
			color
		)
		draw_set_transform(Vector2.ZERO)
	draw_arc(CENTER, RADIUS, 0, TAU, 256, Color("142c3c"), 7, true)
	draw_arc(CENTER, RADIUS - 9, 0, TAU, 256, Color("dab978"), 2, true)
