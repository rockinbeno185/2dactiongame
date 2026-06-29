extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const ROOM16_BLOCKER_PATH := "World/Room16/Room/Blockers/LockedWestDoor"
const ROOM17_BLOCKER_PATH := "World/Room17/Room/Blockers/LockedEastDoor"
const SHARED_BLOCKER_ID := "room_16_west_key_door"
const ROOM16_BLOCKER_POSITION := Vector2(16, 80)
const ROOM17_BLOCKER_POSITION := Vector2(224, 80)
const ROOM16_EXPECTED_REGIONS := {
	"TopLeft": Rect2(0, 80, 8, 8),
	"TopRight": Rect2(8, 80, 8, 8),
	"BottomLeft": Rect2(0, 88, 8, 8),
	"BottomRight": Rect2(8, 88, 8, 8),
}
const ROOM17_EXPECTED_REGIONS := {
	"TopLeft": Rect2(16, 80, 8, 8),
	"TopRight": Rect2(24, 80, 8, 8),
	"BottomLeft": Rect2(16, 88, 8, 8),
	"BottomRight": Rect2(24, 88, 8, 8),
}


func _initialize() -> void:
	var first_pass := _make_dungeon()
	await process_frame
	await process_frame

	var inventory := first_pass.get_node("/root/InventoryState")
	var dungeon_state := first_pass.get_node("/root/DungeonState")
	inventory.call("set_counts", 0, 0, 0)
	dungeon_state.call("reset")

	if not _check_pair_setup(first_pass):
		quit(1)
		return
	if not await _check_opening_side(first_pass, ROOM16_BLOCKER_PATH, ROOM17_BLOCKER_PATH, "Room 16 west"):
		quit(1)
		return

	first_pass.queue_free()
	await process_frame

	var reload_after_room16 := _make_dungeon()
	await process_frame
	if not _check_pair_open(reload_after_room16):
		quit(1)
		return
	if int(inventory.call("get_keys")) != 1:
		push_error("Reloaded Room 16/17 paired lock spent another key.")
		quit(1)
		return

	reload_after_room16.queue_free()
	await process_frame
	dungeon_state.call("reset")
	inventory.call("set_counts", 0, 0, 0)

	var second_pass := _make_dungeon()
	await process_frame
	await process_frame

	if not _check_pair_setup(second_pass):
		quit(1)
		return
	if not await _check_opening_side(second_pass, ROOM17_BLOCKER_PATH, ROOM16_BLOCKER_PATH, "Room 17 east"):
		quit(1)
		return

	second_pass.queue_free()
	await process_frame

	var reload_after_room17 := _make_dungeon()
	await process_frame
	if not _check_pair_open(reload_after_room17):
		quit(1)
		return
	if int(inventory.call("get_keys")) != 1:
		push_error("Reloaded Room 16/17 paired lock spent another key after Room 17 opening.")
		quit(1)
		return

	print("Room 16/17 paired key-locked door check passed.")
	quit()


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _check_pair_setup(dungeon: Node) -> bool:
	var room16_blocker := dungeon.get_node(ROOM16_BLOCKER_PATH)
	var room17_blocker := dungeon.get_node(ROOM17_BLOCKER_PATH)

	if not _check_room16_setup(room16_blocker):
		return false
	if not _check_room17_setup(room17_blocker):
		return false
	if room16_blocker.get("blocker_id") != SHARED_BLOCKER_ID:
		push_error("Room 16 west locked door should use shared blocker_id " + SHARED_BLOCKER_ID + ".")
		return false
	if room17_blocker.get("blocker_id") != SHARED_BLOCKER_ID:
		push_error("Room 17 east locked door should use shared blocker_id " + SHARED_BLOCKER_ID + ".")
		return false
	if not _check_closed(room16_blocker, "Room 16 west"):
		return false
	if not _check_closed(room17_blocker, "Room 17 east"):
		return false

	return true


func _check_opening_side(dungeon: Node, opening_path: NodePath, paired_path: NodePath, label: String) -> bool:
	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	var opener := dungeon.get_node(opening_path)
	var paired := dungeon.get_node(paired_path)

	if bool(opener.call("try_open_with_key")):
		push_error(label + " locked door opened without a key.")
		return false
	if not _check_closed(opener, label):
		return false
	if not _check_closed(paired, "paired " + label):
		return false

	inventory.call("set_counts", 0, 0, 2)
	if not bool(opener.call("try_open_with_key")):
		push_error(label + " locked door did not open with a key.")
		return false

	await process_frame

	if int(inventory.call("get_keys")) != 1:
		push_error(label + " locked door did not spend exactly one key.")
		return false
	if not _check_open(opener, label):
		return false
	if not _check_open(paired, "paired " + label):
		return false
	if not bool(dungeon_state.call("is_blocker_open", SHARED_BLOCKER_ID)):
		push_error(label + " locked door open state was not remembered.")
		return false

	return true


func _check_pair_open(dungeon: Node) -> bool:
	var room16_blocker := dungeon.get_node(ROOM16_BLOCKER_PATH)
	var room17_blocker := dungeon.get_node(ROOM17_BLOCKER_PATH)
	if not _check_open(room16_blocker, "Room 16 west"):
		return false
	if not _check_open(room17_blocker, "Room 17 east"):
		return false

	return true


func _check_room16_setup(blocker: Node) -> bool:
	if (blocker as Node2D).position != ROOM16_BLOCKER_POSITION:
		push_error("Room 16 west locked door should be at " + str(ROOM16_BLOCKER_POSITION) + ", found " + str((blocker as Node2D).position) + ".")
		return false

	if not _check_vertical_trigger(blocker, Vector2(20, 8), "Room 16 west"):
		return false
	if not _check_regions(blocker, ROOM16_EXPECTED_REGIONS):
		return false

	return true


func _check_room17_setup(blocker: Node) -> bool:
	if (blocker as Node2D).position != ROOM17_BLOCKER_POSITION:
		push_error("Room 17 east locked door should be at " + str(ROOM17_BLOCKER_POSITION) + ", found " + str((blocker as Node2D).position) + ".")
		return false

	if not _check_vertical_trigger(blocker, Vector2(-4, 8), "Room 17 east"):
		return false
	if not _check_regions(blocker, ROOM17_EXPECTED_REGIONS):
		return false

	return true


func _check_vertical_trigger(blocker: Node, expected_position: Vector2, label: String) -> bool:
	var trigger_shape := blocker.get_node("UnlockTrigger/CollisionShape2D") as CollisionShape2D
	var rectangle := trigger_shape.shape as RectangleShape2D
	if rectangle == null:
		push_error(label + " locked door trigger should use a rectangle shape.")
		return false
	if rectangle.size != Vector2(8, 16):
		push_error(label + " locked door trigger should be a narrow 8 x 16 strip, found " + str(rectangle.size) + ".")
		return false
	if trigger_shape.position != expected_position:
		push_error(label + " locked door trigger should be at " + str(expected_position) + ", found " + str(trigger_shape.position) + ".")
		return false

	return true


func _check_regions(blocker: Node, expected_regions: Dictionary) -> bool:
	for sprite_name in expected_regions.keys():
		var sprite := blocker.get_node("Visuals/" + sprite_name) as Sprite2D
		if sprite.region_rect != expected_regions[sprite_name]:
			push_error(sprite_name + " region should be " + str(expected_regions[sprite_name]) + ", found " + str(sprite.region_rect) + ".")
			return false

	return true


func _check_closed(blocker: Node, label: String) -> bool:
	if bool(blocker.call("is_open")):
		push_error(label + " locked door should be closed.")
		return false
	if not blocker.get_node("Visuals").visible:
		push_error(label + " locked door visuals should be visible while closed.")
		return false
	if (blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " locked door collision should be enabled while closed.")
		return false

	return true


func _check_open(blocker: Node, label: String) -> bool:
	if not bool(blocker.call("is_open")):
		push_error(label + " locked door should be open.")
		return false
	if blocker.get_node("Visuals").visible:
		push_error(label + " locked door visuals should be hidden while open.")
		return false
	if not (blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " locked door collision should be disabled while open.")
		return false

	return true
