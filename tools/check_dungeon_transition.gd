extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("doorway_walk_duration", 0.01)
	root.set("room_slide_duration", 0.01)
	root.set("scroll_pause_duration", 0.01)
	get_root().add_child(root)

	await process_frame

	var player := root.get_node("Player") as Node2D
	player.position = Vector2(32.0, 152.0)
	if bool(root.call("_player_is_at_left_door")):
		push_error("Left doorway trigger grabs the player before they exit under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(-6.0, 150.0)
	if not bool(root.call("_player_is_at_left_door")):
		push_error("Left doorway trigger does not fire after the player exits under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(224.0, 152.0)
	if bool(root.call("_player_is_at_right_door")):
		push_error("Right doorway trigger grabs the player before they exit under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(262.0, 150.0)
	if not bool(root.call("_player_is_at_right_door")):
		push_error("Right doorway trigger does not fire after the player exits under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(128.0, 72.0)
	if bool(root.call("_player_is_at_top_door")):
		push_error("Top doorway trigger grabs the player before they exit under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(128.0, 58.0)
	if not bool(root.call("_player_is_at_top_door")):
		push_error("Top doorway trigger does not fire after the player exits under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(128.0, 232.0)
	if bool(root.call("_player_is_at_bottom_door")):
		push_error("Bottom doorway trigger grabs the player before they exit under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(128.0, 246.0)
	if not bool(root.call("_player_is_at_bottom_door")):
		push_error("Bottom doorway trigger does not fire after the player exits under the overlay.")
		root.free()
		quit(1)
		return

	player.position = Vector2(-6.0, 150.0)
	if not await _run_transition_check(root, player, -1, -1, 256.0, 248.0, 150.0, "left to second room"):
		return

	if not await _run_transition_check(root, player, 1, 0, 0.0, 8.0, 150.0, "right back to first room"):
		return

	if not await _run_transition_check(root, player, 1, 1, -256.0, 8.0, 150.0, "right to third room"):
		return

	if not await _run_transition_check(root, player, -1, 0, 0.0, 248.0, 150.0, "left back to first room"):
		return

	player.position = Vector2(128.0, 58.0)
	if not await _run_vertical_transition_check(root, player, -1, -1, 0.0, 176.0, 128.0, 232.0, "up to fourth room"):
		return

	player.position = Vector2(128.0, 58.0)
	if not await _run_vertical_transition_check(root, player, -1, -2, 0.0, 352.0, 128.0, 232.0, "up to fifth room"):
		return

	if not await _run_vertical_transition_check(root, player, 1, -1, 0.0, 176.0, 128.0, 72.0, "down back to fourth room"):
		return

	player.position = Vector2(128.0, 246.0)
	if not await _run_vertical_transition_check(root, player, 1, 0, 0.0, 0.0, 128.0, 72.0, "down back to first room"):
		return

	root.free()
	print("Dungeon transition check passed.")
	quit()


func _run_transition_check(
	root: Node,
	player: Node2D,
	direction: int,
	expected_room_x: int,
	expected_world_x: float,
	expected_player_x: float,
	expected_player_y: float,
	label: String
) -> bool:
	root.call("_begin_horizontal_transition", direction)

	var frame_limit := 180
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	var world := root.get_node("World") as Node2D
	var current_room_x := int(root.get("current_room_x"))

	var passed := current_room_x == expected_room_x
	passed = passed and abs(world.position.x - expected_world_x) < 0.01
	passed = passed and abs(player.position.x - expected_player_x) < 0.01
	passed = passed and abs(player.position.y - expected_player_y) < 0.01
	passed = passed and player.visible

	if not passed:
		push_error(
			"Dungeon transition failed for "
			+ label
			+ ". "
			+ "current_room_x="
			+ str(current_room_x)
			+ " world_x="
			+ str(world.position.x)
			+ " player_x="
			+ str(player.position.x)
			+ " player_visible="
			+ str(player.visible)
		)
		root.free()
		quit(1)
		return false

	return true


func _run_vertical_transition_check(
	root: Node,
	player: Node2D,
	direction: int,
	expected_room_y: int,
	expected_world_x: float,
	expected_world_y: float,
	expected_player_x: float,
	expected_player_y: float,
	label: String
) -> bool:
	root.call("_begin_vertical_transition", direction)

	var frame_limit := 180
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	var world := root.get_node("World") as Node2D
	var current_room_y := int(root.get("current_room_y"))

	var passed := current_room_y == expected_room_y
	passed = passed and abs(world.position.x - expected_world_x) < 0.01
	passed = passed and abs(world.position.y - expected_world_y) < 0.01
	passed = passed and abs(player.position.x - expected_player_x) < 0.01
	passed = passed and abs(player.position.y - expected_player_y) < 0.01
	passed = passed and player.visible

	if not passed:
		push_error(
			"Dungeon transition failed for "
			+ label
			+ ". "
			+ "current_room_y="
			+ str(current_room_y)
			+ " world="
			+ str(world.position)
			+ " player="
			+ str(player.position)
			+ " player_visible="
			+ str(player.visible)
		)
		root.free()
		quit(1)
		return false

	return true
