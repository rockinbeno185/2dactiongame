extends SceneTree

const TRAP_SCENE_PATH := "res://scenes/enemies/blade_trap.tscn"
const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM17_TRAP_PATH := "World/Room17/Room/Enemies/BladeTrap"
const ROOM17_COORDS := Vector2i(-1, -5)
const HIDDEN_STATE := 0
const IDLE_STATE := 1
const ATTACKING_STATE := 2
const RETRACTING_STATE := 3
const FRAME_LIMIT := 240


func _initialize() -> void:
	if not await _check_blade_trap_behavior():
		quit(1)
		return
	if not await _check_opposing_traps_bounce():
		quit(1)
		return
	if not await _check_room17_placement_and_lifecycle():
		quit(1)
		return

	print("Blade trap enemy check passed.")
	quit(0)


func _check_blade_trap_behavior() -> bool:
	var scene := load(TRAP_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + TRAP_SCENE_PATH + ".")
		return false

	var trap := scene.instantiate() as CharacterBody2D
	trap.position = Vector2(64.0, 64.0)
	root.add_child(trap)
	await process_frame
	trap.set("attack_speed", 192.0)
	trap.set("retract_speed", 48.0)
	trap.call("appear")
	await physics_frame

	if int(trap.get("state")) != IDLE_STATE:
		return _fail(trap, "Blade trap should become idle immediately after appear().")
	if not _check_static_stats(trap):
		return false
	if bool(trap.call("can_be_hit_by_player_attack")):
		return _fail(trap, "Blade trap should ignore player weapon checks.")

	trap.call("receive_player_attack", null, 99)
	if int(trap.get("state")) != IDLE_STATE:
		return _fail(trap, "Blade trap should not react to weapon damage.")

	var wall := _make_wall(Vector2(112.0, 64.0), Vector2(16.0, 16.0))
	var player := _make_player(Vector2(80.0, 64.0))
	root.add_child(wall)
	root.add_child(player)
	await physics_frame

	if int(trap.get("state")) != ATTACKING_STATE:
		return _fail(trap, "Blade trap should lunge when the player intersects its horizontal sensor line.")
	if trap.get("move_direction") != Vector2.RIGHT:
		return _fail(trap, "Blade trap should lock the direction spotted at trigger time.")

	player.position = Vector2(64.0, 120.0)
	var last_x := trap.position.x
	if not await _wait_for_state(trap, RETRACTING_STATE):
		return _fail(trap, "Blade trap should begin retracting after it hits a solid wall.")
	if trap.position.x <= last_x:
		return _fail(trap, "Blade trap should keep lunging after the player dodges away.")

	if not await _wait_for_state(trap, IDLE_STATE):
		return _fail(trap, "Blade trap should return to idle after retracting.")
	if trap.position != Vector2(64.0, 64.0):
		return _fail(trap, "Blade trap should snap back to its exact spawn point after retracting.")

	player.free()
	wall.free()
	trap.free()
	return true


func _check_opposing_traps_bounce() -> bool:
	var scene := load(TRAP_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + TRAP_SCENE_PATH + ".")
		return false

	var left_trap := scene.instantiate() as CharacterBody2D
	var right_trap := scene.instantiate() as CharacterBody2D
	left_trap.position = Vector2(64.0, 64.0)
	right_trap.position = Vector2(112.0, 64.0)
	root.add_child(left_trap)
	root.add_child(right_trap)
	await process_frame

	for trap in [left_trap, right_trap]:
		trap.set("attack_speed", 192.0)
		trap.set("retract_speed", 48.0)
		trap.call("appear")

	var player := _make_player(Vector2(88.0, 64.0))
	root.add_child(player)
	await physics_frame

	if not await _wait_for_state(left_trap, ATTACKING_STATE):
		return _fail(left_trap, "Left blade trap should lunge toward Link.")
	if not await _wait_for_state(right_trap, ATTACKING_STATE):
		return _fail(right_trap, "Right blade trap should lunge toward Link.")
	if int(left_trap.get("move_direction").x) <= 0 or int(right_trap.get("move_direction").x) >= 0:
		return _fail(left_trap, "Opposing blade traps should both lunge toward Link.")

	if not await _wait_for_state(left_trap, RETRACTING_STATE):
		return _fail(left_trap, "Left blade trap should retract after hitting the opposing trap.")
	if not await _wait_for_state(right_trap, RETRACTING_STATE):
		return _fail(right_trap, "Right blade trap should retract after hitting the opposing trap.")

	player.queue_free()
	left_trap.queue_free()
	right_trap.queue_free()
	return true


func _check_room17_placement_and_lifecycle() -> bool:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		return false

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	await process_frame
	await process_frame

	var trap := dungeon.get_node_or_null(ROOM17_TRAP_PATH) as Node2D
	if trap == null:
		return _fail(dungeon, "Room 17 is missing its BladeTrap instance.")
	if not trap.scene_file_path.ends_with("blade_trap.tscn"):
		return _fail(dungeon, "Room 17 BladeTrap should instance the reusable blade trap scene.")
	if trap.position != Vector2(40.0, 40.0):
		return _fail(dungeon, "Room 17 BladeTrap should be placed at Vector2(40, 40), found " + str(trap.position) + ".")
	if trap.visible:
		return _fail(dungeon, "Room 17 BladeTrap should stay hidden before Room 17 is active.")

	dungeon.call("_hide_all_room_enemies")
	dungeon.call("_move_to_room_coords", ROOM17_COORDS)
	dungeon.call("_reveal_current_room_enemies")
	await process_frame

	if not trap.visible:
		return _fail(dungeon, "Room 17 BladeTrap should appear when Room 17 becomes active.")
	if int(trap.get("state")) != IDLE_STATE:
		return _fail(dungeon, "Room 17 BladeTrap should enter idle when the room is revealed.")

	dungeon.free()
	return true


func _check_static_stats(trap: Node) -> bool:
	var hurt_rect: Rect2 = trap.call("get_player_contact_rect")
	if hurt_rect.size != Vector2(16.0, 16.0):
		return _fail(trap, "Blade trap contact box should be exactly 16x16, found " + str(hurt_rect.size) + ".")
	if int(trap.call("get_player_contact_damage_halves")) != 1:
		return _fail(trap, "Blade trap contact damage should be one half-heart.")
	if float(trap.get("attack_speed")) <= float(trap.get("retract_speed")):
		return _fail(trap, "Blade trap attack speed should be faster than its retract speed.")

	var sprite := trap.get_node("Sprite") as Sprite2D
	if sprite == null or sprite.texture == null:
		return _fail(trap, "Blade trap should display a static texture.")
	if sprite.region_enabled or absf(sprite.rotation) > 0.001 or sprite.flip_h or sprite.flip_v:
		return _fail(trap, "Blade trap sprite should stay static without region animation, rotation, or flips.")

	var shape := trap.get_node("CollisionShape2D").shape as RectangleShape2D
	if shape == null or shape.size != Vector2(16.0, 16.0):
		return _fail(trap, "Blade trap collision/query shape should be exactly 16x16.")

	return true


func _wait_for_state(trap: Node, expected_state: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while int(trap.get("state")) != expected_state and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return int(trap.get("state")) == expected_state


func _make_player(player_position: Vector2) -> CharacterBody2D:
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.position = player_position
	player.add_to_group("player")

	var shape := RectangleShape2D.new()
	shape.size = Vector2(10.0, 12.0)

	var collision := CollisionShape2D.new()
	collision.shape = shape
	player.add_child(collision)
	return player


func _make_wall(wall_position: Vector2, wall_size: Vector2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.position = wall_position

	var shape := RectangleShape2D.new()
	shape.size = wall_size

	var collision := CollisionShape2D.new()
	collision.shape = shape
	wall.add_child(collision)
	return wall


func _fail(owner: Node, message: String) -> bool:
	push_error(message)
	if owner != null:
		owner.queue_free()
	return false
