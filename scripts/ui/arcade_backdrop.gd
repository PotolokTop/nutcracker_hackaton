extends Node2D

const CLASSIC_BACKGROUND = preload("res://game_assets/backgrounds/menu_classic.png")


func _draw() -> void:
	draw_texture_rect(CLASSIC_BACKGROUND, Rect2(0, 0, 1440, 900), false)
