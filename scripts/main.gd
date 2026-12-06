extends Node2D

const CHART = preload("res://scripts/chart.gd")
const SAVE = preload("res://scripts/save_data.gd")
const SESSION = preload("res://scripts/rhythm_session.gd")
const STAGE = preload("res://scripts/winter_stage.gd")
const TRIO = preload("res://scripts/mouse_trio.gd")
const PLAYER = preload("res://game_assets/processed/player.png")
const POSES = [
	preload("res://game_assets/processed/pose_left.png"),
	preload("res://game_assets/processed/pose_down.png"),
	preload("res://game_assets/processed/pose_up.png"),
	preload("res://game_assets/processed/pose_right.png")
]
const MUSIC = preload("res://audio/trio_full.mp3")
const KNIGHT_MUSIC = preload("res://audio/knight_full.mp3")
const MENU_MUSIC = preload("res://audio/frost_waltz.mp3")
const KNIGHT_CHART = preload("res://scripts/knight_chart.gd")
const STONE = preload("res://scripts/stone.gdshader")
const MAIN_MENU = preload("res://scenes/main_menu.tscn")
const SONG_SELECT = preload("res://scenes/song_select.tscn")
const VICTORY = preload("res://scenes/victory.tscn")
const OPTIONS = preload("res://scripts/ui/arcade_options.gd")
const GOLD := Color("edc27b")
const WHITE := Color("eef5ee")
const MUTED := Color("9db9c6")
const FIELD = preload("res://scripts/ui/duel_field.gd")
const BATTLE_HERO := Rect2(121, 236, 432, 506)
const FREEZE_DURATION := 2.35
const TARGET_Y := 146.0
const NOTE_SPEED := 218.0

const CREDITS = preload("res://scripts/ui/credits.gd")
const KNIGHT = preload("res://scripts/knight.gd")

var knight := KNIGHT.new()
var knight_level := false
var beat_length := CHART.BEAT
var duration := CHART.DURATION
var data = SAVE.new()
var session = SESSION.new()
var stage: Node2D
var hero: Sprite2D
var trio := TRIO.new()
var music: AudioStreamPlayer
var menu_music: AudioStreamPlayer
var fx: AudioStreamPlayer
var fx_good: AudioStreamWAV
var fx_miss: AudioStreamWAV
var ui: Control
var overlay: Control
var ui_theme: Theme
var field: Node2D
var arcade_font: SystemFont
var body_font: SystemFont
var state := "menu"
var time := 0.0
var song_time := 0.0
var pose_timer := 0.0
var lane_flash := [0.0, 0.0, 0.0, 0.0]
var lane_good := [true, true, true, true]
var judgement_text := ""
var judgement_color := GOLD
var judgement_timer := 0.0
var particles: Array[Dictionary] = []
var tutorial_step := 0
var tutorial_clock := 0.0
var accuracy_label: Label
var combo_label: Label
var score_label: Label
var progress_label: Label
var section_label: Label
var won := false
var result_delay := 0.0
var new_record := false
var rival_notes: Array[Dictionary] = CHART.rival_notes()
var rival_index := 0
var rival_flash := [0.0, 0.0, 0.0, 0.0]
var rival_lane := -1
var stone_material: ShaderMaterial
var current_screen: Control
var menu_selection := 0
var touch_controls: Node2D


func song_title() -> String:
	return KNIGHT_CHART.TITLE if knight_level else "СНЕЖНЫЙ МАРШ"


func _ready() -> void:
	_setup_input()
	data.load_data()
	_setup_theme()
	stage = STAGE.new()
	stage.z_index = -10
	add_child(stage)
	hero = Sprite2D.new()
	hero.texture = PLAYER
	add_child(hero)
	trio.z_index = 1
	add_child(trio)
	knight.hide()
	knight.z_index = 1
	add_child(knight)
	field = FIELD.new()
	field.z_index = 5
	add_child(field)
	music = AudioStreamPlayer.new()
	music.stream = MUSIC
	add_child(music)
	music.finished.connect(_song_finished)
	menu_music = AudioStreamPlayer.new()
	var loop: AudioStreamMP3 = MENU_MUSIC.duplicate()
	loop.loop = true
	menu_music.stream = loop
	add_child(menu_music)
	fx = AudioStreamPlayer.new()
	fx.max_polyphony = 6
	add_child(fx)
	fx_good = _tone(false)
	fx_miss = _tone(true)
	_apply_volume()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = ui_theme
	canvas.add_child(ui)
	show_menu()


func _setup_input() -> void:
	var keys := [KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_ESCAPE, KEY_ENTER]
	var actions := ["note_left", "note_down", "note_up", "note_right", "pause", "confirm"]
	for i in range(keys.size()):
		if not InputMap.has_action(actions[i]):
			InputMap.add_action(actions[i])
		var event := InputEventKey.new()
		event.physical_keycode = keys[i]
		InputMap.action_add_event(actions[i], event)
	for i in range(4):
		var alternate := InputEventKey.new()
		alternate.physical_keycode = [KEY_A, KEY_S, KEY_W, KEY_D][i]
		InputMap.action_add_event(actions[i], alternate)


func _setup_theme() -> void:
	arcade_font = SystemFont.new()
	arcade_font.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	arcade_font.font_weight = 900
	body_font = SystemFont.new()
	body_font.font_names = PackedStringArray(["Segoe UI", "Arial"])
	ui_theme = Theme.new()
	ui_theme.default_font = body_font
	ui_theme.default_font_size = 22
	ui_theme.set_color("font_color", "Label", WHITE)
	for kind in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("193b50") if kind == "normal" else Color("2b5264")
		if kind == "pressed":
			s.bg_color = Color("366375")
		if kind == "disabled":
			s.bg_color = Color("263d48")
		s.border_color = GOLD if kind in ["hover", "focus"] else Color("5a7e8b")
		s.set_border_width_all(2 if kind == "focus" else 1)
		s.set_corner_radius_all(12)
		s.content_margin_left = 20
		s.content_margin_right = 20
		s.content_margin_top = 12
		s.content_margin_bottom = 12
		ui_theme.set_stylebox(kind, "Button", s)
	ui_theme.set_color("font_color", "Button", WHITE)
	ui_theme.set_color("font_hover_color", "Button", GOLD)
	ui_theme.set_color("font_focus_color", "Button", GOLD)
	ui_theme.set_color("font_disabled_color", "Button", MUTED)
	ui_theme.set_font_size("font_size", "Button", 23)


func _tone(bad: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var length := 2205 if bad else 3307
	bytes.resize(length * 2)
	for i in range(length):
		var t := i / 22050.0
		var f := 150.0 if bad else 570.0
		var value := sin(TAU * f * t) * exp(-t * 34) * 0.22
		if not bad:
			value = (
				(value * 0.78 + sin(TAU * 855 * t) * exp(-t * 45) * 0.025)
				* smoothstep(0, 0.006, t)
				* smoothstep(0, 0.016, (length - 1 - i) / 22050.0)
			)
		bytes.encode_s16(i * 2, int(value * 32767))
	wav.data = bytes
	return wav


func _apply_volume() -> void:
	music.volume_db = linear_to_db(maxf(data.music, 0.00001))
	menu_music.volume_db = linear_to_db(maxf(data.music * 0.28, 0.00001))
	fx.volume_db = linear_to_db(maxf(data.effects, 0.00001))


func _play_menu_tap() -> void:
	fx.stream = preload("res://audio/menu_tap.wav")
	fx.play()


func _play_fx(bad := false) -> void:
	fx.stream = fx_miss if bad else fx_good
	fx.play()


func _clear_ui() -> void:
	current_screen = null
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	overlay = null
	judgement_text = ""
	judgement_timer = 0


func _hero_fit(rect: Rect2, texture: Texture2D = PLAYER) -> void:
	hero.texture = texture
	var factor := minf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
	hero.scale = Vector2.ONE * factor
	hero.position = Vector2(rect.get_center().x, rect.end.y - texture.get_height() * factor / 2)


func _place_characters() -> void:
	_front_end(false)
	trio.rest()
	stage.background = STAGE.SQUARE
	stage.set_beat(0.0)
	stage.queue_redraw()
	hero.material = null
	hero.modulate = Color.WHITE
	hero.rotation = 0
	_hero_fit(BATTLE_HERO)


func show_menu() -> void:
	state = "menu"
	music.stop()
	music.stream_paused = false
	particles.clear()
	_clear_ui()
	_front_end(true)
	var screen = MAIN_MENU.instantiate()
	screen.selected = menu_selection
	screen.play_requested.connect(_open_menu_item.bind(0, show_song_select))
	screen.settings_requested.connect(_open_menu_item.bind(1, show_settings))
	screen.credits_requested.connect(_open_menu_item.bind(2, show_credits))
	screen.quit_requested.connect(get_tree().quit)
	screen.navigated.connect(_play_menu_tap)
	ui.add_child(screen)
	current_screen = screen
	_screen_entrance(screen)


func _open_menu_item(index: int, open_screen: Callable) -> void:
	menu_selection = index
	_play_menu_tap()
	open_screen.call()


func _front_end(enabled: bool) -> void:
	knight.hide()
	stage.visible = not enabled
	hero.visible = not enabled
	trio.visible = not enabled
	if enabled and not menu_music.playing:
		menu_music.play()


func _screen_entrance(screen: Control) -> void:
	screen.modulate.a = 0
	screen.position.y = 14
	var tween := screen.create_tween().set_parallel(true)
	tween.tween_property(screen, "modulate:a", 1.0, 0.18)
	tween.tween_property(screen, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)


func show_song_select() -> void:
	state = "song_select"
	menu_selection = 0
	music.stop()
	music.stream_paused = false
	particles.clear()
	_clear_ui()
	_front_end(true)
	var screen = SONG_SELECT.instantiate()
	screen.record_accuracy = data.best_accuracy
	screen.record_combo = data.best_combo
	screen.record_score = data.best_score
	screen.record_rank = data.best_rank
	screen.best_attempt = data.best_attempt.duplicate(true)
	screen.last_attempt = data.last_attempt.duplicate(true)
	screen.knight_best = data.knight_best
	screen.knight_last = data.knight_last
	if knight_level:
		screen.selected = 2
		screen.wheel_target = 2 * screen.WHEEL.STEP
	screen.start_requested.connect(_start_selected_song)
	screen.back_requested.connect(_play_menu_tap)
	screen.back_requested.connect(show_menu)
	screen.navigated.connect(_play_menu_tap)
	ui.add_child(screen)
	current_screen = screen
	_screen_entrance(screen)


func _start_selected_song(slot: int) -> void:
	_play_menu_tap()
	knight_level = slot == 2
	if slot == 1:
		start_tutorial()
	else:
		start_battle()


func show_settings() -> void:
	_show_options("settings")


func show_gameplay_settings() -> void:
	_show_options("gameplay_settings")


func _show_options(page: String) -> void:
	state = page
	_clear_ui()
	_front_end(true)
	current_screen = _options_screen(page)


func _options_screen(page: String) -> Control:
	var screen := OPTIONS.new()
	screen.page = page
	screen.game = self
	ui.add_child(screen)
	return screen


func show_credits() -> void:
	state = "credits"
	_clear_ui()
	_front_end(true)
	var screen := CREDITS.new()
	screen.heading_font = arcade_font
	screen.body_font = body_font
	screen.back_requested.connect(_play_menu_tap)
	screen.back_requested.connect(show_menu)
	ui.add_child(screen)
	current_screen = screen


func start_tutorial() -> void:
	menu_music.stop()
	state = "tutorial"
	tutorial_step = 0
	tutorial_clock = -0.6
	song_time = 0
	session = SESSION.new()
	_clear_ui()
	_place_characters()
	trio.hide()
	lane_flash.fill(0.0)
	pose_timer = 0
	particles.clear()
	_duel_label(Vector2(151, 22), "ЩЕЛКУНЧИК", 24, Color("#b6efff"), 436)
	_duel_label(Vector2(540, 22), "РЕПЕТИЦИЯ", 23, WHITE, 360)
	_add_touch_controls()


func _add_touch_controls() -> void:
	if not OS.has_feature("android"):
		return
	touch_controls = Node2D.new()
	ui.add_child(touch_controls)
	var actions := ["note_left", "note_down", "note_up", "note_right"]
	for lane in range(4):
		var x: int = [125, 350, 1090, 1315][lane]
		_touch_button(Vector2(x, 790), Vector2(204, 112), actions[lane],
				["←", "↓", "↑", "→"][lane], FIELD.COLORS[lane])
	if state == "battle":
		_touch_button(Vector2(1374, 65), Vector2(110, 100), "pause", "Ⅱ", WHITE)


func _touch_button(center: Vector2, dimensions: Vector2, action: String, caption: String, tint: Color) -> void:
	var pad := TouchScreenButton.new()
	var area := RectangleShape2D.new()
	area.size = dimensions
	pad.shape = area
	pad.position = center
	pad.action = action
	touch_controls.add_child(pad)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = -dimensions / 2
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = caption
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.17, 0.78)
	style.border_color = tint
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	label.add_theme_stylebox_override("normal", style)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", 48)
	pad.add_child(label)


func _duel_label(
	pos: Vector2, caption: String, font_size: int, color: Color, width: float
) -> Label:
	var label := Label.new()
	label.position = pos
	label.size.x = width
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	ui.add_child(label)
	label.add_theme_font_override("font", arcade_font)
	label.add_theme_constant_override("outline_size", 7)
	label.add_theme_color_override("font_outline_color", Color("#171828"))
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.add_theme_color_override("font_shadow_color", Color("#171828"))
	return label


func start_battle() -> void:
	menu_music.stop()
	state = "battle"
	beat_length = KNIGHT_CHART.BEAT if knight_level else CHART.BEAT
	music.stream = KNIGHT_MUSIC if knight_level else MUSIC
	duration = music.stream.get_length()
	rival_notes = KNIGHT_CHART.create(true) if knight_level else CHART.rival_notes()
	session = SESSION.new(knight_level)
	var approach_edge: float = FIELD.TOP_Y if data.downscroll else FIELD.BOTTOM_Y
	var exit_edge: float = FIELD.BOTTOM_Y if data.downscroll else FIELD.TOP_Y
	var speed: float = NOTE_SPEED * data.scroll_speed
	if not knight_level:
		trio.impact_times = session.plan_snow(
			absf(approach_edge - _target_y()) / speed, absf(exit_edge - _target_y()) / speed
		)
	session.judged.connect(_on_judged)
	song_time = 0
	time = 0
	pose_timer = 0
	particles.clear()
	lane_flash = [0.0, 0.0, 0.0, 0.0]
	rival_flash = [0.0, 0.0, 0.0, 0.0]
	rival_index = 0
	rival_lane = -1
	_clear_ui()
	_place_characters()
	stage.background = STAGE.CHARYN if knight_level else STAGE.BAITEREK
	trio.visible = not knight_level
	knight.visible = knight_level
	knight.perform(0, 0)
	_duel_label(Vector2(151, 22), "ЩЕЛКУНЧИК", 25, Color("#b6efff"), 436)
	_duel_label(
		Vector2(853, 22),
		"ЛЕДЯНОЙ РЫЦАРЬ" if knight_level else "МЫШИНОЕ ТРИО",
		25,
		Color("#ffd0dd"),
		436
	)
	_duel_label(Vector2(545, 21), song_title(), 24, WHITE, 350)
	progress_label = _duel_label(
		Vector2(575, 59), "0:00 / " + _clock_text(roundf(duration)), 18, WHITE, 290
	)
	section_label = _duel_label(
		Vector2(532, 747), "ХОД РЫЦАРЯ" if knight_level else "ХОД МЫШЕЙ", 26, Color("#ffcfdf"), 376
	)
	score_label = _duel_label(Vector2(240, 838), "ОЧКИ  0", 21, WHITE, 336)
	accuracy_label = _duel_label(Vector2(548, 838), "ТОЧНОСТЬ  100.0%", 21, WHITE, 344)
	combo_label = _duel_label(Vector2(880, 838), "КОМБО  0", 21, WHITE, 300)
	_add_touch_controls()
	music.stream_paused = false
	music.play()


func _song_clock() -> float:
	# Audio playback is the only game clock. Correct for the audio mix/output
	# delay; monotonic clamp handles the initial mixer quantum and pause resume.
	var audio_time: float = (
		music.get_playback_position()
		+ AudioServer.get_time_since_last_mix()
		- AudioServer.get_output_latency()
		- data.offset_ms / 1000.0
	)
	return clampf(maxf(song_time, audio_time), 0, duration)


func _target_y() -> float:
	return 680.0 if data.downscroll else TARGET_Y


func note_y(note_time: float, clock: float) -> float:
	return (
		_target_y()
		+ (note_time - clock) * NOTE_SPEED * data.scroll_speed * (-1.0 if data.downscroll else 1.0)
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == "menu":
			get_tree().quit()
		else:
			_go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and state == "battle":
		pause_battle()


func _go_back() -> void:
	if state == "battle":
		pause_battle()
	elif state == "paused":
		resume_battle()
	elif state in ["tutorial", "tutorial_done", "result"]:
		show_song_select()
	elif state == "gameplay_settings":
		show_settings()
	elif state in ["settings", "credits", "song_select"]:
		show_menu()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if (
		state in ["settings", "gameplay_settings", "paused"]
		and (event.is_action_pressed("note_up") or event.is_action_pressed("note_down"))
	):
		var options = overlay if state == "paused" else current_screen
		options.move_focus(-1 if event.is_action_pressed("note_up") else 1)
		get_viewport().set_input_as_handled()
		return
	if state == "menu" and is_instance_valid(current_screen):
		if event.is_action_pressed("note_up") or event.is_action_pressed("note_down"):
			current_screen.move_selection(-1 if event.is_action_pressed("note_up") else 1)
			menu_selection = current_screen.selected
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("confirm"):
			current_screen.activate(current_screen.selected)
			get_viewport().set_input_as_handled()
			return
	if state == "song_select" and is_instance_valid(current_screen):
		if current_screen.handle_input(event):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause"):
		_go_back()
		get_viewport().set_input_as_handled()
		return
	var actions := ["note_left", "note_down", "note_up", "note_right"]
	for lane in range(4):
		if (
			state == "battle"
			and knight_level
			and event.is_action_released(actions[lane])
			and not Input.is_action_pressed(actions[lane])
		):
			session.release(lane, _song_clock())
		if event.is_action_pressed(actions[lane]):
			if state == "battle":
				song_time = _song_clock()
				session.tick(song_time)
				if not session.failed:
					var grade: String = session.press(lane, song_time)
					if knight_level and grade in ["Perfect", "Good", "Bad"]:
						_set_pose(lane)
						lane_flash[lane] = 0.25
				if session.failed:
					finish_battle(false)
			elif state == "tutorial" and tutorial_step < 4:
				lane_flash[lane] = 0.22
				lane_good[lane] = lane == tutorial_step
				if lane == tutorial_step and absf(tutorial_clock - 1.7) <= 0.32:
					_play_fx()
					_set_pose(lane)
					tutorial_step += 1
					tutorial_clock = -0.3
					if tutorial_step == 4:
						state = "tutorial_done"
						result_delay = 1.4
						_clear_ui()
				else:
					_play_fx(true)
			if state in ["battle", "tutorial", "paused"]:
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if state != "paused":
		time += delta
		for i in range(4):
			lane_flash[i] = maxf(0, lane_flash[i] - delta)
		for i in range(4):
			rival_flash[i] = maxf(0, rival_flash[i] - delta)
		judgement_timer = maxf(0, judgement_timer - delta)
		pose_timer = maxf(0, pose_timer - delta)
		if pose_timer <= 0 and state in ["tutorial", "tutorial_done", "battle"]:
			_hero_fit(BATTLE_HERO)
		for p in particles:
			p.life -= delta
			p.pos += p.vel * delta
			p.vel.y += 130 * delta
		particles = particles.filter(func(p: Dictionary): return p.life > 0)
	if state == "tutorial_done":
		result_delay -= delta
		if result_delay <= 0:
			show_song_select()
	elif state == "tutorial":
		tutorial_clock += delta
		if tutorial_clock > 2.4:
			tutorial_clock = -0.4
	if state == "battle":
		song_time = _song_clock()
		session.tick(song_time)
		if session.failed:
			finish_battle(false)
		else:
			accuracy_label.text = "ТОЧНОСТЬ  %.1f%%" % session.accuracy()
			combo_label.text = "КОМБО  %d" % session.combo
			score_label.text = "ОЧКИ  " + _format_score(session.score)
			progress_label.text = _clock_text(song_time) + " / " + _clock_text(roundf(duration))
			var player_turn: bool = (
				fposmod(
					(
						(song_time - (KNIGHT_CHART.OFFSET if knight_level else CHART.OFFSET))
						/ beat_length
					),
					8.0
				)
				>= 4.0
			)
			var turn_title := (
				"ТВОЙ ХОД!" if player_turn else ("ХОД РЫЦАРЯ" if knight_level else "ХОД МЫШЕЙ")
			)
			if knight_level and KNIGHT_CHART.shielded(song_time):
				turn_title = "ЩИТ"
			elif knight_level and KNIGHT_CHART.frozen_lane(song_time) >= 0:
				turn_title = "ЛЕДЯНОЙ ВЕТЕР"
			if section_label.text != turn_title:
				section_label.text = turn_title
				section_label.add_theme_color_override(
					"font_color", Color("#b6efff") if player_turn else Color("#ffcfdf")
				)
			var beat := song_time / beat_length
			stage.set_beat(pow(1.0 - fposmod(beat, 2.0) / 2.0, 4))
			while (
				rival_index < rival_notes.size()
				and song_time >= float(rival_notes[rival_index].time)
			):
				rival_lane = int(rival_notes[rival_index].lane)
				rival_flash[rival_lane] = maxf(
					0.0, 0.32 - (song_time - float(rival_notes[rival_index].time))
				)
				rival_index += 1
			if pose_timer <= 0:
				var pulse := absf(sin(song_time / beat_length * PI))
				hero.position.y += 5.0 * pulse
				hero.rotation = sin(song_time / beat_length * PI) * 0.012
			var accent: float = rival_flash[rival_lane] / 0.32 if rival_lane >= 0 else 0.0
			if knight_level:
				if rival_index > 0:
					var last: Dictionary = rival_notes[rival_index - 1]
					var elapsed := song_time - float(last.time)
					var release := maxf(0.0, elapsed - float(last.hold))
					accent = 1.0 - smoothstep(0.0, 0.27, release)
				knight.perform(song_time, accent, rival_lane)
			else:
				trio.perform(song_time, rival_lane, accent)
	if state == "ending":
		result_delay -= delta
		if not won:
			_freeze_hero(FREEZE_DURATION - result_delay)
		if result_delay <= 0:
			show_result()
	field.queue_redraw()
	queue_redraw()


func _on_judged(lane: int, grade_name: String) -> void:
	var good := grade_name in ["Perfect", "Good"]
	lane_flash[lane] = 0.25
	lane_good[lane] = good
	judgement_text = grade_name
	judgement_color = (
		GOLD if grade_name == "Perfect" else (Color("8ee0cc") if good else Color("f29f9e"))
	)
	judgement_timer = 0.65
	_play_fx(not good)
	_set_pose(lane)
	if good:
		for i in range(12):
			var direction := Vector2.from_angle(TAU * i / 12.0)
			particles.append(
				{
					"pos": Vector2(FIELD.lane_x(lane), _target_y()),
					"vel": direction * (65 + i * 5),
					"life": 0.48,
					"color": FIELD.COLORS[lane]
				}
			)


func _set_pose(lane: int) -> void:
	hero.rotation = [-0.04, 0.0, 0.0, 0.04][lane]
	_hero_fit(BATTLE_HERO.grow_individual(24, 0, 24, 0), POSES[lane])
	pose_timer = 0.21


func pause_battle() -> void:
	if state != "battle":
		return
	song_time = _song_clock()
	state = "paused"
	if is_instance_valid(touch_controls):
		touch_controls.hide()
	music.stream_paused = true
	overlay = _options_screen("paused")


func resume_battle() -> void:
	if state != "paused":
		return
	if is_instance_valid(overlay):
		ui.remove_child(overlay)
		overlay.queue_free()
	overlay = null
	state = "battle"
	if is_instance_valid(touch_controls):
		touch_controls.show()
	if knight_level:
		for lane in range(4):
			if not Input.is_action_pressed(
				["note_left", "note_down", "note_up", "note_right"][lane]
			):
				session.release(lane, song_time)
	music.stream_paused = false


func _song_finished() -> void:
	if state == "battle":
		song_time = duration
		session.tick(song_time)
		finish_battle(not session.failed)


func finish_battle(victory: bool) -> void:
	if state != "battle":
		return
	state = "ending"
	if is_instance_valid(touch_controls):
		touch_controls.hide()
	won = victory
	result_delay = 1.1 if victory else FREEZE_DURATION
	music.stop()
	music.stream_paused = false
	_hero_fit(BATTLE_HERO)
	if not victory:
		_clear_ui()
		stone_material = ShaderMaterial.new()
		stone_material.shader = STONE
		hero.material = stone_material
		_freeze_hero(0.0)
	trio.rest(not victory)
	new_record = data.record_attempt(
		session.accuracy(true), session.max_combo, session.score, victory, knight_level
	)
	judgement_text = "Победа!" if victory else "Зимнее заклятие…"
	judgement_color = GOLD if victory else Color("d6e5ed")
	judgement_timer = 3


func show_result() -> void:
	state = "result"
	_clear_ui()
	var accuracy: float = session.accuracy(true)
	var rank: String = CHART.rank(accuracy)
	stage.hide()
	hero.hide()
	trio.hide()
	var slide = VICTORY.instantiate()
	knight.hide()
	slide.defeat = not won
	slide.song = song_title()
	slide.rank = rank
	slide.score = _format_score(session.score)
	slide.accuracy = accuracy
	slide.combo = session.max_combo
	slide.counts = session.final_counts()
	slide.record = new_record
	slide.retry_requested.connect(_play_menu_tap)
	slide.back_requested.connect(_play_menu_tap)
	slide.retry_requested.connect(start_battle)
	slide.back_requested.connect(show_song_select)
	ui.add_child(slide)
	current_screen = slide


func _clock_text(seconds: float) -> String:
	var total := floori(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


func _format_score(value: int) -> String:
	var text := str(value)
	var result := ""
	for i in range(text.length()):
		if i > 0 and (text.length() - i) % 3 == 0:
			result += " "
		result += text[i]
	return result


func _freeze_hero(elapsed: float) -> void:
	var frost := smoothstep(0.24, 1.63, elapsed)
	stone_material.set_shader_parameter("amount", frost)
	var recoil := sin(elapsed * 16.0) * exp(-elapsed * 4.2)
	var height := BATTLE_HERO.size.y * lerpf(1.0, 0.56, smoothstep(0.54, 1.77, elapsed))
	var foot := Vector2(BATTLE_HERO.get_center().x, BATTLE_HERO.end.y)
	var hop := 28.0 * sin(PI * clampf(elapsed / 0.43, 0, 1))
	hero.rotation = -0.17 * recoil * (1.0 - frost)
	hero.scale = Vector2.ONE * height / PLAYER.get_height()
	hero.position = foot + Vector2(0, -height / 2).rotated(hero.rotation) - Vector2(0, hop)


func _draw() -> void:
	if state != "ending" or won:
		return
	var elapsed := FREEZE_DURATION - result_delay
	var height := hero.texture.get_height() * hero.scale.y
	for i in range(24):
		var t := (elapsed - 0.10 - i * 0.036) / 1.15
		if t <= 0 or t >= 1:
			continue
		var angle := t * 5.6 + i * 2.4
		var p := Vector2(
			hero.position.x + cos(angle) * (height * 0.29 + 24 * t),
			BATTLE_HERO.end.y - height * t + sin(angle) * 15
		)
		var radius := (4.0 + i % 4) * sin(PI * t)
		for j in range(3):
			var ray := Vector2.from_angle(angle * 0.25 + j * PI / 3) * radius
			draw_line(p - ray, p + ray, Color(0.78, 0.96, 1.0, sin(PI * t)), 2, true)
