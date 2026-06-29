extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const PLAYER_SWORD_BEAM_GROUP := "player_sword_beam"
const FRAME_LIMIT := 180


class DummyEnemy:
	extends Node2D

	var was_hit := false

	func _ready() -> void:
		add_to_group("room_enemy")

	func can_be_hit_by_player_attack() -> bool:
		return not was_hit

	func get_player_attack_hurt_rect() -> Rect2:
		return Rect2(global_position - Vector2(4.0, 4.0), Vector2(8.0, 8.0))

	func receive_player_attack(_attacker: Node) -> void:
		was_hit = true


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
	player.set("attack_frame_duration", 0.01)
	player.call("set_controls_enabled", true)
	_disable_existing_static_collisions(root)

	if not await _check_full_health_enemy_beam(root, player):
		return
	if not await _check_full_health_obstacle_beam(root, player):
		return
	if not await _check_missing_health_blocks_beam(root, player):
		return

	root.free()
	print("Player sword beam check passed.")
	quit(0)


func _check_full_health_enemy_beam(root: Node, player: CharacterBody2D) -> bool:
	var enemy := DummyEnemy.new()
	root.add_child(enemy)

	player.position = Vector2(128.0, 152.0)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)
	enemy.global_position = player.global_position + Vector2(54.0, -7.0)

	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start the full-health sword attack.")
		return false

	var beam := _find_active_beam()
	if beam == null:
		_fail(root, "Full-health sword attack did not spawn a sword beam.")
		return false
	if int(beam.get("z_index")) >= player.z_index:
		_fail(root, "Sword beam did not spawn behind the held sword/player layer.")
		return false
	if float(beam.call("get_palette_alpha")) >= 1.0:
		_fail(root, "Sword beam did not fade in from the held-sword origin.")
		return false

	await physics_frame
	var frame_limit := FRAME_LIMIT
	while not enemy.was_hit and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if not enemy.was_hit:
		_fail(root, "Sword beam did not hit the dummy enemy.")
		return false

	if not bool(beam.call("is_bursting")):
		_fail(root, "Sword beam did not enter the burst state after hitting an enemy.")
		return false

	if int(beam.call("get_burst_piece_count")) != 4:
		_fail(root, "Sword beam burst did not split into four shard sprites.")
		return false
	if not _check_burst_piece_layout(beam):
		_fail(root, "Sword beam burst shards were not mirrored into the four diagonal quadrants.")
		return false

	frame_limit = FRAME_LIMIT
	while is_instance_valid(beam) and float(beam.call("get_palette_alpha")) >= 1.0 and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if not is_instance_valid(beam) or float(beam.call("get_palette_alpha")) >= 1.0:
		_fail(root, "Sword beam burst did not begin fading before cleanup.")
		return false

	frame_limit = FRAME_LIMIT
	while is_instance_valid(beam) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if is_instance_valid(beam):
		_fail(root, "Sword beam burst did not clean itself up after hitting an enemy.")
		return false

	enemy.queue_free()
	frame_limit = FRAME_LIMIT
	while bool(player.call("is_attack_locked")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return true


func _check_full_health_obstacle_beam(root: Node, player: CharacterBody2D) -> bool:
	var obstacle := StaticBody2D.new()
	var obstacle_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(8.0, 8.0)
	obstacle_shape.shape = rectangle
	obstacle.add_child(obstacle_shape)
	root.add_child(obstacle)

	player.position = Vector2(128.0, 152.0)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)
	obstacle.global_position = player.global_position + Vector2(54.0, -7.0)

	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start the obstacle sword-beam attack.")
		return false

	var beam := _find_active_beam()
	if beam == null:
		_fail(root, "Obstacle sword-beam attack did not spawn a sword beam.")
		return false
	if float(beam.call("get_palette_alpha")) >= 1.0:
		_fail(root, "Obstacle sword beam did not fade in from the held-sword origin.")
		return false

	await physics_frame
	var frame_limit := FRAME_LIMIT
	while is_instance_valid(beam) and not bool(beam.call("is_bursting")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if not is_instance_valid(beam) or not bool(beam.call("is_bursting")):
		_fail(root, "Sword beam did not burst when it hit a static obstacle.")
		return false

	if int(beam.call("get_burst_piece_count")) != 4:
		_fail(root, "Obstacle sword-beam burst did not split into four shard sprites.")
		return false
	if not _check_burst_piece_layout(beam):
		_fail(root, "Obstacle sword-beam burst shards were not mirrored into the four diagonal quadrants.")
		return false

	frame_limit = FRAME_LIMIT
	while is_instance_valid(beam) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if is_instance_valid(beam):
		_fail(root, "Sword beam burst did not clean itself up after hitting an obstacle.")
		return false

	obstacle.queue_free()
	frame_limit = FRAME_LIMIT
	while bool(player.call("is_attack_locked")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return true


func _check_missing_health_blocks_beam(root: Node, player: CharacterBody2D) -> bool:
	player.set("health_halves", int(player.call("get_max_health_halves")) - 1)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start the damaged-health sword attack.")
		return false

	await physics_frame
	if _find_active_beam() != null:
		_fail(root, "Sword beam spawned even though the player was below full health.")
		return false

	return true


func _find_active_beam() -> Node:
	for beam in get_nodes_in_group(PLAYER_SWORD_BEAM_GROUP):
		if is_instance_valid(beam):
			return beam

	return null


func _disable_existing_static_collisions(node: Node) -> void:
	for child in node.get_children():
		if child is StaticBody2D:
			_disable_collision_shapes(child)
		_disable_existing_static_collisions(child)


func _disable_collision_shapes(node: Node) -> void:
	for child in node.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = true
		_disable_collision_shapes(child)


func _check_burst_piece_layout(beam: Node) -> bool:
	var top_left := beam.call("get_burst_piece", 0) as Sprite2D
	var top_right := beam.call("get_burst_piece", 1) as Sprite2D
	var bottom_left := beam.call("get_burst_piece", 2) as Sprite2D
	var bottom_right := beam.call("get_burst_piece", 3) as Sprite2D
	if top_left == null or top_right == null or bottom_left == null or bottom_right == null:
		return false

	var passed := top_left.position.x < 0.0 and top_left.position.y < 0.0
	passed = passed and not top_left.flip_h and not top_left.flip_v
	passed = passed and top_right.position.x > 0.0 and top_right.position.y < 0.0
	passed = passed and top_right.flip_h and not top_right.flip_v
	passed = passed and bottom_left.position.x < 0.0 and bottom_left.position.y > 0.0
	passed = passed and not bottom_left.flip_h and bottom_left.flip_v
	passed = passed and bottom_right.position.x > 0.0 and bottom_right.position.y > 0.0
	passed = passed and bottom_right.flip_h and bottom_right.flip_v
	return passed


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
