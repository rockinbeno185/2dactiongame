extends StaticBody2D

const TileRules := preload("res://scripts/first_room_tile_rules.gd")

@export var tile_map_path: NodePath = NodePath("../Tiles")

const SIDE_DOOR_OPENING_MIN_Y := 64.0
const SIDE_DOOR_OPENING_MAX_Y := 120.0
const VERTICAL_DOOR_OPENING_MIN_X := 112.0
const VERTICAL_DOOR_OPENING_MAX_X := 144.0
const BLOCKER_CLEARANCE_DEPTH := 56.0
const BLOCKER_CLEARANCE_SIDE_PADDING := 16.0
const BLOCKER_CLEARANCE_VERTICAL_PADDING := 8.0
const EDGE_BLOCKER_MARGIN := 40.0
const PLAYER_ONLY_SOLID_LAYER := 2

var player_only_collision_root: StaticBody2D


func _ready() -> void:
	_build_collision()


func _build_collision() -> void:
	var tile_map := _get_tile_map()
	if tile_map == null:
		push_warning("First-room collision could not find TileMapLayer at " + str(tile_map_path) + ".")
		return

	var blocker_clearance_rects := _get_blocker_clearance_rects()
	for cell in tile_map.get_used_cells():
		var source_id := tile_map.get_cell_source_id(cell)
		var atlas_coords := tile_map.get_cell_atlas_coords(cell)
		if _cell_is_in_clearance(cell, blocker_clearance_rects):
			continue
		if TileRules.is_walkable_tile(source_id, atlas_coords):
			continue
		if TileRules.is_player_only_solid_tile(source_id, atlas_coords):
			_add_player_only_tile_collision(cell)
		else:
			_add_tile_collision(cell)

	_add_outer_bounds()


func _get_tile_map() -> TileMapLayer:
	var tile_map := get_node_or_null(tile_map_path) as TileMapLayer
	if tile_map != null:
		return tile_map

	var parent_node := get_parent()
	if parent_node != null:
		tile_map = parent_node.get_node_or_null("Tiles") as TileMapLayer
		if tile_map != null:
			return tile_map

	return get_node_or_null("../Tiles") as TileMapLayer


func _get_blocker_clearance_rects() -> Array[Rect2]:
	var clearances: Array[Rect2] = []
	var parent_node := get_parent()
	if parent_node == null:
		return clearances

	var blockers := parent_node.get_node_or_null("Blockers")
	if blockers == null:
		return clearances

	var room_size := Vector2(TileRules.ROOM_SIZE)
	for child in blockers.get_children():
		var blocker := child as Node2D
		if blocker == null:
			continue

		var blocker_position := blocker.position
		if blocker_position.y <= EDGE_BLOCKER_MARGIN:
			clearances.append(Rect2(
				Vector2(blocker_position.x - BLOCKER_CLEARANCE_SIDE_PADDING, 0.0),
				Vector2(BLOCKER_CLEARANCE_SIDE_PADDING * 2.0, BLOCKER_CLEARANCE_DEPTH)
			))
		elif blocker_position.y >= room_size.y - EDGE_BLOCKER_MARGIN:
			clearances.append(Rect2(
				Vector2(blocker_position.x - BLOCKER_CLEARANCE_SIDE_PADDING, room_size.y - BLOCKER_CLEARANCE_DEPTH),
				Vector2(BLOCKER_CLEARANCE_SIDE_PADDING * 2.0, BLOCKER_CLEARANCE_DEPTH)
			))
		elif blocker_position.x <= EDGE_BLOCKER_MARGIN:
			clearances.append(Rect2(
				Vector2(0.0, blocker_position.y - BLOCKER_CLEARANCE_VERTICAL_PADDING),
				Vector2(BLOCKER_CLEARANCE_DEPTH, BLOCKER_CLEARANCE_VERTICAL_PADDING * 2.0)
			))
		elif blocker_position.x >= room_size.x - EDGE_BLOCKER_MARGIN:
			clearances.append(Rect2(
				Vector2(room_size.x - BLOCKER_CLEARANCE_DEPTH, blocker_position.y - BLOCKER_CLEARANCE_VERTICAL_PADDING),
				Vector2(BLOCKER_CLEARANCE_DEPTH, BLOCKER_CLEARANCE_VERTICAL_PADDING * 2.0)
			))

	return clearances


func _cell_is_in_clearance(cell: Vector2i, clearances: Array[Rect2]) -> bool:
	var cell_center := Vector2(
		(float(cell.x) + 0.5) * TileRules.TILE_SIZE,
		(float(cell.y) + 0.5) * TileRules.TILE_SIZE
	)
	for clearance in clearances:
		if clearance.has_point(cell_center):
			return true

	return false


func _add_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(Rect2(tile.x * TileRules.TILE_SIZE, tile.y * TileRules.TILE_SIZE, TileRules.TILE_SIZE, TileRules.TILE_SIZE))


func _add_player_only_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(
		Rect2(tile.x * TileRules.TILE_SIZE, tile.y * TileRules.TILE_SIZE, TileRules.TILE_SIZE, TileRules.TILE_SIZE),
		_get_player_only_collision_root()
	)


func _add_outer_bounds() -> void:
	var room_size := Vector2(TileRules.ROOM_SIZE)
	_add_side_bound_with_door_opening(-TileRules.TILE_SIZE, room_size.y)
	_add_side_bound_with_door_opening(room_size.x, room_size.y)
	_add_top_bottom_bound_with_door_opening(-TileRules.TILE_SIZE, room_size.x)
	_add_top_bottom_bound_with_door_opening(room_size.y, room_size.x)


func _add_side_bound_with_door_opening(x: float, room_height: float) -> void:
	_add_rect_collision(Rect2(Vector2(x, 0), Vector2(TileRules.TILE_SIZE, SIDE_DOOR_OPENING_MIN_Y)))
	_add_rect_collision(Rect2(Vector2(x, SIDE_DOOR_OPENING_MAX_Y), Vector2(TileRules.TILE_SIZE, room_height - SIDE_DOOR_OPENING_MAX_Y)))


func _add_top_bottom_bound_with_door_opening(y: float, room_width: float) -> void:
	_add_rect_collision(Rect2(Vector2(0, y), Vector2(VERTICAL_DOOR_OPENING_MIN_X, TileRules.TILE_SIZE)))
	_add_rect_collision(Rect2(
		Vector2(VERTICAL_DOOR_OPENING_MAX_X, y),
		Vector2(room_width - VERTICAL_DOOR_OPENING_MAX_X, TileRules.TILE_SIZE)
	))


func _add_rect_collision(rect: Rect2, parent_node: Node = self) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size

	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = rect.position + rect.size * 0.5
	parent_node.add_child(collision)


func _get_player_only_collision_root() -> StaticBody2D:
	if player_only_collision_root != null:
		return player_only_collision_root

	player_only_collision_root = StaticBody2D.new()
	player_only_collision_root.name = "PlayerOnlySolids"
	player_only_collision_root.collision_layer = PLAYER_ONLY_SOLID_LAYER
	player_only_collision_root.collision_mask = 0
	add_child(player_only_collision_root)
	return player_only_collision_root
