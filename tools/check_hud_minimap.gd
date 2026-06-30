extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const MINIMAP_ROOM_TEXTURE := "res://assets/placeholders/hud_minimap_room_tiles.png"
const MINIMAP_MARKERS_TEXTURE := "res://assets/placeholders/hud_minimap_markers.png"
const MINIMAP_CELL_SIZE := Vector2(8.0, 8.0)
const ROOM_BOTTOM_RECT := Rect2(Vector2(8.0, 0.0), MINIMAP_CELL_SIZE)
const ROOM_BOTH_RECT := Rect2(Vector2(16.0, 0.0), MINIMAP_CELL_SIZE)
const CURRENT_BOTTOM_RECT := Rect2(Vector2(8.0, 0.0), MINIMAP_CELL_SIZE)
const START_MENU_CURRENT_CENTERED_RECT := Rect2(Vector2.ZERO, MINIMAP_CELL_SIZE)
const COMPASS_RED_BOTTOM_RECT := Rect2(Vector2(24.0, 0.0), MINIMAP_CELL_SIZE)
const COMPASS_DARK_BOTTOM_RECT := Rect2(Vector2(40.0, 0.0), MINIMAP_CELL_SIZE)
const START_MARKER_POSITION := Vector2(40.0, 40.0)
const SECOND_ROOM_MARKER_POSITION := Vector2(32.0, 40.0)
const TRIFORCE_MARKER_POSITION := Vector2(64.0, 24.0)
const START_MENU_START_MARKER_POSITION := Vector2(152.0, 143.0)
const START_MENU_SECOND_ROOM_MARKER_POSITION := Vector2(144.0, 143.0)
const VISIBLE_MAP_CELL_COUNT := 12
const FRAME_LIMIT := 180


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("play_start_intro", false)
	root.set("room_slide_duration", 0.18)
	root.set("scroll_pause_duration", 0.0)
	get_root().add_child(root)

	await process_frame
	await process_frame

	var inventory := root.get_node("/root/InventoryState")
	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	inventory.call("set_dungeon_items", false, false)
	await process_frame

	if not _check_no_items(root, hud_layer):
		return

	inventory.call("set_dungeon_items", false, true)
	await process_frame
	if not _check_compass_without_map(root, hud_layer):
		return

	await create_timer(0.5).timeout
	if not _check_compass_blink(root, hud_layer):
		return

	inventory.call("set_dungeon_items", true, false)
	await process_frame
	if not _check_map_without_compass(root, hud_layer):
		return

	inventory.call("set_dungeon_items", true, true)
	await process_frame
	if not _check_map_with_compass(root, hud_layer):
		return

	if not await _check_marker_updates_after_transition(root, hud_layer):
		return

	root.set("current_room_x", -2)
	root.set("current_room_y", -5)
	root.call("_sync_hud_minimap_current_room")
	await process_frame
	if (hud_layer.get_node("CurrentRoomMarker") as Sprite2D).visible:
		_fail(root, "Current-room marker stayed visible in the side-scrolling room.")
		return
	if ((hud_layer.get_node("StartMenu") as Node2D).get_node("StartMenuCurrentRoomMarker") as Sprite2D).visible:
		_fail(root, "Start-menu current-room marker stayed visible in the side-scrolling room.")
		return

	root.free()
	print("HUD minimap check passed.")
	quit(0)


func _check_no_items(root: Node, hud_layer: CanvasLayer) -> bool:
	var current_marker := hud_layer.get_node("CurrentRoomMarker") as Sprite2D
	var compass_marker := hud_layer.get_node("CompassTriforceMarker") as Sprite2D
	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var start_menu_current_marker := start_menu.get_node("StartMenuCurrentRoomMarker") as Sprite2D
	var passed := current_marker.visible
	passed = passed and current_marker.texture.resource_path == MINIMAP_MARKERS_TEXTURE
	passed = passed and current_marker.position == START_MARKER_POSITION
	passed = passed and current_marker.region_rect == CURRENT_BOTTOM_RECT
	passed = passed and not compass_marker.visible
	passed = passed and start_menu_current_marker.visible
	passed = passed and start_menu_current_marker.texture.resource_path == MINIMAP_MARKERS_TEXTURE
	passed = passed and start_menu_current_marker.position == START_MENU_START_MARKER_POSITION
	passed = passed and start_menu_current_marker.region_rect == START_MENU_CURRENT_CENTERED_RECT
	passed = passed and _count_visible_map_cells(hud_layer) == 0

	if not passed:
		_fail(root, "No-item map state should show the green current-room marker on both maps.")
		return false

	return true


func _check_compass_without_map(root: Node, hud_layer: CanvasLayer) -> bool:
	var current_marker := hud_layer.get_node("CurrentRoomMarker") as Sprite2D
	var compass_marker := hud_layer.get_node("CompassTriforceMarker") as Sprite2D
	var passed := current_marker.visible
	passed = passed and compass_marker.visible
	passed = passed and compass_marker.texture.resource_path == MINIMAP_MARKERS_TEXTURE
	passed = passed and compass_marker.position == TRIFORCE_MARKER_POSITION
	passed = passed and compass_marker.region_rect == COMPASS_RED_BOTTOM_RECT
	passed = passed and _count_visible_map_cells(hud_layer) == 0

	if not passed:
		_fail(root, "Compass-only minimap state should show current and target markers without room blocks.")
		return false

	return true


func _check_compass_blink(root: Node, hud_layer: CanvasLayer) -> bool:
	var compass_marker := hud_layer.get_node("CompassTriforceMarker") as Sprite2D
	if compass_marker.region_rect != COMPASS_DARK_BOTTOM_RECT:
		_fail(root, "Compass marker did not blink from red to dark blue-gray.")
		return false

	return true


func _check_map_without_compass(root: Node, hud_layer: CanvasLayer) -> bool:
	var current_marker := hud_layer.get_node("CurrentRoomMarker") as Sprite2D
	var compass_marker := hud_layer.get_node("CompassTriforceMarker") as Sprite2D
	var second_room_cell := hud_layer.get_node("MinimapCell2_2") as Sprite2D
	var start_column_cell := hud_layer.get_node("MinimapCell3_2") as Sprite2D
	var passed := current_marker.visible
	passed = passed and not compass_marker.visible
	passed = passed and _count_visible_map_cells(hud_layer) == VISIBLE_MAP_CELL_COUNT
	passed = passed and second_room_cell.texture.resource_path == MINIMAP_ROOM_TEXTURE
	passed = passed and second_room_cell.region_rect == ROOM_BOTTOM_RECT
	passed = passed and start_column_cell.region_rect == ROOM_BOTH_RECT

	if not passed:
		_fail(root, "Map-only minimap state should reveal room cells without the compass target marker.")
		return false

	return true


func _check_map_with_compass(root: Node, hud_layer: CanvasLayer) -> bool:
	var compass_marker := hud_layer.get_node("CompassTriforceMarker") as Sprite2D
	var passed := compass_marker.visible
	passed = passed and compass_marker.position == TRIFORCE_MARKER_POSITION
	passed = passed and _count_visible_map_cells(hud_layer) == VISIBLE_MAP_CELL_COUNT

	if not passed:
		_fail(root, "Map+compass minimap state should show room cells and the target marker.")
		return false

	return true


func _check_marker_updates_after_transition(root: Node, hud_layer: CanvasLayer) -> bool:
	var current_marker := hud_layer.get_node("CurrentRoomMarker") as Sprite2D
	var player := root.get_node("Player") as Node2D
	player.position = Vector2(-6.0, 150.0)
	root.call("_begin_horizontal_transition", -1)

	var frame_limit := FRAME_LIMIT
	while int(root.get("current_room_x")) == 0 and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if frame_limit <= 0 or not bool(root.get("transitioning")):
		_fail(root, "Transition did not enter the scrolling state before the minimap timing check.")
		return false

	if current_marker.position != START_MARKER_POSITION:
		_fail(root, "Current-room marker moved before the room scroll finished.")
		return false

	frame_limit = FRAME_LIMIT
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if current_marker.position != SECOND_ROOM_MARKER_POSITION:
		_fail(root, "Current-room marker did not jump after the room scroll finished.")
		return false

	var start_menu_current_marker := (
		(hud_layer.get_node("StartMenu") as Node2D).get_node("StartMenuCurrentRoomMarker") as Sprite2D
	)
	if start_menu_current_marker.position != START_MENU_SECOND_ROOM_MARKER_POSITION:
		_fail(root, "Start-menu current-room marker did not jump after the room scroll finished.")
		return false

	return true


func _count_visible_map_cells(hud_layer: CanvasLayer) -> int:
	var visible_count := 0
	for child in hud_layer.get_children():
		if child is Sprite2D and child.name.begins_with("MinimapCell") and (child as Sprite2D).visible:
			visible_count += 1

	return visible_count


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
