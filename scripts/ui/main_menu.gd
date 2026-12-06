extends Control

signal play_requested
signal settings_requested
signal credits_requested
signal quit_requested
signal navigated

const BUTTON = preload("res://scripts/ui/arcade_button.gd")
const BACKDROP = preload("res://scripts/ui/arcade_backdrop.gd")
var selected := 0
var items: Array[Button] = []
var intro := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := BACKDROP.new()
	backdrop.z_index = -1
	add_child(backdrop)
	var captions := ["ИГРАТЬ", "НАСТРОЙКИ", "АВТОРЫ", "ВЫХОД"]
	for i in range(4):
		var item := BUTTON.new()
		item.caption = captions[i]
		item.centered = true
		item.size = Vector2(615, 100)
		item.position = Vector2((1440 - item.size.x) / 2, 214 + i * 124)
		item.pivot_offset = item.size / 2
		item.pressed.connect(func(): activate(i))
		item.focus_entered.connect(func(): select(i))
		add_child(item)
		items.append(item)
	for i in range(4):
		items[i].focus_neighbor_top = items[(i + 3) % 4].get_path()
		items[i].focus_neighbor_bottom = items[(i + 1) % 4].get_path()
		items[i].focus_next = items[(i + 1) % 4].get_path()
		items[i].focus_previous = items[(i + 3) % 4].get_path()
	items[selected].grab_focus()
	select(selected, false)


func select(index: int, sound := true) -> void:
	var changed := selected != index
	selected = wrapi(index, 0, 4)
	for i in range(items.size()):
		items[i].active = i == selected
	if sound and changed:
		navigated.emit()


func move_selection(direction: int) -> void:
	select(wrapi(selected + direction, 0, 4))
	items[selected].grab_focus()


func activate(index: int) -> void:
	match index:
		0:
			play_requested.emit()
		1:
			settings_requested.emit()
		2:
			credits_requested.emit()
		3:
			quit_requested.emit()


func _process(delta: float) -> void:
	intro = minf(1.0, intro + delta * 3)
	for i in range(items.size()):
		var target := Vector2.ONE * (1.025 if selected == i else 0.97)
		items[i].scale = items[i].scale.lerp(target, delta * 12)
		items[i].modulate.a = intro
