extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const STEP_DELTA := 1.0 / 60.0
const STEP_COUNT := 6


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("play_start_intro", false)
	get_root().add_child(root)

	await process_frame
	await physics_frame

	var player := root.get_node("Player") as CharacterBody2D
	player.call("set_controls_enabled", true)

	if not _check_side_door_corner_correction(player):
		root.free()
		quit(1)
		return

	if not _check_top_door_corner_correction(player):
		root.free()
		quit(1)
		return

	root.free()
	print("Player corner correction check passed.")
	quit(0)


func _check_side_door_corner_correction(player: CharacterBody2D) -> bool:
	player.position = Vector2(4.0, 190.0)
	var start_position := player.position
	var doorway_center_y := 156.0

	for _step in STEP_COUNT:
		player.call("_move_with_corner_correction", Vector2.LEFT, STEP_DELTA)

	if player.position.x >= start_position.x:
		push_error("Player did not make leftward progress through an off-center side doorway. start=%s current=%s" % [start_position, player.position])
		return false

	if absf(player.position.y - doorway_center_y) >= absf(start_position.y - doorway_center_y):
		push_error("Player did not correct toward the side doorway opening. start=%s current=%s" % [start_position, player.position])
		return false

	return true


func _check_top_door_corner_correction(player: CharacterBody2D) -> bool:
	player.position = Vector2(113.0, 66.0)
	var start_position := player.position

	for _step in STEP_COUNT:
		player.call("_move_with_corner_correction", Vector2.UP, STEP_DELTA)

	if player.position.y >= start_position.y:
		push_error("Player did not make upward progress through an off-center top doorway. start=%s current=%s" % [start_position, player.position])
		return false

	if player.position.x <= start_position.x:
		push_error("Player did not correct sideways into the top doorway opening. start=%s current=%s" % [start_position, player.position])
		return false

	return true
