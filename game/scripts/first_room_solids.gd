extends StaticBody2D

const TileRules := preload("res://scripts/first_room_tile_rules.gd")

@export var tile_map_path: NodePath = NodePath("../Tiles")
@export var collision_clearance_cells: Array[Vector2i] = []

const SIDE_DOOR_OPENING_MIN_Y := 64.0
const SIDE_DOOR_OPENING_MAX_Y := 120.0
const VERTICAL_DOOR_OPENING_MIN_X := 112.0
const VERTICAL_DOOR_OPENING_MAX_X := 144.0
const PLAYER_ONLY_SOLID_LAYER := 2
const ENEMY_ONLY_SOLID_LAYER := 4
const ACTOR_ONLY_SOLID_LAYER := PLAYER_ONLY_SOLID_LAYER | ENEMY_ONLY_SOLID_LAYER
const SIDE_DOOR_EXTRA_CLEARANCE_COLUMNS := 1

var player_only_collision_root: StaticBody2D
var enemy_only_collision_root: StaticBody2D
var actor_only_collision_root: StaticBody2D


func _ready() -> void:
	_build_collision()


func _build_collision() -> void:
	var tile_map := _get_tile_map()
	if tile_map == null:
		push_warning("First-room collision could not find TileMapLayer at " + str(tile_map_path) + ".")
		return

	for cell in tile_map.get_used_cells():
		if _is_collision_clearance_cell(cell):
			continue
		var source_id := tile_map.get_cell_source_id(cell)
		var atlas_coords := tile_map.get_cell_atlas_coords(cell)
		if TileRules.is_walkable_tile(source_id, atlas_coords):
			continue
		if TileRules.is_actor_only_solid_tile(source_id, atlas_coords):
			_add_actor_only_tile_collision(cell)
		elif TileRules.is_player_only_solid_tile(source_id, atlas_coords):
			_add_player_only_tile_collision(cell)
		else:
			_add_tile_collision(cell)

	_add_outer_bounds()


func _is_collision_clearance_cell(cell: Vector2i) -> bool:
	if collision_clearance_cells.has(cell):
		return true

	var room_columns := int(TileRules.ROOM_SIZE.x / TileRules.TILE_SIZE)
	for clearance_cell in collision_clearance_cells:
		if clearance_cell.y != cell.y:
			continue

		if clearance_cell.x <= SIDE_DOOR_EXTRA_CLEARANCE_COLUMNS and cell.x == clearance_cell.x + SIDE_DOOR_EXTRA_CLEARANCE_COLUMNS:
			return true
		if clearance_cell.x >= room_columns - 1 - SIDE_DOOR_EXTRA_CLEARANCE_COLUMNS and cell.x == clearance_cell.x - SIDE_DOOR_EXTRA_CLEARANCE_COLUMNS:
			return true

	return false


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


func _add_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(Rect2(tile.x * TileRules.TILE_SIZE, tile.y * TileRules.TILE_SIZE, TileRules.TILE_SIZE, TileRules.TILE_SIZE))


func _add_player_only_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(
		Rect2(tile.x * TileRules.TILE_SIZE, tile.y * TileRules.TILE_SIZE, TileRules.TILE_SIZE, TileRules.TILE_SIZE),
		_get_player_only_collision_root()
	)


func _add_actor_only_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(
		Rect2(tile.x * TileRules.TILE_SIZE, tile.y * TileRules.TILE_SIZE, TileRules.TILE_SIZE, TileRules.TILE_SIZE),
		_get_actor_only_collision_root()
	)


func _add_outer_bounds() -> void:
	var room_size := Vector2(TileRules.ROOM_SIZE)
	_add_side_bound_with_door_opening(-TileRules.TILE_SIZE, room_size.y)
	_add_side_bound_with_door_opening(room_size.x, room_size.y)
	_add_top_bottom_bound_with_door_opening(-TileRules.TILE_SIZE, room_size.x)
	_add_top_bottom_bound_with_door_opening(room_size.y, room_size.x)
	_add_enemy_exit_bounds(room_size)


func _add_side_bound_with_door_opening(x: float, room_height: float) -> void:
	_add_rect_collision(Rect2(Vector2(x, 0), Vector2(TileRules.TILE_SIZE, SIDE_DOOR_OPENING_MIN_Y)))
	_add_rect_collision(Rect2(Vector2(x, SIDE_DOOR_OPENING_MAX_Y), Vector2(TileRules.TILE_SIZE, room_height - SIDE_DOOR_OPENING_MAX_Y)))


func _add_top_bottom_bound_with_door_opening(y: float, room_width: float) -> void:
	_add_rect_collision(Rect2(Vector2(0, y), Vector2(VERTICAL_DOOR_OPENING_MIN_X, TileRules.TILE_SIZE)))
	_add_rect_collision(Rect2(
		Vector2(VERTICAL_DOOR_OPENING_MAX_X, y),
		Vector2(room_width - VERTICAL_DOOR_OPENING_MAX_X, TileRules.TILE_SIZE)
	))


func _add_enemy_exit_bounds(room_size: Vector2) -> void:
	var enemy_bounds := _get_enemy_only_collision_root()
	_add_rect_collision(
		Rect2(
			Vector2(-TileRules.TILE_SIZE, SIDE_DOOR_OPENING_MIN_Y),
			Vector2(TileRules.TILE_SIZE, SIDE_DOOR_OPENING_MAX_Y - SIDE_DOOR_OPENING_MIN_Y)
		),
		enemy_bounds
	)
	_add_rect_collision(
		Rect2(
			Vector2(room_size.x, SIDE_DOOR_OPENING_MIN_Y),
			Vector2(TileRules.TILE_SIZE, SIDE_DOOR_OPENING_MAX_Y - SIDE_DOOR_OPENING_MIN_Y)
		),
		enemy_bounds
	)
	_add_rect_collision(
		Rect2(
			Vector2(VERTICAL_DOOR_OPENING_MIN_X, -TileRules.TILE_SIZE),
			Vector2(VERTICAL_DOOR_OPENING_MAX_X - VERTICAL_DOOR_OPENING_MIN_X, TileRules.TILE_SIZE)
		),
		enemy_bounds
	)
	_add_rect_collision(
		Rect2(
			Vector2(VERTICAL_DOOR_OPENING_MIN_X, room_size.y),
			Vector2(VERTICAL_DOOR_OPENING_MAX_X - VERTICAL_DOOR_OPENING_MIN_X, TileRules.TILE_SIZE)
		),
		enemy_bounds
	)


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


func _get_enemy_only_collision_root() -> StaticBody2D:
	if enemy_only_collision_root != null:
		return enemy_only_collision_root

	enemy_only_collision_root = StaticBody2D.new()
	enemy_only_collision_root.name = "EnemyExitBounds"
	enemy_only_collision_root.collision_layer = ENEMY_ONLY_SOLID_LAYER
	enemy_only_collision_root.collision_mask = 0
	add_child(enemy_only_collision_root)
	return enemy_only_collision_root


func _get_actor_only_collision_root() -> StaticBody2D:
	if actor_only_collision_root != null:
		return actor_only_collision_root

	actor_only_collision_root = StaticBody2D.new()
	actor_only_collision_root.name = "ActorOnlySolids"
	actor_only_collision_root.collision_layer = ACTOR_ONLY_SOLID_LAYER
	actor_only_collision_root.collision_mask = 0
	add_child(actor_only_collision_root)
	return actor_only_collision_root
