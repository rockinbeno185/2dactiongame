extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const EXPECTED_BODY_POSITION := Vector2(8, 8)
const EXPECTED_BODY_SIZE := Vector2(16, 16)
const EXPECTED_BLOCKER_Z_INDEX := 9


func _initialize() -> void:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	await process_frame
	await physics_frame

	var passed := true
	for blocker in get_nodes_in_group("dungeon_blocker"):
		passed = _check_blocker(blocker) and passed

	dungeon.free()
	if not passed:
		quit(1)
		return

	print("Blocker collision bounds check passed.")
	quit()


func _check_blocker(blocker: Node) -> bool:
	var collision_shape := blocker.get_node_or_null("BlockerBody/CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		push_error(blocker.name + " is missing BlockerBody/CollisionShape2D.")
		return false

	var rectangle := collision_shape.shape as RectangleShape2D
	if rectangle == null:
		push_error(blocker.name + " blocker body should use RectangleShape2D.")
		return false

	if rectangle.size != EXPECTED_BODY_SIZE:
		push_error(blocker.name + " blocker body should be " + str(EXPECTED_BODY_SIZE) + ", found " + str(rectangle.size) + ".")
		return false

	if collision_shape.position != EXPECTED_BODY_POSITION:
		push_error(blocker.name + " blocker body should be centered at " + str(EXPECTED_BODY_POSITION) + ", found " + str(collision_shape.position) + ".")
		return false

	var blocker_node := blocker as Node2D
	if blocker_node == null:
		push_error(blocker.name + " should be a Node2D.")
		return false
	if blocker_node.z_index != EXPECTED_BLOCKER_Z_INDEX:
		push_error(blocker.name + " should draw below the player at z_index " + str(EXPECTED_BLOCKER_Z_INDEX) + ", found " + str(blocker_node.z_index) + ".")
		return false

	return true
