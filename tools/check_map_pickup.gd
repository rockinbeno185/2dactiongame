extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const MAP_PICKUP_PATH := NodePath("World/Room10Scene/Room/Pickups/MapPickup")
const ROOM10_COORDS := Vector2i(0, -3)
const ROOM10_PICKUP_POSITION := Vector2(200.0, 88.0)
const MAP_TEXTURE := "res://assets/placeholders/map.png"
const EXPECTED_VISIBLE_MINIMAP_CELLS := 12
const EXPECTED_VISIBLE_START_MENU_MAP_CELLS := 17
const FRAME_LIMIT := 180


func _initialize() -> void:
	_reset_autoloads()

	var dungeon := await _instantiate_dungeon()
	if dungeon == null:
		return

	if not _check_starting_state(dungeon):
		return
	if not _check_room10_map_placement(dungeon):
		return
	if not await _check_map_pickup_sequence(dungeon):
		return

	dungeon.free()
	var reloaded_dungeon := await _instantiate_dungeon()
	if reloaded_dungeon == null:
		return

	if not _check_map_stays_gone(reloaded_dungeon):
		return

	reloaded_dungeon.free()
	print("Map pickup check passed.")
	quit(0)


func _instantiate_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return null

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("item_pickup_hold_duration", 0.05)
	root.add_child(dungeon)
	await process_frame
	await physics_frame
	return dungeon


func _reset_autoloads() -> void:
	var inventory := root.get_node_or_null("InventoryState")
	if inventory != null:
		if inventory.has_method("set_counts"):
			inventory.call("set_counts", 0, 0, 0)
		if inventory.has_method("set_dungeon_items"):
			inventory.call("set_dungeon_items", false, false)
		if inventory.has_method("set_has_bow"):
			inventory.call("set_has_bow", false)
		if inventory.has_method("set_selected_secondary_item"):
			inventory.call("set_selected_secondary_item", "")

	var dungeon_state := root.get_node_or_null("DungeonState")
	if dungeon_state != null and dungeon_state.has_method("reset"):
		dungeon_state.call("reset")


func _check_starting_state(dungeon: Node) -> bool:
	var inventory := dungeon.get_node("/root/InventoryState")
	if bool(inventory.call("get_has_dungeon_map")):
		return _fail(dungeon, "Dungeon entry should not start with the map.")

	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	if _count_visible_minimap_cells(hud_layer) != 0:
		return _fail(dungeon, "Minimap rooms should stay hidden before collecting the map.")

	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	if (start_menu.get_node("StartMenuMapIcon") as Sprite2D).visible:
		return _fail(dungeon, "Start-menu map icon should stay hidden before collecting the map.")
	if _count_visible_start_menu_map_cells(start_menu) != 0:
		return _fail(dungeon, "Start-menu map rooms should stay hidden before collecting the map.")

	return true


func _check_room10_map_placement(dungeon: Node) -> bool:
	var pickup := dungeon.get_node_or_null(MAP_PICKUP_PATH) as Area2D
	if pickup == null:
		return _fail(dungeon, "Room 10 is missing the map pickup.")
	if pickup.position != ROOM10_PICKUP_POSITION:
		return _fail(dungeon, "Room 10 map should sit at local " + str(ROOM10_PICKUP_POSITION) + ".")
	if not pickup.visible:
		return _fail(dungeon, "Room 10 map should be fully visible before collection.")

	var sprite := pickup.get_node("Sprite") as Sprite2D
	if sprite.texture == null or sprite.texture.resource_path != MAP_TEXTURE:
		return _fail(dungeon, "Room 10 map pickup should use the provided map sprite.")

	return true


func _check_map_pickup_sequence(dungeon: Node) -> bool:
	dungeon.call("_move_to_room_coords", ROOM10_COORDS)
	await process_frame

	var pickup := dungeon.get_node(MAP_PICKUP_PATH) as Area2D
	var player := dungeon.get_node("Player") as CharacterBody2D
	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")

	if not pickup.visible:
		return _fail(dungeon, "Room 10 map should remain visible after entering Room 10.")

	player.position = pickup.global_position + Vector2(-24.0, 6.0)
	_press_key(KEY_RIGHT, true)

	var pickup_frame_limit := FRAME_LIMIT
	while not bool(inventory.call("get_has_dungeon_map")) and pickup_frame_limit > 0:
		await physics_frame
		pickup_frame_limit -= 1

	_press_key(KEY_RIGHT, false)

	if not bool(inventory.call("get_has_dungeon_map")):
		return _fail(dungeon, "Touching the Room 10 map should grant the dungeon map.")
	if not bool(dungeon_state.call("is_pickup_collected", "room_10_map")):
		return _fail(dungeon, "Map pickup collection should be remembered in DungeonState.")
	if pickup.visible:
		return _fail(dungeon, "Map pickup should hide immediately after collection.")
	if bool(dungeon.get("item_pickup_sequence_active")):
		return _fail(dungeon, "Map pickup should not start the item-get sequence.")
	if not bool(player.get("controls_enabled")) or bool(player.get("menu_paused")):
		return _fail(dungeon, "Map pickup should not pause player control.")
	if bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Map pickup should not switch to the item-get pose.")

	var held_sprite := player.get_node("ItemGetHeldItem") as Sprite2D
	if held_sprite.visible:
		return _fail(dungeon, "Player should not hold the map sprite above their head.")

	if not _check_map_reveal(dungeon):
		return false

	return true


func _check_map_reveal(dungeon: Node) -> bool:
	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	var visible_minimap_cells := _count_visible_minimap_cells(hud_layer)
	if visible_minimap_cells != EXPECTED_VISIBLE_MINIMAP_CELLS:
		return _fail(
			dungeon,
			"Collecting the map should reveal the minimap room cells. visible="
			+ str(visible_minimap_cells)
		)

	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var map_icon := start_menu.get_node("StartMenuMapIcon") as Sprite2D
	if not map_icon.visible or map_icon.texture.resource_path != MAP_TEXTURE:
		return _fail(dungeon, "Start menu should show the provided map icon after collection.")

	var visible_start_menu_cells := _count_visible_start_menu_map_cells(start_menu)
	if visible_start_menu_cells != EXPECTED_VISIBLE_START_MENU_MAP_CELLS:
		return _fail(
			dungeon,
			"Collecting the map should reveal the start-menu map cells. visible="
			+ str(visible_start_menu_cells)
		)

	return true


func _check_map_stays_gone(dungeon: Node) -> bool:
	var pickup := dungeon.get_node_or_null(MAP_PICKUP_PATH) as Area2D
	if pickup == null:
		return _fail(dungeon, "Reloaded dungeon is missing the map pickup.")
	if pickup.visible:
		return _fail(dungeon, "Collected map should stay gone when the dungeon scene reloads.")
	if bool(pickup.get("active")):
		return _fail(dungeon, "Collected map should not reactivate when the dungeon scene reloads.")

	return true


func _count_visible_minimap_cells(hud_layer: CanvasLayer) -> int:
	var visible_count := 0
	for child in hud_layer.get_children():
		if child is Sprite2D and child.name.begins_with("MinimapCell") and (child as Sprite2D).visible:
			visible_count += 1

	return visible_count


func _count_visible_start_menu_map_cells(start_menu: Node) -> int:
	var visible_count := 0
	for child in start_menu.get_children():
		if child is Sprite2D and child.name.begins_with("StartMenuMapCell") and (child as Sprite2D).visible:
			visible_count += 1

	return visible_count


func _fail(dungeon: Node, message: String) -> bool:
	push_error(message)
	if dungeon != null:
		dungeon.free()
	quit(1)
	return false


func _press_key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
