extends RefCounted

const TILE_SIZE := 8
const ROOM_SIZE := Vector2i(256, 176)
const WALKABLE_SOURCE_ID := 0

const WALKABLE_ATLAS_COORDS := [
	Vector2i(10, 6),
	Vector2i(11, 6),
	Vector2i(10, 7),
	Vector2i(11, 7),
	Vector2i(4, 6),
	Vector2i(0, 6),
	Vector2i(7, 7),
	Vector2i(8, 6),
	Vector2i(8, 7),
	Vector2i(9, 6),
	Vector2i(9, 7),
	Vector2i(9, 15),
	Vector2i(6, 8),
	Vector2i(7, 8),
	Vector2i(8, 8),
	Vector2i(9, 8),
	Vector2i(6, 9),
	Vector2i(7, 9),
	Vector2i(8, 9),
	Vector2i(9, 9),
]

const PLAYER_ONLY_SOLID_ATLAS_COORDS := [
	Vector2i(10, 5),
]

const ACTOR_ONLY_SOLID_ATLAS_COORDS := [
	Vector2i(10, 14),
]


static func is_walkable_tile(source_id: int, atlas_coords: Vector2i) -> bool:
	return source_id == WALKABLE_SOURCE_ID and WALKABLE_ATLAS_COORDS.has(atlas_coords)


static func is_player_only_solid_tile(source_id: int, atlas_coords: Vector2i) -> bool:
	return source_id == WALKABLE_SOURCE_ID and PLAYER_ONLY_SOLID_ATLAS_COORDS.has(atlas_coords)


static func is_actor_only_solid_tile(source_id: int, atlas_coords: Vector2i) -> bool:
	return source_id == WALKABLE_SOURCE_ID and ACTOR_ONLY_SOLID_ATLAS_COORDS.has(atlas_coords)
