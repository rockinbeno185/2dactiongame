extends SceneTree

const ROOM_SCENE_PATH := "res://scenes/first dungeon/rooms/Room_3.tscn"
const ENEMY_EXIT_BOUNDS_PATH := NodePath("Room/Solids/EnemyExitBounds")
const ENEMY_EXIT_BOUNDS_COLLISION_LAYER := 4
const PLAYER_MASK := 1 | 2
const ENEMY_MASK := 1 | ENEMY_EXIT_BOUNDS_COLLISION_LAYER


func _initialize() -> void:
	var scene := load(ROOM_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + ROOM_SCENE_PATH + ".")
		quit(1)
		return

	var room := scene.instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame

	var enemy_exit_bounds := room.get_node_or_null(ENEMY_EXIT_BOUNDS_PATH) as StaticBody2D
	if not _check_bounds_setup(enemy_exit_bounds):
		room.free()
		quit(1)
		return
	if not await _check_side_door_collision(room, ENEMY_MASK, true, "enemy"):
		room.free()
		quit(1)
		return
	if not await _check_side_door_collision(room, PLAYER_MASK, false, "player"):
		room.free()
		quit(1)
		return

	room.free()
	print("Enemy exit bounds check passed.")
	quit(0)


func _check_bounds_setup(enemy_exit_bounds: StaticBody2D) -> bool:
	if enemy_exit_bounds == null:
		push_error("Room collision should create EnemyExitBounds.")
		return false
	if enemy_exit_bounds.collision_layer != ENEMY_EXIT_BOUNDS_COLLISION_LAYER:
		push_error("EnemyExitBounds should use collision layer " + str(ENEMY_EXIT_BOUNDS_COLLISION_LAYER) + ".")
		return false
	if enemy_exit_bounds.get_child_count() != 4:
		push_error("EnemyExitBounds should have one hidden blocker for each door opening.")
		return false

	return true


func _check_side_door_collision(room: Node, mask: int, should_block: bool, label: String) -> bool:
	var room_node := room.get_node_or_null("Room")
	if room_node == null:
		push_error("Test room is missing its Room node.")
		return false

	var body := CharacterBody2D.new()
	body.name = label.capitalize() + "DoorProbe"
	body.position = Vector2(248.0, 88.0)
	body.collision_layer = 0
	body.collision_mask = mask

	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(12.0, 12.0)
	collision.shape = rectangle
	body.add_child(collision)
	room_node.add_child(body)
	await process_frame
	await physics_frame

	var hit_exit_bound := body.test_move(body.global_transform, Vector2.RIGHT * 12.0)
	body.queue_free()

	if hit_exit_bound != should_block:
		var expectation := "block" if should_block else "ignore"
		push_error("Door exit bounds should " + expectation + " the " + label + " probe.")
		return false

	return true
