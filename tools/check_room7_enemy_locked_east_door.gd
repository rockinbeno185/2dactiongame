extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
const ROOM7_PATH := "World/Room7Scene"
const EVENT_DOOR_PATH := "World/Room7Scene/Room/Blockers/LockedEastEventDoor"
const EVENT_BLOCKER_ID := "room_7_east_enemy_lock_door"
const FRAME_LIMIT := 240
const ROOM8_WORLD_POSITION := Vector2(256, 528)
const EXPECTED_REGIONS := {
	"TopLeft": Rect2(48, 80, 8, 8),
	"TopRight": Rect2(56, 80, 8, 8),
	"BottomLeft": Rect2(48, 88, 8, 8),
	"BottomRight": Rect2(56, 88, 8, 8),
}


func _initialize() -> void:
	if not await _check_entry_from_east():
		quit(1)
		return
	if not await _check_entry_from_north():
		quit(1)
		return

	print("Room 7 enemy-locked east door check passed.")
	quit(0)


func _check_entry_from_east() -> bool:
	var dungeon := _make_dungeon()
	await process_frame
	await process_frame
	_reset_dungeon_state(dungeon)

	var door := dungeon.get_node(EVENT_DOOR_PATH)
	if not _check_event_door_setup(dungeon, door):
		return _fail(dungeon, "Room 7 east enemy door setup is wrong.")

	var player := dungeon.get_node("Player") as Node2D
	dungeon.call("_begin_room_transition", Vector2i.UP)
	await _wait_for_transition(dungeon)
	dungeon.call("_begin_room_transition", Vector2i.UP)
	await _wait_for_transition(dungeon)

	player.position = Vector2(-6.0, 150.0)
	dungeon.call("_begin_room_transition", Vector2i.LEFT)
	await _wait_for_transition(dungeon)
	await process_frame

	var passed := await _check_lock_flow(
		dungeon,
		door,
		player,
		Vector2(208.0, 150.0),
		"after entering from the east"
	)
	dungeon.free()
	return passed


func _check_entry_from_north() -> bool:
	var dungeon := _make_dungeon()
	await process_frame
	await process_frame
	_reset_dungeon_state(dungeon)

	var door := dungeon.get_node(EVENT_DOOR_PATH)
	if not _check_event_door_setup(dungeon, door):
		return _fail(dungeon, "Room 7 east enemy door setup is wrong for north entry.")

	var player := dungeon.get_node("Player") as Node2D
	var world := dungeon.get_node("World") as Node2D
	dungeon.set("current_room_x", -1)
	dungeon.set("current_room_y", -3)
	world.position = ROOM8_WORLD_POSITION

	player.position = Vector2(128.0, 246.0)
	dungeon.call("_begin_room_transition", Vector2i.DOWN)
	await _wait_for_transition(dungeon)
	await process_frame

	var passed := await _check_lock_flow(
		dungeon,
		door,
		player,
		Vector2(128.0, 104.0),
		"after entering from the north"
	)
	dungeon.free()
	return passed


func _check_lock_flow(dungeon: Node, door: Node, player: Node2D, cleared_entry_position: Vector2, label: String) -> bool:
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	var room := dungeon.call("_get_current_room_node") as Node
	if room != dungeon.get_node(ROOM7_PATH):
		return _fail(dungeon, "Expected to enter Room 7 " + label + ".")

	if not _check_open(door, "Room 7 east enemy door before clearing entry " + label):
		return _fail(dungeon, "Room 7 east enemy door closed before the player left the doorway " + label + ".")

	player.position = cleared_entry_position
	await process_frame
	await process_frame

	if not _check_closed(door, "Room 7 east enemy door after clearing entry " + label):
		return _fail(dungeon, "Room 7 east enemy door did not close after the player cleared the doorway " + label + ".")

	var enemies := _get_room_enemies(room)
	if enemies.is_empty():
		return _fail(dungeon, "Room 7 should have Keese for the enemy-lock door check.")

	await _defeat_enemies(enemies.slice(0, enemies.size() - 1), player)
	await process_frame
	if not _check_closed(door, "Room 7 east enemy door before final Keese is defeated " + label):
		return _fail(dungeon, "Room 7 east enemy door opened before every Keese was defeated " + label + ".")

	await _defeat_enemies([enemies[enemies.size() - 1]], player)
	if not await _wait_for_door_open(door):
		return _fail(dungeon, "Room 7 east enemy door did not open after the final Keese defeat animation " + label + ".")

	if bool(dungeon_state.call("is_blocker_open", EVENT_BLOCKER_ID)):
		return _fail(dungeon, "Room 7 enemy-lock door should not save a permanent open state.")

	return true


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	return dungeon


func _reset_dungeon_state(dungeon: Node) -> void:
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	dungeon_state.call("reset")


func _check_event_door_setup(dungeon: Node, door: Node) -> bool:
	var room7 := dungeon.get_node(ROOM7_PATH)
	if not bool(room7.get("trigger_when_entering_from_east")):
		push_error("Room 7 enemy door should trigger after entering from the east.")
		return false
	if not bool(room7.get("trigger_when_entering_from_north")):
		push_error("Room 7 enemy door should trigger after entering from the north.")
		return false
	if (door as Node2D).position != Vector2(224, 80):
		push_error("Room 7 east enemy door should be at Vector2(224, 80), found " + str((door as Node2D).position) + ".")
		return false
	if door.get("blocker_id") != EVENT_BLOCKER_ID:
		push_error("Room 7 east enemy door should use blocker_id " + EVENT_BLOCKER_ID + ".")
		return false
	if not bool(door.get("starts_open")):
		push_error("Room 7 east enemy door should start open.")
		return false
	if bool(door.get("requires_key")):
		push_error("Room 7 east enemy door should not require a key.")
		return false
	if bool(door.get("open_on_player_touch")):
		push_error("Room 7 east enemy door should not open from player touch.")
		return false
	if bool(door.get("open_on_bomb_hit")):
		push_error("Room 7 east enemy door should not open from bombs.")
		return false

	for sprite_name in EXPECTED_REGIONS.keys():
		var sprite := door.get_node("Visuals/" + sprite_name) as Sprite2D
		if sprite.region_rect != EXPECTED_REGIONS[sprite_name]:
			push_error(sprite_name + " region should be " + str(EXPECTED_REGIONS[sprite_name]) + ", found " + str(sprite.region_rect) + ".")
			return false

	return _check_open(door, "Room 7 east enemy door initial state")


func _defeat_enemies(enemies: Array, player: Node) -> void:
	for enemy in enemies:
		enemy.set("death_frame_duration", 0.01)
		enemy.call("receive_player_attack", player)

	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		var all_defeated := true
		for enemy in enemies:
			if not bool(enemy.call("is_defeated")):
				all_defeated = false
				break

		if all_defeated:
			return

		await process_frame
		frame_limit -= 1


func _wait_for_transition(dungeon: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(dungeon.get("transitioning")) and frame_limit > 0:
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


func _get_room_enemies(room: Node) -> Array[Node]:
	var room_enemies: Array[Node] = []
	for enemy in get_nodes_in_group(ROOM_ENEMY_GROUP):
		if _node_is_descendant_of(enemy, room):
			room_enemies.append(enemy)

	return room_enemies


func _node_is_descendant_of(node: Node, possible_parent: Node) -> bool:
	var current := node.get_parent()
	while current != null:
		if current == possible_parent:
			return true
		current = current.get_parent()

	return false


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


func _check_open(door: Node, label: String) -> bool:
	if not bool(door.call("is_open")):
		push_error(label + " should be open.")
		return false
	if door.get_node("Visuals").visible:
		push_error(label + " visuals should be hidden while open.")
		return false
	if not (door.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " collision should be disabled while open.")
		return false

	return true


func _fail(dungeon: Node, message: String) -> bool:
	push_error(message)
	dungeon.free()
	return false
