extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const ROOM5_SCENE_PATH := "res://scenes/first dungeon/rooms/Room_5.tscn"
const KEY_DROP_PATH := NodePath("World/Room5Scene/Room/KeyDrop")
const ROOM5_KEY_POSITION := Vector2(136.0, 56.0)
const FRAME_LIMIT := 180


class DummyEnemy:
	extends Node2D

	var defeated := false

	func is_defeated() -> bool:
		return defeated


func _initialize() -> void:
	_reset_inventory()

	if not await _check_dungeon_room5_key_setup():
		return
	if not await _check_room5_future_enemy_clear_flow():
		return

	print("Room 5 key drop check passed.")
	quit(0)


func _reset_inventory() -> void:
	var inventory := root.get_node_or_null("InventoryState")
	if inventory != null and inventory.has_method("set_counts"):
		inventory.call("set_counts", 0, 0, 0)


func _check_dungeon_room5_key_setup() -> bool:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return false

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	await process_frame
	await physics_frame

	var key_drop := dungeon.get_node_or_null(KEY_DROP_PATH) as Area2D
	if key_drop == null:
		return _fail(dungeon, "Room 5 is missing its room-clear key drop.")
	if key_drop.position != ROOM5_KEY_POSITION:
		return _fail(dungeon, "Room 5 key should sit at local " + str(ROOM5_KEY_POSITION) + ".")
	if key_drop.visible:
		return _fail(dungeon, "Room 5 key should stay hidden while the room has no enemies.")
	if bool(key_drop.get("active")):
		return _fail(dungeon, "Room 5 key should not be active while the room has no enemies.")
	if dungeon.get_node_or_null("World/Room5Scene/Room/Enemies") == null:
		return _fail(dungeon, "Room 5 should have an Enemies container for future clear checks.")

	dungeon.free()
	return true


func _check_room5_future_enemy_clear_flow() -> bool:
	var scene := load(ROOM5_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + ROOM5_SCENE_PATH + ".")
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

	var key_drop := room.get_node("Room/KeyDrop") as Area2D
	if key_drop.visible:
		return _fail(room, "Room 5 key should stay hidden before future enemies are defeated.")

	enemy_a.defeated = true
	await process_frame
	if key_drop.visible:
		return _fail(room, "Room 5 key should wait until every future enemy is defeated.")

	enemy_b.defeated = true
	if not await _wait_for_key_visible(key_drop):
		return _fail(room, "Room 5 key should appear after every future enemy is defeated.")

	room.free()
	return true


func _wait_for_key_visible(key_drop: CanvasItem) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if key_drop.visible:
			return true

		await process_frame
		frame_limit -= 1

	return false


func _fail(node: Node, message: String) -> bool:
	push_error(message)
	if node != null:
		node.free()
	quit(1)
	return false
