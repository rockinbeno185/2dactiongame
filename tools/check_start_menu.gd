extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const OPEN_MENU_OFFSET := Vector2(0.0, 176.0)
const CLOSED_MENU_OFFSET := Vector2.ZERO
const START_MENU_ROOT_POSITION := Vector2(0.0, -176.0)
const START_MENU_MAP_ROOM_TEXTURE := "res://assets/placeholders/hud_start_menu_map_room.png"
const START_ROOM_MAP_CELL := NodePath("StartMenuMapCell3_5")
const START_ROOM_DOOR_RECT := Rect2(Vector2(88.0, 0.0), Vector2(8.0, 8.0))
const START_MENU_CURRENT_MARKER_POSITION := Vector2(152.0, 145.0)
const START_MENU_TRIFORCE_MARKER_POSITION := Vector2(176.0, 113.0)
const CURRENT_CENTERED_RECT := Rect2(Vector2(0.0, 0.0), Vector2(8.0, 8.0))
const COMPASS_RED_CENTERED_RECT := Rect2(Vector2(16.0, 0.0), Vector2(8.0, 8.0))
const EXPECTED_START_MENU_MAP_ROOM_COUNT := 17
const FRAME_LIMIT := 120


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

	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	hud_layer.set("start_menu_slide_duration", 0.1)

	var inventory := root.get_node("/root/InventoryState")
	inventory.call("set_counts", 0, 2, 0)
	inventory.call("set_dungeon_items", false, false)
	await process_frame

	if not _check_initial_state(root, hud_layer):
		return

	root.call("_toggle_start_menu")
	await process_frame
	if (hud_layer.get_node("AButtonSword") as Sprite2D).visible:
		_fail(root, "Normal HUD item slot stayed visible when the start-menu animation began.")
		return
	if (hud_layer.get_node("BButtonBomb") as Sprite2D).visible:
		_fail(root, "Normal HUD bomb slot stayed visible when the start-menu animation began.")
		return

	if not await _wait_for_menu_state(root, true):
		return

	if not _check_open_state(root, hud_layer):
		return

	inventory.call("set_dungeon_items", true, true)
	await process_frame
	if not _check_dungeon_item_state(root, hud_layer):
		return

	root.call("_toggle_start_menu")
	await process_frame
	if (hud_layer.get_node("AButtonSword") as Sprite2D).visible:
		_fail(root, "Normal HUD item slot reappeared before the close animation finished.")
		return
	if (hud_layer.get_node("BButtonBomb") as Sprite2D).visible:
		_fail(root, "Normal HUD bomb slot reappeared before the close animation finished.")
		return

	if not await _wait_for_menu_state(root, false):
		return

	if not _check_closed_state(root, hud_layer):
		return

	root.free()
	print("Start menu check passed.")
	quit(0)


func _check_initial_state(root: Node, hud_layer: CanvasLayer) -> bool:
	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var map_icon := start_menu.get_node("StartMenuMapIcon") as Sprite2D
	var compass_icon := start_menu.get_node("StartMenuCompassIcon") as Sprite2D

	var passed := hud_layer.offset == CLOSED_MENU_OFFSET
	passed = passed and start_menu.position == START_MENU_ROOT_POSITION
	passed = passed and (hud_layer.get_node("AButtonSword") as Sprite2D).visible
	passed = passed and (hud_layer.get_node("BButtonBomb") as Sprite2D).visible
	passed = passed and not map_icon.visible
	passed = passed and not compass_icon.visible
	passed = passed and _count_visible_start_menu_map_cells(start_menu) == 0

	if not passed:
		_fail(root, "Start menu initial closed state is wrong.")
		return false

	return true


func _check_open_state(root: Node, hud_layer: CanvasLayer) -> bool:
	var player := root.get_node("Player")
	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var use_b_item := start_menu.get_node("StartMenuUseBItem") as Sprite2D
	var inventory_bomb := start_menu.get_node("StartMenuInventoryBomb") as Sprite2D

	var passed := hud_layer.offset == OPEN_MENU_OFFSET
	passed = passed and bool(root.get("start_menu_active"))
	passed = passed and bool(player.get("menu_paused"))
	passed = passed and not bool(player.get("controls_enabled"))
	passed = passed and not (hud_layer.get_node("AButtonSword") as Sprite2D).visible
	passed = passed and not (hud_layer.get_node("BButtonBomb") as Sprite2D).visible
	passed = passed and use_b_item.visible
	passed = passed and inventory_bomb.visible
	passed = passed and _count_visible_start_menu_map_cells(start_menu) == 0

	if not passed:
		_fail(
			root,
			"Start menu open state is wrong. "
			+ "offset="
			+ str(hud_layer.offset)
			+ " active="
			+ str(root.get("start_menu_active"))
			+ " player_menu_paused="
			+ str(player.get("menu_paused"))
			+ " controls="
			+ str(player.get("controls_enabled"))
			+ " use_b_visible="
			+ str(use_b_item.visible)
			+ " inventory_bomb_visible="
			+ str(inventory_bomb.visible)
		)
		return false

	return true


func _check_dungeon_item_state(root: Node, hud_layer: CanvasLayer) -> bool:
	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var map_icon := start_menu.get_node("StartMenuMapIcon") as Sprite2D
	var compass_icon := start_menu.get_node("StartMenuCompassIcon") as Sprite2D
	var start_room_cell := start_menu.get_node(START_ROOM_MAP_CELL) as Sprite2D
	var current_marker := start_menu.get_node("StartMenuCurrentRoomMarker") as Sprite2D
	var triforce_marker := start_menu.get_node("StartMenuCompassTriforceMarker") as Sprite2D
	var visible_map_cells := _count_visible_start_menu_map_cells(start_menu)

	var passed := map_icon.visible
	passed = passed and compass_icon.visible
	passed = passed and visible_map_cells == EXPECTED_START_MENU_MAP_ROOM_COUNT
	passed = passed and start_room_cell.texture.resource_path == START_MENU_MAP_ROOM_TEXTURE
	passed = passed and start_room_cell.region_rect == START_ROOM_DOOR_RECT
	passed = passed and current_marker.visible
	passed = passed and current_marker.position == START_MENU_CURRENT_MARKER_POSITION
	passed = passed and current_marker.region_rect == CURRENT_CENTERED_RECT
	passed = passed and triforce_marker.visible
	passed = passed and triforce_marker.position == START_MENU_TRIFORCE_MARKER_POSITION
	passed = passed and triforce_marker.region_rect == COMPASS_RED_CENTERED_RECT

	if not passed:
		_fail(
			root,
			"Start menu map/compass item state is wrong. "
			+ "map_icon="
			+ str(map_icon.visible)
			+ " compass_icon="
			+ str(compass_icon.visible)
			+ " visible_map_cells="
			+ str(visible_map_cells)
			+ " start_room_rect="
			+ str(start_room_cell.region_rect)
			+ " current_marker="
			+ str(current_marker.visible)
			+ " current_marker_position="
			+ str(current_marker.position)
			+ " triforce_marker="
			+ str(triforce_marker.visible)
			+ " triforce_marker_position="
			+ str(triforce_marker.position)
		)
		return false

	return true


func _check_closed_state(root: Node, hud_layer: CanvasLayer) -> bool:
	var player := root.get_node("Player")
	var passed := hud_layer.offset == CLOSED_MENU_OFFSET
	passed = passed and not bool(root.get("start_menu_active"))
	passed = passed and not bool(player.get("menu_paused"))
	passed = passed and bool(player.get("controls_enabled"))
	passed = passed and (hud_layer.get_node("AButtonSword") as Sprite2D).visible
	passed = passed and (hud_layer.get_node("BButtonBomb") as Sprite2D).visible

	if not passed:
		_fail(root, "Start menu close animation did not return to normal play.")
		return false

	return true


func _wait_for_menu_state(root: Node, expected_open: bool) -> bool:
	var frame_limit := FRAME_LIMIT
	while bool(root.get("start_menu_animating")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if frame_limit <= 0:
		_fail(root, "Start menu animation did not finish.")
		return false

	if bool(root.get("start_menu_active")) != expected_open:
		_fail(root, "Start menu active state did not match the expected state.")
		return false

	return true


func _count_visible_start_menu_map_cells(start_menu: Node) -> int:
	var visible_count := 0
	for child in start_menu.get_children():
		if child is Sprite2D and child.name.begins_with("StartMenuMapCell") and (child as Sprite2D).visible:
			visible_count += 1

	return visible_count


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
