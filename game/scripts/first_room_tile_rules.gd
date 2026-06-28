extends RefCounted

const TILE_SIZE := 8
const ROOM_SIZE := Vector2i(256, 176)

const WALKABLE_ATLAS_COORDS := [
	Vector2i(10, 6),
	Vector2i(11, 6),
	Vector2i(10, 7),
	Vector2i(11, 7),
	Vector2i(4, 6),
	Vector2i(0, 6),
]


static func is_walkable_atlas_coords(atlas_coords: Vector2i) -> bool:
	return WALKABLE_ATLAS_COORDS.has(atlas_coords)
