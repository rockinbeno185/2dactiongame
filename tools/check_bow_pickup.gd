extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const BOW_PICKUP_PATH := NodePath("World/Room18_sidescroller/Room/Pickups/BowPickup")
const ROOM18_COORDS := Vector2i(-2, -5)
const ROOM18_PICKUP_POSITION := Vector2(136.0, 88.0)
const STARTING_RUPEES := 20
const STARTING_BOMBS := 5
const BOW_REGION_RECT := Rect2(0.0, 0.0, 8.0, 16.0)
const FRAME_LIMIT := 180


class DummyEnemy:
	extends Node2D

	var process_ticks := 0

	func _ready() -> void:
		add_to_group("room_enemy")
		set_process(true)

	func _process(_delta: float) -> void:
		process_ticks += 1


func _initialize() -> void:
	_reset_autoloads()

	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	if float(dungeon.get("item_pickup_hold_duration")) != 1.0:
		_fail(dungeon, "Bow pickup hold duration should default to 1 second.")
		return
	dungeon.set("item_pickup_hold_duration", 0.05)
	root.add_child(dungeon)

	await process_frame
	await physics_frame

	if not _check_starting_inventory(dungeon):
		return
	if not _check_room18_bow_placement(dungeon):
		return
	if not await _check_bow_pickup_sequence(dungeon):
		return

	dungeon.free()
	print("Bow pickup check passed.")
	quit(0)


func _reset_autoloads() -> void:
	var inventory := root.get_node_or_null("InventoryState")
	if inventory != null:
		if inventory.has_method("set_counts"):
			inventory.call("set_counts", 0, 0, 0)
		if inventory.has_method("set_has_bow"):
			inventory.call("set_has_bow", false)
		if inventory.has_method("set_selected_secondary_item"):
			inventory.call("set_selected_secondary_item", "")

	var dungeon_state := root.get_node_or_null("DungeonState")
	if dungeon_state != null and dungeon_state.has_method("reset"):
		dungeon_state.call("reset")


func _check_starting_inventory(dungeon: Node) -> bool:
	var inventory := dungeon.get_node("/root/InventoryState")
	if int(inventory.call("get_rupees")) != STARTING_RUPEES:
		return _fail(dungeon, "Dungeon entry should now seed 20 rupees.")
	if int(inventory.call("get_bombs")) != STARTING_BOMBS:
		return _fail(dungeon, "Dungeon entry should still seed 5 bombs.")
	if bool(inventory.call("get_has_bow")):
		return _fail(dungeon, "Dungeon entry should not start with the bow.")
	if str(inventory.call("get_selected_secondary_item")) != "bomb":
		return _fail(dungeon, "Dungeon entry should keep bombs equipped before the bow pickup.")

	return true


func _check_room18_bow_placement(dungeon: Node) -> bool:
	var pickup := dungeon.get_node_or_null(BOW_PICKUP_PATH) as Area2D
	if pickup == null:
		return _fail(dungeon, "Room 18 is missing the bow pickup.")
	if pickup.position != ROOM18_PICKUP_POSITION:
		return _fail(dungeon, "Room 18 bow pickup should sit at local " + str(ROOM18_PICKUP_POSITION) + ".")
	if not pickup.visible:
		return _fail(dungeon, "Room 18 bow pickup should be visible before collection.")

	var sprite := pickup.get_node("Sprite") as Sprite2D
	if sprite.region_rect != BOW_REGION_RECT:
		return _fail(dungeon, "Room 18 pickup should display the bow-only HUD sprite region.")

	return true


func _check_bow_pickup_sequence(dungeon: Node) -> bool:
	dungeon.call("_move_to_room_coords", ROOM18_COORDS)
	await process_frame

	var pickup := dungeon.get_node(BOW_PICKUP_PATH) as Area2D
	var player := dungeon.get_node("Player") as CharacterBody2D
	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	var enemy := DummyEnemy.new()
	dungeon.add_child(enemy)
	await process_frame

	player.position = pickup.global_position + Vector2(-24.0, 6.0)
	_press_key(KEY_RIGHT, true)

	var pickup_frame_limit := FRAME_LIMIT
	while not bool(inventory.call("get_has_bow")) and pickup_frame_limit > 0:
		await physics_frame
		pickup_frame_limit -= 1

	_press_key(KEY_RIGHT, false)

	if not bool(inventory.call("get_has_bow")):
		return _fail(
			dungeon,
			"Touching the Room 18 pickup should grant the bow. "
			+ "player="
			+ str(player.global_position)
			+ " pickup="
			+ str(pickup.global_position)
			+ " monitoring="
			+ str(pickup.monitoring)
			+ " active="
			+ str(pickup.get("active"))
			+ " overlaps="
			+ str(_get_overlap_names(pickup))
			+ " player_layer="
			+ str(player.collision_layer)
			+ " pickup_mask="
			+ str(pickup.collision_mask)
		)
	if not bool(dungeon_state.call("is_pickup_collected", "room_18_bow")):
		return _fail(dungeon, "Bow pickup collection should be remembered in DungeonState.")
	if pickup.visible:
		return _fail(dungeon, "Bow pickup should hide immediately after collection.")
	if not bool(dungeon.get("item_pickup_sequence_active")):
		return _fail(dungeon, "Bow pickup should start the item-get sequence.")
	if bool(enemy.is_processing()):
		return _fail(dungeon, "Enemy processing should pause during the item-get hold.")
	if bool(player.get("controls_enabled")) or not bool(player.get("menu_paused")):
		return _fail(dungeon, "Player control should pause during the item-get hold.")
	if not bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Player should switch to the item-get pose.")

	var held_sprite := player.get_node("ItemGetHeldItem") as Sprite2D
	if not held_sprite.visible or held_sprite.region_rect != BOW_REGION_RECT:
		return _fail(dungeon, "Player should hold the bow sprite above their head.")

	var frame_limit := FRAME_LIMIT
	while bool(dungeon.get("item_pickup_sequence_active")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if bool(dungeon.get("item_pickup_sequence_active")):
		return _fail(dungeon, "Bow pickup item-get sequence did not finish.")
	if not bool(player.get("controls_enabled")) or bool(player.get("menu_paused")):
		return _fail(dungeon, "Player control should resume after the item-get hold.")
	if bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Player item-get pose should clear after the hold.")
	if not bool(enemy.is_processing()):
		return _fail(dungeon, "Enemy processing should resume after the item-get hold.")

	return true


func _fail(dungeon: Node, message: String) -> bool:
	push_error(message)
	if dungeon != null:
		dungeon.free()
	quit(1)
	return false


func _get_overlap_names(pickup: Area2D) -> Array[String]:
	var names: Array[String] = []
	for body in pickup.get_overlapping_bodies():
		names.append(body.name)

	return names


func _press_key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
