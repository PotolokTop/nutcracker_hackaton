class_name SnowSave
extends RefCounted

const PATH := "user://snow_march.cfg"
var path := PATH
var music := 0.72
var effects := 0.65
var downscroll := false
var scroll_speed := 1.0
var offset_ms := 0.0
var best_accuracy := 0.0
var best_combo := 0
var best_score := 0
var best_rank := "—"
var best_attempt: Dictionary = {}
var knight_best: Dictionary = {}
var knight_last: Dictionary = {}
var last_attempt: Dictionary = {}


func load_data() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	music = clampf(float(config.get_value("audio", "music", music)), 0.0, 1.0)
	effects = clampf(float(config.get_value("audio", "effects", effects)), 0.0, 1.0)
	downscroll = bool(config.get_value("gameplay", "downscroll", false))
	scroll_speed = clampf(float(config.get_value("gameplay", "scroll_speed", 1.0)), 0.7, 1.6)
	offset_ms = clampf(float(config.get_value("gameplay", "offset_ms", 0.0)), -150.0, 150.0)
	best_accuracy = float(config.get_value("record", "accuracy", 0.0))
	best_combo = int(config.get_value("record", "combo", 0))
	best_score = int(config.get_value("record", "score", 0))
	best_rank = str(config.get_value("record", "rank", "—"))
	knight_best = config.get_value("knight", "best", {})
	knight_last = config.get_value("knight", "last", {})
	var saved_best = config.get_value("attempts", "best", {})
	var saved_last = config.get_value("attempts", "last", {})
	if saved_best is Dictionary:
		best_attempt = saved_best.duplicate(true)
	if saved_last is Dictionary:
		last_attempt = saved_last.duplicate(true)
	if best_attempt.is_empty() and best_rank != "—":
		best_attempt = {
			"accuracy": best_accuracy,
			"combo": best_combo,
			"score": best_score,
			"rank": best_rank,
			"victory": true,
			"imported": true
		}


func store() -> Error:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music)
	config.set_value("audio", "effects", effects)
	config.set_value("gameplay", "downscroll", downscroll)
	config.set_value("gameplay", "scroll_speed", scroll_speed)
	config.set_value("gameplay", "offset_ms", offset_ms)
	config.set_value("record", "accuracy", best_accuracy)
	config.set_value("record", "combo", best_combo)
	config.set_value("record", "score", best_score)
	config.set_value("record", "rank", best_rank)
	config.set_value("attempts", "best", best_attempt)
	config.set_value("attempts", "last", last_attempt)
	config.set_value("knight", "best", knight_best)
	config.set_value("knight", "last", knight_last)
	return config.save(path)


func record_attempt(
	accuracy: float, combo: int, score: int, victory: bool, knight := false
) -> bool:
	var attempt := {
		"accuracy": accuracy,
		"combo": combo,
		"score": score,
		"rank": SnowChart.rank(accuracy),
		"victory": victory,
		"date": Time.get_datetime_string_from_system()
	}
	if knight:
		knight_last = attempt
		var better := is_better(attempt, knight_best)
		if better:
			knight_best = attempt
		store()
		return better
	last_attempt = attempt.duplicate(true)
	var improved := is_better(attempt, best_attempt)
	if improved:
		best_attempt = attempt.duplicate(true)
	if victory:
		best_accuracy = maxf(best_accuracy, accuracy)
		best_combo = maxi(best_combo, combo)
		best_score = maxi(best_score, score)
		best_rank = SnowChart.rank(best_accuracy)
	store()
	return improved


func is_better(candidate: Dictionary, previous: Dictionary) -> bool:
	if previous.is_empty():
		return true
	if bool(candidate.victory) != bool(previous.get("victory", false)):
		return bool(candidate.victory)
	if int(candidate.score) != int(previous.get("score", 0)):
		return int(candidate.score) > int(previous.get("score", 0))
	return float(candidate.accuracy) > float(previous.get("accuracy", 0))


func record(accuracy: float, combo: int, score: int) -> void:
	best_accuracy = maxf(best_accuracy, accuracy)
	best_combo = maxi(best_combo, combo)
	best_score = maxi(best_score, score)
	best_rank = SnowChart.rank(best_accuracy)
	store()
