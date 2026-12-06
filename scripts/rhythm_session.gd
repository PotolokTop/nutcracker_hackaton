class_name RhythmSession
extends RefCounted

signal judged(lane: int, grade_name: String)
const FROZEN_SPEED := 0.35
# End each frozen group just before the following player note enters the field.
const GROUP_END_BEATS := SnowChart.SNOW_BEATS
var notes: Array[Dictionary] = SnowChart.create()
const KNIGHT = preload("res://scripts/knight_chart.gd")
var knight := false
var advantage := 0.55
var combo := 0
var max_combo := 0
var score := 0
var weight := 0.0
var resolved := 0
var stray := 0
var counts := {"Perfect": 0, "Good": 0, "Bad": 0, "Miss": 0}
var failed := false


func _init(is_knight := false) -> void:
	knight = is_knight
	if knight:
		notes = KNIGHT.create()


func position_time(note: Dictionary, clock: float, tail := false) -> float:
	if not knight:
		return scroll_time(note, clock)
	var target := float(note.time) + (float(note.hold) if tail else 0.0)
	return clock + KNIGHT.lane_clock(note.lane, target) - KNIGHT.lane_clock(note.lane, clock)


# Scroll preferences are fixed for this battle. Plan against the same field edges
# as the renderer so input, seeking and low frame rates all see the same impact.
func plan_snow(lead: float, trail: float) -> PackedFloat64Array:
	var impacts := PackedFloat64Array()
	for i in range(notes.size() - 1):
		if not GROUP_END_BEATS.has(float(SnowChart.PATTERN[i][0])):
			continue
		var last: float = notes[i].time
		var gap: float = notes[i + 1].time - last
		var impact := last + gap * 0.5 - lead
		impacts.append(impact)
		# Leave a playable gap even at the densest boundary.
		var max_delay := minf(0.99, gap - 0.18)
		for note in notes:
			var original: float = note.time
			var remaining := original - impact
			if remaining < -trail or remaining > lead:
				continue
			note.chart_time = original
			note.snow_start = impact
			note.max_delay = max_delay
			note.time = original + clampf(remaining * (1.0 / FROZEN_SPEED - 1.0), 0.0, max_delay)
	return impacts


# Equivalent timestamp for the normal position formula. This stays continuous
# on impact, advances at reduced speed, then keeps the accumulated delay.
func scroll_time(note: Dictionary, clock: float) -> float:
	if not note.has("snow_start"):
		return note.time
	return (
		float(note.chart_time)
		+ clampf((clock - float(note.snow_start)) * (1.0 - FROZEN_SPEED), 0.0, note.max_delay)
	)


func press(lane: int, song_time: float) -> String:
	if failed or (knight and KNIGHT.frozen_lane(song_time) == lane):
		return ""
	var nearest := -1
	var distance := SnowChart.BAD + 0.000001
	for i in range(notes.size()):
		var note := notes[i]
		if note.done or note.has("held_grade") or note.lane != lane:
			continue
		var target: float = note.time
		if note.has("snow_start") and song_time < note.snow_start:
			target = note.chart_time
		var difference := absf(song_time - target)
		if difference < distance:
			nearest = i
			distance = difference
	if nearest >= 0:
		var result := SnowChart.grade(distance)
		if notes[nearest].get("hold", 0.0) > 0.0:
			notes[nearest].held_grade = result
			return result
		resolve(nearest, result, song_time)
		return result
	stray += 1
	counts.Miss += 1
	combo = 0
	advantage = maxf(0, advantage - 0.025)
	failed = advantage <= 0.0
	judged.emit(lane, "Miss")
	return "Miss"


func release(lane: int, clock: float) -> void:
	for i in range(notes.size()):
		var n := notes[i]
		if n.done or n.lane != lane or not n.has("held_grade"):
			continue
		var end := float(n.time + n.hold)
		resolve(i, n.held_grade if clock >= end - 0.09 else "Miss", minf(clock, end))


func tick(song_time: float) -> void:
	if failed:
		return
	for i in range(notes.size()):
		if notes[i].has("held_grade") and not notes[i].done:
			var end := float(notes[i].time + notes[i].hold)
			if song_time >= end:
				resolve(i, notes[i].held_grade, end)
			continue
		if not notes[i].done and song_time > float(notes[i].time) + SnowChart.BAD:
			resolve(i, "Miss")
			if failed:
				return


func resolve(index: int, grade_name: String, clock := 0.0) -> void:
	notes[index].done = true
	notes[index].grade = grade_name
	resolved += 1
	counts[grade_name] += 1
	var before_hit := advantage
	match grade_name:
		"Perfect":
			weight += 1.0
			score += 1000 + mini(combo, 50) * 10
			combo += 1
			advantage += 0.022
		"Good":
			weight += 0.75
			score += 700 + mini(combo, 50) * 5
			combo += 1
			advantage += 0.014
		"Bad":
			weight += 0.30
			score += 300
			combo = 0
			advantage -= 0.035
		"Miss":
			combo = 0
			advantage -= 0.070
	if knight and KNIGHT.shielded(clock):
		advantage = minf(advantage, before_hit)
	advantage = clampf(advantage, 0, 1)
	max_combo = maxi(max_combo, combo)
	failed = advantage <= 0.0
	judged.emit(int(notes[index].lane), grade_name)


func accuracy(final := false) -> float:
	var denominator := notes.size() + stray if final else resolved + stray
	return 100.0 * weight / denominator if denominator > 0 else 100.0


func final_counts() -> Dictionary:
	var result := counts.duplicate()
	result.Miss += notes.size() - resolved
	return result
