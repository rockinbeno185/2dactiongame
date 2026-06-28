extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ATTACK_TEXTURE_PATH := "res://assets/placeholders/woodsword_attack_sprites.png"
const WALK_TEXTURE_PATH := "res://assets/placeholders/hero_basic_movement.png"
const POSITION_TOLERANCE := 0.01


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
	var sprite := player.get_node("Sprite") as Sprite2D
	player.set("attack_frame_duration", 0.01)
	player.call("set_controls_enabled", true)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	var start_position := player.position
	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start an attack.")
		return

	var first_attack_rect := sprite.region_rect
	var passed := bool(player.call("is_attack_locked"))
	passed = passed and _texture_path_matches(sprite.texture, ATTACK_TEXTURE_PATH)
	passed = passed and not sprite.flip_h

	await physics_frame

	passed = passed and player.position.distance_to(start_position) <= POSITION_TOLERANCE
	passed = passed and sprite.region_rect != first_attack_rect

	var frame_limit := 30
	while bool(player.call("is_attack_locked")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	passed = passed and not bool(player.call("is_attack_locked"))
	passed = passed and _texture_path_matches(sprite.texture, WALK_TEXTURE_PATH)
	passed = passed and player.position.distance_to(start_position) <= POSITION_TOLERANCE

	player.call("set_scripted_walk_direction", Vector2.LEFT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)
	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start a left-facing attack.")
		return

	passed = passed and sprite.flip_h
	player.call("set_controls_enabled", false)
	passed = passed and not bool(player.call("is_attack_locked"))
	passed = passed and not bool(player.call("try_attack"))

	if passed:
		root.free()
		print("Player attack check passed.")
		quit(0)
	else:
		_fail(
			root,
			"Player attack check failed. "
			+ "attack_locked="
			+ str(player.call("is_attack_locked"))
			+ " sprite_texture="
			+ str(sprite.texture.resource_path)
			+ " sprite_rect="
			+ str(sprite.region_rect)
			+ " player_position="
			+ str(player.position)
			+ " start_position="
			+ str(start_position)
		)


func _texture_path_matches(texture: Texture2D, expected_path: String) -> bool:
	return texture != null and texture.resource_path == expected_path


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
