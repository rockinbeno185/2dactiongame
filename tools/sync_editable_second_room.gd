extends SceneTree

const EDITABLE_SCENE_PATH := "res://scenes/first dungeon/editable rooms/editable_second_room.tscn"
const PLAYABLE_SCENE_PATH := "res://scenes/first dungeon/rooms/second_room.tscn"


func _initialize() -> void:
	var editable_scene := load(EDITABLE_SCENE_PATH) as PackedScene
	var playable_scene := load(PLAYABLE_SCENE_PATH) as PackedScene
	if editable_scene == null or playable_scene == null:
		push_error("Could not load editable or playable second-room scene.")
		quit(1)
		return

	var editable_root := editable_scene.instantiate()
	var playable_root := playable_scene.instantiate()

	var ground_tiles := editable_root.get_node_or_null("GroundTiles") as TileMapLayer
	var overhead_tiles := editable_root.get_node_or_null("OverheadTiles") as TileMapLayer
	var room := playable_root.get_node("Room") as Node2D
	if ground_tiles == null or overhead_tiles == null or room == null:
		push_error("Could not find GroundTiles, OverheadTiles, or Room for second-room sync.")
		quit(1)
		return

	_replace_child(room, "Tiles", _make_layer_copy(ground_tiles, "Tiles", 0), playable_root)
	_replace_child(room, "OverheadTiles", _make_layer_copy(overhead_tiles, "OverheadTiles", 20), playable_root)

	var packed := PackedScene.new()
	var pack_result := packed.pack(playable_root)
	if pack_result != OK:
		push_error("Could not pack playable second-room scene. Error: " + str(pack_result))
		quit(1)
		return

	var save_result := ResourceSaver.save(packed, PLAYABLE_SCENE_PATH)
	if save_result != OK:
		push_error("Could not save playable second-room scene. Error: " + str(save_result))
		quit(1)
		return

	editable_root.free()
	playable_root.free()
	print("Synced painted room into " + PLAYABLE_SCENE_PATH + ".")
	quit()


func _make_layer_copy(source_tiles: TileMapLayer, layer_name: String, z_index: int) -> TileMapLayer:
	var layer := source_tiles.duplicate()
	layer.name = layer_name
	layer.visible = true
	layer.z_index = z_index
	layer.position = Vector2.ZERO
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return layer


func _replace_child(parent: Node, child_name: String, replacement: Node, scene_owner: Node) -> void:
	var existing := parent.get_node_or_null(child_name)
	if existing != null:
		var existing_index := existing.get_index()
		parent.remove_child(existing)
		existing.queue_free()
		parent.add_child(replacement)
		parent.move_child(replacement, existing_index)
	else:
		parent.add_child(replacement)

	_set_owner_recursive(replacement, scene_owner)


func _set_owner_recursive(node: Node, scene_owner: Node) -> void:
	node.owner = scene_owner
	for child in node.get_children():
		_set_owner_recursive(child, scene_owner)
