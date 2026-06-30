extends SceneTree

const ROOM_SCENE_PATH := "res://scenes/first dungeon/rooms/room_8.tscn"
const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const PUSH_BLOCK_PATH := "Room/Interactables/Room8PushBlock"
const EVENT_DOOR_PATH := "Room/Blockers/LockedWestEventDoor"
const DUNGEON_EVENT_DOOR_PATH := "World/Room8Scene/Room/Blockers/LockedWestEventDoor"
const EVENT_BLOCKER_ID := "room_8_west_push_block_door"
const ROOM8_COORDS := Vector2i(-1, -3)
const ROOM9_COORDS := Vector2i(-2, -3)
const ROOM10_COORDS := Vector2i(0, -3)
const FRAME_LIMIT := 120
const EXPECTED_SLIDE_DURATION := 0.52
const EXPECTED_BLOCK_REGIONS := {
	"TopLeft": Rect2(64, 80, 8, 8),
	"TopRight": Rect2(72, 80, 8, 8),
	"BottomLeft": Rect2(64, 88, 8, 8),
	"BottomRight": Rect2(72, 88, 8, 8),
}
const EXPECTED_DOOR_REGIONS := {
	"TopLeft": Rect2(48, 80, 8, 8),
	"TopRight": Rect2(56, 80, 8, 8),
	"BottomLeft": Rect2(48, 88, 8, 8),
	"BottomRight": Rect2(56, 88, 8, 8),
}


func _initialize() -> void:
	var room := _make_room()
	await process_frame
	await process_frame

	if not _check_setup(room):
		quit(1)
		return

	if not await _check_push_opens_door(room):
		quit(1)
		return
	room.free()

	if not await _check_open_west_door_transitions_to_room9():
		quit(1)
		return
	if not await _check_open_east_door_transitions_to_room10():
		quit(1)
		return

	print("Room 8 push-block west door check passed.")
	quit(0)


func _make_room() -> Node:
	var dungeon_state := root.get_node_or_null("DungeonState")
	if dungeon_state != null and dungeon_state.has_method("reset"):
		dungeon_state.call("reset")

	var scene := load(ROOM_SCENE_PATH) as PackedScene
	var room := scene.instantiate()
	root.add_child(room)
	return room


func _check_setup(room: Node) -> bool:
	var block := room.get_node_or_null(PUSH_BLOCK_PATH) as Node2D
	var door := room.get_node_or_null(EVENT_DOOR_PATH) as Node2D
	if block == null:
		return _fail(room, "Room 8 is missing its push block.")
	if door == null:
		return _fail(room, "Room 8 is missing its west event door.")

	if block.position != Vector2(112, 80):
		push_error("Room 8 push block should start at Vector2(112, 80), found " + str(block.position) + ".")
		return false
	if not bool(block.get("can_push_left")) or not bool(block.get("can_push_right")):
		push_error("Room 8 push block should be horizontally pushable.")
		return false
	if not bool(block.get("can_push_up")) or not bool(block.get("can_push_down")):
		push_error("Room 8 push block should be vertically pushable.")
		return false
	if not bool(block.get("single_use")):
		push_error("Room 8 push block should stop after one full-block shove.")
		return false
	if not is_equal_approx(float(block.get("slide_duration")), EXPECTED_SLIDE_DURATION):
		push_error("Room 8 push block slide duration should be " + str(EXPECTED_SLIDE_DURATION) + ", found " + str(block.get("slide_duration")) + ".")
		return false

	for sprite_name in EXPECTED_BLOCK_REGIONS.keys():
		var sprite := block.get_node(sprite_name) as Sprite2D
		if sprite.region_rect != EXPECTED_BLOCK_REGIONS[sprite_name]:
			push_error(sprite_name + " block region should be " + str(EXPECTED_BLOCK_REGIONS[sprite_name]) + ", found " + str(sprite.region_rect) + ".")
			return false

	if door.position != Vector2(16, 80):
		push_error("Room 8 west event door should be at Vector2(16, 80), found " + str(door.position) + ".")
		return false
	if door.get("blocker_id") != EVENT_BLOCKER_ID:
		push_error("Room 8 west event door should use blocker_id " + EVENT_BLOCKER_ID + ".")
		return false
	if bool(door.get("starts_open")):
		push_error("Room 8 west event door should start closed.")
		return false
	if bool(door.get("requires_key")):
		push_error("Room 8 west event door should not require a key.")
		return false
	if bool(door.get("open_on_player_touch")):
		push_error("Room 8 west event door should not open from player touch.")
		return false

	for sprite_name in EXPECTED_DOOR_REGIONS.keys():
		var sprite := door.get_node("Visuals/" + sprite_name) as Sprite2D
		if sprite.region_rect != EXPECTED_DOOR_REGIONS[sprite_name]:
			push_error(sprite_name + " door region should be " + str(EXPECTED_DOOR_REGIONS[sprite_name]) + ", found " + str(sprite.region_rect) + ".")
			return false

	return _check_closed(door, "Room 8 west event door initial state")


func _check_push_opens_door(room: Node) -> bool:
	var block := room.get_node(PUSH_BLOCK_PATH) as Node2D
	var door := room.get_node(EVENT_DOOR_PATH)
	var player := _make_player(Vector2(106, 88))
	root.add_child(player)
	await physics_frame
	await physics_frame

	var event := InputEventKey.new()
	event.keycode = KEY_RIGHT
	event.pressed = true
	Input.parse_input_event(event)

	var frame_limit := FRAME_LIMIT
	while frame_limit > 0 and not bool(door.call("is_open")):
		await physics_frame
		frame_limit -= 1

	event = InputEventKey.new()
	event.keycode = KEY_RIGHT
	event.pressed = false
	Input.parse_input_event(event)

	player.free()

	if not bool(door.call("is_open")):
		return _fail(room, "Room 8 west event door did not open after the block moved.")
	if block.position != Vector2(128, 80):
		push_error("Room 8 push block should move one 16px block to Vector2(128, 80), found " + str(block.position) + ".")
		return false

	return true


func _check_open_west_door_transitions_to_room9() -> bool:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	await process_frame
	await process_frame

	dungeon.call("_move_to_room_coords", ROOM8_COORDS)
	var door := dungeon.get_node(DUNGEON_EVENT_DOOR_PATH)
	door.call("set_open", true, false)
	await physics_frame
	await physics_frame

	var player := dungeon.get_node("Player") as Node2D
	player.position = Vector2(12, 144)

	var event := InputEventKey.new()
	event.keycode = KEY_LEFT
	event.pressed = true
	Input.parse_input_event(event)

	var transitioned := await _wait_for_room_coords(dungeon, ROOM9_COORDS)

	event.pressed = false
	Input.parse_input_event(event)

	if not transitioned:
		return _fail(dungeon, "Opened Room 8 west door should let Link scroll into Room 9.")

	await physics_frame
	await physics_frame
	if _player_movement_blocked(player, Vector2.LEFT * 4.0):
		return _fail(dungeon, "Link should not be trapped in Room 9's east doorway after entering from Room 8.")

	dungeon.free()
	return true


func _check_open_east_door_transitions_to_room10() -> bool:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	await process_frame
	await process_frame

	dungeon.call("_move_to_room_coords", ROOM8_COORDS)
	await physics_frame
	await physics_frame

	var player := dungeon.get_node("Player") as Node2D
	player.position = Vector2(244, 144)

	var event := InputEventKey.new()
	event.keycode = KEY_RIGHT
	event.pressed = true
	Input.parse_input_event(event)

	var transitioned := await _wait_for_room_coords(dungeon, ROOM10_COORDS)

	event.pressed = false
	Input.parse_input_event(event)

	if not transitioned:
		var current_coords := Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y")))
		return _fail(
			dungeon,
			"Room 8 east doorway should stay passable when it is visibly open. Current room "
			+ str(current_coords)
			+ ", player "
			+ str(player.position)
			+ "."
		)

	dungeon.free()
	return true


func _make_player(player_position: Vector2) -> CharacterBody2D:
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.position = player_position

	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 12)

	var collision := CollisionShape2D.new()
	collision.shape = shape
	player.add_child(collision)
	return player


func _check_closed(door: Node, label: String) -> bool:
	if bool(door.call("is_open")):
		push_error(label + " should be closed.")
		return false
	if not door.get_node("Visuals").visible:
		push_error(label + " visuals should be visible while closed.")
		return false
	if (door.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " collision should be enabled while closed.")
		return false

	return true


func _wait_for_room_coords(dungeon: Node, expected_coords: Vector2i) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		var current_coords := Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y")))
		if current_coords == expected_coords and not bool(dungeon.get("transitioning")):
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _player_movement_blocked(player: Node2D, motion: Vector2) -> bool:
	var character := player as CharacterBody2D
	if character == null:
		return false

	return character.test_move(character.global_transform, motion)


func _fail(room: Node, message: String) -> bool:
	push_error(message)
	room.free()
	return false
