extends SceneTree

const GEL_SCENE_PATH := "res://scenes/enemies/gel.tscn"
const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
const ROOM8_PATH := "World/Room8Scene"
const ROOM8_GEL_POSITIONS := {
	"GelTest": Vector2(56.0, 56.0),
	"GelTest2": Vector2(88.0, 40.0),
	"GelTest3": Vector2(200.0, 56.0),
}
const ROOM7_COORDS := Vector2i(-1, -2)
const ROOM7_WORLD_POSITION := Vector2(256.0, 352.0)
const APPEARING_STATE := 1
const RESTING_STATE := 2
const HOPPING_STATE := 3
const FRAME_LIMIT := 180
const EXPECTED_REST_DURATION_RANGE := Vector2(0.55, 1.4)
const EXPECTED_HOP_SPEED := 96.0


func _initialize() -> void:
	if not await _check_gel_behavior():
		quit(1)
		return
	if not await _check_room8_placement_and_lifecycle():
		quit(1)
		return

	print("Gel enemy check passed.")
	quit(0)


func _check_gel_behavior() -> bool:
	var scene := load(GEL_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + GEL_SCENE_PATH + ".")
		return false

	var gel := scene.instantiate() as CharacterBody2D
	root.add_child(gel)
	await process_frame
	if not _check_default_timing(gel):
		gel.queue_free()
		return false
	gel.set("appear_frame_duration", 0.01)
	gel.set("death_frame_duration", 0.01)
	gel.set("rest_duration_range", Vector2(0.02, 0.02))
	gel.set("hop_speed", 96.0)
	gel.set("hop_distance", 12.0)
	gel.call("appear")

	if int(gel.get("state")) != APPEARING_STATE:
		return _fail(gel, "Gel should begin with the shared enemy appear poof.")
	if not _check_hitbox(gel):
		return false

	if not await _wait_for_state(gel, RESTING_STATE):
		return _fail(gel, "Gel did not enter its rest state after appearing.")
	if not _check_sprite_frame(gel, 0):
		return _fail(gel, "Gel should use its flat frame while resting.")

	if not await _wait_for_state(gel, HOPPING_STATE):
		return _fail(gel, "Gel did not start a hop after its rest timer expired.")
	if not _check_cardinal_movement(gel):
		return _fail(gel, "Gel picked a non-cardinal hop direction.")
	if not _check_sprite_frame(gel, 8):
		return _fail(gel, "Gel should use its tall frame while hopping.")

	if not await _check_wall_collision_forces_rest(gel):
		return false
	if not await _check_one_hit_defeat(gel):
		return false

	gel.queue_free()
	return true


func _check_default_timing(gel: Node) -> bool:
	if gel.get("rest_duration_range") != EXPECTED_REST_DURATION_RANGE:
		return _fail(gel, "Gel default rest range should be " + str(EXPECTED_REST_DURATION_RANGE) + ", found " + str(gel.get("rest_duration_range")) + ".")
	if not is_equal_approx(float(gel.get("hop_speed")), EXPECTED_HOP_SPEED):
		return _fail(gel, "Gel default hop speed should be " + str(EXPECTED_HOP_SPEED) + ", found " + str(gel.get("hop_speed")) + ".")

	return true


func _check_room8_placement_and_lifecycle() -> bool:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		return false

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	await process_frame
	await process_frame

	var room8 := dungeon.get_node_or_null(ROOM8_PATH)
	if room8 == null:
		return _fail(dungeon, "Dungeon test scene is missing Room 8.")

	var gels: Array[Node2D] = []
	for gel_name in ROOM8_GEL_POSITIONS.keys():
		var gel_path := ROOM8_PATH + "/Room/Enemies/" + str(gel_name)
		var placed_gel := dungeon.get_node_or_null(gel_path) as Node2D
		if placed_gel == null:
			return _fail(dungeon, "Room 8 is missing its " + str(gel_name) + " enemy.")
		if not placed_gel.scene_file_path.ends_with("gel.tscn"):
			return _fail(dungeon, "Room 8 " + str(gel_name) + " should instance the reusable gel scene.")

		var expected_position: Vector2 = ROOM8_GEL_POSITIONS[gel_name]
		if placed_gel.position != expected_position:
			return _fail(dungeon, "Room 8 " + str(gel_name) + " should be placed at " + str(expected_position) + ", found " + str(placed_gel.position) + ".")
		if not placed_gel.is_in_group(ROOM_ENEMY_GROUP):
			return _fail(dungeon, "Room 8 " + str(gel_name) + " should join the room_enemy group.")
		if placed_gel.visible:
			return _fail(dungeon, "Room 8 " + str(gel_name) + " should stay hidden before Room 8 is active.")

		gels.append(placed_gel)

	var world := dungeon.get_node("World") as Node2D
	dungeon.set("current_room_x", ROOM7_COORDS.x)
	dungeon.set("current_room_y", ROOM7_COORDS.y)
	world.position = ROOM7_WORLD_POSITION
	(dungeon.get_node("Player") as Node2D).position = Vector2(128.0, 58.0)

	dungeon.call("_begin_room_transition", Vector2i.UP)
	await _wait_for_transition(dungeon)
	await process_frame

	var current_room := dungeon.call("_get_current_room_node") as Node
	if current_room != room8:
		return _fail(dungeon, "Expected the test transition to enter Room 8.")
	for placed_gel in gels:
		if not placed_gel.visible:
			return _fail(dungeon, placed_gel.name + " should appear after entering Room 8.")
		if int(placed_gel.get("state")) != APPEARING_STATE:
			return _fail(dungeon, placed_gel.name + " should start in its appear state.")

	dungeon.free()
	return true


func _wait_for_state(enemy: Node, expected_state: int) -> bool:
	var frame_limit := FRAME_LIMIT
	while int(enemy.get("state")) != expected_state and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	return int(enemy.get("state")) == expected_state


func _wait_for_transition(dungeon: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(dungeon.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _check_hitbox(gel: Node) -> bool:
	var hurt_rect: Rect2 = gel.call("get_player_attack_hurt_rect")
	if hurt_rect.size != Vector2(8.0, 8.0):
		return _fail(gel, "Gel attack/contact hurt box should be exactly 8x8, found " + str(hurt_rect.size) + ".")
	if int(gel.call("get_player_contact_damage_halves")) != 1:
		return _fail(gel, "Gel contact damage should be one half-heart.")
	if int(gel.get("health_units_remaining")) != 1:
		return _fail(gel, "Gel should have exactly 1 HP.")

	var shape := gel.get_node("CollisionShape2D").shape as RectangleShape2D
	if shape == null or shape.size != Vector2(8.0, 8.0):
		return _fail(gel, "Gel physics collision shape should be exactly 8x8.")

	return true


func _check_sprite_frame(gel: Node, expected_x: int) -> bool:
	var sprite := gel.get_node("Sprite") as Sprite2D
	if sprite.region_rect.position.x != expected_x:
		return false
	if sprite.flip_h or sprite.flip_v:
		return false
	if absf((gel as Node2D).rotation) > 0.001:
		return false

	return true


func _check_cardinal_movement(gel: Node) -> bool:
	var direction: Vector2 = gel.get("move_direction")
	return (
		direction == Vector2.LEFT
		or direction == Vector2.RIGHT
		or direction == Vector2.UP
		or direction == Vector2.DOWN
	)


func _check_wall_collision_forces_rest(gel: CharacterBody2D) -> bool:
	var wall := StaticBody2D.new()
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(8.0, 16.0)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	root.add_child(wall)

	gel.position = Vector2.ZERO
	wall.position = Vector2(12.0, 0.0)
	gel.set("state", HOPPING_STATE)
	gel.set("move_direction", Vector2.RIGHT)
	gel.set("hop_distance_remaining", 64.0)
	gel.set_physics_process(true)

	var frame_limit := FRAME_LIMIT
	while int(gel.get("state")) == HOPPING_STATE and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	wall.queue_free()

	if int(gel.get("state")) != RESTING_STATE:
		return _fail(gel, "Gel should stop and return to rest as soon as a hop hits a wall.")
	if gel.get("move_direction") != Vector2.ZERO:
		return _fail(gel, "Gel should clear its movement direction after a wall collision.")
	if not _check_sprite_frame(gel, 0):
		return _fail(gel, "Gel should return to its flat frame after a wall collision.")

	return true


func _check_one_hit_defeat(gel: Node) -> bool:
	gel.set("state", RESTING_STATE)
	gel.set("health_units_remaining", 1)
	gel.call("receive_player_attack", null)

	var frame_limit := FRAME_LIMIT
	while not bool(gel.call("is_defeated")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not bool(gel.call("is_defeated")):
		return _fail(gel, "Gel should die from exactly one weapon hit.")
	if (gel as CanvasItem).visible:
		return _fail(gel, "Gel should be hidden after its death animation finishes.")

	return true


func _fail(owner: Node, message: String) -> bool:
	push_error(message)
	if owner != null:
		owner.queue_free()
	return false
