extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const FRAME_LIMIT := 60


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
	var enemy := DummyEnemy.new()
	root.add_child(enemy)

	player.set("attack_frame_duration", 0.01)
	player.set("health_halves", int(player.call("get_max_health_halves")) - 1)
	player.call("set_controls_enabled", true)
	player.position = Vector2(128.0, 152.0)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	enemy.global_position = player.global_position + Vector2(34.0, -7.0)
	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start the too-far hitbox check attack.")
		return

	await _wait_for_attack_to_finish(player)
	if enemy.was_hit:
		_fail(root, "Sword hitbox is still too lenient; the too-far enemy was hit.")
		return

	enemy.was_hit = false
	enemy.global_position = player.global_position + Vector2(24.0, -7.0)
	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start the close hitbox check attack.")
		return

	var frame_limit := FRAME_LIMIT
	while not enemy.was_hit and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if not enemy.was_hit:
		_fail(root, "Sword hitbox is too tight; the close enemy was not hit.")
		return

	root.free()
	print("Player sword hitbox check passed.")
	quit(0)


func _wait_for_attack_to_finish(player: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(player.call("is_attack_locked")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
