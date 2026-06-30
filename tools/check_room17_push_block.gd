extends SceneTree

const ROOM_SCENE_PATH := "res://scenes/first dungeon/rooms/Room_17.tscn"
const PUSH_BLOCK_PATH := "Room/Interactables/Room17PushBlock"
const FRAME_LIMIT := 120
const EXPECTED_SLIDE_DURATION := 0.52
const EXPECTED_BLOCK_REGIONS := {
	"TopLeft": Rect2(64, 80, 8, 8),
	"TopRight": Rect2(72, 80, 8, 8),
	"BottomLeft": Rect2(64, 88, 8, 8),
	"BottomRight": Rect2(72, 88, 8, 8),
}


func _initialize() -> void:
	if not await _check_setup():
		quit(1)
		return
	if not await _check_horizontal_push_is_blocked():
		quit(1)
		return
	if not await _check_vertical_push_works(KEY_DOWN, Vector2(104, 74), Vector2(96, 96)):
		quit(1)
		return

	print("Room 17 vertical push-block check passed.")
	quit(0)


func _check_setup() -> bool:
	var room := _make_room()
	await process_frame
	await process_frame

	var block := room.get_node_or_null(PUSH_BLOCK_PATH) as Node2D
	if block == null:
		return _fail(room, "Room 17 is missing its push block.")

	if block.position != Vector2(96, 80):
		push_error("Room 17 push block should start at Vector2(96, 80), found " + str(block.position) + ".")
		room.free()
		return false
	if bool(block.get("can_push_left")) or bool(block.get("can_push_right")):
		push_error("Room 17 push block should not be pushable left or right.")
		room.free()
		return false
	if not bool(block.get("can_push_up")) or not bool(block.get("can_push_down")):
		push_error("Room 17 push block should be pushable up and down.")
		room.free()
		return false
	if not is_equal_approx(float(block.get("slide_duration")), EXPECTED_SLIDE_DURATION):
		push_error("Room 17 push block slide duration should be " + str(EXPECTED_SLIDE_DURATION) + ", found " + str(block.get("slide_duration")) + ".")
		room.free()
		return false
	if int(block.z_index) >= 10:
		push_error("Room 17 push block should draw below the player so Link's head cannot tuck underneath it.")
		room.free()
		return false

	for sprite_name in EXPECTED_BLOCK_REGIONS.keys():
		var sprite := block.get_node(sprite_name) as Sprite2D
		if sprite.region_rect != EXPECTED_BLOCK_REGIONS[sprite_name]:
			push_error(sprite_name + " block region should be " + str(EXPECTED_BLOCK_REGIONS[sprite_name]) + ", found " + str(sprite.region_rect) + ".")
			room.free()
			return false

	room.free()
	return true


func _check_horizontal_push_is_blocked() -> bool:
	var room := _make_room()
	await process_frame
	await process_frame

	var block := room.get_node(PUSH_BLOCK_PATH) as Node2D
	var player := _make_player(Vector2(90, 88))
	root.add_child(player)
	await _hold_key(KEY_RIGHT, FRAME_LIMIT)
	player.free()

	if block.position != Vector2(96, 80):
		return _fail(room, "Room 17 push block moved sideways even though horizontal pushes are disabled.")

	room.free()
	return true


func _check_vertical_push_works(keycode: Key, player_position: Vector2, expected_block_position: Vector2) -> bool:
	var room := _make_room()
	await process_frame
	await process_frame

	var block := room.get_node(PUSH_BLOCK_PATH) as Node2D
	var player := _make_player(player_position)
	root.add_child(player)
	await _hold_key(keycode, FRAME_LIMIT)
	player.free()

	if block.position != expected_block_position:
		return _fail(room, "Room 17 push block did not move vertically to " + str(expected_block_position) + "; found " + str(block.position) + ".")

	room.free()
	return true


func _make_room() -> Node:
	var scene := load(ROOM_SCENE_PATH) as PackedScene
	var room := scene.instantiate()
	root.add_child(room)
	return room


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


func _hold_key(keycode: Key, frame_count: int) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	Input.parse_input_event(event)

	for _frame in range(frame_count):
		await physics_frame

	event = InputEventKey.new()
	event.keycode = keycode
	event.pressed = false
	Input.parse_input_event(event)
	await physics_frame


func _fail(room: Node, message: String) -> bool:
	push_error(message)
	room.free()
	return false
