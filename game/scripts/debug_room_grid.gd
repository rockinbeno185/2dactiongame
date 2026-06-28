@tool
extends Node2D

const HARDWARE_TILE_SIZE := 8
const METATILE_SIZE := 16
const ROOM_SIZE := Vector2(256, 176)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, ROOM_SIZE), Color(1.0, 0.25, 0.15), false, 2.0)

	for x in range(0, int(ROOM_SIZE.x) + HARDWARE_TILE_SIZE, HARDWARE_TILE_SIZE):
		var color := Color(0.1, 0.9, 1.0, 0.2)
		var width := 1.0
		if x % METATILE_SIZE == 0:
			color = Color(0.1, 0.9, 1.0, 0.45)
			width = 2.0
		draw_line(Vector2(x, 0), Vector2(x, ROOM_SIZE.y), color, width)

	for y in range(0, int(ROOM_SIZE.y) + HARDWARE_TILE_SIZE, HARDWARE_TILE_SIZE):
		var color := Color(0.1, 0.9, 1.0, 0.2)
		var width := 1.0
		if y % METATILE_SIZE == 0:
			color = Color(0.1, 0.9, 1.0, 0.45)
			width = 2.0
		draw_line(Vector2(0, y), Vector2(ROOM_SIZE.x, y), color, width)
