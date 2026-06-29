extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const PLAYER_PATH := "Player"
const ROOM1_BLOCKER_PATH := "World/Room1Scene/Room/Blockers/LockedNorthDoor"
const ROOM4_BLOCKER_PATH := "World/Room4Scene/Room/Blockers/LockedSouthDoor"
const ROOM4_PATH := "World/Room4Scene"
const SHARED_BLOCKER_ID := "room_1_north_key_door"
const ROOM1_BLOCKER_POSITION := Vector2(120, 16)
const ROOM4_BLOCKER_POSITION := Vector2(120, 144)
const ROOM1_BLOCKER_BODY_POSITION := Vector2(8, 12)
const ROOM4_BLOCKER_BODY_POSITION := Vector2(8, 6)
const ROOM1_DOOR_APPROACH_POSITION := Vector2(128, 112)
const ROOM1_DOOR_TEST_MOTION := Vector2(0, -64)
const ROOM1_WALK_START_POSITION := Vector2(128, 112)
const WALK_TO_ROOM4_FRAME_LIMIT := 360
const ROOM1_EXPECTED_REGIONS := {
	"TopLeft": Rect2(96, 64, 8, 8),
	"TopRight": Rect2(104, 64, 8, 8),
	"BottomLeft": Rect2(96, 72, 8, 8),
	"BottomRight": Rect2(104, 72, 8, 8),
}
const ROOM4_EXPECTED_REGIONS := {
	"TopLeft": Rect2(112, 64, 8, 8),
	"TopRight": Rect2(120, 64, 8, 8),
	"BottomLeft": Rect2(112, 72, 8, 8),
	"BottomRight": Rect2(120, 72, 8, 8),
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
	if not await _check_opening_side(first_pass, ROOM1_BLOCKER_PATH, ROOM4_BLOCKER_PATH, "Room 1 north"):
		quit(1)
		return

	first_pass.queue_free()
	await process_frame

	var reload_after_room1 := _make_dungeon()
	await process_frame
	if not _check_pair_open(reload_after_room1):
		quit(1)
		return
	if int(inventory.call("get_keys")) != 1:
		push_error("Reloaded Room 1/4 paired lock spent another key.")
		quit(1)
		return

	reload_after_room1.queue_free()
	await process_frame
	dungeon_state.call("reset")
	inventory.call("set_counts", 0, 0, 0)

	var second_pass := _make_dungeon()
	await process_frame
	await process_frame

	if not _check_pair_setup(second_pass):
		quit(1)
		return
	if not await _check_opening_side(second_pass, ROOM4_BLOCKER_PATH, ROOM1_BLOCKER_PATH, "Room 4 south"):
		quit(1)
		return

	second_pass.queue_free()
	await process_frame

	var reload_after_room4 := _make_dungeon()
	await process_frame
	if not _check_pair_open(reload_after_room4):
		quit(1)
		return
	if int(inventory.call("get_keys")) != 1:
		push_error("Reloaded Room 1/4 paired lock spent another key after Room 4 opening.")
		quit(1)
		return

	reload_after_room4.queue_free()
	await process_frame
	dungeon_state.call("reset")
	inventory.call("set_counts", 0, 0, 0)

	if not await _check_room1_walk_unlocks_and_transitions():
		quit(1)
		return

	print("Room 1/4 paired key-locked door check passed.")
	quit()


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _check_pair_setup(dungeon: Node) -> bool:
	var room1_blocker := dungeon.get_node(ROOM1_BLOCKER_PATH)
	var room4_blocker := dungeon.get_node(ROOM4_BLOCKER_PATH)

	if not _check_room1_setup(room1_blocker):
		return false
	if not _check_room4_setup(room4_blocker):
		return false
	if room1_blocker.get("blocker_id") != SHARED_BLOCKER_ID:
		push_error("Room 1 north locked door should use shared blocker_id " + SHARED_BLOCKER_ID + ".")
		return false
	if room4_blocker.get("blocker_id") != SHARED_BLOCKER_ID:
		push_error("Room 4 south locked door should use shared blocker_id " + SHARED_BLOCKER_ID + ".")
		return false
	if not _check_closed(room1_blocker, "Room 1 north"):
		return false
	if not _check_closed(room4_blocker, "Room 4 south"):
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
	if not await _check_room1_door_motion(dungeon, true, label + " before opening"):
		return false

	inventory.call("set_counts", 0, 0, 2)
	if not bool(opener.call("try_open_with_key")):
		push_error(label + " locked door did not open with a key.")
		return false

	await process_frame
	await physics_frame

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
	if not await _check_room1_door_motion(dungeon, false, label + " after opening"):
		return false

	return true


func _check_pair_open(dungeon: Node) -> bool:
	var room1_blocker := dungeon.get_node(ROOM1_BLOCKER_PATH)
	var room4_blocker := dungeon.get_node(ROOM4_BLOCKER_PATH)
	if not _check_open(room1_blocker, "Room 1 north"):
		return false
	if not _check_open(room4_blocker, "Room 4 south"):
		return false

	return true


func _check_room1_setup(blocker: Node) -> bool:
	if (blocker as Node2D).position != ROOM1_BLOCKER_POSITION:
		push_error("Room 1 north locked door should be at " + str(ROOM1_BLOCKER_POSITION) + ", found " + str((blocker as Node2D).position) + ".")
		return false

	if not _check_horizontal_trigger(blocker, Vector2(8, 20), "Room 1 north"):
		return false
	if not _check_body_position(blocker, ROOM1_BLOCKER_BODY_POSITION, "Room 1 north"):
		return false
	if not _check_regions(blocker, ROOM1_EXPECTED_REGIONS):
		return false

	return true


func _check_room4_setup(blocker: Node) -> bool:
	if (blocker as Node2D).position != ROOM4_BLOCKER_POSITION:
		push_error("Room 4 south locked door should be at " + str(ROOM4_BLOCKER_POSITION) + ", found " + str((blocker as Node2D).position) + ".")
		return false

	if not _check_horizontal_trigger(blocker, Vector2(8, -4), "Room 4 south"):
		return false
	if not _check_body_position(blocker, ROOM4_BLOCKER_BODY_POSITION, "Room 4 south"):
		return false
	if not _check_regions(blocker, ROOM4_EXPECTED_REGIONS):
		return false

	return true


func _check_horizontal_trigger(blocker: Node, expected_position: Vector2, label: String) -> bool:
	var trigger_shape := blocker.get_node("UnlockTrigger/CollisionShape2D") as CollisionShape2D
	var rectangle := trigger_shape.shape as RectangleShape2D
	if rectangle == null:
		push_error(label + " locked door trigger should use a rectangle shape.")
		return false
	if rectangle.size != Vector2(16, 8):
		push_error(label + " locked door trigger should be a narrow 16 x 8 strip, found " + str(rectangle.size) + ".")
		return false
	if trigger_shape.position != expected_position:
		push_error(label + " locked door trigger should be at " + str(expected_position) + ", found " + str(trigger_shape.position) + ".")
		return false

	return true


func _check_body_position(blocker: Node, expected_position: Vector2, label: String) -> bool:
	var collision_shape := blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D
	if collision_shape.position != expected_position:
		push_error(label + " locked door body should be at " + str(expected_position) + ", found " + str(collision_shape.position) + ".")
		return false

	return true


func _check_room1_door_motion(dungeon: Node, should_hit: bool, label: String) -> bool:
	var player := dungeon.get_node(PLAYER_PATH) as CharacterBody2D
	player.position = ROOM1_DOOR_APPROACH_POSITION
	await physics_frame

	var hits_solid := player.test_move(player.global_transform, ROOM1_DOOR_TEST_MOTION)
	if should_hit and not hits_solid:
		push_error("Room 1 north locked door should block the player " + label + ".")
		return false
	if not should_hit and hits_solid:
		push_error("Room 1 north doorway should be passable " + label + ".")
		return false

	return true


func _check_room1_walk_unlocks_and_transitions() -> bool:
	var dungeon := _make_dungeon()
	await process_frame
	await process_frame

	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	inventory.call("set_counts", 0, 0, 1)
	dungeon_state.call("reset")

	var player := dungeon.get_node(PLAYER_PATH) as CharacterBody2D
	player.position = ROOM1_WALK_START_POSITION
	await physics_frame

	_set_key_pressed(KEY_UP, true)
	var frame_limit := WALK_TO_ROOM4_FRAME_LIMIT
	while frame_limit > 0:
		await physics_frame
		if int(dungeon.get("current_room_y")) == -1:
			_set_key_pressed(KEY_UP, false)
			if dungeon.call("_get_current_room_node") != dungeon.get_node(ROOM4_PATH):
				return _fail_walk_check(dungeon, "Room 1 north transition reached the wrong room.")
			dungeon.free()
			return true

		frame_limit -= 1

	_set_key_pressed(KEY_UP, false)
	return _fail_walk_check(dungeon, "Walking through the opened Room 1 north door did not transition to Room 4.")


func _set_key_pressed(keycode: Key, is_pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _fail_walk_check(dungeon: Node, message: String) -> bool:
	var player := dungeon.get_node(PLAYER_PATH) as Node2D
	var blocker := dungeon.get_node(ROOM1_BLOCKER_PATH)
	var blocker_collision := blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D
	push_error(
		message
		+ " player="
		+ str(player.position)
		+ " room=("
		+ str(int(dungeon.get("current_room_x")))
		+ ", "
		+ str(int(dungeon.get("current_room_y")))
		+ ") opened="
		+ str(bool(blocker.call("is_open")))
		+ " blocker_collision_disabled="
		+ str(blocker_collision.disabled)
	)
	dungeon.free()
	return false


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
