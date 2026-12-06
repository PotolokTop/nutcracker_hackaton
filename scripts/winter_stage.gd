class_name WinterStage
extends Node2D

const SQUARE = preload("res://game_assets/backgrounds/snowy_square.png")
const BAITEREK = preload("res://game_assets/backgrounds/astana_baiterek.png")
const CHARYN = preload("res://game_assets/backgrounds/charyn_canyon.png")
var background: Texture2D = SQUARE


func set_beat(amount: float) -> void:
	scale = Vector2.ONE * (1.0 + 0.016 * amount)
	position = Vector2(720, 450) * (Vector2.ONE - scale)


func _draw() -> void:
	draw_texture_rect(background, Rect2(0, 0, 1440, 900), false)
