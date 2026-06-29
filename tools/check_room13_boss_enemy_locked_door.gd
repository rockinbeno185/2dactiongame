extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const ROOM13_PATH := "World/Room13_boss_scene"
const BOSS_DOOR_PATH := "World/Room13_boss_scene/Room/Blockers/LockedEastBossDoor"
const ENEMY_CONTAINER_PATH := "World/Room13_boss_scene/Room/Enemies"
const AQUAMENTUS_PATH := "World/Room13_boss_scene/Room/Enemies/Aquamentus"
const BOSS_BLOCKER_ID := "room_13_boss_east_enemy_lock_door"
const FRAME_LIMIT := 120
const EXPECTED_REGIONS := {
	"TopLeft": Rect2(48, 80, 8, 8),
	"TopRight": Rect2(56, 80, 8, 8),
	"BottomLeft": Rect2(48, 88, 8, 8),
	"BottomRight": Rect2(56, 88, 8, 8),
}


func _initialize() -> void:
	var dungeon := _make_dungeon()
	await process_frame
	await process_frame

	var dungeon_state := dungeon.get_node("/root/DungeonState")
	dungeon_state.call("reset")

	var room13 := dungeon.get_node(ROOM13_PATH)
	var door := dungeon.get_node(BOSS_DOOR_PATH)
	var enemy_container := dungeon.get_node(ENEMY_CONTAINER_PATH)
	var aquamentus := dungeon.get_node_or_null(AQUAMENTUS_PATH)

	if not _check_boss_door_setup(room13, door):
		_fail(dungeon, "Room 13 boss door setup is wrong.")
		return
	if aquamentus == null:
		_fail(dungeon, "Room 13 is missing its Aquamentus boss enemy.")
		return
	if aquamentus.get_parent() != enemy_container:
		_fail(dungeon, "Aquamentus should be inside Room 13's enemy container.")
		return
	if not aquamentus.scene_file_path.ends_with("aquamentus.tscn"):
		_fail(dungeon, "Aquamentus should instance the reusable boss scene.")
		return

	await _wait_for_frames(5)
	if not _check_closed(door, "Room 13 boss door before boss defeat"):
		_fail(dungeon, "Room 13 boss door opened before Aquamentus was defeated.")
		return

	aquamentus.set("death_frame_duration", 0.01)
	aquamentus.call("appear")
	await _wait_for_frames(2)

	aquamentus.call("receive_player_attack", null, 99)
	if not await _wait_for_door_open(door):
		_fail(dungeon, "Room 13 boss door did not open after Aquamentus was defeated.")
		return

	if bool(dungeon_state.call("is_blocker_open", BOSS_BLOCKER_ID)):
		_fail(dungeon, "Room 13 boss door should not save a permanent open state yet.")
		return

	dungeon.free()
	print("Room 13 boss enemy-locked east door check passed.")
	quit(0)


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	return dungeon


func _check_boss_door_setup(room13: Node, door: Node) -> bool:
	if not bool(room13.get("starts_locked")):
		push_error("Room 13 enemy lock should start locked.")
		return false
	if bool(room13.get("lock_after_entry")):
		push_error("Room 13 enemy lock should not wait for an entry transition.")
		return false
	if bool(room13.get("open_when_enemy_container_empty")):
		push_error("Room 13 enemy lock should stay closed while the boss enemy is missing.")
		return false
	if (door as Node2D).position != Vector2(224, 80):
		push_error("Room 13 boss door should be at Vector2(224, 80), found " + str((door as Node2D).position) + ".")
		return false
	if door.get("blocker_id") != BOSS_BLOCKER_ID:
		push_error("Room 13 boss door should use blocker_id " + BOSS_BLOCKER_ID + ".")
		return false
	if bool(door.get("starts_open")):
		push_error("Room 13 boss door blocker should start closed.")
		return false
	if bool(door.get("requires_key")):
		push_error("Room 13 boss door should not require a key.")
		return false
	if bool(door.get("open_on_player_touch")):
		push_error("Room 13 boss door should not open from player touch.")
		return false
	if bool(door.get("open_on_bomb_hit")):
		push_error("Room 13 boss door should not open from bombs.")
		return false

	for sprite_name in EXPECTED_REGIONS.keys():
		var sprite := door.get_node("Visuals/" + sprite_name) as Sprite2D
		if sprite.region_rect != EXPECTED_REGIONS[sprite_name]:
			push_error(sprite_name + " region should be " + str(EXPECTED_REGIONS[sprite_name]) + ", found " + str(sprite.region_rect) + ".")
			return false

	return _check_closed(door, "Room 13 boss door initial state")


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


func _check_closed(door: Node, label: String) -> bool:
	if bool(door.call("is_open")):
		push_error(label + " should be closed.")
		return false
	if not door.get_node("Visuals").visible:
		push_error(label + " visuals should be visible while closed.")
		return false
	if (door.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " collision should be enabled while closed.")
		return false

	return true


func _fail(dungeon: Node, message: String) -> void:
	push_error(message)
	dungeon.free()
	quit(1)
