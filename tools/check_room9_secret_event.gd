extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const EVENT_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent")
const MESSAGE_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/Message")
const LEFT_FIRE_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/LeftFire")
const OLD_MAN_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/OldMan")
const RIGHT_FIRE_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/RightFire")
const ROOM8_COORDS := Vector2i(-1, -3)
const ROOM9_COORDS := Vector2i(-2, -3)
const EXPECTED_TEXT := "EASTMOST PENINSULAIS THE SECRET."
const EXPECTED_TOTAL_CHARACTERS := 32


func _initialize() -> void:
	var dungeon := _make_dungeon()
	await process_frame
	await process_frame

	var event := dungeon.get_node_or_null(EVENT_PATH)
	var message := dungeon.get_node_or_null(MESSAGE_PATH)
	var left_fire := dungeon.get_node_or_null(LEFT_FIRE_PATH) as Sprite2D
	var old_man := dungeon.get_node_or_null(OLD_MAN_PATH) as Sprite2D
	var right_fire := dungeon.get_node_or_null(RIGHT_FIRE_PATH) as Sprite2D

	if not _check_setup(event, message, left_fire, old_man, right_fire):
		quit(1)
		return

	event.call("appear")
	await create_timer(0.30).timeout
	if not _check_actors_visible(left_fire, old_man, right_fire, "after the appear poof"):
		quit(1)
		return
	if message.visible:
		push_error("Room 9 message should wait briefly after the actors appear.")
		quit(1)
		return

	await create_timer(2.25).timeout
	if not _check_actors_visible(left_fire, old_man, right_fire, "after the message finishes"):
		quit(1)
		return
	if not _check_message_revealed(message):
		quit(1)
		return

	dungeon.set("current_room_x", ROOM9_COORDS.x)
	dungeon.set("current_room_y", ROOM9_COORDS.y)
	event.call("sleep")
	await process_frame
	if not _check_exit_state(message, left_fire, old_man, right_fire):
		quit(1)
		return

	dungeon.set("current_room_x", ROOM8_COORDS.x)
	dungeon.set("current_room_y", ROOM8_COORDS.y)
	event.call("sleep")
	await process_frame
	if message.visible or int(message.get("visible_character_count")) != 0:
		push_error("Room 9 message should reset before Room 9 scrolls back in.")
		quit(1)
		return

	event.call("appear")
	await process_frame
	if message.visible or int(message.get("visible_character_count")) != 0:
		push_error("Room 9 message should start hidden on a repeat visit.")
		quit(1)
		return
	if left_fire.visible or old_man.visible or right_fire.visible:
		push_error("Room 9 actors should be hidden behind their repeat appear poofs.")
		quit(1)
		return

	dungeon.free()
	print("Room 9 secret event check passed.")
	quit(0)


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _check_setup(
	event: Node,
	message: Node,
	left_fire: Sprite2D,
	old_man: Sprite2D,
	right_fire: Sprite2D
) -> bool:
	if event == null:
		push_error("Room 9 is missing Room9SecretEvent.")
		return false
	if message == null:
		push_error("Room 9 is missing the secret message node.")
		return false
	if left_fire == null or old_man == null or right_fire == null:
		push_error("Room 9 is missing one or more draggable secret actor sprites.")
		return false
	if not event.is_in_group("room_enemy"):
		push_error("Room 9 secret event should be in the room_enemy group so transitions trigger it.")
		return false
	if not message.has_method("get_total_character_count"):
		push_error("Room 9 message should use the sprite-font message script.")
		return false
	if int(message.call("get_total_character_count")) != EXPECTED_TOTAL_CHARACTERS:
		push_error("Room 9 message character count changed unexpectedly.")
		return false
	if String("".join(message.get("lines"))) != EXPECTED_TEXT:
		push_error("Room 9 message text changed unexpectedly.")
		return false
	if message.position != Vector2(56, 40):
		push_error("Room 9 message should start at Vector2(56, 40), found " + str(message.position) + ".")
		return false
	if left_fire.position != Vector2(80, 72):
		push_error("Room 9 left fire should start at Vector2(80, 72), found " + str(left_fire.position) + ".")
		return false
	if old_man.position != Vector2(128, 72):
		push_error("Room 9 old man should start at Vector2(128, 72), found " + str(old_man.position) + ".")
		return false
	if right_fire.position != Vector2(176, 72):
		push_error("Room 9 right fire should start at Vector2(176, 72), found " + str(right_fire.position) + ".")
		return false
	if message.visible:
		push_error("Room 9 message should start hidden at runtime.")
		return false
	if left_fire.visible or old_man.visible or right_fire.visible:
		push_error("Room 9 actors should start hidden at runtime.")
		return false

	return true


func _check_actors_visible(
	left_fire: Sprite2D,
	old_man: Sprite2D,
	right_fire: Sprite2D,
	context: String
) -> bool:
	if not left_fire.visible or not old_man.visible or not right_fire.visible:
		push_error("Room 9 actors should be visible " + context + ".")
		return false

	return true


func _check_message_revealed(message: Node) -> bool:
	if not message.visible:
		push_error("Room 9 message should be visible after the typewriter finishes.")
		return false
	if int(message.get("visible_character_count")) != EXPECTED_TOTAL_CHARACTERS:
		push_error(
			"Room 9 message should reveal "
			+ str(EXPECTED_TOTAL_CHARACTERS)
			+ " characters, found "
			+ str(message.get("visible_character_count"))
			+ "."
		)
		return false

	return true


func _check_exit_state(
	message: Node,
	left_fire: Sprite2D,
	old_man: Sprite2D,
	right_fire: Sprite2D
) -> bool:
	if left_fire.visible or old_man.visible or right_fire.visible:
		push_error("Room 9 actors should disappear when leaving Room 9.")
		return false
	if not message.visible or int(message.get("visible_character_count")) != EXPECTED_TOTAL_CHARACTERS:
		push_error("Room 9 message should remain visible during the scroll out of Room 9.")
		return false

	return true
