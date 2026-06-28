extends Control

signal tile_focus_changed(info_text: String)

const TILESET := preload("res://assets/placeholders/dungeon_tileset.png")
const HARDWARE_TILE_SIZE := 8
const HARDWARE_COLUMNS := 16
const METATILE_SIZE := 16
const METATILE_COLUMNS := 8
const VIEW_SCALE := 6
const PADDING := 16

var hovered_tile := Vector2i(-1, -1)
var selected_tile := Vector2i(-1, -1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(
		PADDING * 2 + TILESET.get_width() * VIEW_SCALE,
		PADDING * 2 + TILESET.get_height() * VIEW_SCALE
	)
	tile_focus_changed.emit(_info_for_tile(Vector2i.ZERO, "Hover or click a source tile."))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hovered_tile(_tile_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		selected_tile = _tile_at(event.position)
		_emit_tile_info(selected_tile, "Selected")
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered_tile(Vector2i(-1, -1))


func _draw() -> void:
	var sheet_rect := _sheet_rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.07, 0.08), true)
	draw_texture_rect(TILESET, sheet_rect, false)
	_draw_hardware_grid(sheet_rect)
	_draw_metatile_grid(sheet_rect)
	_draw_highlight(sheet_rect, selected_tile, Color(1.0, 0.84, 0.25), 3.0)
	_draw_highlight(sheet_rect, hovered_tile, Color(0.2, 0.9, 1.0), 2.0)
	_draw_labels(sheet_rect)


func _draw_hardware_grid(sheet_rect: Rect2) -> void:
	var grid_color := Color(0.1, 0.9, 1.0, 0.32)
	var tile_count_x := int(TILESET.get_width() / HARDWARE_TILE_SIZE)
	var tile_count_y := int(TILESET.get_height() / HARDWARE_TILE_SIZE)

	for x in range(tile_count_x + 1):
		var line_x := sheet_rect.position.x + x * HARDWARE_TILE_SIZE * VIEW_SCALE
		draw_line(Vector2(line_x, sheet_rect.position.y), Vector2(line_x, sheet_rect.end.y), grid_color)

	for y in range(tile_count_y + 1):
		var line_y := sheet_rect.position.y + y * HARDWARE_TILE_SIZE * VIEW_SCALE
		draw_line(Vector2(sheet_rect.position.x, line_y), Vector2(sheet_rect.end.x, line_y), grid_color)


func _draw_metatile_grid(sheet_rect: Rect2) -> void:
	var grid_color := Color(1.0, 0.2, 0.16, 0.9)
	var tile_count_x := int(TILESET.get_width() / METATILE_SIZE)
	var tile_count_y := int(TILESET.get_height() / METATILE_SIZE)

	for x in range(tile_count_x + 1):
		var line_x := sheet_rect.position.x + x * METATILE_SIZE * VIEW_SCALE
		draw_line(Vector2(line_x, sheet_rect.position.y), Vector2(line_x, sheet_rect.end.y), grid_color, 2.0)

	for y in range(tile_count_y + 1):
		var line_y := sheet_rect.position.y + y * METATILE_SIZE * VIEW_SCALE
		draw_line(Vector2(sheet_rect.position.x, line_y), Vector2(sheet_rect.end.x, line_y), grid_color, 2.0)


func _draw_highlight(sheet_rect: Rect2, tile: Vector2i, color: Color, width: float) -> void:
	if not _is_valid_tile(tile):
		return

	var hardware_rect := Rect2(
		sheet_rect.position + Vector2(tile.x * HARDWARE_TILE_SIZE * VIEW_SCALE, tile.y * HARDWARE_TILE_SIZE * VIEW_SCALE),
		Vector2(HARDWARE_TILE_SIZE * VIEW_SCALE, HARDWARE_TILE_SIZE * VIEW_SCALE)
	)
	draw_rect(hardware_rect, Color(color.r, color.g, color.b, 0.18), true)
	draw_rect(hardware_rect, color, false, width)

	var metatile_origin := Vector2(
		int(tile.x / 2) * METATILE_SIZE * VIEW_SCALE,
		int(tile.y / 2) * METATILE_SIZE * VIEW_SCALE
	)
	var metatile_rect := Rect2(
		sheet_rect.position + metatile_origin,
		Vector2(METATILE_SIZE * VIEW_SCALE, METATILE_SIZE * VIEW_SCALE)
	)
	draw_rect(metatile_rect, Color(1.0, 0.2, 0.85, 0.16), true)
	draw_rect(metatile_rect, Color(1.0, 0.2, 0.85), false, width + 1.0)


func _draw_labels(sheet_rect: Rect2) -> void:
	var font := get_theme_default_font()
	var hardware_font_size := 9
	var metatile_font_size := 14

	for y in range(HARDWARE_COLUMNS):
		for x in range(HARDWARE_COLUMNS):
			var hardware_id := y * HARDWARE_COLUMNS + x
			var label_pos := sheet_rect.position + Vector2(
				x * HARDWARE_TILE_SIZE * VIEW_SCALE + 3,
				y * HARDWARE_TILE_SIZE * VIEW_SCALE + hardware_font_size + 2
			)
			draw_string(font, label_pos, str(hardware_id), HORIZONTAL_ALIGNMENT_LEFT, -1.0, hardware_font_size, Color.WHITE)

	for y in range(METATILE_COLUMNS):
		for x in range(METATILE_COLUMNS):
			var metatile_id := y * METATILE_COLUMNS + x
			var label_pos := sheet_rect.position + Vector2(
				x * METATILE_SIZE * VIEW_SCALE + 33,
				y * METATILE_SIZE * VIEW_SCALE + 88
			)
			draw_string(font, label_pos, "M" + str(metatile_id), HORIZONTAL_ALIGNMENT_LEFT, -1.0, metatile_font_size, Color(1.0, 0.88, 0.22))


func _set_hovered_tile(tile: Vector2i) -> void:
	if tile == hovered_tile:
		return

	hovered_tile = tile
	_emit_tile_info(tile, "Hover")
	queue_redraw()


func _emit_tile_info(tile: Vector2i, label: String) -> void:
	if not _is_valid_tile(tile):
		tile_focus_changed.emit("Move the mouse over the enlarged tileset to highlight a source tile.")
		return

	tile_focus_changed.emit(_info_for_tile(tile, label))


func _info_for_tile(tile: Vector2i, label: String) -> String:
	var hardware_id := tile.y * HARDWARE_COLUMNS + tile.x
	var hardware_rect := Rect2i(tile * HARDWARE_TILE_SIZE, Vector2i(HARDWARE_TILE_SIZE, HARDWARE_TILE_SIZE))
	var metatile := Vector2i(int(tile.x / 2), int(tile.y / 2))
	var metatile_id := metatile.y * METATILE_COLUMNS + metatile.x
	var metatile_rect := Rect2i(metatile * METATILE_SIZE, Vector2i(METATILE_SIZE, METATILE_SIZE))

	return "%s\n8x8 tile: %d\n8x8 grid: %s\n8x8 source rect: %s\n\n16x16 metatile: %d\n16x16 grid: %s\n16x16 source rect: %s\n\nCyan box = 8x8 source tile.\nPink box = 16x16 metatile group." % [
		label,
		hardware_id,
		str(tile),
		str(hardware_rect),
		metatile_id,
		str(metatile),
		str(metatile_rect),
	]


func _tile_at(position: Vector2) -> Vector2i:
	var sheet_position := (position - _sheet_rect().position) / VIEW_SCALE
	if sheet_position.x < 0.0 or sheet_position.y < 0.0 or sheet_position.x >= TILESET.get_width() or sheet_position.y >= TILESET.get_height():
		return Vector2i(-1, -1)

	return Vector2i(
		int(sheet_position.x / HARDWARE_TILE_SIZE),
		int(sheet_position.y / HARDWARE_TILE_SIZE)
	)


func _is_valid_tile(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < HARDWARE_COLUMNS and tile.y < HARDWARE_COLUMNS


func _sheet_rect() -> Rect2:
	return Rect2(
		Vector2(PADDING, PADDING),
		Vector2(TILESET.get_width() * VIEW_SCALE, TILESET.get_height() * VIEW_SCALE)
	)
