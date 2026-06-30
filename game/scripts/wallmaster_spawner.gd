extends Node2D

const ROOM_ENEMY_GROUP := "room_enemy"
const DUNGEON_CONTROLLER_GROUP := "dungeon_controller"
const WALLMASTER_SCENE := preload("res://scenes/enemies/wallmaster.tscn")
const PLAYER_GROUP := "player"
const TILE_SIZE := 16.0

@export var pool_size := 8
@export var active_limit := 2
@export var spawn_timer_range := Vector2(0.65, 1.15)
@export var room_bounds := Rect2(Vector2.ZERO, Vector2(256.0, 176.0))
@export var trigger_margin := 256.0
@export var edge_spawn_padding := 24.0
@export var require_player_motion := false

var rng := RandomNumberGenerator.new()
var wallmasters: Array[Node] = []
var active := false
var spawn_timer_remaining := 0.0


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	rng.randomize()
	_build_pool()
	sleep()


func sleep() -> void:
	active = false
	spawn_timer_remaining = 0.0
	for wallmaster in wallmasters:
		if is_instance_valid(wallmaster) and wallmaster.has_method("sleep"):
			wallmaster.call("sleep")
	set_physics_process(false)


func appear() -> void:
	active = true
	_reset_spawn_timer()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if get_active_count() >= active_limit:
		return

	var player := _get_player()
	if player == null:
		_reset_spawn_timer()
		return

	var player_local := _get_room_node().to_local(player.global_position)
	if not _player_is_in_trigger_zone(player_local) or not _player_is_walking(player):
		_reset_spawn_timer()
		return

	spawn_timer_remaining -= delta
	if spawn_timer_remaining <= 0.0:
		_spawn_from_player_position(player_local)
		_reset_spawn_timer()


func get_pool_size() -> int:
	return wallmasters.size()


func get_active_limit() -> int:
	return active_limit


func get_active_count() -> int:
	var count := 0
	for wallmaster in wallmasters:
		if is_instance_valid(wallmaster) and wallmaster.has_method("is_active_in_pool"):
			if bool(wallmaster.call("is_active_in_pool")):
				count += 1

	return count


func force_spawn_for_test(player_room_position: Vector2) -> Node:
	if get_active_count() >= active_limit:
		return null

	return _spawn_from_player_position(player_room_position)


func _build_pool() -> void:
	var count := maxi(pool_size, 1)
	for index in range(count):
		var wallmaster := WALLMASTER_SCENE.instantiate()
		wallmaster.name = "WallmasterPool" + str(index + 1)
		add_child(wallmaster)
		wallmasters.append(wallmaster)
		if wallmaster.has_signal("retreated"):
			wallmaster.connect("retreated", _on_wallmaster_finished)
		if wallmaster.has_signal("defeated"):
			wallmaster.connect("defeated", _on_wallmaster_finished)
		if wallmaster.has_signal("capture_finished"):
			wallmaster.connect("capture_finished", _on_wallmaster_capture_finished)


func _spawn_from_player_position(player_room_position: Vector2) -> Node:
	var wallmaster := _get_available_wallmaster()
	if wallmaster == null:
		return null

	var spawn_direction := _get_closest_wall_outward_direction(player_room_position)
	var spawn_position := _get_wall_start_position(player_room_position, spawn_direction)
	wallmaster.call("spawn_from_wall", spawn_position, spawn_direction)
	return wallmaster


func _get_available_wallmaster() -> Node:
	for wallmaster in wallmasters:
		if not is_instance_valid(wallmaster):
			continue
		if wallmaster.has_method("is_available_for_spawn") and bool(wallmaster.call("is_available_for_spawn")):
			return wallmaster

	return null


func _get_closest_wall_outward_direction(player_room_position: Vector2) -> Vector2:
	var distance_left := absf(player_room_position.x - room_bounds.position.x)
	var distance_right := absf(room_bounds.end.x - player_room_position.x)
	var distance_top := absf(player_room_position.y - room_bounds.position.y)
	var distance_bottom := absf(room_bounds.end.y - player_room_position.y)
	var closest_distance := minf(minf(distance_left, distance_right), minf(distance_top, distance_bottom))

	if is_equal_approx(closest_distance, distance_left):
		return Vector2.RIGHT
	if is_equal_approx(closest_distance, distance_right):
		return Vector2.LEFT
	if is_equal_approx(closest_distance, distance_top):
		return Vector2.DOWN

	return Vector2.UP


func _get_wall_start_position(player_room_position: Vector2, spawn_direction: Vector2) -> Vector2:
	var min_x := room_bounds.position.x + edge_spawn_padding
	var max_x := room_bounds.end.x - edge_spawn_padding
	var min_y := room_bounds.position.y + edge_spawn_padding
	var max_y := room_bounds.end.y - edge_spawn_padding
	var snapped_x := _snap_to_tile_center(clampf(player_room_position.x, min_x, max_x))
	var snapped_y := _snap_to_tile_center(clampf(player_room_position.y, min_y, max_y))

	if spawn_direction == Vector2.RIGHT:
		return Vector2(room_bounds.position.x - TILE_SIZE * 0.5, snapped_y)
	if spawn_direction == Vector2.LEFT:
		return Vector2(room_bounds.end.x + TILE_SIZE * 0.5, snapped_y)
	if spawn_direction == Vector2.DOWN:
		return Vector2(snapped_x, room_bounds.position.y - TILE_SIZE * 0.5)

	return Vector2(snapped_x, room_bounds.end.y + TILE_SIZE * 0.5)


func _player_is_in_trigger_zone(player_room_position: Vector2) -> bool:
	if not room_bounds.has_point(player_room_position):
		return false

	return (
		player_room_position.x <= room_bounds.position.x + trigger_margin
		or player_room_position.x >= room_bounds.end.x - trigger_margin
		or player_room_position.y <= room_bounds.position.y + trigger_margin
		or player_room_position.y >= room_bounds.end.y - trigger_margin
	)


func _player_is_walking(player: Node2D) -> bool:
	if not require_player_motion:
		return true

	var player_velocity = player.get("velocity")
	if player_velocity is Vector2 and player_velocity.length_squared() > 0.01:
		return true

	var scripted_input = player.get("scripted_input")
	return scripted_input is Vector2 and scripted_input.length_squared() > 0.01


func _get_player() -> Node2D:
	for node in get_tree().get_nodes_in_group(PLAYER_GROUP):
		if node is Node2D:
			return node as Node2D

	return null


func _get_room_node() -> Node2D:
	var parent_node := get_parent()
	if parent_node != null and parent_node.name == "Enemies" and parent_node.get_parent() is Node2D:
		return parent_node.get_parent() as Node2D
	if parent_node is Node2D:
		return parent_node as Node2D

	return self


func _reset_spawn_timer() -> void:
	var min_time := minf(spawn_timer_range.x, spawn_timer_range.y)
	var max_time := maxf(spawn_timer_range.x, spawn_timer_range.y)
	spawn_timer_remaining = rng.randf_range(min_time, max_time)


func _snap_to_tile_center(value: float) -> float:
	return floorf(value / TILE_SIZE) * TILE_SIZE + TILE_SIZE * 0.5


func _on_wallmaster_finished(_wallmaster: Node) -> void:
	if active:
		_reset_spawn_timer()


func _on_wallmaster_capture_finished(_wallmaster: Node) -> void:
	for controller in get_tree().get_nodes_in_group(DUNGEON_CONTROLLER_GROUP):
		if controller.has_method("begin_wallmaster_reset"):
			controller.call("begin_wallmaster_reset")
			return
