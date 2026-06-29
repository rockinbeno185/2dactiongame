extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const KEESE_SCENE := "res://scenes/enemies/keese.tscn"
const ROOM10_BOMB_WALL_PATH := NodePath("World/Room10Scene/Room/Blockers/BombableSouthWall")
const PLAYER_BOMB_ORIGIN_OFFSET := Vector2(0.0, -8.0)
const BOMB_PLACEMENT_DISTANCE := 16.0
const BOMB_FACING := Vector2.DOWN
const BOMB_STATE_EXPLODING := 1
const BOMB_STATE_FUSE := 0
const PRE_REVEAL_STEP := 21
const WAIT_FRAME_LIMIT := 900
const SECONDARY_ITEM_BOMB := "bomb"
const EXPECTED_LEFT_RECTS := [
	Rect2(Vector2(104.0, -328.0), Vector2(16.0, 16.0)),
	Rect2(Vector2(112.0, -312.0), Vector2(16.0, 16.0)),
	Rect2(Vector2(120.0, -328.0), Vector2(16.0, 16.0)),
]
const EXPECTED_RIGHT_RECTS := [
	Rect2(Vector2(120.0, -328.0), Vector2(16.0, 16.0)),
	Rect2(Vector2(128.0, -312.0), Vector2(16.0, 16.0)),
	Rect2(Vector2(136.0, -328.0), Vector2(16.0, 16.0)),
]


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
	await process_frame

	var inventory := root.get_node("/root/InventoryState")
	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	if not _check_entry_inventory(root, inventory, hud_layer):
		return

	if not await _check_player_bomb_opens_wall_late(root, inventory, hud_layer):
		return
	if not await _check_player_bomb_damages_enemy(root, inventory):
		return

	root.free()
	print("Player bomb check passed.")
	quit(0)


func _check_entry_inventory(root: Node, inventory: Node, hud_layer: CanvasLayer) -> bool:
	var bomb_slot := hud_layer.get_node("BButtonBomb") as Sprite2D
	if int(inventory.call("get_bombs")) != 5:
		_fail(root, "Dungeon entry should seed exactly 5 bombs.")
		return false
	if str(inventory.call("get_selected_secondary_item")) != SECONDARY_ITEM_BOMB:
		_fail(root, "Dungeon entry should select bombs in the B slot.")
		return false
	if not bomb_slot.visible:
		_fail(root, "B-slot bomb icon should be visible on dungeon entry.")
		return false

	return true


func _check_player_bomb_opens_wall_late(root: Node, inventory: Node, hud_layer: CanvasLayer) -> bool:
	var player := root.get_node("Player") as Node2D
	var blocker := root.get_node(ROOM10_BOMB_WALL_PATH)
	var blocker_center := (blocker as Node2D).global_position + Vector2(8.0, 8.0)
	var player_position := blocker_center - PLAYER_BOMB_ORIGIN_OFFSET - BOMB_FACING * BOMB_PLACEMENT_DISTANCE
	player.position = player_position
	player.call("set_scripted_walk_direction", BOMB_FACING)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	if not bool(player.call("try_use_secondary_item")):
		_fail(root, "Player could not place a selected bomb.")
		return false
	await process_frame

	if int(inventory.call("get_bombs")) != 4:
		_fail(root, "Using one bomb should reduce the counter from 5 to 4.")
		return false
	if not (hud_layer.get_node("BButtonBomb") as Sprite2D).visible:
		_fail(root, "B-slot bomb icon should stay visible while bombs remain.")
		return false
	if _count_placed_bombs() != 1:
		_fail(root, "Using a bomb should spawn exactly one placed bomb.")
		return false
	var placed_bomb := _get_placed_bomb()
	if not _check_bomb_fuse_visual(root, placed_bomb):
		return false
	if not await _wait_for_bomb_step(root, placed_bomb, blocker, 1):
		return false
	if not _check_explosion_rects(root, placed_bomb, EXPECTED_RIGHT_RECTS, "right"):
		return false
	if not await _wait_for_bomb_step(root, placed_bomb, blocker, 2):
		return false
	if not _check_explosion_rects(root, placed_bomb, EXPECTED_LEFT_RECTS, "left"):
		return false

	if not await _wait_for_bomb_step(root, placed_bomb, blocker, PRE_REVEAL_STEP):
		return false
	if not _check_explosion_rects(root, placed_bomb, EXPECTED_RIGHT_RECTS, "late right"):
		return false
	if bool(blocker.call("is_open")):
		_fail(root, "Bombable wall opened before the late explosion reveal frames.")
		return false

	var frame_limit := WAIT_FRAME_LIMIT
	while not bool(blocker.call("is_open")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not bool(blocker.call("is_open")):
		_fail(root, "Bomb explosion did not open the bombable wall. " + _get_bomb_debug_text(placed_bomb, blocker))
		return false

	if not await _wait_for_no_placed_bombs(root):
		return false

	return true


func _check_bomb_fuse_visual(root: Node, placed_bomb: Node) -> bool:
	if not is_instance_valid(placed_bomb):
		_fail(root, "Placed bomb was missing before fuse visual check.")
		return false
	if int(placed_bomb.get("state")) != BOMB_STATE_FUSE:
		_fail(root, "Placed bomb skipped its fuse state.")
		return false

	var bomb_sprite := placed_bomb.get_node("BombSprite") as Sprite2D
	if bomb_sprite.modulate != Color.WHITE:
		_fail(root, "Bomb fuse should not flicker or darken the placed bomb sprite.")
		return false

	return true


func _check_explosion_rects(root: Node, placed_bomb: Node, expected_rects: Array, label: String) -> bool:
	var actual_rects: Array = placed_bomb.call("get_current_explosion_rects")
	if actual_rects.size() != expected_rects.size():
		_fail(root, "Bomb " + label + " formation had the wrong cloud count.")
		return false

	for index in range(expected_rects.size()):
		if actual_rects[index] != expected_rects[index]:
			_fail(
				root,
				"Bomb "
				+ label
				+ " formation rect "
				+ str(index)
				+ " should be "
				+ str(expected_rects[index])
				+ ", found "
				+ str(actual_rects[index])
				+ "."
			)
			return false

	return true


func _check_player_bomb_damages_enemy(root: Node, inventory: Node) -> bool:
	var scene := load(KEESE_SCENE) as PackedScene
	if scene == null:
		_fail(root, "Could not load " + KEESE_SCENE + ".")
		return false

	var player := root.get_node("Player") as Node2D
	player.position = Vector2(128.0, 128.0)
	player.call("set_scripted_walk_direction", BOMB_FACING)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	var bomb_center := player.global_position + PLAYER_BOMB_ORIGIN_OFFSET + BOMB_FACING * BOMB_PLACEMENT_DISTANCE
	var enemy := scene.instantiate()
	enemy.position = bomb_center + Vector2(0.0, 7.0)
	enemy.set("rest_duration_range", Vector2(5.0, 5.0))
	root.add_child(enemy)
	await process_frame
	enemy.call("appear")

	if not bool(player.call("try_use_secondary_item")):
		_fail(root, "Player could not place a second bomb for the enemy damage check.")
		return false
	if int(inventory.call("get_bombs")) != 3:
		_fail(root, "Second bomb use should reduce the counter to 3.")
		return false

	var frame_limit := WAIT_FRAME_LIMIT
	while not bool(enemy.call("is_defeated")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not bool(enemy.call("is_defeated")):
		_fail(root, "Bomb explosion did not defeat an enemy inside the cloud formation.")
		return false

	enemy.queue_free()
	if not await _wait_for_no_placed_bombs(root):
		return false

	return true


func _wait_for_bomb_step(root: Node, placed_bomb: Node, blocker: Node, target_step: int) -> bool:
	var frame_limit := WAIT_FRAME_LIMIT
	while frame_limit > 0:
		if not is_instance_valid(placed_bomb):
			_fail(root, "Bomb disappeared before reaching the pre-reveal explosion step.")
			return false
		if (
			bool(blocker.call("is_open"))
			and int(placed_bomb.get("state")) == BOMB_STATE_EXPLODING
			and int(placed_bomb.get("explosion_step_index")) < target_step
		):
			_fail(root, "Bombable wall opened before the expected pre-reveal step.")
			return false
		if (
			int(placed_bomb.get("state")) == BOMB_STATE_EXPLODING
			and int(placed_bomb.get("explosion_step_index")) >= target_step
		):
			return true

		await process_frame
		frame_limit -= 1

	_fail(root, "Bomb did not reach the pre-reveal explosion step. " + _get_bomb_debug_text(placed_bomb, blocker))
	return false


func _wait_for_no_placed_bombs(root: Node) -> bool:
	var frame_limit := WAIT_FRAME_LIMIT
	while _count_placed_bombs() > 0 and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if _count_placed_bombs() > 0:
		_fail(root, "Placed bomb did not finish its explosion animation.")
		return false

	return true


func _count_placed_bombs() -> int:
	var count := 0
	for node in get_nodes_in_group("placed_bomb"):
		if is_instance_valid(node):
			count += 1

	return count


func _get_placed_bomb() -> Node:
	for node in get_nodes_in_group("placed_bomb"):
		if is_instance_valid(node):
			return node

	return null


func _get_bomb_debug_text(placed_bomb: Node, blocker: Node) -> String:
	var bomb_text := "bomb=freed"
	if is_instance_valid(placed_bomb):
		bomb_text = (
			"bomb_pos="
			+ str((placed_bomb as Node2D).global_position)
			+ " state="
			+ str(placed_bomb.get("state"))
			+ " step="
			+ str(placed_bomb.get("explosion_step_index"))
			+ " rects="
			+ str(placed_bomb.call("get_current_explosion_rects"))
		)

	var bomb_shape := blocker.get_node("BombTrigger/CollisionShape2D") as CollisionShape2D
	var trigger_text := "trigger=missing"
	if bomb_shape != null:
		var rectangle := bomb_shape.shape as RectangleShape2D
		if rectangle != null:
			trigger_text = (
				"trigger_rect="
				+ str(Rect2(bomb_shape.global_position - rectangle.size * 0.5, rectangle.size))
				+ " disabled="
				+ str(bomb_shape.disabled)
			)

	return bomb_text + " " + trigger_text


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
