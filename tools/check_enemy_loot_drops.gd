extends SceneTree

const DROP_TABLE := preload("res://scripts/enemy_drop_table.gd")
const PICKUP_SCENE := preload("res://scenes/pickups/enemy_loot_pickup.tscn")
const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM4_COORDS := Vector2i(0, -1)
const ROOM1_COORDS := Vector2i(0, 0)
const FRAME_LIMIT := 240


func _initialize() -> void:
	if not _check_drop_table():
		quit(1)
		return
	if not await _check_pickup_rewards():
		quit(1)
		return
	if not await _check_fairy_movement_and_animation():
		quit(1)
		return
	if not await _check_spawn_parent_and_transition_clear():
		quit(1)
		return

	print("Enemy loot drop check passed.")
	quit(0)


func _check_drop_table() -> bool:
	var no_drop_types := ["Keese", "Gel", "Blade Trap", "Boss", "Aquamentus"]
	for enemy_type in no_drop_types:
		if DROP_TABLE.get_drop_for_roll(enemy_type, 99) != DROP_TABLE.DROP_NONE:
			push_error(enemy_type + " should never roll random drops.")
			return false

	var expected_rolls := {
		0: DROP_TABLE.DROP_NONE,
		54: DROP_TABLE.DROP_NONE,
		55: DROP_TABLE.DROP_HEART,
		74: DROP_TABLE.DROP_HEART,
		75: DROP_TABLE.DROP_RUPEE_1,
		89: DROP_TABLE.DROP_RUPEE_1,
		90: DROP_TABLE.DROP_BOMB,
		94: DROP_TABLE.DROP_BOMB,
		95: DROP_TABLE.DROP_RUPEE_5,
		98: DROP_TABLE.DROP_RUPEE_5,
		99: DROP_TABLE.DROP_FAIRY,
	}
	for roll in expected_rolls.keys():
		var actual = DROP_TABLE.get_drop_for_roll("Stalfos", int(roll))
		if actual != expected_rolls[roll]:
			push_error("Roll " + str(roll) + " returned " + str(actual) + ".")
			return false

	return true


func _check_pickup_rewards() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await process_frame

	var player := dungeon.get_node("Player") as CharacterBody2D
	var inventory := dungeon.get_node("/root/InventoryState")
	inventory.call("set_counts", 0, 15, 0)
	player.set("health_halves", 2)

	if not await _collect_pickup(dungeon, player, DROP_TABLE.DROP_HEART):
		return false
	if int(player.call("get_health_halves")) != 4:
		return _fail(dungeon, "Heart drop should restore one full heart.")

	if not await _collect_pickup(dungeon, player, DROP_TABLE.DROP_RUPEE_1):
		return false
	if int(inventory.call("get_rupees")) != 1:
		return _fail(dungeon, "Single rupee drop should add one rupee.")

	if not await _collect_pickup(dungeon, player, DROP_TABLE.DROP_RUPEE_5):
		return false
	if int(inventory.call("get_rupees")) != 6:
		return _fail(dungeon, "Blue rupee drop should add five rupees.")

	if not await _collect_pickup(dungeon, player, DROP_TABLE.DROP_BOMB):
		return false
	if int(inventory.call("get_bombs")) != 16:
		return _fail(dungeon, "Bomb drop should add one bomb up to the cap.")

	if not await _collect_pickup(dungeon, player, DROP_TABLE.DROP_BOMB):
		return false
	if int(inventory.call("get_bombs")) != 16:
		return _fail(dungeon, "Bomb drop should not exceed the bomb cap.")

	player.set("health_halves", 1)
	if not await _collect_pickup(dungeon, player, DROP_TABLE.DROP_FAIRY):
		return false
	if int(player.call("get_health_halves")) != int(player.call("get_max_health_halves")):
		return _fail(dungeon, "Fairy drop should restore full health.")

	dungeon.free()
	return true


func _collect_pickup(dungeon: Node, player: Node, drop_type: String) -> bool:
	var pickup := PICKUP_SCENE.instantiate()
	pickup.call("setup_drop", drop_type)
	dungeon.add_child(pickup)
	pickup.global_position = (player as Node2D).global_position
	pickup.call("set_active", true)
	pickup.call("_try_pick_up", player)
	await process_frame

	if is_instance_valid(pickup) and not bool(pickup.get("collected")):
		return _fail(dungeon, drop_type + " pickup did not collect.")

	return true


func _check_fairy_movement_and_animation() -> bool:
	var parent := Node2D.new()
	root.add_child(parent)

	var fairy := PICKUP_SCENE.instantiate() as Node2D
	fairy.call("setup_drop", DROP_TABLE.DROP_FAIRY)
	fairy.set("blink_in_duration", 0.0)
	fairy.set("fairy_move_speed", 96.0)
	fairy.set("fairy_turn_interval_range", Vector2(0.02, 0.02))
	parent.add_child(fairy)
	fairy.position = Vector2(128.0, 88.0)
	fairy.call("set_active", true)
	await process_frame

	var start_position := fairy.position
	var sprite := fairy.get_node("Sprite") as Sprite2D
	var first_rect := sprite.region_rect
	var changed_frame := false
	var frame_limit := 30
	while frame_limit > 0:
		await physics_frame
		if sprite.region_rect != first_rect:
			changed_frame = true
		frame_limit -= 1

	if fairy.position.distance_to(start_position) <= 1.0:
		return _fail(parent, "Fairy pickup should move instead of sitting still.")
	if not changed_frame:
		return _fail(parent, "Fairy pickup should flap between its two sprite frames.")

	parent.free()
	return true


func _check_spawn_parent_and_transition_clear() -> bool:
	var dungeon := _make_dungeon()
	if dungeon == null:
		return false
	await process_frame
	await process_frame

	dungeon.call("_move_to_room_coords", ROOM4_COORDS)
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	var current_room := dungeon.call("_get_current_room_node") as Node
	if current_room == null:
		return _fail(dungeon, "Could not get Room 4 for drop spawn test.")

	var stalfos := current_room.find_child("StalfosTest", true, false) as Node2D
	if stalfos == null:
		return _fail(dungeon, "Room 4 is missing StalfosTest.")

	var drop := DROP_TABLE.spawn_drop_at_enemy(stalfos, DROP_TABLE.DROP_RUPEE_1)
	if drop == null:
		return _fail(dungeon, "Drop table did not spawn a forced drop.")
	if not drop.is_in_group("enemy_loot_drop"):
		return _fail(dungeon, "Spawned drop should join the transient loot group.")
	if drop.get_parent() == null or drop.get_parent().name != "TransientDrops":
		return _fail(dungeon, "Spawned drop should live under the room transient-drop container.")

	dungeon.call("_begin_room_transition", Vector2i(0, 1))
	if not await _wait_for_room_coords(dungeon, ROOM1_COORDS):
		return _fail(dungeon, "Transition back to Room 1 did not finish.")
	await process_frame
	await process_frame

	if not is_instance_valid(drop):
		return _fail(dungeon, "Uncollected enemy loot should persist if the room is re-entered.")
	if (drop as CanvasItem).visible:
		return _fail(dungeon, "Enemy loot should disappear while the player is in another room.")

	dungeon.call("_begin_room_transition", Vector2i(0, -1))
	if not await _wait_for_room_coords(dungeon, ROOM4_COORDS):
		return _fail(dungeon, "Transition back to Room 4 did not finish.")
	await process_frame
	await process_frame

	if not is_instance_valid(drop):
		return _fail(dungeon, "Uncollected enemy loot should still exist after re-entering its room.")
	if not (drop as CanvasItem).visible:
		return _fail(dungeon, "Uncollected enemy loot should reappear when its room is re-entered.")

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
	root.add_child(dungeon)
	return dungeon


func _wait_for_room_coords(dungeon: Node, expected_coords: Vector2i) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		var current_coords := Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y")))
		if current_coords == expected_coords and not bool(dungeon.get("transitioning")):
			return true

		await process_frame
		frame_limit -= 1

	return false


func _fail(owner: Node, message: String) -> bool:
	push_error(message)
	if owner != null:
		owner.queue_free()
	return false
