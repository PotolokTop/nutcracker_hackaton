extends Node2D

const IDLE = preload("res://game_assets/mouse_knight_slim_v3.png")
const ATTACK = preload("res://game_assets/mouse_knight_right.png")
const GUARD = preload("res://game_assets/mouse_knight_guard.png")
const CHART = preload("res://scripts/knight_chart.gd")
const POSES := [
	preload("res://game_assets/mouse_knight_left.png"),
	GUARD,
	preload("res://game_assets/mouse_knight_up.png"),
	preload("res://game_assets/mouse_knight_dodge.png")
]
var direction := -1
var clock := 0.0
var accent := 0.0


func perform(at: float, pulse: float, lane := -1) -> void:
	direction = lane
	clock = at
	accent = pulse
	queue_redraw()


func _draw() -> void:
	var attack_lane := CHART.frozen_lane(clock)
	var guard := CHART.shielded(clock)
	var frame: Texture2D = ATTACK if attack_lane >= 0 else (GUARD if guard else IDLE)
	var height := 360.0 if guard else 450.0
	var shift := Vector2.ZERO
	var tilt := 0.0
	if direction >= 0 and accent > 0.01 and not guard and attack_lane < 0:
		frame = POSES[direction]
		height = [400.0, 336.0, 480.0, 394.0][direction]
		shift = Vector2([-40, 0, 0, 49][direction], [0, 5, -16, 0][direction]) * accent
		tilt = [-0.04, 0.025, -0.035, 0.12][direction] * accent
	var width := frame.get_width() * height / frame.get_height()
	var feet := Vector2(1110, 744 - 5 * absf(sin(PI * clock / CHART.BEAT)) - 4 * accent)
	if attack_lane >= 0:
		var dest := Vector2(210 + 106 * attack_lane, 325)
		var start := feet + Vector2(-182, -235)
		for i in range(22):
			var phase := fposmod(clock * 1.25 + i * 0.137, 1.0)
			var line := PackedVector2Array()
			for j in range(9):
				var t := clampf(phase + j * 0.015, 0, 1)
				var p := start.lerp(dest, t)
				p.y += sin(i * 2.3 + t * 11) * t * 74 + cos(i * 4.1) * 23
				line.append(p)
			draw_polyline(line, Color(0.65, 0.92, 1.0, 0.75 * sin(phase * PI)), 2 + i % 3, true)
	if guard:
		draw_arc(feet + Vector2(-35, -174), 167, 2.03, 4.25, 60, Color(0.63, 0.92, 1, 0.9), 8, true)
	draw_set_transform(
		feet + shift + Vector2(-64 if attack_lane >= 0 else 0, 0),
		tilt,
		Vector2(1 if frame == IDLE else -1, 1)
	)
	draw_texture_rect(frame, Rect2(-width / 2, -height, width, height), false)
	draw_set_transform(Vector2.ZERO)
