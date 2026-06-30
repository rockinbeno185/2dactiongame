extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const COMPASS_PICKUP_PATH := NodePath("World/Room6Scene/Room/Pickups/CompassPickup")
const ROOM6_COORDS := Vector2i(1, -2)
const ROOM6_PICKUP_POSITION := Vector2(200.0, 88.0)
const COMPASS_TEXTURE := "res://assets/placeholders/compass.png"
const MINIMAP_TRIFORCE_MARKER_POSITION := Vector2(64.0, 24.0)
const START_MENU_TRIFORCE_MARKER_POSITION := Vector2(176.0, 111.0)
const COMPASS_RED_BOTTOM_RECT := Rect2(Vector2(24.0, 0.0), Vector2(8.0, 8.0))
const START_MENU_COMPASS_RED_CENTERED_RECT := Rect2(Vector2(16.0, 0.0), Vector2(8.0, 8.0))
const FRAME_LIMIT := 180


func _initialize() -> void:
	_reset_autoloads()

	var dungeon := await _instantiate_dungeon()
	if dungeon == null:
		return

	if not _check_starting_state(dungeon):
		return
	if not _check_room6_compass_placement(dungeon):
		return
	if not await _check_compass_pickup_sequence(dungeon):
		return

	dungeon.free()
	var reloaded_dungeon := await _instantiate_dungeon()
	if reloaded_dungeon == null:
		return

	if not _check_compass_stays_gone(reloaded_dungeon):
		return

	reloaded_dungeon.free()
	print("Compass pickup check passed.")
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
	if bool(inventory.call("get_has_dungeon_compass")):
		return _fail(dungeon, "Dungeon entry should not start with the compass.")

	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	if (hud_layer.get_node("CompassTriforceMarker") as Sprite2D).visible:
		return _fail(dungeon, "Minimap triforce marker should stay hidden before collecting the compass.")

	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	if (start_menu.get_node("StartMenuCompassTriforceMarker") as Sprite2D).visible:
		return _fail(dungeon, "Start-menu triforce marker should stay hidden before collecting the compass.")

	return true


func _check_room6_compass_placement(dungeon: Node) -> bool:
	var pickup := dungeon.get_node_or_null(COMPASS_PICKUP_PATH) as Area2D
	if pickup == null:
		return _fail(dungeon, "Room 6 is missing the compass pickup.")
	if pickup.position != ROOM6_PICKUP_POSITION:
		return _fail(dungeon, "Room 6 compass should sit at local " + str(ROOM6_PICKUP_POSITION) + ".")
	if not pickup.visible:
		return _fail(dungeon, "Room 6 compass should be fully visible before collection.")

	var sprite := pickup.get_node("Sprite") as Sprite2D
	if sprite.texture == null or sprite.texture.resource_path != COMPASS_TEXTURE:
		return _fail(dungeon, "Room 6 compass pickup should use the provided compass sprite.")

	return true


func _check_compass_pickup_sequence(dungeon: Node) -> bool:
	dungeon.call("_move_to_room_coords", ROOM6_COORDS)
	await process_frame

	var pickup := dungeon.get_node(COMPASS_PICKUP_PATH) as Area2D
	var player := dungeon.get_node("Player") as CharacterBody2D
	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")

	if not pickup.visible:
		return _fail(dungeon, "Room 6 compass should remain visible after entering Room 6.")

	player.position = pickup.global_position + Vector2(-24.0, 6.0)
	_press_key(KEY_RIGHT, true)

	var pickup_frame_limit := FRAME_LIMIT
	while not bool(inventory.call("get_has_dungeon_compass")) and pickup_frame_limit > 0:
		await physics_frame
		pickup_frame_limit -= 1

	_press_key(KEY_RIGHT, false)

	if not bool(inventory.call("get_has_dungeon_compass")):
		return _fail(dungeon, "Touching the Room 6 compass should grant the dungeon compass.")
	if not bool(dungeon_state.call("is_pickup_collected", "room_6_compass")):
		return _fail(dungeon, "Compass pickup collection should be remembered in DungeonState.")
	if pickup.visible:
		return _fail(dungeon, "Compass pickup should hide immediately after collection.")
	if bool(dungeon.get("item_pickup_sequence_active")):
		return _fail(dungeon, "Compass pickup should not start the item-get sequence.")
	if not bool(player.get("controls_enabled")) or bool(player.get("menu_paused")):
		return _fail(dungeon, "Compass pickup should not pause player control.")
	if bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Compass pickup should not switch to the item-get pose.")

	var held_sprite := player.get_node("ItemGetHeldItem") as Sprite2D
	if held_sprite.visible:
		return _fail(dungeon, "Player should not hold the compass sprite above their head.")

	if not _check_compass_markers(dungeon):
		return false

	return true


func _check_compass_markers(dungeon: Node) -> bool:
	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	var minimap_marker := hud_layer.get_node("CompassTriforceMarker") as Sprite2D
	if not minimap_marker.visible:
		return _fail(dungeon, "Minimap triforce marker should appear after collecting the compass.")
	if minimap_marker.position != MINIMAP_TRIFORCE_MARKER_POSITION:
		return _fail(dungeon, "Minimap triforce marker is in the wrong position.")
	if minimap_marker.region_rect != COMPASS_RED_BOTTOM_RECT:
		return _fail(dungeon, "Minimap triforce marker should use the red bottom-half marker frame.")

	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var compass_icon := start_menu.get_node("StartMenuCompassIcon") as Sprite2D
	if not compass_icon.visible or compass_icon.texture.resource_path != COMPASS_TEXTURE:
		return _fail(dungeon, "Start menu should show the provided compass icon after collection.")

	var start_menu_marker := start_menu.get_node("StartMenuCompassTriforceMarker") as Sprite2D
	if not start_menu_marker.visible:
		return _fail(dungeon, "Start-menu triforce marker should appear after collecting the compass.")
	if start_menu_marker.position != START_MENU_TRIFORCE_MARKER_POSITION:
		return _fail(dungeon, "Start-menu triforce marker is in the wrong position.")
	if start_menu_marker.region_rect != START_MENU_COMPASS_RED_CENTERED_RECT:
		return _fail(dungeon, "Start-menu triforce marker should use the centered red marker frame.")

	return true


func _check_compass_stays_gone(dungeon: Node) -> bool:
	var pickup := dungeon.get_node_or_null(COMPASS_PICKUP_PATH) as Area2D
	if pickup == null:
		return _fail(dungeon, "Reloaded dungeon is missing the compass pickup.")
	if pickup.visible:
		return _fail(dungeon, "Collected compass should stay gone when the dungeon scene reloads.")
	if bool(pickup.get("active")):
		return _fail(dungeon, "Collected compass should not reactivate when the dungeon scene reloads.")

	return true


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
