extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const EVENT_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent")
const MESSAGE_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/Message")
const LEFT_FIRE_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/LeftFire")
const OLD_MAN_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/OldMan")
const RIGHT_FIRE_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/RightFire")
const EVENT_SOLIDS_PATH := NodePath("World/Room9Scene/Room/Events/Room9SecretEvent/EventSolids")
const ROOM9_SCENE_PATH := NodePath("World/Room9Scene")
const ROOM8_COORDS := Vector2i(-1, -3)
const ROOM9_COORDS := Vector2i(-2, -3)
const ROOM9_EAST_ENTRY_POSITION := Vector2(248.0, 80.0)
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
	var event_solids := dungeon.get_node_or_null(EVENT_SOLIDS_PATH) as StaticBody2D
	var room9 := dungeon.get_node_or_null(ROOM9_SCENE_PATH)

	if not _check_setup(event, message, left_fire, old_man, right_fire):
		quit(1)
		return
	if not _check_collision_setup(event_solids, room9):
		quit(1)
		return

	event.call("appear")
	await process_frame
	if not _check_collision_blocks(room9):
		quit(1)
		return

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
	if int(event.get("z_index")) >= 10:
		push_error("Room 9 old-man actors should draw below the player instead of overlaying Link's head.")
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


func _check_collision_setup(event_solids: StaticBody2D, room9: Node) -> bool:
	if event_solids == null:
		push_error("Room 9 old-man event is missing EventSolids.")
		return false
	if room9 == null:
		push_error("Dungeon test scene is missing Room 9.")
		return false

	var expected_shapes := {
		"MessageGuard": Vector2(160.0, 32.0),
		"LeftFireBody": Vector2(16.0, 16.0),
		"OldManBody": Vector2(16.0, 16.0),
		"RightFireBody": Vector2(16.0, 16.0),
	}
	var expected_positions := {
		"MessageGuard": Vector2(128.0, 56.0),
		"LeftFireBody": Vector2(80.0, 72.0),
		"OldManBody": Vector2(128.0, 72.0),
		"RightFireBody": Vector2(176.0, 72.0),
	}
	for shape_name in expected_shapes.keys():
		var collision_shape := event_solids.get_node_or_null(str(shape_name)) as CollisionShape2D
		if collision_shape == null:
			push_error("Room 9 EventSolids is missing " + str(shape_name) + ".")
			return false
		var rectangle := collision_shape.shape as RectangleShape2D
		if rectangle == null or rectangle.size != expected_shapes[shape_name]:
			push_error("Room 9 " + str(shape_name) + " should use " + str(expected_shapes[shape_name]) + ", found " + str(rectangle.size if rectangle != null else null) + ".")
			return false
		if collision_shape.position != expected_positions[shape_name]:
			push_error("Room 9 " + str(shape_name) + " should be at " + str(expected_positions[shape_name]) + ", found " + str(collision_shape.position) + ".")
			return false

	if (
		_collision_is_blocked(room9, Vector2(80.0, 92.0), Vector2.UP * 24.0)
		or _collision_is_blocked(room9, Vector2(128.0, 92.0), Vector2.UP * 24.0)
		or _collision_is_blocked(room9, Vector2(176.0, 92.0), Vector2.UP * 24.0)
		or _collision_is_blocked(room9, Vector2(128.0, 68.0), Vector2.UP * 24.0)
		or _collision_is_blocked(room9, ROOM9_EAST_ENTRY_POSITION, Vector2.LEFT * 4.0)
	):
		push_error("Room 9 event collision should sleep while the old-man room is inactive.")
		return false

	return true


func _check_collision_blocks(room9: Node) -> bool:
	return (
		_collision_blocks(room9, Vector2(80.0, 92.0), Vector2.UP * 24.0, "left fire")
		and _collision_blocks(room9, Vector2(128.0, 92.0), Vector2.UP * 24.0, "old man")
		and _collision_blocks(room9, Vector2(176.0, 92.0), Vector2.UP * 24.0, "right fire")
		and _collision_blocks(room9, Vector2(128.0, 68.0), Vector2.UP * 24.0, "top message strip")
		and _collision_allows(room9, ROOM9_EAST_ENTRY_POSITION, Vector2.LEFT * 4.0, "east doorway entry lane")
	)


func _collision_blocks(room9: Node, body_position: Vector2, motion: Vector2, label: String) -> bool:
	if _collision_is_blocked(room9, body_position, motion):
		return true

	push_error("Room 9 " + label + " collision should block the player.")
	return false


func _collision_allows(room9: Node, body_position: Vector2, motion: Vector2, label: String) -> bool:
	if not _collision_is_blocked(room9, body_position, motion):
		return true

	push_error("Room 9 " + label + " should stay open for room transitions.")
	return false


func _collision_is_blocked(room9: Node, body_position: Vector2, motion: Vector2) -> bool:
	var room_node := room9.get_node_or_null("Room")
	if room_node == null:
		push_error("Room 9 is missing its Room node.")
		return false

	var body := CharacterBody2D.new()
	body.name = "CollisionProbe"
	body.position = body_position
	body.collision_layer = 0
	body.collision_mask = 1

	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(10.0, 12.0)
	shape.shape = rectangle
	body.add_child(shape)
	room_node.add_child(body)
	var is_blocked := body.test_move(body.global_transform, motion)
	body.queue_free()

	return is_blocked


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
