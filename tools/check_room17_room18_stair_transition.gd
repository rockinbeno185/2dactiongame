extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const FRAME_LIMIT := 180
const ROOM17_COORDS := Vector2i(-1, -5)
const ROOM18_COORDS := Vector2i(-2, -5)
const ROOM17_WORLD_POSITION := Vector2(256, 880)
const ROOM17_STAIR_POSITION := Vector2(132, 152)
const ROOM17_RETURN_POSITION := Vector2(120, 152)
const ROOM18_LADDER_START_POSITION := Vector2(56, 78)
const ROOM18_LADDER_END_POSITION := Vector2(56, 152)
const ROOM18_PLATFORM_TEST_POSITION := Vector2(136, 152)
const SIDESCROLLER_START_MENU_MAP_CELL := "StartMenu/StartMenuMapCell1_0"


func _initialize() -> void:
	if not _check_default_stair_values():
		quit(1)
		return

	var dungeon := _make_dungeon()
	await process_frame
	await process_frame

	if not await _check_room17_to_room18(dungeon):
		quit(1)
		return
	if not await _check_room18_lane_clamp(dungeon):
		quit(1)
		return
	if not await _check_room18_stays_off_maps(dungeon):
		quit(1)
		return
	if not await _check_room18_to_room17(dungeon):
		quit(1)
		return
	if not await _check_player_only_black_tile_collision():
		quit(1)
		return

	dungeon.free()
	print("Room 17/18 stair transition check passed.")
	quit(0)


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("stair_fade_duration", 0.01)
	root.add_child(dungeon)
	return dungeon


func _check_default_stair_values() -> bool:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	if dungeon.get("stair_room17_spawn_position") != ROOM17_RETURN_POSITION:
		return _fail(dungeon, "Room 17 return should place Link in tile block (14,10)-(15,11).")

	dungeon.free()
	return true


func _check_room17_to_room18(dungeon: Node) -> bool:
	_place_in_room17_stair(dungeon)
	if not await _wait_for_room_coords(dungeon, ROOM18_COORDS):
		return _fail(dungeon, "Room 17 stair transition did not finish.")

	var player := dungeon.get_node("Player") as Node2D
	if Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y"))) != ROOM18_COORDS:
		return _fail(dungeon, "Room 17 stairs did not move to Room 18.")
	if not player.visible:
		return _fail(dungeon, "Player should be visible after entering Room 18.")
	if player.position != ROOM18_LADDER_START_POSITION:
		return _fail(dungeon, "Player should enter Room 18 at the top of the ladder.")

	return true


func _place_in_room17_stair(dungeon: Node) -> void:
	var world := dungeon.get_node("World") as Node2D
	dungeon.set("current_room_x", ROOM17_COORDS.x)
	dungeon.set("current_room_y", ROOM17_COORDS.y)
	world.position = ROOM17_WORLD_POSITION

	var player := dungeon.get_node("Player") as Node2D
	player.position = ROOM17_STAIR_POSITION


func _check_room18_stays_off_maps(dungeon: Node) -> bool:
	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	var inventory := dungeon.get_node("/root/InventoryState")
	inventory.call("set_has_dungeon_map", true)
	await process_frame

	var marker := hud_layer.get_node("CurrentRoomMarker") as Sprite2D
	if marker.visible:
		return _fail(dungeon, "Room 18 sidescroller should not show the current-room minimap marker.")

	dungeon.call("_toggle_start_menu")
	if not await _wait_for_start_menu(dungeon, true):
		return _fail(dungeon, "Start menu did not open for sidescroller map check.")

	var map_cell := hud_layer.get_node(SIDESCROLLER_START_MENU_MAP_CELL) as Sprite2D
	if map_cell.visible:
		return _fail(dungeon, "Room 18 sidescroller should not appear on the pause-screen map.")

	dungeon.call("_toggle_start_menu")
	if not await _wait_for_start_menu(dungeon, false):
		return _fail(dungeon, "Start menu did not close after sidescroller map check.")

	return true


func _check_room18_lane_clamp(dungeon: Node) -> bool:
	var player := dungeon.get_node("Player") as Node2D
	player.position = ROOM18_LADDER_START_POSITION
	await physics_frame
	if player.position != ROOM18_LADDER_START_POSITION:
		return _fail(
			dungeon,
			"Room 18 ladder column should not snap Link; found "
			+ str(player.position)
			+ " with ladder rect "
			+ str(player.get("side_scroller_ladder_rect"))
			+ "."
		)

	var event := InputEventKey.new()
	event.keycode = KEY_DOWN
	event.pressed = true
	Input.parse_input_event(event)
	for _frame in range(8):
		await physics_frame
	event.pressed = false
	Input.parse_input_event(event)
	if player.position.y <= ROOM18_LADDER_START_POSITION.y:
		return _fail(dungeon, "Room 18 ladder should let Link walk down with normal player input.")

	player.position = ROOM18_PLATFORM_TEST_POSITION + Vector2(0.0, 1.0)
	await physics_frame

	event = InputEventKey.new()
	event.keycode = KEY_DOWN
	event.pressed = true
	Input.parse_input_event(event)
	for _frame in range(6):
		await physics_frame
	event.pressed = false
	Input.parse_input_event(event)

	if player.position.y != ROOM18_PLATFORM_TEST_POSITION.y:
		return _fail(dungeon, "Room 18 side-scroller lane should keep Link aligned to the platform row.")

	return true


func _check_room18_to_room17(dungeon: Node) -> bool:
	var player := dungeon.get_node("Player") as Node2D
	player.position = ROOM18_LADDER_END_POSITION
	await physics_frame

	var event := InputEventKey.new()
	event.keycode = KEY_UP
	event.pressed = true
	Input.parse_input_event(event)

	await physics_frame
	var finished := await _wait_for_room_coords(dungeon, ROOM17_COORDS)

	event = InputEventKey.new()
	event.keycode = KEY_UP
	event.pressed = false
	Input.parse_input_event(event)

	if not finished:
		return _fail(dungeon, "Room 18 ladder transition did not finish.")
	if Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y"))) != ROOM17_COORDS:
		return _fail(dungeon, "Room 18 ladder did not return to Room 17.")
	if player.position != ROOM17_RETURN_POSITION:
		return _fail(dungeon, "Player should reappear in Room 17 tile block (14,10)-(15,11).")
	await physics_frame
	if not _player_spawn_is_clear(player):
		return _fail(dungeon, "Room 17 return spawn should be clear of blocks and solid tiles.")
	for _frame in range(8):
		await physics_frame
	if Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y"))) != ROOM17_COORDS:
		return _fail(dungeon, "Room 17 return spawn should not immediately retrigger the stair transition.")

	return true


func _check_player_only_black_tile_collision() -> bool:
	var room_scene := load("res://scenes/first dungeon/rooms/Room_18_sidescroller.tscn") as PackedScene
	var room := room_scene.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var black_tile_cell := _find_atlas_cell(room, Vector2i(10, 5))
	if black_tile_cell == Vector2i(-1, -1):
		push_error("Room 18 should contain the player-only black atlas tile (10,5).")
		room.free()
		return false

	var query_shape := RectangleShape2D.new()
	query_shape.size = Vector2(6, 6)

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = query_shape
	query.transform = Transform2D(0.0, Vector2(black_tile_cell) * 8.0 + Vector2(4, 4))
	query.collide_with_bodies = true
	query.collide_with_areas = false

	query.collision_mask = 1
	var sword_wall_hits := root.world_2d.direct_space_state.intersect_shape(query, 8)

	query.collision_mask = 2
	var player_only_hits := root.world_2d.direct_space_state.intersect_shape(query, 8)

	room.free()

	if not sword_wall_hits.is_empty():
		push_error("Atlas tile (10,5) should not block sword beams on the normal wall mask.")
		return false
	if player_only_hits.is_empty():
		push_error("Atlas tile (10,5) should still block the player-only collision mask.")
		return false

	return true


func _find_atlas_cell(room: Node, atlas_coords: Vector2i) -> Vector2i:
	var tile_map := room.get_node("Room/Tiles") as TileMapLayer
	for cell in tile_map.get_used_cells():
		if tile_map.get_cell_atlas_coords(cell) == atlas_coords:
			return cell

	return Vector2i(-1, -1)


func _wait_for_room_coords(dungeon: Node, expected_room_coords: Vector2i) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		var current_coords := Vector2i(int(dungeon.get("current_room_x")), int(dungeon.get("current_room_y")))
		if current_coords == expected_room_coords and not bool(dungeon.get("transitioning")):
			return true

		await physics_frame
		frame_limit -= 1

	return false


func _player_spawn_is_clear(player: Node2D) -> bool:
	var body := player as CharacterBody2D
	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body == null or collision == null or collision.shape == null:
		return false

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision.shape
	query.transform = collision.global_transform
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return root.world_2d.direct_space_state.intersect_shape(query, 8).is_empty()


func _wait_for_start_menu(dungeon: Node, expected_open: bool) -> bool:
	var frame_limit := FRAME_LIMIT
	while frame_limit > 0:
		if (
			bool(dungeon.get("start_menu_active")) == expected_open
			and not bool(dungeon.get("start_menu_animating"))
		):
			return true

		await process_frame
		frame_limit -= 1

	return false


func _fail(dungeon: Node, message: String) -> bool:
	push_error(message)
	dungeon.free()
	return false
