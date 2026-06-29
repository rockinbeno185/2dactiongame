extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
const FRAME_LIMIT := 120


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("play_start_intro", false)
	root.set("room_slide_duration", 0.01)
	root.set("scroll_pause_duration", 0.0)
	get_root().add_child(root)

	await process_frame
	await process_frame

	var player := root.get_node("Player") as CharacterBody2D
	player.set("attack_frame_duration", 0.01)
	player.set("health_halves", int(player.call("get_max_health_halves")) - 1)

	root.call("_begin_room_transition", Vector2i.LEFT)
	await _wait_for_transition(root)
	await process_frame

	var keese := _find_visible_keese()
	if keese == null:
		_fail(root, "Could not find a visible Keese after entering the Keese room.")
		return

	keese.set("death_frame_duration", 0.01)
	player.position = keese.global_position - Vector2(18.0, 0.0)
	player.call("set_controls_enabled", true)
	player.call("set_scripted_walk_direction", Vector2.RIGHT)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	if not bool(player.call("try_attack")):
		_fail(root, "Player did not start the sword attack.")
		return

	var hit_frame_limit := 12
	while not _keese_is_dying_or_dead(keese) and hit_frame_limit > 0:
		await physics_frame
		hit_frame_limit -= 1

	if not _keese_is_dying_or_dead(keese):
		_fail(root, "Keese was not hit by the sword attack.")
		return

	var frame_limit := FRAME_LIMIT
	while not bool(keese.call("is_defeated")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	var passed := bool(keese.call("is_defeated"))
	passed = passed and not keese.visible
	passed = passed and not bool(keese.call("can_be_hit_by_player_attack"))

	if passed:
		root.free()
		print("Keese sword hit check passed.")
		quit(0)
	else:
		_fail(
			root,
			"Keese sword hit check failed. "
			+ "state="
			+ str(keese.get("state"))
			+ " visible="
			+ str(keese.visible)
		)


func _wait_for_transition(root: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _find_visible_keese() -> Node2D:
	for enemy in get_nodes_in_group(ROOM_ENEMY_GROUP):
		var keese := enemy as Node2D
		if keese != null and keese.visible:
			return keese

	return null


func _keese_is_dying_or_dead(keese: Node) -> bool:
	return int(keese.get("state")) >= 4


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
