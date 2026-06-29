extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const ROOM16_SCENE_PATH := "res://scenes/first dungeon/rooms/Room_16.tscn"
const ROOM12_KEY_PATH := NodePath("World/Room12scene/Room/Pickups/KeyPickup")
const ROOM16_KEY_PATH := NodePath("World/Room16/Room/KeyDrop")
const ROOM16_GORIYA_PATH := NodePath("World/Room16/Room/Enemies/GoriyaTest")
const ROOM12_COORDS := Vector2i(2, -3)
const ROOM12_KEY_POSITION := Vector2(168.0, 136.0)
const ROOM16_KEY_POSITION := Vector2(136.0, 56.0)
const ROOM16_GORIYA_POSITION := Vector2(88.0, 104.0)
const GORIYA_DEAD_STATE := 6
const FRAME_LIMIT := 180


class DummyEnemy:
	extends Node2D

	var defeated := false

	func is_defeated() -> bool:
		return defeated


func _initialize() -> void:
	_reset_inventory()

	if not await _check_dungeon_key_setup():
		return
	if not await _check_room16_future_enemy_clear_flow():
		return
	if not await _check_room12_key_pickup():
		return

	print("Room 16 and Room 12 key checks passed.")
	quit(0)


func _reset_inventory() -> void:
	var inventory := root.get_node_or_null("InventoryState")
	if inventory != null and inventory.has_method("set_counts"):
		inventory.call("set_counts", 0, 0, 0)


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return null

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _check_dungeon_key_setup() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false

	await process_frame
	await physics_frame

	var room16_key := dungeon.get_node_or_null(ROOM16_KEY_PATH) as Area2D
	if room16_key == null:
		return _fail(dungeon, "Room 16 is missing its room-clear key drop.")
	if room16_key.position != ROOM16_KEY_POSITION:
		return _fail(dungeon, "Room 16 key should sit at local " + str(ROOM16_KEY_POSITION) + ".")
	if room16_key.visible:
		return _fail(dungeon, "Room 16 key should stay hidden while the room has no enemies.")
	if bool(room16_key.get("active")):
		return _fail(dungeon, "Room 16 key should not be active while its Goriya is undefeated.")

	var goriya := dungeon.get_node_or_null(ROOM16_GORIYA_PATH) as Node2D
	if goriya == null:
		return _fail(dungeon, "Room 16 is missing its placed Goriya enemy.")
	if not goriya.scene_file_path.ends_with("goriya.tscn"):
		return _fail(dungeon, "Room 16 GoriyaTest should instance the reusable goriya scene.")
	if goriya.position != ROOM16_GORIYA_POSITION:
		return _fail(dungeon, "Room 16 Goriya should sit at local " + str(ROOM16_GORIYA_POSITION) + ".")
	if goriya.visible:
		return _fail(dungeon, "Room 16 Goriya should stay hidden before Room 16 is active.")

	var room12_key := dungeon.get_node_or_null(ROOM12_KEY_PATH) as Area2D
	if room12_key == null:
		return _fail(dungeon, "Room 12 is missing its automatic key pickup.")
	if room12_key.position != ROOM12_KEY_POSITION:
		return _fail(dungeon, "Room 12 key should sit at local " + str(ROOM12_KEY_POSITION) + ".")
	if not room12_key.visible:
		return _fail(dungeon, "Room 12 key should be visible without defeating enemies.")
	if not bool(room12_key.get("active")):
		return _fail(dungeon, "Room 12 key should be active without defeating enemies.")

	dungeon.free()
	return true


func _check_room16_future_enemy_clear_flow() -> bool:
	var scene := load(ROOM16_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + ROOM16_SCENE_PATH + ".")
		quit(1)
		return false

	var room := scene.instantiate()
	var enemies := room.get_node("Room/Enemies")
	var enemy_a := DummyEnemy.new()
	var enemy_b := DummyEnemy.new()
	enemies.add_child(enemy_a)
	enemies.add_child(enemy_b)
	root.add_child(room)
	await process_frame
	await physics_frame

	_mark_placed_goriyas_defeated(enemies)

	var key_drop := room.get_node("Room/KeyDrop") as Area2D
	if key_drop.visible:
		return _fail(room, "Room 16 key should stay hidden before future enemies are defeated.")

	enemy_a.defeated = true
	await process_frame
	if key_drop.visible:
		return _fail(room, "Room 16 key should wait until every future enemy is defeated.")

	enemy_b.defeated = true
	if not await _wait_for_key_visible(key_drop):
		return _fail(room, "Room 16 key should appear after every future enemy is defeated.")

	room.free()
	return true


func _check_room12_key_pickup() -> bool:
	_reset_inventory()
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false

	await process_frame
	await physics_frame

	var inventory := dungeon.get_node("/root/InventoryState")
	var player := dungeon.get_node("Player") as CharacterBody2D
	dungeon.call("_move_to_room_coords", ROOM12_COORDS)
	await process_frame

	var key_pickup := dungeon.get_node(ROOM12_KEY_PATH) as Area2D
	player.position = key_pickup.global_position
	if not await _wait_for_key_count(inventory, 1):
		return _fail(dungeon, "Walking over the Room 12 key did not add one HUD key.")
	if key_pickup.visible:
		return _fail(dungeon, "Room 12 key stayed visible after pickup.")

	dungeon.free()
	return true


func _wait_for_key_visible(key_drop: CanvasItem) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if key_drop.visible:
			return true

		await process_frame
		frame_limit -= 1

	return false


func _wait_for_key_count(inventory: Node, expected_keys: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if int(inventory.call("get_keys")) == expected_keys:
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _mark_placed_goriyas_defeated(enemies: Node) -> void:
	for child in enemies.get_children():
		if child.name.begins_with("GoriyaTest"):
			child.set("state", GORIYA_DEAD_STATE)


func _fail(node: Node, message: String) -> bool:
	push_error(message)
	if node != null:
		node.free()
	quit(1)
	return false
