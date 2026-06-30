extends SceneTree

const GORIYA_SCENE_PATH := "res://scenes/enemies/goriya.tscn"
const BOOMERANG_SCRIPT := preload("res://scripts/goriya_boomerang.gd")
const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM16_COORDS := Vector2i(0, -5)
const ROOM16_PATH := "World/Room16"
const ROOM16_GORIYA_POSITIONS := {
	"GoriyaTest": Vector2(104.0, 104.0),
	"GoriyaTest2": Vector2(104.0, 72.0),
	"GoriyaTest3": Vector2(104.0, 40.0),
}
const APPEARING_STATE := 1
const WALKING_STATE := 2
const ATTACKING_STATE := 3
const KNOCKBACK_STATE := 4
const DEAD_STATE := 6
const PROJECTILE_RETURNING_STATE := 2
const ENEMY_HIT_SFX_PATH := "res://assets/placeholders/audio/sfx/enemy_death.wav"
const FRAME_LIMIT := 240
const EXPECTED_BOOMERANG_FRAME_RECTS := [
	Rect2(96.0, 0.0, 8.0, 8.0),
	Rect2(104.0, 0.0, 8.0, 8.0),
	Rect2(112.0, 0.0, 8.0, 8.0),
	Rect2(96.0, 9.0, 8.0, 8.0),
	Rect2(104.0, 9.0, 8.0, 8.0),
	Rect2(112.0, 9.0, 8.0, 8.0),
	Rect2(120.0, 9.0, 8.0, 8.0),
]


func _initialize() -> void:
	if not await _check_goriya_behavior():
		quit(1)
		return
	if not await _check_boomerang_player_interactions():
		quit(1)
		return
	if not await _check_room16_placement_and_lifecycle():
		quit(1)
		return

	print("Goriya enemy check passed.")
	quit(0)


func _check_goriya_behavior() -> bool:
	var scene := load(GORIYA_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + GORIYA_SCENE_PATH + ".")
		return false

	var goriya := scene.instantiate() as CharacterBody2D
	root.add_child(goriya)
	await process_frame

	goriya.set("appear_frame_duration", 0.01)
	goriya.set("death_frame_duration", 0.01)
	goriya.set("attack_interval_range", Vector2(0.02, 0.02))
	goriya.set("boomerang_outward_tiles", 0.5)
	goriya.set("boomerang_flight_speed", 256.0)
	goriya.set("boomerang_return_speed", 256.0)
	goriya.set("boomerang_pause_duration", 0.01)
	goriya.set("knockback_duration", 0.01)
	goriya.set("knockback_stun_duration", 0.02)
	goriya.call("appear")

	if int(goriya.get("state")) != APPEARING_STATE:
		return _fail(goriya, "Goriya should begin with the shared enemy appear poof.")
	if not _check_stats(goriya):
		return false

	if not await _wait_for_state(goriya, WALKING_STATE):
		return _fail(goriya, "Goriya did not enter walking after appearing.")
	if not _check_cardinal_movement(goriya):
		return _fail(goriya, "Goriya picked a non-cardinal walking direction.")
	if not _check_walk_sprite_frames(goriya):
		return false

	if not await _wait_for_state(goriya, ATTACKING_STATE):
		return _fail(goriya, "Goriya did not start a boomerang attack after its timer.")
	if not _check_attack_uses_walk_frame(goriya):
		return false

	var attack_position := goriya.position
	await physics_frame
	if goriya.position.distance_to(attack_position) > 0.01:
		return _fail(goriya, "Goriya should freeze while its boomerang is active.")

	var boomerang := goriya.call("get_active_boomerang") as Node2D
	if boomerang == null:
		return _fail(goriya, "Goriya attack should spawn a boomerang projectile.")
	if not boomerang.is_in_group("enemy_projectile"):
		return _fail(goriya, "Goriya boomerang should join the enemy_projectile group.")
	if not await _check_boomerang_primitive_spin(boomerang):
		return _fail(goriya, "Goriya boomerang should animate through seven single-tile frame regions.")

	if not await _wait_for_state(goriya, WALKING_STATE):
		return _fail(goriya, "Goriya should resume walking after catching its boomerang.")

	if not await _check_three_hit_defeat_and_boomerang_despawn(goriya):
		return false

	goriya.queue_free()
	return true


func _check_boomerang_player_interactions() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await process_frame

	var player := dungeon.get_node("Player") as CharacterBody2D
	player.set("health_halves", int(player.call("get_max_health_halves")))
	player.set("contact_damage_cooldown_remaining", 0.0)
	player.position = Vector2(100.0, 100.0)
	player.call("set_scripted_walk_direction", Vector2.LEFT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	var owner := Node2D.new()
	owner.name = "BoomerangOwner"
	owner.position = Vector2(40.0, 94.0)
	root.add_child(owner)

	var blocked := BOOMERANG_SCRIPT.new()
	root.add_child(blocked)
	blocked.call("launch", owner, Vector2(94.0, 94.0), Vector2.RIGHT)
	if not await _wait_for_projectile_state(blocked, PROJECTILE_RETURNING_STATE):
		return _fail(dungeon, "Shield block should force the boomerang to return early.")

	if int(player.call("get_health_halves")) != int(player.call("get_max_health_halves")):
		return _fail(dungeon, "Shield-facing Link should not take boomerang damage.")

	blocked.queue_free()
	await process_frame

	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)
	player.set("contact_damage_cooldown_remaining", 0.0)
	var damaging := BOOMERANG_SCRIPT.new()
	root.add_child(damaging)
	damaging.call("launch", owner, Vector2(94.0, 94.0), Vector2.RIGHT)
	if not await _wait_for_projectile_state(damaging, PROJECTILE_RETURNING_STATE):
		return _fail(dungeon, "Boomerang should return after damaging Link.")

	if int(player.call("get_health_halves")) != int(player.call("get_max_health_halves")) - 2:
		return _fail(dungeon, "Unblocked Goriya boomerang should deal one full heart.")

	damaging.queue_free()
	owner.queue_free()
	dungeon.free()
	return true


func _check_room16_placement_and_lifecycle() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await process_frame

	var goriyas: Array[Node2D] = []
	for goriya_name in ROOM16_GORIYA_POSITIONS.keys():
		var goriya_path := ROOM16_PATH + "/Room/Enemies/" + str(goriya_name)
		var placed_goriya := dungeon.get_node_or_null(goriya_path) as Node2D
		if placed_goriya == null:
			return _fail(dungeon, "Room 16 is missing its " + str(goriya_name) + " enemy.")
		if not placed_goriya.scene_file_path.ends_with("goriya.tscn"):
			return _fail(dungeon, "Room 16 " + str(goriya_name) + " should instance the reusable Goriya scene.")

		var expected_position: Vector2 = ROOM16_GORIYA_POSITIONS[goriya_name]
		if placed_goriya.position != expected_position:
			return _fail(dungeon, "Room 16 " + str(goriya_name) + " should be placed at " + str(expected_position) + ".")
		if placed_goriya.visible:
			return _fail(dungeon, "Room 16 " + str(goriya_name) + " should be hidden before Room 16 is active.")

		placed_goriya.set("attack_interval_range", Vector2(99.0, 99.0))
		goriyas.append(placed_goriya)

	dungeon.call("_hide_all_room_enemies")
	dungeon.call("_move_to_room_coords", ROOM16_COORDS)
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	for placed_goriya in goriyas:
		if not placed_goriya.visible:
			return _fail(dungeon, placed_goriya.name + " should appear when Room 16 becomes active.")
		if int(placed_goriya.get("state")) != APPEARING_STATE:
			return _fail(dungeon, placed_goriya.name + " should start in its appear state.")
		placed_goriya.set("appear_frame_duration", 0.01)

	if not await _check_room16_goriyas_can_move(goriyas):
		return _fail(dungeon, "Room 16 Goriyas should not spawn pinned against actor-only collision.")

	dungeon.free()
	return true


func _check_room16_goriyas_can_move(goriyas: Array[Node2D]) -> bool:
	var start_positions := {}
	for placed_goriya in goriyas:
		start_positions[placed_goriya] = placed_goriya.position

	var frame_limit := 60
	while frame_limit > 0:
		var all_moved := true
		for placed_goriya in goriyas:
			if placed_goriya.position.distance_to(start_positions[placed_goriya]) < 2.0:
				all_moved = false
				break
		if all_moved:
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _check_stats(goriya: Node) -> bool:
	var hurt_rect: Rect2 = goriya.call("get_player_attack_hurt_rect")
	if hurt_rect.size != Vector2(16.0, 16.0):
		return _fail(goriya, "Goriya attack/contact hurt box should be exactly 16x16, found " + str(hurt_rect.size) + ".")
	if int(goriya.call("get_player_contact_damage_halves")) != 1:
		return _fail(goriya, "Goriya contact damage should be one half-heart.")
	if int(goriya.get("health_units_remaining")) != 3:
		return _fail(goriya, "Goriya should have exactly 3 HP.")
	if float(goriya.get("move_speed")) != 36.0:
		return _fail(goriya, "Goriya movement speed should be slower and more deliberate than Link.")

	var shape := goriya.get_node("CollisionShape2D").shape as RectangleShape2D
	if shape == null or shape.size != Vector2(16.0, 16.0):
		return _fail(goriya, "Goriya physics collision shape should be exactly 16x16.")
	if int(goriya.collision_layer) != 8 or (int(goriya.collision_mask) & 8) == 0:
		return _fail(goriya, "Goriyas should collide with each other so they cannot visually stack into one broken sprite.")

	return true


func _check_cardinal_movement(goriya: Node) -> bool:
	var direction: Vector2 = goriya.get("move_direction")
	return (
		direction == Vector2.LEFT
		or direction == Vector2.RIGHT
		or direction == Vector2.UP
		or direction == Vector2.DOWN
	)


func _check_walk_sprite_frames(goriya: Node) -> bool:
	var sprite := goriya.get_node("Sprite") as Sprite2D
	goriya.call("_set_goriya_walk_frame", Vector2.DOWN, 0)
	if sprite.region_rect != Rect2(0, 0, 16, 16):
		return _fail(goriya, "Goriya down walk frame 1 should use the provided forward sprite.")
	goriya.call("_set_goriya_walk_frame", Vector2.DOWN, 1)
	if sprite.region_rect != Rect2(16, 0, 16, 16):
		return _fail(goriya, "Goriya down walk frame 2 should use the provided forward sprite.")
	goriya.call("_set_goriya_walk_frame", Vector2.UP, 0)
	if sprite.region_rect != Rect2(32, 0, 16, 16):
		return _fail(goriya, "Goriya up walk frame 1 should use the provided backward sprite.")
	goriya.call("_set_goriya_walk_frame", Vector2.UP, 1)
	if sprite.region_rect != Rect2(48, 0, 16, 16):
		return _fail(goriya, "Goriya up walk frame 2 should use the provided backward sprite.")
	goriya.call("_set_goriya_walk_frame", Vector2.RIGHT, 0)
	if sprite.region_rect != Rect2(64, 0, 16, 16) or sprite.flip_h:
		return _fail(goriya, "Goriya right walk frame 1 should use the provided sideways sprite.")
	goriya.call("_set_goriya_walk_frame", Vector2.RIGHT, 1)
	if sprite.region_rect != Rect2(80, 0, 16, 16) or sprite.flip_h:
		return _fail(goriya, "Goriya right walk frame 2 should use the provided sideways sprite.")
	goriya.call("_set_goriya_walk_frame", Vector2.LEFT, 1)
	if sprite.region_rect != Rect2(80, 0, 16, 16) or not sprite.flip_h:
		return _fail(goriya, "Goriya left walk should mirror the provided sideways sprite.")

	return true


func _check_attack_uses_walk_frame(goriya: Node) -> bool:
	var sprite := goriya.get_node("Sprite") as Sprite2D
	goriya.set("facing_direction", Vector2.RIGHT)
	goriya.call("_set_attack_sprite_frame")
	if sprite.region_rect != Rect2(64, 0, 16, 16):
		return _fail(goriya, "Goriya should not use a separate throw frame when launching the boomerang.")

	return true


func _check_boomerang_primitive_spin(boomerang: Node2D) -> bool:
	var sprite := boomerang.get_node("Sprite") as Sprite2D
	if sprite == null:
		return false
	if absf(sprite.rotation) > 0.001 or sprite.flip_h or sprite.flip_v:
		return false

	for frame_index in range(EXPECTED_BOOMERANG_FRAME_RECTS.size()):
		boomerang.call("_update_spin_frame", frame_index)
		if sprite.region_rect != EXPECTED_BOOMERANG_FRAME_RECTS[frame_index]:
			return false
		if sprite.region_rect.size != Vector2(8.0, 8.0):
			return false
		if absf(sprite.rotation) > 0.001 or sprite.flip_h or sprite.flip_v:
			return false

	return true


func _check_three_hit_defeat_and_boomerang_despawn(goriya: Node) -> bool:
	var audio_manager := root.get_node_or_null("AudioManager")
	goriya.set("state", WALKING_STATE)
	goriya.set("health_units_remaining", 3)
	if audio_manager != null and audio_manager.has_method("stop_all"):
		audio_manager.call("stop_all")
	goriya.call("receive_player_attack", null, 1)
	if int(goriya.get("health_units_remaining")) != 2:
		return _fail(goriya, "Goriya should have 2 HP after one sword hit.")
	if not _audio_stream_loaded(audio_manager, ENEMY_HIT_SFX_PATH):
		return _fail(goriya, "Goriya should play the normal enemy hit sound on a nonlethal hit.")
	if bool(goriya.call("is_defeated")):
		return _fail(goriya, "Goriya should survive the first sword hit.")
	if float(goriya.get("hit_invincibility_time_remaining")) <= 0.0:
		return _fail(goriya, "Goriya should briefly become invincible after a nonlethal hit.")
	if bool(goriya.call("can_be_hit_by_player_attack")):
		return _fail(goriya, "Goriya should reject hits during the damage color cycle.")

	if audio_manager != null and audio_manager.has_method("stop_all"):
		audio_manager.call("stop_all")
	goriya.call("receive_player_attack", null, 1)
	if int(goriya.get("health_units_remaining")) != 2:
		return _fail(goriya, "Goriya should ignore hits during the damage color cycle.")
	if _audio_stream_loaded(audio_manager, ENEMY_HIT_SFX_PATH):
		return _fail(goriya, "Goriya should not play the enemy hit sound when hit-invincible.")

	await _wait_for_hit_invincibility_clear(goriya)

	if audio_manager != null and audio_manager.has_method("stop_all"):
		audio_manager.call("stop_all")
	goriya.call("receive_player_attack", null, 1)
	if int(goriya.get("health_units_remaining")) != 1:
		return _fail(goriya, "Goriya should have 1 HP after two sword hits.")
	if not _audio_stream_loaded(audio_manager, ENEMY_HIT_SFX_PATH):
		return _fail(goriya, "Goriya should play the normal enemy hit sound on the second valid hit.")
	if bool(goriya.call("is_defeated")):
		return _fail(goriya, "Goriya should survive the second sword hit.")

	await _wait_for_hit_invincibility_clear(goriya)

	goriya.set("state", ATTACKING_STATE)
	goriya.call("_spawn_boomerang")
	var boomerang := goriya.call("get_active_boomerang") as Node
	if boomerang == null:
		return _fail(goriya, "Goriya should have a boomerang before the lethal hit test.")

	if audio_manager != null and audio_manager.has_method("stop_all"):
		audio_manager.call("stop_all")
	goriya.call("receive_player_attack", null, 1)
	if not _audio_stream_loaded(audio_manager, ENEMY_HIT_SFX_PATH):
		return _fail(goriya, "Goriya should play the normal enemy hit sound on the lethal hit.")

	if goriya.call("get_active_boomerang") != null:
		return _fail(goriya, "Goriya should despawn its boomerang immediately on death.")

	var frame_limit := FRAME_LIMIT
	while not bool(goriya.call("is_defeated")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not bool(goriya.call("is_defeated")):
		return _fail(goriya, "Goriya should die after exactly three weapon hits.")

	return true


func _wait_for_hit_invincibility_clear(enemy: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while float(enemy.get("hit_invincibility_time_remaining")) > 0.0 and frame_limit > 0:
		await physics_frame
		frame_limit -= 1


func _audio_stream_loaded(audio_manager: Node, expected_path: String) -> bool:
	if audio_manager == null:
		return false

	for child in audio_manager.get_children():
		if not child is AudioStreamPlayer:
			continue
		if not child.name.begins_with("SoundEffectPlayer"):
			continue
		var player := child as AudioStreamPlayer
		if player.stream != null and player.stream.resource_path == expected_path:
			return true

	return false


func _wait_for_state(enemy: Node, expected_state: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while int(enemy.get("state")) != expected_state and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return int(enemy.get("state")) == expected_state


func _wait_for_projectile_state(projectile: Node, expected_state: int) -> bool:
	var frame_limit := 30
	while int(projectile.get("state")) != expected_state and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return int(projectile.get("state")) == expected_state


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		return null

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	return dungeon


func _fail(owner: Node, message: String) -> bool:
	push_error(message)
	if owner != null:
		owner.queue_free()
	return false
