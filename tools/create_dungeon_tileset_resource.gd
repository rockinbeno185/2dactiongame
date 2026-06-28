extends SceneTree

const TILESET_PATH := "res://tilesets/dungeon_tileset_8x8.tres"
const TEXTURE_PATH := "res://assets/placeholders/dungeon_tileset.png"
const TILE_SIZE := Vector2i(8, 8)


func _initialize() -> void:
	var texture := load(TEXTURE_PATH)
	if texture == null:
		push_error("Missing tileset texture: " + TEXTURE_PATH)
		quit(1)
		return

	var tile_set := TileSet.new()
	tile_set.tile_size = TILE_SIZE

	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = TILE_SIZE
	source.use_texture_padding = false

	var columns := int(texture.get_width() / TILE_SIZE.x)
	var rows := int(texture.get_height() / TILE_SIZE.y)
	for y in range(rows):
		for x in range(columns):
			source.create_tile(Vector2i(x, y))

	tile_set.add_source(source, 0)

	var result := ResourceSaver.save(tile_set, TILESET_PATH)
	if result != OK:
		push_error("Could not save TileSet resource. Error: " + str(result))
		quit(1)
		return

	print("Wrote " + TILESET_PATH + " with " + str(columns * rows) + " tiles.")
	quit()
