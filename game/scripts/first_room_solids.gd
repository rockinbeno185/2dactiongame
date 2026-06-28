extends StaticBody2D

const TILE_SIZE := 16
const ROOM_COLUMNS := 16
const ROOM_ROWS := 11

const PASSAGE_TILES := [
	Vector2i(7, 0),
	Vector2i(8, 0),
	Vector2i(7, 1),
	Vector2i(8, 1),
	Vector2i(7, 8),
	Vector2i(8, 8),
	Vector2i(7, 9),
	Vector2i(8, 9),
	Vector2i(7, 10),
	Vector2i(8, 10),
]

const BLOCK_TILES := [
	Vector2i(3, 3),
	Vector2i(6, 3),
	Vector2i(9, 3),
	Vector2i(12, 3),
	Vector2i(3, 5),
	Vector2i(6, 5),
	Vector2i(9, 5),
	Vector2i(12, 5),
	Vector2i(3, 7),
	Vector2i(6, 7),
	Vector2i(9, 7),
	Vector2i(12, 7),
]


func _ready() -> void:
	_build_collision()


func _build_collision() -> void:
	for y in range(ROOM_ROWS):
		for x in range(ROOM_COLUMNS):
			var tile := Vector2i(x, y)
			if _is_solid_frame_tile(tile):
				_add_tile_collision(tile)

	for tile in BLOCK_TILES:
		_add_tile_collision(tile)

	_add_outer_bounds()


func _is_solid_frame_tile(tile: Vector2i) -> bool:
	if PASSAGE_TILES.has(tile):
		return false

	return tile.x < 2 or tile.x > 13 or tile.y < 2 or tile.y > 7


func _add_tile_collision(tile: Vector2i) -> void:
	_add_rect_collision(Rect2(tile.x * TILE_SIZE, tile.y * TILE_SIZE, TILE_SIZE, TILE_SIZE))


func _add_outer_bounds() -> void:
	var room_size := Vector2(ROOM_COLUMNS * TILE_SIZE, ROOM_ROWS * TILE_SIZE)
	_add_rect_collision(Rect2(Vector2(-TILE_SIZE, 0), Vector2(TILE_SIZE, room_size.y)))
	_add_rect_collision(Rect2(Vector2(room_size.x, 0), Vector2(TILE_SIZE, room_size.y)))
	_add_rect_collision(Rect2(Vector2(0, -TILE_SIZE), Vector2(room_size.x, TILE_SIZE)))
	_add_rect_collision(Rect2(Vector2(0, room_size.y), Vector2(room_size.x, TILE_SIZE)))


func _add_rect_collision(rect: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size

	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = rect.position + rect.size * 0.5
	add_child(collision)
