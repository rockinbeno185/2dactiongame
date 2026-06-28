extends StaticBody2D

const TileRules := preload("res://scripts/first_room_tile_rules.gd")

@export var tile_map_path: NodePath = NodePath("../Tiles")
@export var overhead_tile_map_path: NodePath = NodePath("../OverheadTiles")

const SIDE_DOOR_OPENING_MIN_Y := 64.0
const SIDE_DOOR_OPENING_MAX_Y := 120.0
const SIDE_DOOR_OPENING_EDGE_TILES := 3
const VERTICAL_DOOR_OPENING_MIN_X := 112.0
const VERTICAL_DOOR_OPENING_MAX_X := 144.0
const VERTICAL_DOOR_OPENING_EDGE_TILES := 3


func _ready() -> void:
	_build_collision()


func _build_collision() -> void:
	var tile_map := get_node_or_null(tile_map_path) as TileMapLayer
	if tile_map == null:
		push_warning("First-room collision could not find TileMapLayer at " + str(tile_map_path) + ".")
		return

	var overhead_tile_map := get_node_or_null(overhead_tile_map_path) as TileMapLayer

	for cell in tile_map.get_used_cells():
		if overhead_tile_map != null and overhead_tile_map.get_cell_source_id(cell) != -1:
			continue

		if _is_side_door_opening_cell(cell) or _is_vertical_door_opening_cell(cell):
			continue

		var atlas_coords := tile_map.get_cell_atlas_coords(cell)
		if not TileRules.is_walkable_atlas_coords(atlas_coords):
			_add_tile_collision(cell)

	_add_outer_bounds()


func _add_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(Rect2(tile.x * TileRules.TILE_SIZE, tile.y * TileRules.TILE_SIZE, TileRules.TILE_SIZE, TileRules.TILE_SIZE))


func _add_outer_bounds() -> void:
	var room_size := Vector2(TileRules.ROOM_SIZE)
	_add_side_bound_with_door_opening(-TileRules.TILE_SIZE, room_size.y)
	_add_side_bound_with_door_opening(room_size.x, room_size.y)
	_add_top_bottom_bound_with_door_opening(-TileRules.TILE_SIZE, room_size.x)
	_add_top_bottom_bound_with_door_opening(room_size.y, room_size.x)


func _add_side_bound_with_door_opening(x: float, room_height: float) -> void:
	_add_rect_collision(Rect2(Vector2(x, 0), Vector2(TileRules.TILE_SIZE, SIDE_DOOR_OPENING_MIN_Y)))
	_add_rect_collision(Rect2(Vector2(x, SIDE_DOOR_OPENING_MAX_Y), Vector2(TileRules.TILE_SIZE, room_height - SIDE_DOOR_OPENING_MAX_Y)))


func _is_side_door_opening_cell(cell: Vector2i) -> bool:
	var room_width_in_tiles := TileRules.ROOM_SIZE.x / TileRules.TILE_SIZE
	var is_left_edge := cell.x < SIDE_DOOR_OPENING_EDGE_TILES
	var is_right_edge := cell.x >= room_width_in_tiles - SIDE_DOOR_OPENING_EDGE_TILES
	if not is_left_edge and not is_right_edge:
		return false

	var tile_min_y := cell.y * TileRules.TILE_SIZE
	var tile_max_y := tile_min_y + TileRules.TILE_SIZE
	return tile_max_y > SIDE_DOOR_OPENING_MIN_Y and tile_min_y < SIDE_DOOR_OPENING_MAX_Y


func _add_top_bottom_bound_with_door_opening(y: float, room_width: float) -> void:
	_add_rect_collision(Rect2(Vector2(0, y), Vector2(VERTICAL_DOOR_OPENING_MIN_X, TileRules.TILE_SIZE)))
	_add_rect_collision(Rect2(
		Vector2(VERTICAL_DOOR_OPENING_MAX_X, y),
		Vector2(room_width - VERTICAL_DOOR_OPENING_MAX_X, TileRules.TILE_SIZE)
	))


func _is_vertical_door_opening_cell(cell: Vector2i) -> bool:
	var room_height_in_tiles := TileRules.ROOM_SIZE.y / TileRules.TILE_SIZE
	var is_top_edge := cell.y < VERTICAL_DOOR_OPENING_EDGE_TILES
	var is_bottom_edge := cell.y >= room_height_in_tiles - VERTICAL_DOOR_OPENING_EDGE_TILES
	if not is_top_edge and not is_bottom_edge:
		return false

	var tile_min_x := cell.x * TileRules.TILE_SIZE
	var tile_max_x := tile_min_x + TileRules.TILE_SIZE
	return tile_max_x > VERTICAL_DOOR_OPENING_MIN_X and tile_min_x < VERTICAL_DOOR_OPENING_MAX_X


func _add_rect_collision(rect: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size

	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = rect.position + rect.size * 0.5
	add_child(collision)
