extends Node2D

const SCREEN_SIZE := Vector2(256.0, 240.0)
const HUD_HEIGHT := 64.0
const PLAY_AREA_HEIGHT := SCREEN_SIZE.y - HUD_HEIGHT

@export var reveal_width := 0.0:
	set(value):
		reveal_width = clampf(value, 0.0, SCREEN_SIZE.x)
		queue_redraw()

@export var cover_hud := false:
	set(value):
		cover_hud = value
		queue_redraw()


func _draw() -> void:
	if cover_hud:
		draw_rect(Rect2(Vector2.ZERO, Vector2(SCREEN_SIZE.x, HUD_HEIGHT)), Color.BLACK)

	var covered_width := (SCREEN_SIZE.x - reveal_width) * 0.5
	if covered_width <= 0.0:
		return

	draw_rect(
		Rect2(Vector2(0.0, HUD_HEIGHT), Vector2(covered_width, PLAY_AREA_HEIGHT)),
		Color.BLACK
	)
	draw_rect(
		Rect2(Vector2(SCREEN_SIZE.x - covered_width, HUD_HEIGHT), Vector2(covered_width, PLAY_AREA_HEIGHT)),
		Color.BLACK
	)
