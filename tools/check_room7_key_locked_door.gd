extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const BLOCKER_PATH := "World/Room7Scene/Room/Blockers/LockedNorthDoor"
const BLOCKER_ID := "room_7_north_key_door"


func _initialize() -> void:
	var dungeon := _make_dungeon()
	await process_frame
	await process_frame

	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	inventory.call("set_counts", 0, 0, 0)
	dungeon_state.call("reset")

	var blocker := dungeon.get_node(BLOCKER_PATH)
	if not _check_trigger_shape(blocker):
		quit(1)
		return
	if not _check_closed(blocker):
		quit(1)
		return

	if bool(blocker.call("try_open_with_key")):
		push_error("Room 7 locked door opened without a key.")
		quit(1)
		return

	if not _check_closed(blocker):
		quit(1)
		return

	inventory.call("set_counts", 0, 0, 2)
	if not bool(blocker.call("try_open_with_key")):
		push_error("Room 7 locked door did not open with a key.")
		quit(1)
		return

	await process_frame

	if int(inventory.call("get_keys")) != 1:
		push_error("Room 7 locked door did not spend exactly one key.")
		quit(1)
		return
	if not _check_open(blocker):
		quit(1)
		return
	if not bool(dungeon_state.call("is_blocker_open", BLOCKER_ID)):
		push_error("Room 7 locked door open state was not remembered.")
		quit(1)
		return

	dungeon.queue_free()
	await process_frame

	var reloaded_dungeon := _make_dungeon()
	var reloaded_blocker := reloaded_dungeon.get_node(BLOCKER_PATH)
	await process_frame

	if not _check_open(reloaded_blocker):
		quit(1)
		return
	if int(inventory.call("get_keys")) != 1:
		push_error("Reloaded open door spent another key.")
		quit(1)
		return

	print("Room 7 key-locked door check passed.")
	quit()


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _check_closed(blocker: Node) -> bool:
	if bool(blocker.call("is_open")):
		push_error("Room 7 locked door should be closed.")
		return false
	if not blocker.get_node("Visuals").visible:
		push_error("Room 7 locked door visuals should be visible while closed.")
		return false
	if (blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error("Room 7 locked door collision should be enabled while closed.")
		return false

	return true


func _check_trigger_shape(blocker: Node) -> bool:
	var trigger_shape := blocker.get_node("UnlockTrigger/CollisionShape2D") as CollisionShape2D
	var rectangle := trigger_shape.shape as RectangleShape2D
	if rectangle == null:
		push_error("Room 7 locked door trigger should use a rectangle shape.")
		return false
	if rectangle.size != Vector2(16, 8):
		push_error("Room 7 locked door trigger should be a narrow 16 x 8 strip, found " + str(rectangle.size) + ".")
		return false
	if trigger_shape.position != Vector2(8, 20):
		push_error("Room 7 locked door trigger should sit just below the door, found " + str(trigger_shape.position) + ".")
		return false

	return true


func _check_open(blocker: Node) -> bool:
	if not bool(blocker.call("is_open")):
		push_error("Room 7 locked door should be open.")
		return false
	if blocker.get_node("Visuals").visible:
		push_error("Room 7 locked door visuals should be hidden while open.")
		return false
	if not (blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error("Room 7 locked door collision should be disabled while open.")
		return false

	return true
