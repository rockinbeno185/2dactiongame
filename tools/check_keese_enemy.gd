extends SceneTree

const ROOM_ENEMY_GROUP := "room_enemy"
const ROOM_WIDTH := 256.0
const ROOM_HEIGHT := 176.0
const HUD_HEIGHT := 64.0
const START_ROOM := Vector2i.ZERO
const DIRECTIONS := [
	Vector2i.LEFT,
	Vector2i.RIGHT,
	Vector2i.UP,
	Vector2i.DOWN,
]
const SPAWN_TOLERANCE := 0.01
const MIN_BOUNDS := Vector2(40.0, 40.0)
const MAX_BOUNDS := Vector2(216.0, 144.0)


func _initialize() -> void:
	var scene_resource := load("res://scenes/dungeon_test.tscn") as PackedScene
	if scene_resource == null:
		push_error("Could not load dungeon test scene.")
		quit(1)
		return

	var dungeon := scene_resource.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("room_slide_duration", 0.01)
	dungeon.set("scroll_pause_duration", 0.0)
	root.add_child(dungeon)
	await process_frame
	await process_frame

	var enemies := get_nodes_in_group(ROOM_ENEMY_GROUP)
	if enemies.is_empty():
		push_error("Could not find any room enemy.")
		quit(1)
		return

	var keese := enemies[0] as Node2D
	if keese == null:
		push_error("First room enemy is not a Node2D.")
		quit(1)
		return

	var world := dungeon.get_node("World") as Node
	var enemy_room := _find_room_scene(keese, world)
	if enemy_room == null:
		push_error("Could not find room scene that owns the Keese test enemy.")
		quit(1)
		return

	var enemy_room_coords := _room_coords_from_position(enemy_room.position)
	var available_rooms := _get_available_room_coords(dungeon)
	var path_to_enemy_room := _find_room_path(START_ROOM, enemy_room_coords, available_rooms)
	if enemy_room_coords != START_ROOM and path_to_enemy_room.is_empty():
		push_error("Could not find transition path to Keese room at " + str(enemy_room_coords) + ".")
		quit(1)
		return

	await _follow_room_path(dungeon, path_to_enemy_room)

	var spawn_position := keese.position
	var passed := keese.visible

	await create_timer(6.0).timeout
	passed = passed and _is_inside_keese_bounds(keese.position)
	passed = passed and int(keese.get("state")) == 3

	var leave_direction := _find_available_neighbor(enemy_room_coords, available_rooms)
	if leave_direction == Vector2i.ZERO:
		push_error("Keese room has no neighboring room for respawn check.")
		quit(1)
		return

	dungeon.call("_begin_room_transition", leave_direction)
	await _wait_for_transition(dungeon)
	passed = passed and not keese.visible
	passed = passed and keese.position.distance_to(spawn_position) <= SPAWN_TOLERANCE

	dungeon.call("_begin_room_transition", -leave_direction)
	await _wait_for_transition(dungeon)
	passed = passed and keese.visible
	passed = passed and keese.position.distance_to(spawn_position) <= SPAWN_TOLERANCE

	if passed:
		print("Keese enemy check passed.")
		quit(0)
	else:
		push_error(
			"Keese enemy check failed. "
			+ "visible="
			+ str(keese.visible)
			+ " position="
			+ str(keese.position)
			+ " spawn="
			+ str(spawn_position)
		)
		quit(1)


func _wait_for_transition(dungeon: Node) -> void:
	var frame_limit := 300
	while bool(dungeon.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _follow_room_path(dungeon: Node, path: Array[Vector2i]) -> void:
	for direction in path:
		dungeon.call("_begin_room_transition", direction)
		await _wait_for_transition(dungeon)


func _find_room_scene(node: Node, world: Node) -> Node2D:
	var current := node
	while current != null and current.get_parent() != world:
		current = current.get_parent()

	return current as Node2D


func _room_coords_from_position(room_position: Vector2) -> Vector2i:
	return Vector2i(
		int(round(room_position.x / ROOM_WIDTH)),
		int(round((room_position.y - HUD_HEIGHT) / ROOM_HEIGHT))
	)


func _get_available_room_coords(dungeon: Node) -> Dictionary:
	var available_rooms := {}
	var room_coords := dungeon.get("available_room_coords") as Dictionary
	for coords in room_coords.keys():
		available_rooms[coords] = true

	return available_rooms


func _find_room_path(start: Vector2i, target: Vector2i, available_rooms: Dictionary) -> Array[Vector2i]:
	var frontier: Array[Vector2i] = [start]
	var came_from := {}
	came_from[start] = start

	while not frontier.is_empty():
		var current := frontier.pop_front() as Vector2i
		if current == target:
			break

		for raw_direction in DIRECTIONS:
			var direction := raw_direction as Vector2i
			var next_coords: Vector2i = current + direction
			if not available_rooms.has(next_coords) or came_from.has(next_coords):
				continue

			frontier.append(next_coords)
			came_from[next_coords] = current

	if not came_from.has(target):
		return []

	var path: Array[Vector2i] = []
	var path_cursor := target
	while path_cursor != start:
		var previous := came_from[path_cursor] as Vector2i
		path.push_front(path_cursor - previous)
		path_cursor = previous

	return path


func _find_available_neighbor(room_coords: Vector2i, available_rooms: Dictionary) -> Vector2i:
	for raw_direction in DIRECTIONS:
		var direction := raw_direction as Vector2i
		if available_rooms.has(room_coords + direction):
			return direction

	return Vector2i.ZERO


func _is_inside_keese_bounds(position: Vector2) -> bool:
	return (
		position.x >= MIN_BOUNDS.x
		and position.x <= MAX_BOUNDS.x
		and position.y >= MIN_BOUNDS.y
		and position.y <= MAX_BOUNDS.y
	)
