extends SceneTree

const AQUAMENTUS_SCENE_PATH := "res://scenes/enemies/aquamentus.tscn"
const FIREBALL_SCRIPT := preload("res://scripts/aquamentus_fireball.gd")
const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM13_COORDS := Vector2i(2, -4)
const ROOM13_BOSS_PATH := "World/Room13_boss_scene/Room/Enemies/Aquamentus"
const ROOM13_DOOR_PATH := "World/Room13_boss_scene/Room/Blockers/LockedEastBossDoor"
const ROOM13_HEART_CONTAINER_PATH := "World/Room13_boss_scene/Room/Pickups/HeartContainer"
const HEART_CONTAINER_PICKUP_ID := "room_13_boss_heart_container"
const HEART_FULL_RECT := Rect2(19.0, 1.0, 7.0, 8.0)
const HEART_CONTAINER_POSITION := Vector2(208.0, 88.0)
const APPEARING_STATE := 1
const SHUFFLING_STATE := 2
const ATTACKING_STATE := 3
const DEAD_STATE := 5
const FRAME_LIMIT := 180


func _initialize() -> void:
	if not await _check_aquamentus_behavior():
		quit(1)
		return
	if not await _check_fireball_ignores_small_shield():
		quit(1)
		return
	if not await _check_room13_placement_and_boss_lock():
		quit(1)
		return

	print("Aquamentus enemy check passed.")
	quit(0)


func _check_aquamentus_behavior() -> bool:
	var scene := load(AQUAMENTUS_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + AQUAMENTUS_SCENE_PATH + ".")
		return false

	var boss := scene.instantiate() as Node2D
	boss.position = Vector2(208.0, 80.0)
	root.add_child(boss)
	await process_frame

	boss.set("appear_frame_duration", 0.01)
	boss.set("death_frame_duration", 0.01)
	boss.set("attack_interval", 100.0)
	boss.call("appear")

	if int(boss.get("state")) != APPEARING_STATE:
		return _fail(boss, "Aquamentus should begin with the shared enemy appear poof.")
	if not _check_stats_and_hurt_boxes(boss):
		return false

	if not await _wait_for_state(boss, SHUFFLING_STATE):
		return _fail(boss, "Aquamentus did not enter horizontal shuffling after appearing.")

	var start_position := boss.position
	await _wait_for_frames(20)
	if absf(boss.position.y - start_position.y) > 0.01:
		return _fail(boss, "Aquamentus should stay locked to one Y position.")
	if boss.position.x >= start_position.x:
		return _fail(boss, "Aquamentus should first shuffle left from the right side.")
	if boss.position.x < float(boss.get("patrol_left_x")) or boss.position.x > float(boss.get("patrol_right_x")):
		return _fail(boss, "Aquamentus moved outside its right-side patrol range.")

	var position_before_hit := boss.position
	boss.call("receive_player_attack", null, 1)
	if int(boss.get("health_units_remaining")) != 5:
		return _fail(boss, "One wooden-sword hit should leave Aquamentus at 5 HP.")
	if boss.position.distance_to(position_before_hit) > 0.01:
		return _fail(boss, "Aquamentus should not be knocked back by sword hits.")
	if int(boss.get("state")) != SHUFFLING_STATE:
		return _fail(boss, "Aquamentus should keep shuffling after a nonlethal sword hit.")
	if float(boss.get("hit_invincibility_time_remaining")) <= 0.0:
		return _fail(boss, "Aquamentus should briefly become invincible after a nonlethal hit.")
	if bool(boss.call("can_be_hit_by_player_attack")):
		return _fail(boss, "Aquamentus should reject hits during the damage color cycle.")

	boss.call("receive_player_attack", null, 1)
	if int(boss.get("health_units_remaining")) != 5:
		return _fail(boss, "Aquamentus should ignore hits during the damage color cycle.")

	await _wait_for_hit_invincibility_clear(boss)
	boss.call("receive_player_attack", null, 1)
	if int(boss.get("health_units_remaining")) != 4:
		return _fail(boss, "Aquamentus should accept hits again after the color cycle ends.")

	boss.set("attack_interval", 0.0)
	boss.set("attack_time_remaining", 0.0)
	boss.set("fireball_speed", 0.0)
	await process_frame
	if int(boss.get("state")) != ATTACKING_STATE:
		return _fail(boss, "Aquamentus should enter its attack pause when the fire timer expires.")

	await process_frame
	var fireballs := _get_enemy_projectiles()
	if fireballs.size() != 3:
		return _fail(boss, "Aquamentus attack should spawn exactly three fireballs.")
	if not _check_fireball_directions(fireballs):
		return _fail(boss, "Aquamentus fireballs should split up-left, left, and down-left.")

	for fireball in fireballs:
		if is_instance_valid(fireball):
			fireball.queue_free()

	boss.queue_free()
	return true


func _check_stats_and_hurt_boxes(boss: Node2D) -> bool:
	if int(boss.get("health_units_remaining")) != 6:
		return _fail(boss, "Level 1 Aquamentus should have exactly 6 HP.")
	if int(boss.call("get_player_contact_damage_halves")) != 1:
		return _fail(boss, "Aquamentus contact damage should be one half-heart.")

	var head_rect: Rect2 = boss.call("get_player_attack_hurt_rect")
	var contact_rect: Rect2 = boss.call("get_player_contact_rect")
	if contact_rect.size != Vector2(32.0, 32.0):
		return _fail(boss, "Aquamentus contact rect should cover a 2x2 tile footprint.")
	if head_rect.size.x >= contact_rect.size.x:
		return _fail(boss, "Aquamentus attack hurtbox should be limited to the head/horn area.")
	if head_rect.get_center().x >= contact_rect.get_center().x:
		return _fail(boss, "Aquamentus vulnerable head/horn hurtbox should stay on his left-facing front half.")

	var tail_rect := Rect2(boss.global_position + Vector2(4.0, -8.0), Vector2(12.0, 16.0))
	if tail_rect.intersects(head_rect, true):
		return _fail(boss, "Aquamentus tail/back area should not overlap the vulnerable hurtbox.")

	return true


func _check_fireball_ignores_small_shield() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await physics_frame

	var player := dungeon.get_node("Player") as CharacterBody2D
	player.set("health_halves", int(player.call("get_max_health_halves")))
	player.set("contact_damage_cooldown_remaining", 0.0)
	player.position = Vector2(100.0, 100.0)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	if not bool(player.call("is_blocking_projectile", Vector2.LEFT)):
		return _fail(dungeon, "Test setup failed: Link should be facing the incoming fireball.")

	var fireball := FIREBALL_SCRIPT.new()
	fireball.set("flight_speed", 0.0)
	root.add_child(fireball)
	fireball.call("launch", player.global_position, Vector2.LEFT)
	await physics_frame

	if int(player.call("get_health_halves")) != int(player.call("get_max_health_halves")) - 1:
		return _fail(dungeon, "Aquamentus fireballs should ignore the starting Small Shield and deal half-heart damage.")

	if is_instance_valid(fireball):
		fireball.queue_free()
	dungeon.free()
	return true


func _check_room13_placement_and_boss_lock() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await process_frame

	var boss := dungeon.get_node_or_null(ROOM13_BOSS_PATH) as Node2D
	if boss == null:
		return _fail(dungeon, "Room 13 is missing Aquamentus.")
	if not boss.scene_file_path.ends_with("aquamentus.tscn"):
		return _fail(dungeon, "Room 13 Aquamentus should instance the reusable boss scene.")
	if boss.position != Vector2(208.0, 80.0):
		return _fail(dungeon, "Room 13 Aquamentus should start hardlocked at the right side.")
	if boss.visible:
		return _fail(dungeon, "Aquamentus should be hidden before Room 13 is active.")

	var door := dungeon.get_node(ROOM13_DOOR_PATH)
	if bool(door.call("is_open")):
		return _fail(dungeon, "Room 13 boss door should be closed before Aquamentus is defeated.")

	dungeon.call("_move_to_room_coords", ROOM13_COORDS)
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	if not boss.visible:
		return _fail(dungeon, "Aquamentus should appear when Room 13 becomes active.")
	if int(boss.get("state")) != APPEARING_STATE:
		return _fail(dungeon, "Aquamentus should start Room 13 with the enemy poof.")

	var audio_manager := dungeon.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("set_pre_boss_roar_active"):
		audio_manager.call("set_pre_boss_roar_active", true)

	boss.set("death_frame_duration", 0.01)
	boss.call("receive_player_attack", null, 99)
	if audio_manager != null and bool(audio_manager.get("pre_boss_roar_active")):
		return _fail(dungeon, "Aquamentus defeat should shut off the pre-boss roar.")
	var roar_player: AudioStreamPlayer = null
	if audio_manager != null:
		roar_player = audio_manager.get_node_or_null("PreBossRoarPlayer") as AudioStreamPlayer
	if roar_player != null and roar_player.playing:
		return _fail(dungeon, "Aquamentus defeat should stop the active pre-boss roar player.")
	if not await _wait_for_state(boss, DEAD_STATE):
		return _fail(dungeon, "Aquamentus did not finish its death sequence.")
	if not await _wait_for_door_open(door):
		return _fail(dungeon, "Room 13 boss door did not open after Aquamentus was defeated.")
	if not await _check_heart_container_reward(dungeon):
		return false

	dungeon.free()
	return true


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		return null

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	dungeon.set("item_pickup_hold_duration", 0.05)
	root.add_child(dungeon)
	return dungeon


func _check_heart_container_reward(dungeon: Node) -> bool:
	var heart_container := dungeon.get_node_or_null(ROOM13_HEART_CONTAINER_PATH) as Area2D
	if heart_container == null:
		return _fail(dungeon, "Aquamentus should spawn a heart container reward after defeat.")
	if not heart_container.scene_file_path.ends_with("heart_container_pickup.tscn"):
		return _fail(dungeon, "Aquamentus heart reward should instance the reusable heart container pickup scene.")
	if heart_container.position != HEART_CONTAINER_POSITION:
		return _fail(
			dungeon,
			"Heart container should appear at "
			+ str(HEART_CONTAINER_POSITION)
			+ ", found "
			+ str(heart_container.position)
			+ "."
		)
	if not heart_container.visible or not bool(heart_container.get("active")):
		return _fail(dungeon, "Spawned heart container should be visible and active.")

	var player := dungeon.get_node("Player") as CharacterBody2D
	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	player.set("health_halves", 4)
	player.set("contact_damage_cooldown_remaining", 0.0)
	player.global_position = heart_container.global_position
	var overlap_frame_limit := FRAME_LIMIT
	while not heart_container.get_overlapping_bodies().has(player) and overlap_frame_limit > 0:
		await physics_frame
		overlap_frame_limit -= 1

	if not heart_container.get_overlapping_bodies().has(player):
		return _fail(
			dungeon,
			"Heart container did not overlap the player after moving Link to "
			+ str(player.global_position)
			+ ". pickup_global="
			+ str(heart_container.global_position)
			+ " monitoring="
			+ str(heart_container.monitoring)
			+ " bodies="
			+ str(heart_container.get_overlapping_bodies())
		)

	await physics_frame

	if int(player.call("get_max_health_halves")) != 8:
		return _fail(
			dungeon,
			"Heart container should add exactly one max heart. max="
			+ str(player.call("get_max_health_halves"))
			+ " health="
			+ str(player.call("get_health_halves"))
			+ " pickup_active="
			+ str(heart_container.get("active"))
			+ " pickup_collected="
			+ str(heart_container.get("collected"))
		)
	if int(player.call("get_health_halves")) != 8:
		return _fail(dungeon, "Heart container should refill health to the new max.")
	if not bool(dungeon_state.call("is_pickup_collected", HEART_CONTAINER_PICKUP_ID)):
		return _fail(dungeon, "Heart container pickup should be remembered in DungeonState.")
	if heart_container.visible or bool(heart_container.get("active")):
		return _fail(dungeon, "Heart container should hide and deactivate after pickup.")

	var fourth_heart := hud_layer.get_node_or_null("Heart4") as Sprite2D
	if fourth_heart == null:
		return _fail(dungeon, "HUD should create a fourth heart after collecting the heart container.")
	if not fourth_heart.visible or fourth_heart.region_rect != HEART_FULL_RECT:
		return _fail(dungeon, "HUD fourth heart should be visible and full after heart container pickup.")
	if bool(dungeon.get("item_pickup_sequence_active")):
		return _fail(dungeon, "Heart container should act like a basic pickup without the item-get pause sequence.")
	if bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Heart container should not put Link into the item-get pose.")

	return true


func _wait_for_state(node: Node, expected_state: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if int(node.get("state")) == expected_state:
			return true

		await process_frame
		frame_limit -= 1

	return false


func _wait_for_hit_invincibility_clear(enemy: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while float(enemy.get("hit_invincibility_time_remaining")) > 0.0 and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _wait_for_door_open(door: Node) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if bool(door.call("is_open")):
			return true

		await process_frame
		frame_limit -= 1

	return false


func _wait_for_frames(frame_count: int) -> void:
	while frame_count > 0:
		await process_frame
		frame_count -= 1


func _get_enemy_projectiles() -> Array[Node]:
	var projectiles: Array[Node] = []
	for node in get_nodes_in_group("enemy_projectile"):
		if node is Node:
			projectiles.append(node)

	return projectiles


func _check_fireball_directions(fireballs: Array[Node]) -> bool:
	var saw_up := false
	var saw_straight := false
	var saw_down := false
	for fireball in fireballs:
		var direction: Vector2 = fireball.get("direction")
		if direction.x >= 0.0:
			return false
		if direction.y < -0.01:
			saw_up = true
		elif direction.y > 0.01:
			saw_down = true
		else:
			saw_straight = true

	return saw_up and saw_straight and saw_down


func _fail(owner: Node, message: String) -> bool:
	push_error(message)
	owner.free()
	return false
