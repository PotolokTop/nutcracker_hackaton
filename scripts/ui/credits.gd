extends Control

signal back_requested

const BUTTON = preload("res://scripts/ui/arcade_button.gd")
const ROLL_END := 14.0
const FLIGHT := 1.3
const CENTER := Vector2(720, 450)
const ROWS := [
	["Технический лидер", "Катков Геннадий"],
	["Разработчик боёв", "Филин Леонид"],
	["Разработчик интерфейса", "Сапрыкин Даниил"],
	["Контент и визуал", "Ганзер Даниэль"],
	["Тестировщик игрового процесса", "Наталья Мутовина"],
	["Тестировщик платформ и удобства", "Абилдаева Гульнур"]
]
var elapsed := 0.0
var back := BUTTON.new()
var heading_font: Font
var body_font: Font


func _ready() -> void:
	size = Vector2(1440, 900)
	back.caption = "ВЕРНУТЬСЯ НАЗАД"
	back.centered = true
	back.show_pointer = false
	back.size = Vector2(490, 94)
	back.position = CENTER - back.size / 2
	back.hide()
	back.pressed.connect(func(): back_requested.emit())
	add_child(back)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= ROLL_END + FLIGHT + 0.42 and not back.visible:
		back.show()
		back.grab_focus()
	if back.visible:
		back.modulate.a = smoothstep(0, 0.28, elapsed - ROLL_END - FLIGHT - 0.42)
		if back.modulate.a >= 1:
			set_process(false)
	queue_redraw()


func line(value: String, y: float, font: Font, px: int, tint: Color) -> void:
	draw_string(font, Vector2(0, y), value, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, tint)


func draw_snowball(pos: Vector2, radius: float, spin: float) -> void:
	draw_set_transform(pos, spin, Vector2.ONE * radius / 111.0)
	draw_circle(Vector2.ZERO, 111, Color("#95bfd3"), true, -1, true)
	draw_circle(Vector2(-5, -8), 102, Color("#edfaff"), true, -1, true)
	draw_circle(Vector2(-35, -48), 24, Color.WHITE, true, -1, true)
	draw_circle(Vector2(44, 33), 13, Color("#d4e8f0"), true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if elapsed < ROLL_END:
		# The cast list settles for reading, then rolls away before the snowball.
		var y := (
			900.0 * (1.0 - smoothstep(0.0, 1.8, elapsed)) - 900.0 * smoothstep(8.0, 11.0, elapsed)
		)
		draw_set_transform(Vector2(0, y))
		line("АВТОРЫ", 131, heading_font, 65, Color("#edfbff"))
		for i in range(ROWS.size()):
			var row_y := 218.0 + i * 106
			line(ROWS[i][0], row_y, body_font, 24, Color("#99d2e6"))
			line(ROWS[i][1], row_y + 43, heading_font, 37, Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		if elapsed >= 9.0:
			var music_y := 965.0 - 218.0 * (elapsed - 9.0)
			line("Музыка", music_y, body_font, 23, Color("#99d2e6"))
			line("Frost Waltz · Kevin MacLeod", music_y + 44, body_font, 32, Color.WHITE)
			line("Battle in the winter · Johan Brodd", music_y + 88, body_font, 32, Color.WHITE)
		var roll := smoothstep(0.0, ROLL_END, elapsed)
		draw_snowball(Vector2(52 + roll * 1090, 838), 35, roll * 31)
		return
	var flight := clampf((elapsed - ROLL_END) / FLIGHT, 0, 1)
	if flight < 1:
		var pos := Vector2(1142, 838).lerp(CENTER, flight)
		pos.y -= 310 * sin(PI * flight)
		draw_snowball(pos, lerpf(35, 135, flight * flight), 31 + flight * 5)
		return
	var t := elapsed - ROLL_END - FLIGHT
	var spread := 0.35 + 0.65 * (1 - exp(-9 * t) * cos(10 * t))
	draw_set_transform(CENTER, 0, Vector2.ONE * spread)
	var edge := PackedVector2Array()
	for i in range(216):
		var a := TAU * i / 216
		var r := (
			1.0
			+ 0.028 * sin(5 * a)
			+ 0.021 * cos(8 * a)
			+ 0.05 * pow(0.5 + 0.5 * cos(11 * a + 0.7), 5)
		)
		edge.append(Vector2(cos(a) * 426, sin(a) * 332) * r)
	for i in range(15):
		var a := i * 2.4
		var dir := Vector2.from_angle(a)
		var p := dir * Vector2(448, 358) + dir * (14 + i % 4 * 6) * smoothstep(0, 0.43, t)
		draw_circle(p, 4 + i % 5 * 2, Color("#d2eaf3"), true, -1, true)
	draw_colored_polygon(edge, Color("#abcddb"))
	draw_set_transform(CENTER + Vector2(-2, -9) * spread, 0, Vector2.ONE * spread * 0.98)
	draw_colored_polygon(edge, Color("#effaff"))
	draw_set_transform(CENTER + Vector2(-4, -16) * spread, 0, Vector2.ONE * spread * 0.94)
	draw_colored_polygon(edge, Color("#fbfeff"))
