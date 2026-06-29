extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
const ROOM3_DIRECTION := Vector2i.RIGHT
const APPEARING_STATE := 1
const WALKING_STATE := 2
const FRAME_LIMIT := 180


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	get_root().add_child(dungeon)

	await process_frame
	await process_frame

	dungeon.call("_begin_room_transition", ROOM3_DIRECTION)
	await _wait_for_transition(dungeon)
	await process_frame

	var stalfos := _find_visible_stalfos()
	if stalfos == null:
		_fail(dungeon, "Could not find a visible Stalfos after entering Room 3.")
		return

	if int(stalfos.get("state")) != APPEARING_STATE:
		_fail(dungeon, "Stalfos should start with the shared enemy appear poof.")
		return

	if not await _wait_for_stalfos_walking(stalfos):
		_fail(dungeon, "Stalfos did not begin walking after the appear poof.")
		return

	stalfos.set("travel_blocks_range", Vector2(0.5, 0.6))
	stalfos.set("walk_frames_per_second", 12.0)
	stalfos.set("death_frame_duration", 0.01)
	stalfos.set("knockback_duration", 0.01)
	stalfos.set("knockback_stun_duration", 0.02)

	if not _check_cardinal_movement(stalfos):
		_fail(dungeon, "Stalfos picked a non-cardinal movement direction.")
		return

	var start_position := stalfos.position
	await create_timer(0.4).timeout
	if stalfos.position.distance_to(start_position) <= 0.01:
		_fail(dungeon, "Stalfos did not move after appearing.")
		return

	if not await _check_wall_repick(stalfos):
		_fail(dungeon, "Stalfos did not repick a direction after a wall collision.")
		return

	if not await _check_two_hit_sword_defeat(dungeon, stalfos):
		return

	dungeon.free()
	print("Stalfos enemy check passed.")
	quit(0)


func _wait_for_transition(dungeon: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(dungeon.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _find_visible_stalfos() -> Node2D:
	for enemy in get_nodes_in_group(ROOM_ENEMY_GROUP):
		var enemy_2d := enemy as Node2D
		if enemy_2d == null or not enemy_2d.visible:
			continue
		if enemy_2d.scene_file_path.ends_with("stalfos.tscn") or enemy_2d.name.contains("Stalfos"):
			return enemy_2d

	return null


func _check_cardinal_movement(stalfos: Node) -> bool:
	var direction: Vector2 = stalfos.get("move_direction")
	return (
		direction == Vector2.LEFT
		or direction == Vector2.RIGHT
		or direction == Vector2.UP
		or direction == Vector2.DOWN
	)


func _check_wall_repick(stalfos: Node2D) -> bool:
	stalfos.position = Vector2(40.0, 8.0)
	stalfos.set("move_direction", Vector2.UP)
	stalfos.set("decision_time_remaining", 10.0)
	stalfos.set("state", WALKING_STATE)
	stalfos.set_physics_process(true)

	var frame_limit := 30
	while stalfos.get("move_direction") == Vector2.UP and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return stalfos.get("move_direction") != Vector2.UP and _check_cardinal_movement(stalfos)


func _check_two_hit_sword_defeat(dungeon: Node, stalfos: Node2D) -> bool:
	var player := dungeon.get_node("Player") as CharacterBody2D
	player.set("attack_frame_duration", 0.01)
	player.set("health_halves", int(player.call("get_max_health_halves")) - 1)
	player.call("set_controls_enabled", true)
	stalfos.position = Vector2(128.0, 88.0)
	stalfos.set("move_direction", Vector2.ZERO)
	stalfos.set("decision_time_remaining", 10.0)
	stalfos.set("state", WALKING_STATE)
	stalfos.set_physics_process(true)

	if not await _hit_stalfos_once(dungeon, player, stalfos):
		return false

	if bool(stalfos.call("is_defeated")):
		_fail(dungeon, "Stalfos died from the first sword hit.")
		return false
	if int(stalfos.get("health_units_remaining")) != 1:
		_fail(dungeon, "Stalfos should have one health unit after the first sword hit.")
		return false
	if float(stalfos.get("hit_invincibility_time_remaining")) <= 0.0:
		_fail(dungeon, "Stalfos should briefly become invincible after a nonlethal hit.")
		return false
	if bool(stalfos.call("can_be_hit_by_player_attack")):
		_fail(dungeon, "Stalfos should reject hits during the damage color cycle.")
		return false

	await _wait_for_hit_invincibility_clear(stalfos)

	if not await _hit_stalfos_once(dungeon, player, stalfos):
		return false

	var frame_limit := FRAME_LIMIT
	while not bool(stalfos.call("is_defeated")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not bool(stalfos.call("is_defeated")):
		_fail(dungeon, "Stalfos did not die after the second sword hit.")
		return false

	if stalfos.visible:
		_fail(dungeon, "Stalfos should be hidden after its death animation.")
		return false

	return true


func _wait_for_hit_invincibility_clear(enemy: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while float(enemy.get("hit_invincibility_time_remaining")) > 0.0 and frame_limit > 0:
		await physics_frame
		frame_limit -= 1


func _wait_for_stalfos_walking(stalfos: Node) -> bool:
	var frame_limit := FRAME_LIMIT
	while int(stalfos.get("state")) == APPEARING_STATE and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	return int(stalfos.get("state")) == WALKING_STATE


func _hit_stalfos_once(dungeon: Node, player: CharacterBody2D, stalfos: Node2D) -> bool:
	player.position = stalfos.global_position - Vector2(18.0, 0.0)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	if not bool(player.call("try_attack")):
		_fail(dungeon, "Player did not start the sword attack.")
		return false

	var hit_frame_limit := 12
	var starting_health := int(stalfos.get("health_units_remaining"))
	while int(stalfos.get("health_units_remaining")) == starting_health and hit_frame_limit > 0:
		await physics_frame
		hit_frame_limit -= 1

	if int(stalfos.get("health_units_remaining")) == starting_health:
		_fail(dungeon, "Stalfos was not hit by the sword attack.")
		return false

	var attack_frame_limit := FRAME_LIMIT
	while bool(player.call("is_attack_locked")) and attack_frame_limit > 0:
		await physics_frame
		attack_frame_limit -= 1

	return true


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
