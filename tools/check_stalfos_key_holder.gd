extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM3_COORDS := Vector2i(1, 0)
const ROOM15_COORDS := Vector2i(0, -4)
const APPEARING_STATE := 1
const WALKING_STATE := 2
const REWARD_APPEARS_SFX_PATH := "res://assets/placeholders/audio/sfx/reward_appears.wav"
const FRAME_LIMIT := 120


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	get_root().add_child(dungeon)

	await process_frame
	await process_frame

	var inventory := dungeon.get_node("/root/InventoryState")
	inventory.call("set_counts", 0, 0, 0)

	if not await _check_room_key_holder(dungeon, ROOM3_COORDS, ["StalfosTest2", "StalfosTest3", "StalfosTest4", "StalfosTest5"]):
		return
	if int(inventory.call("get_keys")) != 1:
		_fail(dungeon, "Room 3 held Stalfos key should add one key after pickup.")
		return

	inventory.call("set_counts", 0, 0, 0)
	if not await _check_room_key_holder(dungeon, ROOM15_COORDS, ["StalfosTest2", "StalfosTest3"]):
		return
	if int(inventory.call("get_keys")) != 1:
		_fail(dungeon, "Room 15 held Stalfos key should add one key after pickup.")
		return

	dungeon.free()
	print("Stalfos key holder check passed.")
	quit(0)


func _check_room_key_holder(dungeon: Node, room_coords: Vector2i, numbered_names: Array[String]) -> bool:
	var room := await _show_room(dungeon, room_coords)
	if room == null:
		_fail(dungeon, "Could not show room at " + str(room_coords) + ".")
		return false

	var holder := room.find_child("StalfosTest", true, false)
	if holder == null:
		_fail(dungeon, "Room at " + str(room_coords) + " is missing unnumbered StalfosTest.")
		return false
	if not bool(holder.get("holds_key")):
		_fail(dungeon, "Unnumbered StalfosTest should hold a key in room " + str(room_coords) + ".")
		return false

	for numbered_name in numbered_names:
		var numbered := room.find_child(numbered_name, true, false)
		if numbered != null and bool(numbered.get("holds_key")):
			_fail(dungeon, numbered_name + " should not hold a key in room " + str(room_coords) + ".")
			return false

	var held_key := holder.get_node_or_null("HeldKey") as Sprite2D
	if held_key == null or not held_key.visible:
		_fail(dungeon, "Held key sprite should be visible on StalfosTest in room " + str(room_coords) + ".")
		return false
	if held_key.position != Vector2.ZERO:
		_fail(dungeon, "Held key sprite should be centered on top of StalfosTest in room " + str(room_coords) + ".")
		return false

	if not _held_key_matches_holder_position(holder as Node2D, held_key):
		_fail(dungeon, "Held key sprite should be attached to StalfosTest in room " + str(room_coords) + ".")
		return false
	if int(holder.get("state")) != APPEARING_STATE:
		_fail(dungeon, "StalfosTest should use the shared enemy appear poof before walking in room " + str(room_coords) + ".")
		return false

	if not await _wait_for_stalfos_walking(holder):
		_fail(dungeon, "StalfosTest should begin walking after the appear poof in room " + str(room_coords) + ".")
		return false

	holder.call("_spawn_random_drop")
	if _count_enemy_loot_drops(room) != 0:
		_fail(dungeon, "Held-key Stalfos should not be able to spawn an extra random drop.")
		return false

	holder.call("receive_player_attack", null, 1)
	await physics_frame
	if not held_key.visible:
		_fail(dungeon, "Held key should stay attached after the first non-lethal Stalfos hit.")
		return false
	if _find_active_key_pickup(room) != null:
		_fail(dungeon, "Stalfos key should not drop before the Stalfos is defeated.")
		return false
	if float(holder.get("hit_invincibility_time_remaining")) <= 0.0:
		_fail(dungeon, "Held-key Stalfos should briefly become invincible after a nonlethal hit.")
		return false

	holder.call("receive_player_attack", null, 1)
	await physics_frame
	if int(holder.get("health_units_remaining")) != 1:
		_fail(dungeon, "Held-key Stalfos should ignore hits during the damage color cycle.")
		return false

	await _wait_for_hit_invincibility_clear(holder)

	var audio_manager := dungeon.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("stop_all"):
		audio_manager.call("stop_all")

	holder.call("receive_player_attack", null, 1)
	await process_frame

	var key_pickup := _find_active_key_pickup(room)
	if key_pickup == null:
		_fail(dungeon, "Stalfos key should become an active pickup after defeat in room " + str(room_coords) + ".")
		return false
	if _count_enemy_loot_drops(room) != 0:
		_fail(dungeon, "Defeated held-key Stalfos should only drop its held key.")
		return false
	if held_key.visible:
		_fail(dungeon, "Held key sprite should hide after the Stalfos drops its key.")
		return false
	if _audio_stream_loaded(audio_manager, REWARD_APPEARS_SFX_PATH):
		_fail(dungeon, "Held-key Stalfos drops should not play the map reward-appears sound.")
		return false

	var expected_position: Vector2 = (holder as Node2D).global_position + holder.get("held_key_offset")
	if key_pickup.global_position.distance_to(expected_position) > 0.01:
		_fail(dungeon, "Dropped Stalfos key should stay at the defeated Stalfos key position.")
		return false

	var player := dungeon.get_node("Player") as CharacterBody2D
	player.global_position = key_pickup.global_position
	var frame_limit := FRAME_LIMIT
	while bool(key_pickup.get("active")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if bool(key_pickup.get("active")):
		_fail(dungeon, "Dropped Stalfos key should be collectible by the player.")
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


func _show_room(dungeon: Node, room_coords: Vector2i) -> Node:
	if dungeon.has_method("_hide_all_room_enemies"):
		dungeon.call("_hide_all_room_enemies")
	if dungeon.has_method("_move_to_room_coords"):
		dungeon.call("_move_to_room_coords", room_coords)
	if dungeon.has_method("_reveal_current_room_enemies"):
		dungeon.call("_reveal_current_room_enemies")

	await process_frame
	await process_frame

	if not dungeon.has_method("_get_current_room_node"):
		return null

	return dungeon.call("_get_current_room_node") as Node


func _held_key_matches_holder_position(holder: Node2D, held_key: Sprite2D) -> bool:
	var expected_position: Vector2 = holder.global_position + holder.get("held_key_offset")
	return held_key.global_position.distance_to(expected_position) <= 0.01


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


func _count_enemy_loot_drops(room: Node) -> int:
	var count := 0
	for drop in get_nodes_in_group("enemy_loot_drop"):
		if is_instance_valid(drop) and _node_is_descendant_of(drop, room):
			count += 1

	return count


func _node_is_descendant_of(node: Node, possible_parent: Node) -> bool:
	var current := node.get_parent()
	while current != null:
		if current == possible_parent:
			return true
		current = current.get_parent()

	return false


func _find_active_key_pickup(room: Node) -> Node2D:
	for child in room.get_node("Room").get_children():
		if not child.name.begins_with("SmallKeyPickup"):
			continue
		if child.get("active") == null:
			continue
		if bool(child.get("active")) and child is Node2D:
			return child as Node2D

	return null


func _fail(root_node: Node, message: String) -> void:
	push_error(message)
	root_node.free()
	quit(1)
