extends Node2D

const HOLD_ATLAS = preload("res://game_assets/notes/fnf_sustains.png")
const FROST = preload("res://game_assets/notes/frost.svg")
const SNOW_SURFACE = preload("res://game_assets/notes/frost_detail.svg")
const MOUSE = preload("res://game_assets/notes/mouse.svg")
const FACE = preload("res://game_assets/notes/mouse_detail.svg")
const COLORS := [Color("#e196ff"), Color("#54ddff"), Color("#78edaa"), Color("#ff788f")]
const INK := Color("#171828")
const IDLE := Color("#81899f")
const PLAYER_FIRST := 210.0
const RIVAL_FIRST := 912.0
const SPACING := 106.0
const ANGLES := [-PI / 2, PI, 0.0, PI / 2]
const MARK := Rect2(-44, -44, 88, 88)
const TOP_Y := 82.0
const BOTTOM_Y := 736.0
@onready var game = get_parent()


static func lane_x(lane: int, rival := false) -> float:
	return (RIVAL_FIRST if rival else PLAYER_FIRST) + SPACING * lane


func glyph(pos: Vector2, lane: int, rival: bool, tint: Color, detail: Color, zoom := 1.0) -> void:
	draw_set_transform(pos, ANGLES[lane], Vector2.ONE * zoom)
	if rival and not game.knight_level:
		draw_texture_rect(MOUSE, MARK, false, tint)
		draw_texture_rect(FACE, MARK, false, detail)
	else:
		draw_texture_rect(FROST, MARK, false, Color.WHITE.lerp(tint, 0.72))
		draw_texture_rect(SNOW_SURFACE, MARK, false, detail * Color.WHITE.lerp(tint, 0.19))
	draw_set_transform(Vector2.ZERO)


func targets(rival: bool) -> void:
	var flashes: Array = game.rival_flash if rival else game.lane_flash
	for lane in range(4):
		var p := Vector2(lane_x(lane, rival), game._target_y())
		var heat := clampf(float(flashes[lane]) / (0.32 if rival else 0.25), 0, 1)
		var accent: Color = COLORS[lane] if rival or game.lane_good[lane] else Color("#ff636f")
		if heat > 0:
			draw_arc(p, 53 - heat * 9, 0, TAU, 40, Color(accent, heat), 3, true)
		var resting: Color = IDLE if rival else IDLE.lerp(COLORS[lane], 0.52)
		glyph(
			p,
			lane,
			rival,
			resting.lerp(accent, heat),
			Color("#a7acbb").lerp(Color.WHITE, heat),
			1.0 + 0.12 * heat
		)


func moving_note(lane: int, at: float, clock: float, rival := false) -> void:
	var y: float = game.note_y(at, clock)
	if y < TOP_Y or y > BOTTOM_Y:
		return
	glyph(Vector2(lane_x(lane, rival), y), lane, rival, COLORS[lane], Color.WHITE)


func sustain(lane: int, head: float, tail: float, clock: float, rival: bool) -> void:
	var y1: float = game.note_y(head, clock)
	var y2: float = game.note_y(tail, clock)
	if maxf(y1, y2) < TOP_Y or minf(y1, y2) > BOTTOM_Y:
		return
	var x := lane_x(lane, rival)
	var direction := signf(y2 - y1)
	var length := absf(y2 - y1)
	if length < 0.1:
		return
	var cap := minf(34.0, length)
	var join := y2 - direction * cap
	draw_hold_region(x, y1, join, Rect2(lane * 51, 0, 51, 44))
	draw_hold_region(x, join, y2, Rect2(lane * 51, 44, 51, 64))


func draw_hold_region(x: float, start: float, end: float, uv: Rect2) -> void:
	var near_y := clampf(start, TOP_Y, BOTTOM_Y)
	var far_y := clampf(end, TOP_Y, BOTTOM_Y)
	var visible_length := absf(far_y - near_y)
	if visible_length < 0.1:
		return
	var ratio := uv.size.y / absf(end - start)
	uv.position.y += absf(near_y - start) * ratio
	uv.size.y = visible_length * ratio
	draw_set_transform(Vector2(x, near_y), 0, Vector2(1, signf(end - start)))
	draw_texture_rect_region(HOLD_ATLAS, Rect2(-14, 0, 28, visible_length), uv)
	draw_set_transform(Vector2.ZERO)


func block_text(value: String, center: Vector2, size_px: int, tint: Color, tilt := 0.0) -> void:
	var font: Font = game.arcade_font
	var pos := Vector2(
		-font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x / 2, 0
	)
	draw_set_transform(center, tilt)
	draw_string_outline(
		font, pos + Vector2(1, 4), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 10, INK
	)
	draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 7, INK)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tint)
	draw_set_transform(Vector2.ZERO)


func health_bar() -> void:
	var meter := Rect2(423, 803, 594, 18)
	var fraction: float = game.session.advantage
	draw_rect(meter.grow(5), INK)
	draw_rect(meter, Color("#fa829a"))
	draw_rect(
		Rect2(meter.position, Vector2(meter.size.x * fraction, meter.size.y)), Color("#78e8ff")
	)
	draw_line(
		meter.position + Vector2(0, 3),
		Vector2(meter.end.x, meter.position.y + 3),
		Color(1, 1, 1, 0.5),
		3
	)
	var x := meter.position.x + meter.size.x * fraction
	draw_line(Vector2(x, 798), Vector2(x, 827), INK, 4)
	glyph(Vector2(401, 813), 3, false, Color("#87e8ff"), Color.WHITE, 0.53)
	glyph(Vector2(1039, 813), 0, true, Color("#ff9aaa"), Color.WHITE, 0.53)


func _draw() -> void:
	if game.state == "ending" and not game.won:
		return
	if not game.state in ["tutorial", "battle", "paused", "ending"]:
		return
	var training: bool = game.state == "tutorial"
	if not training and game.knight_level:
		var frozen: int = game.KNIGHT_CHART.frozen_lane(game.song_time)
		if frozen >= 0:
			var x := lane_x(frozen)
			draw_rect(Rect2(x - 47, TOP_Y, 94, BOTTOM_Y - TOP_Y), Color(0.54, 0.86, 1, 0.42))
			for y in range(105, 730, 66):
				draw_polyline(
					PackedVector2Array(
						[
							Vector2(x - 45, y),
							Vector2(x - 12, y + 13),
							Vector2(x - 20, y + 23),
							Vector2(x + 18, y + 34)
						]
					),
					Color(0.88, 0.99, 1, 0.75),
					2,
					true
				)
	targets(false)
	if training:
		if game.tutorial_step < 4:
			moving_note(game.tutorial_step, 1.7, game.tutorial_clock)
	else:
		targets(true)
		for note in game.session.notes:
			if note.done:
				continue
			var head: float = game.session.position_time(note, game.song_time)
			if note.get("hold", 0.0) > 0:
				if note.has("held_grade"):
					head = game.song_time
				sustain(
					note.lane,
					head,
					game.session.position_time(note, game.song_time, true),
					game.song_time,
					false
				)
			moving_note(note.lane, head, game.song_time)
		for i in range(maxi(0, game.rival_index - 5), game.rival_notes.size()):
			var note: Dictionary = game.rival_notes[i]
			var end := float(note.time) + float(note.get("hold", 0))
			if i < game.rival_index and end <= game.song_time:
				continue
			var head := maxf(note.time, game.song_time)
			if note.get("hold", 0) > 0:
				sustain(note.lane, head, end, game.song_time, true)
			moving_note(note.lane, head, game.song_time, true)
		health_bar()
	for spark in game.particles:
		var p: Vector2 = spark.pos
		var extent := Vector2(3, 0) * clampf(spark.life * 3, 0, 1)
		draw_line(p - extent, p + extent, spark.color, 2, true)
		extent = extent.orthogonal() * 1.5
		draw_line(p - extent, p + extent, spark.color, 2, true)
	if game.judgement_timer > 0:
		var pop := clampf((0.65 - game.judgement_timer) / 0.12, 0, 1)
		block_text(
			game.judgement_text.to_upper(),
			Vector2(720, 404 - pop * 8),
			roundi(49 - pop * 6),
			game.judgement_color,
			-0.055
		)
		if game.session.combo >= 3 and game.state != "ending":
			block_text("×%02d" % game.session.combo, Vector2(735, 439), 29, Color.WHITE, 0.045)
	elif game.state == "battle" and game.song_time < game.beat_length * 3:
		var cue: String = ["ГОТОВ?", "В РИТМ!", "ИГРАЙ!"][int(game.song_time / game.beat_length)]
		block_text(cue, Vector2(720, 395), 56, Color("#ffdf78"), -0.055)
