extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"


func _initialize() -> void:
	if not _check_button_action(JOY_BUTTON_DPAD_LEFT, "move_left"):
		return
	if not _check_button_action(JOY_BUTTON_DPAD_RIGHT, "move_right"):
		return
	if not _check_button_action(JOY_BUTTON_DPAD_UP, "move_up"):
		return
	if not _check_button_action(JOY_BUTTON_DPAD_DOWN, "move_down"):
		return
	if not _check_button_action(JOY_BUTTON_A, "attack"):
		return
	if not _check_button_action(JOY_BUTTON_B, "secondary_item"):
		return
	if not _check_button_action(JOY_BUTTON_START, "start_menu"):
		return
	if not _check_button_action(JOY_BUTTON_RIGHT_SHOULDER, "debug_invincibility"):
		return

	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := _instantiate_root(scene)

	await process_frame
	await physics_frame

	var player := root.get_node("Player") as Node
	var start_position: Vector2 = player.get("position")
	_press_joy_button(JOY_BUTTON_DPAD_RIGHT, true)
	for frame in range(6):
		await physics_frame
	_press_joy_button(JOY_BUTTON_DPAD_RIGHT, false)
	await physics_frame

	var moved_position: Vector2 = player.get("position")
	if moved_position.x <= start_position.x:
		_fail(root, "Joypad D-pad right did not move the player.")
		return

	root.free()
	root = _instantiate_root(scene)
	await process_frame
	player = root.get_node("Player") as Node

	_press_joy_button(JOY_BUTTON_START, true)
	await process_frame
	_press_joy_button(JOY_BUTTON_START, false)

	if not bool(root.get("start_menu_active")):
		_fail(root, "Joypad Start did not toggle the start menu action.")
		return

	_press_joy_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await process_frame
	_press_joy_button(JOY_BUTTON_RIGHT_SHOULDER, false)

	if not bool(player.call("is_debug_invincibility_enabled")):
		_fail(root, "Joypad right shoulder did not toggle debug invincibility on.")
		return

	_press_joy_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await process_frame
	_press_joy_button(JOY_BUTTON_RIGHT_SHOULDER, false)

	if bool(player.call("is_debug_invincibility_enabled")):
		_fail(root, "Joypad right shoulder did not toggle debug invincibility off.")
		return

	root.free()
	print("Controller input map check passed.")
	quit(0)


func _instantiate_root(scene: PackedScene) -> Node:
	var root := scene.instantiate()
	root.set("play_start_intro", false)
	get_root().add_child(root)
	return root


func _check_button_action(button_index: JoyButton, action_name: StringName) -> bool:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = button_index
	event.pressed = true
	var passed := InputMap.event_is_action(event, action_name)

	if not passed:
		push_error("Joypad button " + str(button_index) + " did not press action " + str(action_name) + ".")
		quit(1)

	return passed


func _press_joy_button(button_index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = button_index
	event.pressed = pressed
	Input.parse_input_event(event)


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
