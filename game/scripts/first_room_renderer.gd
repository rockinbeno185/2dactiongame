extends Node2D

const TILE_SIZE := 16
const ATLAS_COLUMNS := 8
const TILE_ATLAS := preload("res://assets/placeholders/first_room_tiles.png")

const ROOM_TILES := [
	[0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 3, 3, 10, 11, 12],
	[13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28],
	[29, 30, 31, 32, 31, 31, 32, 31, 31, 33, 31, 31, 33, 31, 34, 35],
	[36, 37, 31, 38, 31, 31, 38, 31, 31, 39, 31, 31, 39, 31, 40, 41],
	[42, 43, 31, 32, 31, 31, 32, 31, 31, 33, 31, 31, 33, 31, 44, 45],
	[46, 47, 31, 38, 31, 31, 38, 48, 48, 39, 31, 31, 39, 31, 49, 50],
	[51, 52, 31, 32, 31, 48, 32, 53, 53, 33, 48, 31, 33, 31, 54, 55],
	[56, 57, 31, 38, 31, 53, 58, 53, 53, 59, 53, 31, 39, 31, 60, 61],
	[13, 62, 63, 64, 63, 65, 66, 67, 68, 66, 69, 63, 70, 63, 71, 28],
	[72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87],
	[88, 89, 90, 89, 89, 91, 92, 93, 93, 94, 95, 89, 89, 96, 89, 97],
]


func _ready() -> void:
	_build_tiles()


func _build_tiles() -> void:
	for y in range(ROOM_TILES.size()):
		for x in range(ROOM_TILES[y].size()):
			var tile_index: int = ROOM_TILES[y][x]
			var sprite := Sprite2D.new()
			sprite.texture = TILE_ATLAS
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.region_enabled = true
			sprite.region_rect = _tile_region(tile_index)
			sprite.position = Vector2(
				x * TILE_SIZE + TILE_SIZE * 0.5,
				y * TILE_SIZE + TILE_SIZE * 0.5
			)
			add_child(sprite)


func _tile_region(tile_index: int) -> Rect2:
	var atlas_x := tile_index % ATLAS_COLUMNS
	var atlas_y := int(tile_index / ATLAS_COLUMNS)
	return Rect2(
		atlas_x * TILE_SIZE,
		atlas_y * TILE_SIZE,
		TILE_SIZE,
		TILE_SIZE
	)
