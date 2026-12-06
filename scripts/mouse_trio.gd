extends Node2D

const CHART = preload("res://scripts/chart.gd")
const IDLE = preload("res://game_assets/mouse_trio/idle.png")
const LEFT = preload("res://game_assets/mouse_trio/left.png")
const DOWN = preload("res://game_assets/mouse_trio/down.png")
const UP = preload("res://game_assets/mouse_trio/up.png")
const RIGHT = preload("res://game_assets/mouse_trio/right.png")
const RELEASE = preload("res://game_assets/mouse_trio/release.png")
const POSES := [LEFT, DOWN, UP, RIGHT]
const HEIGHTS := [344.0, 317.0, 381.0, 354.0]
const FEET := Vector2(1108, 744)
const HIT := Vector2(338, 469)
const WINDUP := 0.26
const FLIGHT := 0.60
const MELT := 2.65
const FROST = preload("res://scripts/snow_veil.gdshader")

var frame: Texture2D = IDLE
var height := 354.0
var anchor := FEET
var tilt := 0.0
var attack_age := -1.0
var impact_times := PackedFloat64Array()
var frost_amount := 0.0
var veil := ColorRect.new()


func _ready() -> void:
	veil.size = Vector2(1440, 900)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_index = 6
	var frost_material := ShaderMaterial.new()
	frost_material.shader = FROST
	veil.material = frost_material
	add_child(veil)
	rest()


func rest(cheer := false) -> void:
	frame = UP if cheer else IDLE
	height = 381.0 if cheer else 354.0
	anchor = FEET
	tilt = 0.0
	attack_age = -1.0
	_set_frost(0.0)
	queue_redraw()


func perform(clock: float, lane: int, accent: float) -> void:
	var beat := clock / CHART.BEAT
	anchor = FEET - Vector2(0, 4.0 * absf(sin(beat * PI)))
	tilt = 0.0
	frame = IDLE
	height = 354.0
	if lane >= 0 and accent > 0:
		frame = POSES[lane]
		height = HEIGHTS[lane]
		var shifts := [Vector2(-9, 0), Vector2(0, 3), Vector2(0, -14), Vector2(15, 0)]
		anchor += Vector2(shifts[lane]) * accent
	attack_age = -1.0
	for impact: float in impact_times:
		var age := clock - (impact - FLIGHT)
		if age >= -WINDUP and age < FLIGHT + MELT:
			attack_age = age
			break
	if attack_age >= -WINDUP and attack_age < 0:
		var wind := smoothstep(-WINDUP, 0.0, attack_age)
		frame = IDLE if wind < 0.55 else LEFT
		height = 354.0 if frame == IDLE else HEIGHTS[0]
		anchor = FEET + Vector2(sin(wind * PI) * 13.0, 0)
		tilt = sin(wind * PI) * 0.055
	elif attack_age >= 0 and attack_age < 0.26:
		frame = RELEASE
		height = HEIGHTS[0]
		tilt = -sin(PI * attack_age / 0.26) * 0.045
		anchor = FEET
	var since_hit := attack_age - FLIGHT
	var frost := 0.0
	if since_hit >= 0:
		frost = smoothstep(0, 0.07, since_hit) * (1.0 - smoothstep(0.78, MELT, since_hit))
	_set_frost(frost)
	queue_redraw()


func _set_frost(amount: float) -> void:
	frost_amount = amount
	veil.visible = amount > 0
	if veil.visible:
		veil.material.set_shader_parameter("strength", amount)


func _launch_point() -> Vector2:
	var width := HEIGHTS[0] * LEFT.get_width() / LEFT.get_height()
	return FEET + Vector2(-width * 0.445, -HEIGHTS[0] * 0.29)


func _flight_point(t: float) -> Vector2:
	return _launch_point().lerp(HIT, t) - Vector2(0, 432 * t * (1.0 - t))


func _draw() -> void:
	var width := height * frame.get_width() / frame.get_height()
	var left := -width * 0.5
	if frame == RELEASE:
		left = HEIGHTS[0] * LEFT.get_width() / LEFT.get_height() * 0.5 - width
	draw_set_transform(FEET - Vector2(0, 2), 0, Vector2(1, 0.13))
	draw_circle(Vector2.ZERO, 129, Color(0.12, 0.16, 0.30, 0.18), true, -1, true)
	draw_set_transform(anchor, tilt)
	draw_texture_rect(frame, Rect2(left, -height, width, height), false)
	draw_set_transform(Vector2.ZERO)
	if attack_age >= 0 and attack_age < FLIGHT:
		var t := attack_age / FLIGHT
		var p := _flight_point(t)
		for i in range(3, 0, -1):
			var trail := _flight_point(maxf(0, t - i * 0.028))
			draw_circle(trail, 12 - i, Color(0.81, 0.94, 1.0, 0.48 - i * 0.10), true, -1, true)
		draw_circle(p, 18, Color("#29354c"), true, -1, true)
		draw_circle(p, 15.5, Color("#b6ddf3"), true, -1, true)
		draw_circle(p - Vector2(2, 2), 13, Color("#f5fcff"), true, -1, true)
		draw_arc(p + Vector2(4, 1), 7, 0.5, 1.8, 8, Color("#c7e2f0"), 2.0, true)
	elif attack_age >= FLIGHT and attack_age < FLIGHT + 0.55:
		var t := (attack_age - FLIGHT) / 0.55
		for i in range(20):
			var ray := Vector2.from_angle(TAU * i / 20.0)
			var p := HIT + ray * (8 + t * (68.0 + i % 4 * 18)) + Vector2(0, 48 * t * t)
			draw_circle(p, (12 - i % 5) * (1.0 - t), Color(0.91, 0.98, 1, 1.0 - t), true, -1, true)
