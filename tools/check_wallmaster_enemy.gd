extends SceneTree

const WALLMASTER_SCENE_PATH := "res://scenes/enemies/wallmaster.tscn"
const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM12_SPAWNER_PATH := NodePath("World/Room12scene/Room/Enemies/WallmasterSpawner")
const ROOM12_KEY_PATH := NodePath("World/Room12scene/Room/Pickups/KeyPickup")
const ROOM12_COORDS := Vector2i(2, -3)
const START_ROOM_COORDS := Vector2i(0, 0)
const DUNGEON_ENTRY_POSITION := Vector2(128.0, 212.0)
const HIDDEN_STATE := 0
const EMERGING_STATE := 1
const PAUSING_STATE := 2
const RETURNING_STATE := 3
const KNOCKBACK_STATE := 4
const DEAD_STATE := 6
const CAPTURING_STATE := 7
const FRAME_LIMIT := 300
const EXPECTED_MOVE_SPEED := 36.0
const EXPECTED_TRAVEL_TILES := 5.0
const EXPECTED_PAUSE_DURATION := 0.8


func _initialize() -> void:
	if not await _check_wallmaster_scene_behavior():
		quit(1)
		return
	if not await _check_room12_spawner_pool():
		quit(1)
		return
	if not await _check_capture_resets_to_dungeon_entrance():
		quit(1)
		return

	print("Wallmaster enemy check passed.")
	quit(0)


func _check_wallmaster_scene_behavior() -> bool:
	var scene := load(WALLMASTER_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + WALLMASTER_SCENE_PATH + ".")
		return false

	var wallmaster := scene.instantiate() as CharacterBody2D
	root.add_child(wallmaster)
	await process_frame

	if int(wallmaster.get("state")) != HIDDEN_STATE or wallmaster.visible:
		return _fail(wallmaster, "Wallmaster should start hidden.")
	if not _check_wallmaster_stats(wallmaster):
		return false

	wallmaster.set("move_speed", 256.0)
	wallmaster.set("travel_tiles", 2.0)
	wallmaster.set("pause_duration", 0.01)
	wallmaster.set("death_frame_duration", 0.01)
	wallmaster.set("knockback_duration", 0.01)
	wallmaster.set("knockback_stun_duration", 0.01)
	wallmaster.call("spawn_from_wall", Vector2(-8.0, 88.0), Vector2.RIGHT)
	await physics_frame

	if int(wallmaster.get("state")) != EMERGING_STATE:
		return _fail(wallmaster, "Wallmaster should emerge directly, without an appear-poof state.")

	var sprite := wallmaster.get_node("Sprite") as Sprite2D
	if sprite == null:
		return _fail(wallmaster, "Wallmaster scene is missing its Sprite node.")
	if not sprite.region_enabled or sprite.region_rect.size != Vector2(16.0, 16.0):
		return _fail(wallmaster, "Wallmaster should use 16x16 frame regions.")
	if sprite.flip_h or sprite.flip_v or not _rotation_matches(sprite.rotation, PI * 0.5):
		return _fail(wallmaster, "Wallmaster entering from the left wall should point right into the room.")

	if not await _wait_for_any_state(wallmaster, [PAUSING_STATE, RETURNING_STATE, HIDDEN_STATE]):
		return _fail(wallmaster, "Wallmaster did not travel outward from the wall.")
	if wallmaster.position.x <= -8.0:
		return _fail(wallmaster, "Wallmaster did not move out from the left wall.")
	if not await _wait_for_state(wallmaster, HIDDEN_STATE):
		return _fail(wallmaster, "Wallmaster did not return into the wall and despawn.")

	wallmaster.call("spawn_from_wall", Vector2(-8.0, 88.0), Vector2.RIGHT)
	await physics_frame
	wallmaster.call("receive_player_attack", null, 1)
	if int(wallmaster.get("health_units_remaining")) != 1:
		return _fail(wallmaster, "Wallmaster should survive one Wooden Sword hit with 1 HP left.")
	if int(wallmaster.get("state")) != KNOCKBACK_STATE:
		return _fail(wallmaster, "Wallmaster should enter standard recoil after a nonlethal hit.")
	await create_timer(0.08).timeout
	if sprite.modulate == Color.WHITE:
		return _fail(wallmaster, "Wallmaster should cycle colors after a nonlethal hit.")

	wallmaster.call("receive_player_attack", null, 1)
	if not await _wait_for_state(wallmaster, DEAD_STATE):
		return _fail(wallmaster, "Wallmaster should die after exactly two Wooden Sword hits.")

	wallmaster.call("sleep")
	wallmaster.call("spawn_from_wall", Vector2(128.0, -8.0), Vector2.DOWN)
	await physics_frame
	if not _rotation_matches(sprite.rotation, PI):
		return _fail(wallmaster, "Wallmaster entering from the top should point down.")

	wallmaster.call("sleep")
	wallmaster.call("spawn_from_wall", Vector2(128.0, 184.0), Vector2.UP)
	await physics_frame
	if not _rotation_matches(sprite.rotation, 0.0):
		return _fail(wallmaster, "Wallmaster entering from the bottom should point up.")

	wallmaster.call("sleep")
	wallmaster.call("spawn_from_wall", Vector2(264.0, 88.0), Vector2.LEFT)
	await physics_frame
	if not _rotation_matches(sprite.rotation, -PI * 0.5):
		return _fail(wallmaster, "Wallmaster entering from the right wall should point left into the room.")

	wallmaster.queue_free()
	return true


func _check_wallmaster_stats(wallmaster: Node) -> bool:
	var hurt_rect: Rect2 = wallmaster.call("get_player_attack_hurt_rect")
	if hurt_rect.size != Vector2(16.0, 16.0):
		return _fail(wallmaster, "Wallmaster hurtbox should be exactly 16x16, found " + str(hurt_rect.size) + ".")
	if int(wallmaster.call("get_player_contact_damage_halves")) != 1:
		return _fail(wallmaster, "Wallmaster contact damage stat should be one half-heart.")
	if int(wallmaster.get("health_units_remaining")) != 2:
		return _fail(wallmaster, "Wallmaster should have 2 HP.")
	if not is_equal_approx(float(wallmaster.get("move_speed")), EXPECTED_MOVE_SPEED):
		return _fail(wallmaster, "Wallmaster default move speed should be " + str(EXPECTED_MOVE_SPEED) + ".")
	if not is_equal_approx(float(wallmaster.get("travel_tiles")), EXPECTED_TRAVEL_TILES):
		return _fail(wallmaster, "Wallmaster should travel " + str(EXPECTED_TRAVEL_TILES) + " tiles before returning.")
	if not is_equal_approx(float(wallmaster.get("pause_duration")), EXPECTED_PAUSE_DURATION):
		return _fail(wallmaster, "Wallmaster should stay out for " + str(EXPECTED_PAUSE_DURATION) + " seconds before returning.")

	var shape := wallmaster.get_node("CollisionShape2D").shape as RectangleShape2D
	if shape == null or shape.size != Vector2(16.0, 16.0):
		return _fail(wallmaster, "Wallmaster physics collision shape should be exactly 16x16.")

	return true


func _check_room12_spawner_pool() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await physics_frame

	var spawner := dungeon.get_node_or_null(ROOM12_SPAWNER_PATH) as Node2D
	if spawner == null:
		return _fail(dungeon, "Room 12 is missing its WallmasterSpawner.")
	var key_pickup := dungeon.get_node_or_null(ROOM12_KEY_PATH) as Area2D
	if key_pickup == null:
		return _fail(dungeon, "Room 12 key pickup disappeared while adding Wallmasters.")
	if not key_pickup.visible or not bool(key_pickup.get("active")):
		return _fail(dungeon, "Room 12 key pickup should remain visible and active.")
	if int(spawner.call("get_pool_size")) != 8:
		return _fail(dungeon, "Room 12 Wallmaster pool should contain exactly 8 hidden hands.")
	if int(spawner.call("get_active_limit")) != 2:
		return _fail(dungeon, "Room 12 Wallmaster active limit should be exactly 2.")

	dungeon.call("_move_to_room_coords", ROOM12_COORDS)
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	spawner.set("spawn_timer_range", Vector2(0.01, 0.01))
	var player := dungeon.get_node("Player") as CharacterBody2D
	player.position = Vector2(20.0, 64.0 + 88.0)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	if not await _wait_for_active_count(spawner, 1):
		return _fail(dungeon, "Room 12 did not spawn a Wallmaster when Link walked along the perimeter.")
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	spawner.set("spawn_timer_range", Vector2(100.0, 100.0))
	dungeon.call("_hide_all_room_enemies")
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	var first := spawner.call("force_spawn_for_test", Vector2(20.0, 88.0)) as Node2D
	var second := spawner.call("force_spawn_for_test", Vector2(236.0, 88.0)) as Node2D
	var third := spawner.call("force_spawn_for_test", Vector2(128.0, 20.0)) as Node2D
	if first == null or second == null:
		return _fail(dungeon, "Room 12 should allow two simultaneous Wallmasters.")
	if third != null:
		return _fail(dungeon, "Room 12 should block a third simultaneous Wallmaster.")
	if int(spawner.call("get_active_count")) != 2:
		return _fail(dungeon, "Room 12 active Wallmaster count should be 2 after two spawns.")

	first.call("sleep")
	await process_frame
	if int(spawner.call("get_active_count")) != 1:
		return _fail(dungeon, "Wallmaster pool did not release a retreated hand.")

	dungeon.free()
	return true


func _check_capture_resets_to_dungeon_entrance() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await physics_frame

	dungeon.set("stair_fade_duration", 0.01)
	dungeon.call("_move_to_room_coords", ROOM12_COORDS)
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	var spawner := dungeon.get_node_or_null(ROOM12_SPAWNER_PATH) as Node2D
	var player := dungeon.get_node("Player") as CharacterBody2D
	if spawner == null or player == null:
		return _fail(dungeon, "Capture test could not find Room 12 spawner or Player.")

	player.position = Vector2(24.0, 64.0 + 88.0)
	player.set("contact_damage_cooldown_remaining", 0.0)
	var health_before := int(player.call("get_health_halves"))
	var wallmaster := spawner.call("force_spawn_for_test", Vector2(20.0, 88.0)) as Node2D
	if wallmaster == null:
		return _fail(dungeon, "Could not spawn a Wallmaster for capture test.")

	wallmaster.global_position = player.global_position
	wallmaster.set("capture_speed", 512.0)
	if not bool(wallmaster.call("handle_player_contact", player)):
		return _fail(dungeon, "Wallmaster did not capture the player on contact.")
	if not bool(player.call("is_wallmaster_captured")):
		return _fail(dungeon, "Player did not enter the captured state.")
	if int(player.call("get_health_halves")) != health_before:
		return _fail(dungeon, "Wallmaster capture should not deal extra damage.")

	if not await _wait_for_room_coords(dungeon, START_ROOM_COORDS):
		return _fail(dungeon, "Wallmaster capture did not reset to the dungeon entrance room.")
	if player.position.distance_to(DUNGEON_ENTRY_POSITION) > 0.01:
		return _fail(dungeon, "Player did not return to the dungeon entrance position.")
	if bool(player.call("is_wallmaster_captured")):
		return _fail(dungeon, "Player stayed captured after the entrance reset.")
	if int(player.call("get_health_halves")) != health_before:
		return _fail(dungeon, "Wallmaster reset should preserve health after capture.")

	dungeon.free()
	return true


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		return null

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _wait_for_state(enemy: Node, expected_state: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while int(enemy.get("state")) != expected_state and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return int(enemy.get("state")) == expected_state


func _wait_for_any_state(enemy: Node, expected_states: Array) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if expected_states.has(int(enemy.get("state"))):
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _wait_for_room_coords(dungeon: Node, expected_coords: Vector2i) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		var current_coords := Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y")))
		if current_coords == expected_coords:
			return true

		await process_frame
		frame_limit -= 1

	return false


func _wait_for_active_count(spawner: Node, minimum_count: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if int(spawner.call("get_active_count")) >= minimum_count:
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _rotation_matches(actual_rotation: float, expected_rotation: float) -> bool:
	return is_zero_approx(wrapf(actual_rotation - expected_rotation, -PI, PI))


func _fail(node: Node, message: String) -> bool:
	push_error(message)
	if node != null:
		node.free()
	quit(1)
	return false
