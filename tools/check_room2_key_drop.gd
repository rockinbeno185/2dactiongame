extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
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
	root.add_child(dungeon)

	await process_frame
	await process_frame

	var inventory := dungeon.get_node("/root/InventoryState")
	inventory.call("set_counts", 0, 0, 0)

	var player := dungeon.get_node("Player") as CharacterBody2D
	dungeon.call("_begin_room_transition", Vector2i.LEFT)
	await _wait_for_transition(dungeon)
	await process_frame

	var room := dungeon.call("_get_current_room_node") as Node
	var key_drop := room.get_node("Room/KeyDrop") as Area2D
	var enemies := _get_room_enemies(room)
	if enemies.size() != 3:
		_fail(dungeon, "Expected three Room_2 Keese, found " + str(enemies.size()) + ".")
		return
	if key_drop.visible:
		_fail(dungeon, "Room_2 key was visible before the Keese were defeated.")
		return

	await _defeat_enemies(enemies.slice(0, 2), player)
	if key_drop.visible:
		_fail(dungeon, "Room_2 key appeared before every Keese was defeated.")
		return

	await _defeat_enemies([enemies[2]], player)
	if not await _wait_for_key_visible(key_drop):
		_fail(dungeon, "Room_2 key did not appear after the last Keese death animation.")
		return

	player.position = key_drop.global_position
	if not await _wait_for_key_count(inventory, 1):
		_fail(dungeon, "Walking over the Room_2 key did not add one HUD key.")
		return
	if key_drop.visible:
		_fail(dungeon, "Room_2 key stayed visible after pickup.")
		return

	dungeon.call("_begin_room_transition", Vector2i.RIGHT)
	await _wait_for_transition(dungeon)
	dungeon.call("_begin_room_transition", Vector2i.LEFT)
	await _wait_for_transition(dungeon)
	await process_frame

	room = dungeon.call("_get_current_room_node") as Node
	enemies = _get_room_enemies(room)
	await _defeat_enemies(enemies, player)
	await _wait_for_frames(20)

	if int(inventory.call("get_keys")) != 1:
		_fail(dungeon, "Room_2 key drop awarded another key after the room was cleared again.")
		return
	if key_drop.visible:
		_fail(dungeon, "Room_2 key drop reappeared after it was already collected.")
		return

	dungeon.free()
	print("Room_2 key drop check passed.")
	quit(0)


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


func _wait_for_key_visible(key_drop: CanvasItem) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if key_drop.visible:
			return true

		await process_frame
		frame_limit -= 1

	return false


func _wait_for_key_count(inventory: Node, expected_keys: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if int(inventory.call("get_keys")) == expected_keys:
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _wait_for_frames(frame_count: int) -> void:
	while frame_count > 0:
		await process_frame
		frame_count -= 1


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


func _fail(dungeon: Node, message: String) -> void:
	push_error(message)
	dungeon.free()
	quit(1)
