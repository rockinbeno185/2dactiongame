extends CanvasLayer

@export var player_path: NodePath = NodePath("../Player")
@export var secondary_slot_position := Vector2(128.0, 33.0)
@export var sword_slot_position := Vector2(152.0, 32.0)
@export var first_heart_position := Vector2(176.0, 40.0)
@export var heart_slot_size := Vector2(8.0, 8.0)
@export var level_number := 1
@export var level_digit_position := Vector2(64.0, 16.0)
@export var rupee_counter_position := Vector2(96.0, 24.0)
@export var key_counter_position := Vector2(96.0, 40.0)
@export var bomb_counter_position := Vector2(96.0, 48.0)
@export var minimap_origin := Vector2(16.0, 24.0)
@export var compass_blink_interval := 0.45
@export var start_menu_slide_offset := 176.0
@export var start_menu_slide_duration := 0.75
@export var start_menu_panel_x_offset := 0.0

const HUD_SWORD_TEXTURE := preload("res://assets/placeholders/hud_sword.png")
const HUD_BOMB_TEXTURE := preload("res://assets/placeholders/bomb.png")
const HUD_BOW_ARROW_TEXTURE := preload("res://assets/placeholders/bow_arrow_items.png")
const MAP_TEXTURE := preload("res://assets/placeholders/map.png")
const COMPASS_TEXTURE := preload("res://assets/placeholders/compass.png")
const HEARTS_TEXTURE := preload("res://assets/placeholders/hearts_hp.png")
const NUMBERS_TEXTURE := preload("res://assets/placeholders/hud_numbers.png")
const MINIMAP_ROOM_TEXTURE := preload("res://assets/placeholders/hud_minimap_room_tiles.png")
const MINIMAP_MARKERS_TEXTURE := preload("res://assets/placeholders/hud_minimap_markers.png")
const START_MENU_PANEL_TEXTURE := preload("res://assets/placeholders/hud_start_menu_panel.png")
const START_MENU_DYNAMIC_TEXTURE := preload("res://assets/placeholders/hud_start_menu_dynamic_placeholders.png")
const START_MENU_MAP_ROOM_TEXTURE := preload("res://assets/placeholders/hud_start_menu_map_room.png")
const START_MENU_SELECTOR_TEXTURE := preload("res://assets/placeholders/start_menu_item_selector_brackets.png")
const HEART_EMPTY_RECT := Rect2(1.0, 1.0, 7.0, 8.0)
const HEART_HALF_RECT := Rect2(10.0, 1.0, 7.0, 8.0)
const HEART_FULL_RECT := Rect2(19.0, 1.0, 7.0, 8.0)
const NUMBER_GLYPH_SIZE := Vector2(8.0, 8.0)
const NUMBER_GLYPH_STEP := 9.0
const NUMBER_GLYPH_Y := 1.0
const X_GLYPH_INDEX := 0
const DIGIT_GLYPH_OFFSET := 1
const MINIMAP_CELL_SIZE := Vector2(8.0, 8.0)
const MINIMAP_COLUMNS := 8
const MINIMAP_SPRITE_ROWS := 4
const MINIMAP_HALF_ROWS := 8
const MINIMAP_TOP_HALF := 1
const MINIMAP_BOTTOM_HALF := 2
const MINIMAP_ROOM_TOP_TILE := 0
const MINIMAP_ROOM_BOTTOM_TILE := 1
const MINIMAP_ROOM_BOTH_TILE := 2
const MINIMAP_CURRENT_MARKER_BASE := 0
const MINIMAP_COMPASS_RED_BASE := 2
const MINIMAP_COMPASS_DARK_BASE := 4
const INVALID_MINIMAP_COORD := Vector2i(-1, -1)
const SECONDARY_ITEM_NONE := ""
const SECONDARY_ITEM_BOMB := "bomb"
const SECONDARY_ITEM_BOW := "bow"
const START_MENU_ITEM_RECT := Rect2(0.0, 0.0, 8.0, 16.0)
const START_MENU_WIDE_ITEM_RECT := Rect2(8.0, 0.0, 16.0, 16.0)
const BOW_ARROW_BOW_RECT := Rect2(0.0, 0.0, 8.0, 16.0)
const BOW_ARROW_ARROW_RECT := Rect2(8.0, 0.0, 7.0, 16.0)
const START_MENU_SELECTOR_RED_RECT := Rect2(0.0, 0.0, 16.0, 16.0)
const START_MENU_SELECTOR_BLUE_RECT := Rect2(16.0, 0.0, 16.0, 16.0)
const START_MENU_SELECTOR_FLASH_INTERVAL := 0.18
const START_MENU_MAP_CELL_SIZE := Vector2(8.0, 8.0)
const START_MENU_MAP_ORIGIN := Vector2(128.0, 103.0)
const START_MENU_MARKER_OFFSET := Vector2.ZERO
const START_MENU_MAP_DOOR_RIGHT := 1
const START_MENU_MAP_DOOR_LEFT := 2
const START_MENU_MAP_DOOR_DOWN := 4
const START_MENU_MAP_DOOR_UP := 8
const START_MENU_USE_B_ITEM_POSITION := Vector2(68.0, 55.0)
const START_MENU_INVENTORY_BOMB_POSITION := Vector2(156.0, 55.0)
const START_MENU_INVENTORY_ARROW_POSITION := Vector2(180.0, 55.0)
const START_MENU_INVENTORY_BOW_POSITION := Vector2(188.0, 55.0)
const START_MENU_SELECTOR_BOMB_POSITION := Vector2(152.0, 55.0)
const START_MENU_SELECTOR_BOW_POSITION := Vector2(180.0, 55.0)
const START_MENU_MAP_ICON_POSITION := Vector2(48.0, 119.0)
const START_MENU_COMPASS_ICON_POSITION := Vector2(44.0, 159.0)
const START_MENU_COMPASS_ICON_OFFSET := Vector2(2.0, 2.0)
const BOMB_ICON_VERTICAL_OFFSET := Vector2(0.0, 1.0)
const GAMEPLAY_ARROW_ICON_OFFSET := Vector2(-2.0, 0.0)

var dynamic_sprites: Array[CanvasItem] = []
var heart_sprites: Array[Sprite2D] = []
var level_digit_sprite: Sprite2D
var rupee_counter_sprites: Array[Sprite2D] = []
var key_counter_sprites: Array[Sprite2D] = []
var bomb_counter_sprites: Array[Sprite2D] = []
var gameplay_item_slot_sprites: Array[CanvasItem] = []
var secondary_item_slot_sprite: Sprite2D
var minimap_cell_sprites := {}
var minimap_cell_masks := {}
var minimap_room_half_coords: Array[Vector2i] = []
var current_minimap_half_coord := INVALID_MINIMAP_COORD
var current_room_shows_minimap_marker := true
var triforce_minimap_half_coord := INVALID_MINIMAP_COORD
var current_marker_sprite: Sprite2D
var compass_marker_sprite: Sprite2D
var has_dungeon_map := false
var has_dungeon_compass := false
var compass_blink_timer := 0.0
var compass_marker_is_red := true
var start_menu_root: Node2D
var start_menu_panel_sprite: Sprite2D
var start_menu_use_b_item_sprite: Sprite2D
var start_menu_inventory_bomb_sprite: Sprite2D
var start_menu_inventory_arrow_sprite: Sprite2D
var start_menu_inventory_bow_sprite: Sprite2D
var start_menu_selector_sprite: Sprite2D
var start_menu_map_icon_sprite: Sprite2D
var start_menu_compass_icon_sprite: Sprite2D
var start_menu_current_marker_sprite: Sprite2D
var start_menu_compass_marker_sprite: Sprite2D
var start_menu_map_sprites := {}
var start_menu_is_open := false
var start_menu_is_animating := false
var start_menu_hides_gameplay_item_slots := false
var ending_hides_gameplay_item_slots := false
var start_menu_selector_flash_time := 0.0
var start_menu_selector_is_blue := false
var selected_secondary_item := SECONDARY_ITEM_NONE
var dynamic_hud_visible := true
var last_health_halves := 6
var last_max_health_halves := 6
var last_rupees := 0
var last_bombs := 0
var last_keys := 0
var last_has_bow := false


func _ready() -> void:
	offset = Vector2.ZERO
	_create_start_menu_sprites()
	_create_secondary_item_sprite()
	_create_sword_sprite()
	_create_minimap_sprites()
	level_digit_sprite = _create_number_sprite("LevelNumber", level_digit_position)
	rupee_counter_sprites = _create_counter_sprites("Rupees", rupee_counter_position)
	key_counter_sprites = _create_counter_sprites("Keys", key_counter_position)
	bomb_counter_sprites = _create_counter_sprites("Bombs", bomb_counter_position)
	_update_level_number(level_number)
	_connect_inventory_state()

	var player := get_node_or_null(player_path)
	if player != null and player.has_signal("health_changed"):
		player.health_changed.connect(_on_player_health_changed)

	if player != null and player.has_method("get_health_halves") and player.has_method("get_max_health_halves"):
		_on_player_health_changed(player.get_health_halves(), player.get_max_health_halves())
	else:
		_on_player_health_changed(6, 6)


func _process(delta: float) -> void:
	_update_start_menu_selector_flash(delta)

	if not has_dungeon_compass:
		return

	compass_blink_timer += delta
	if compass_blink_timer < compass_blink_interval:
		return

	compass_blink_timer = 0.0
	compass_marker_is_red = not compass_marker_is_red
	_update_minimap_visibility()
	_update_start_menu_visibility()


func set_dynamic_visible(is_visible: bool) -> void:
	dynamic_hud_visible = is_visible
	for item in dynamic_sprites:
		if item != null:
			item.visible = is_visible
	_update_level_number(level_number)
	_on_inventory_counters_changed(last_rupees, last_bombs, last_keys)
	_on_player_health_changed(last_health_halves, last_max_health_halves)
	_update_minimap_visibility()
	_update_start_menu_visibility()
	_update_gameplay_item_slot_visibility()


func set_gameplay_item_slots_hidden_for_ending(should_hide: bool) -> void:
	ending_hides_gameplay_item_slots = should_hide
	_update_gameplay_item_slot_visibility()


func open_start_menu() -> void:
	if start_menu_is_open or start_menu_is_animating:
		return

	start_menu_is_animating = true
	_set_gameplay_item_slots_hidden_for_start_menu(true)
	await _tween_menu_offset(start_menu_slide_offset)
	start_menu_is_open = true
	start_menu_is_animating = false


func close_start_menu() -> void:
	if not start_menu_is_open or start_menu_is_animating:
		return

	start_menu_is_animating = true
	await _tween_menu_offset(0.0)
	start_menu_is_open = false
	_set_gameplay_item_slots_hidden_for_start_menu(false)
	start_menu_is_animating = false


func is_start_menu_open() -> bool:
	return start_menu_is_open


func is_start_menu_animating() -> bool:
	return start_menu_is_animating


func move_start_menu_selection(direction: int) -> void:
	var available_items := _get_available_secondary_items()
	if available_items.is_empty():
		_set_selected_secondary_item(SECONDARY_ITEM_NONE)
		return

	var current_index := available_items.find(selected_secondary_item)
	if current_index < 0:
		current_index = 0
	else:
		current_index = posmod(current_index + direction, available_items.size())

	_set_selected_secondary_item(available_items[current_index])
	_update_start_menu_visibility()


func set_minimap_rooms(room_half_coords: Array[Vector2i], triforce_half_coord: Vector2i) -> void:
	minimap_room_half_coords.clear()
	for room_half_coord in room_half_coords:
		if _is_valid_minimap_half_coord(room_half_coord) and not minimap_room_half_coords.has(room_half_coord):
			minimap_room_half_coords.append(room_half_coord)

	triforce_minimap_half_coord = triforce_half_coord
	_refresh_minimap_room_cells()
	_refresh_start_menu_map_cells()
	_update_minimap_visibility()
	_update_start_menu_visibility()


func set_current_minimap_room(room_half_coord: Vector2i, should_show_marker: bool) -> void:
	current_minimap_half_coord = room_half_coord
	current_room_shows_minimap_marker = should_show_marker
	_update_minimap_visibility()
	_update_start_menu_visibility()


func _create_start_menu_sprites() -> void:
	start_menu_root = Node2D.new()
	start_menu_root.name = "StartMenu"
	start_menu_root.position = Vector2(start_menu_panel_x_offset, -start_menu_slide_offset)
	start_menu_root.z_index = 90
	add_child(start_menu_root)

	start_menu_panel_sprite = Sprite2D.new()
	start_menu_panel_sprite.name = "StartMenuPanel"
	start_menu_panel_sprite.texture = START_MENU_PANEL_TEXTURE
	start_menu_panel_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	start_menu_panel_sprite.centered = false
	start_menu_root.add_child(start_menu_panel_sprite)

	start_menu_use_b_item_sprite = _create_start_menu_placeholder_sprite(
		"StartMenuUseBItem",
		START_MENU_USE_B_ITEM_POSITION,
		START_MENU_ITEM_RECT
	)
	start_menu_inventory_bomb_sprite = _create_start_menu_placeholder_sprite(
		"StartMenuInventoryBomb",
		START_MENU_INVENTORY_BOMB_POSITION,
		START_MENU_ITEM_RECT
	)
	_configure_as_bomb_icon(start_menu_inventory_bomb_sprite, START_MENU_INVENTORY_BOMB_POSITION)
	start_menu_inventory_arrow_sprite = _create_start_menu_placeholder_sprite(
		"StartMenuInventoryArrow",
		START_MENU_INVENTORY_ARROW_POSITION,
		BOW_ARROW_ARROW_RECT
	)
	_configure_as_bow_arrow_icon(
		start_menu_inventory_arrow_sprite,
		START_MENU_INVENTORY_ARROW_POSITION,
		BOW_ARROW_ARROW_RECT
	)
	start_menu_inventory_bow_sprite = _create_start_menu_placeholder_sprite(
		"StartMenuInventoryBow",
		START_MENU_INVENTORY_BOW_POSITION,
		BOW_ARROW_BOW_RECT
	)
	_configure_as_bow_arrow_icon(
		start_menu_inventory_bow_sprite,
		START_MENU_INVENTORY_BOW_POSITION,
		BOW_ARROW_BOW_RECT
	)
	start_menu_selector_sprite = _create_start_menu_selector_sprite()
	start_menu_map_icon_sprite = _create_start_menu_placeholder_sprite(
		"StartMenuMapIcon",
		START_MENU_MAP_ICON_POSITION,
		START_MENU_ITEM_RECT
	)
	_configure_as_map_icon(start_menu_map_icon_sprite, START_MENU_MAP_ICON_POSITION)
	start_menu_compass_icon_sprite = _create_start_menu_placeholder_sprite(
		"StartMenuCompassIcon",
		START_MENU_COMPASS_ICON_POSITION,
		START_MENU_WIDE_ITEM_RECT
	)
	_configure_as_compass_icon(start_menu_compass_icon_sprite, START_MENU_COMPASS_ICON_POSITION)
	_create_start_menu_map_sprites()
	start_menu_current_marker_sprite = _create_start_menu_marker_sprite("StartMenuCurrentRoomMarker")
	start_menu_compass_marker_sprite = _create_start_menu_marker_sprite("StartMenuCompassTriforceMarker")
	_update_start_menu_visibility()


func _create_start_menu_placeholder_sprite(
	sprite_name: String,
	sprite_position: Vector2,
	sprite_region: Rect2
) -> Sprite2D:
	var placeholder_sprite := Sprite2D.new()
	placeholder_sprite.name = sprite_name
	placeholder_sprite.texture = START_MENU_DYNAMIC_TEXTURE
	placeholder_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	placeholder_sprite.centered = false
	placeholder_sprite.region_enabled = true
	placeholder_sprite.region_rect = sprite_region
	placeholder_sprite.position = sprite_position
	placeholder_sprite.z_index = 1
	placeholder_sprite.visible = false
	start_menu_root.add_child(placeholder_sprite)
	return placeholder_sprite


func _create_start_menu_selector_sprite() -> Sprite2D:
	var selector_sprite := Sprite2D.new()
	selector_sprite.name = "StartMenuItemSelector"
	selector_sprite.texture = START_MENU_SELECTOR_TEXTURE
	selector_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	selector_sprite.centered = false
	selector_sprite.region_enabled = true
	selector_sprite.region_rect = START_MENU_SELECTOR_RED_RECT
	selector_sprite.position = START_MENU_SELECTOR_BOMB_POSITION
	selector_sprite.z_index = 2
	selector_sprite.visible = false
	start_menu_root.add_child(selector_sprite)
	return selector_sprite


func _configure_as_bomb_icon(sprite_to_configure: Sprite2D, sprite_position: Vector2) -> void:
	sprite_to_configure.texture = HUD_BOMB_TEXTURE
	sprite_to_configure.region_enabled = false
	sprite_to_configure.position = sprite_position + BOMB_ICON_VERTICAL_OFFSET


func _configure_as_bow_arrow_icon(
	sprite_to_configure: Sprite2D,
	sprite_position: Vector2,
	sprite_region: Rect2
) -> void:
	sprite_to_configure.texture = HUD_BOW_ARROW_TEXTURE
	sprite_to_configure.region_enabled = true
	sprite_to_configure.region_rect = sprite_region
	sprite_to_configure.position = sprite_position


func _configure_as_map_icon(sprite_to_configure: Sprite2D, sprite_position: Vector2) -> void:
	sprite_to_configure.texture = MAP_TEXTURE
	sprite_to_configure.region_enabled = false
	sprite_to_configure.position = sprite_position


func _configure_as_compass_icon(sprite_to_configure: Sprite2D, sprite_position: Vector2) -> void:
	sprite_to_configure.texture = COMPASS_TEXTURE
	sprite_to_configure.region_enabled = false
	sprite_to_configure.position = sprite_position + START_MENU_COMPASS_ICON_OFFSET


func _create_start_menu_map_sprites() -> void:
	for row in range(MINIMAP_HALF_ROWS):
		for column in range(MINIMAP_COLUMNS):
			var map_coord := Vector2i(column, row)
			var map_sprite := Sprite2D.new()
			map_sprite.name = "StartMenuMapCell" + str(column) + "_" + str(row)
			map_sprite.texture = START_MENU_MAP_ROOM_TEXTURE
			map_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			map_sprite.centered = false
			map_sprite.region_enabled = true
			map_sprite.region_rect = Rect2(Vector2.ZERO, START_MENU_MAP_CELL_SIZE)
			map_sprite.position = START_MENU_MAP_ORIGIN + Vector2(column, row) * START_MENU_MAP_CELL_SIZE
			map_sprite.z_index = 1
			map_sprite.visible = false
			start_menu_root.add_child(map_sprite)
			start_menu_map_sprites[map_coord] = map_sprite


func _create_start_menu_marker_sprite(sprite_name: String) -> Sprite2D:
	var marker_sprite := Sprite2D.new()
	marker_sprite.name = sprite_name
	marker_sprite.texture = MINIMAP_MARKERS_TEXTURE
	marker_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marker_sprite.centered = false
	marker_sprite.region_enabled = true
	marker_sprite.z_index = 3
	marker_sprite.visible = false
	start_menu_root.add_child(marker_sprite)
	return marker_sprite


func _create_sword_sprite() -> void:
	var sword_sprite := Sprite2D.new()
	sword_sprite.name = "AButtonSword"
	sword_sprite.texture = HUD_SWORD_TEXTURE
	sword_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sword_sprite.centered = false
	sword_sprite.position = sword_slot_position
	sword_sprite.z_index = 110
	add_child(sword_sprite)
	dynamic_sprites.append(sword_sprite)
	gameplay_item_slot_sprites.append(sword_sprite)


func _create_minimap_sprites() -> void:
	for sprite_row in range(MINIMAP_SPRITE_ROWS):
		for column in range(MINIMAP_COLUMNS):
			var map_cell := Vector2i(column, sprite_row)
			var cell_sprite := Sprite2D.new()
			cell_sprite.name = "MinimapCell" + str(column) + "_" + str(sprite_row)
			cell_sprite.texture = MINIMAP_ROOM_TEXTURE
			cell_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			cell_sprite.centered = false
			cell_sprite.region_enabled = true
			cell_sprite.position = minimap_origin + Vector2(column, sprite_row) * MINIMAP_CELL_SIZE
			cell_sprite.z_index = 111
			cell_sprite.visible = false
			add_child(cell_sprite)
			dynamic_sprites.append(cell_sprite)
			minimap_cell_sprites[map_cell] = cell_sprite

	current_marker_sprite = _create_minimap_marker_sprite("CurrentRoomMarker")
	compass_marker_sprite = _create_minimap_marker_sprite("CompassTriforceMarker")


func _create_secondary_item_sprite() -> void:
	secondary_item_slot_sprite = Sprite2D.new()
	secondary_item_slot_sprite.name = "BButtonBomb"
	secondary_item_slot_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	secondary_item_slot_sprite.centered = false
	secondary_item_slot_sprite.z_index = 110
	secondary_item_slot_sprite.visible = false
	add_child(secondary_item_slot_sprite)
	dynamic_sprites.append(secondary_item_slot_sprite)
	_configure_gameplay_secondary_icon(SECONDARY_ITEM_BOMB)


func _configure_gameplay_secondary_icon(item_id: String) -> void:
	if secondary_item_slot_sprite == null:
		return

	match item_id:
		SECONDARY_ITEM_BOW:
			secondary_item_slot_sprite.texture = HUD_BOW_ARROW_TEXTURE
			secondary_item_slot_sprite.region_enabled = true
			secondary_item_slot_sprite.region_rect = BOW_ARROW_ARROW_RECT
			secondary_item_slot_sprite.position = secondary_slot_position + GAMEPLAY_ARROW_ICON_OFFSET
		_:
			secondary_item_slot_sprite.texture = HUD_BOMB_TEXTURE
			secondary_item_slot_sprite.region_enabled = false
			secondary_item_slot_sprite.position = secondary_slot_position


func _create_minimap_marker_sprite(sprite_name: String) -> Sprite2D:
	var marker_sprite := Sprite2D.new()
	marker_sprite.name = sprite_name
	marker_sprite.texture = MINIMAP_MARKERS_TEXTURE
	marker_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marker_sprite.centered = false
	marker_sprite.region_enabled = true
	marker_sprite.z_index = 112
	marker_sprite.visible = false
	add_child(marker_sprite)
	dynamic_sprites.append(marker_sprite)
	return marker_sprite


func _create_counter_sprites(counter_name: String, counter_position: Vector2) -> Array[Sprite2D]:
	var sprites: Array[Sprite2D] = []
	for glyph_index in range(3):
		var glyph_sprite := _create_number_sprite(
			counter_name + str(glyph_index + 1),
			counter_position + Vector2(glyph_index * 8.0, 0.0)
		)
		sprites.append(glyph_sprite)

	return sprites


func _create_number_sprite(sprite_name: String, sprite_position: Vector2) -> Sprite2D:
	var number_sprite := Sprite2D.new()
	number_sprite.name = sprite_name
	number_sprite.texture = NUMBERS_TEXTURE
	number_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	number_sprite.centered = false
	number_sprite.region_enabled = true
	number_sprite.position = sprite_position
	number_sprite.z_index = 110
	add_child(number_sprite)
	dynamic_sprites.append(number_sprite)
	return number_sprite


func _connect_inventory_state() -> void:
	if not has_node("/root/InventoryState"):
		_on_inventory_counters_changed(0, 0, 0)
		return

	var inventory := get_node("/root/InventoryState")
	if inventory.has_signal("counters_changed"):
		inventory.counters_changed.connect(_on_inventory_counters_changed)
	if inventory.has_signal("dungeon_items_changed"):
		inventory.dungeon_items_changed.connect(_on_dungeon_items_changed)
	if inventory.has_signal("secondary_item_changed"):
		inventory.secondary_item_changed.connect(_on_secondary_item_changed)
	if inventory.has_signal("secondary_items_changed"):
		inventory.secondary_items_changed.connect(_on_secondary_items_changed)

	_on_inventory_counters_changed(
		int(inventory.call("get_rupees")),
		int(inventory.call("get_bombs")),
		int(inventory.call("get_keys"))
	)
	_on_dungeon_items_changed(
		bool(inventory.call("get_has_dungeon_map")),
		bool(inventory.call("get_has_dungeon_compass"))
	)
	if inventory.has_method("get_has_bow"):
		_on_secondary_items_changed(bool(inventory.call("get_has_bow")))
	_on_secondary_item_changed(str(inventory.call("get_selected_secondary_item")))


func _on_inventory_counters_changed(rupees: int, bombs: int, keys: int) -> void:
	last_rupees = rupees
	last_bombs = bombs
	last_keys = keys
	_update_counter(rupee_counter_sprites, rupees)
	_update_counter(bomb_counter_sprites, bombs)
	_update_counter(key_counter_sprites, keys)
	_validate_secondary_item_selection()
	_update_gameplay_item_slot_visibility()
	_update_start_menu_visibility()


func _on_dungeon_items_changed(new_has_map: bool, new_has_compass: bool) -> void:
	has_dungeon_map = new_has_map
	has_dungeon_compass = new_has_compass
	compass_blink_timer = 0.0
	compass_marker_is_red = true
	_update_minimap_visibility()
	_update_start_menu_visibility()


func _on_secondary_item_changed(item_id: String) -> void:
	selected_secondary_item = item_id
	_validate_secondary_item_selection()
	_update_gameplay_item_slot_visibility()
	_update_start_menu_visibility()


func _on_secondary_items_changed(new_has_bow: bool) -> void:
	last_has_bow = new_has_bow
	_validate_secondary_item_selection()
	_update_gameplay_item_slot_visibility()
	_update_start_menu_visibility()


func _update_level_number(level: int) -> void:
	level_digit_sprite.visible = dynamic_hud_visible
	_set_number_sprite_glyph(level_digit_sprite, DIGIT_GLYPH_OFFSET + clampi(level, 0, 9))


func _update_counter(counter_sprites: Array[Sprite2D], value: int) -> void:
	if counter_sprites.size() < 3:
		return

	value = clampi(value, 0, 99)
	counter_sprites[0].visible = dynamic_hud_visible
	_set_number_sprite_glyph(counter_sprites[0], X_GLYPH_INDEX)

	if value < 10:
		counter_sprites[1].visible = dynamic_hud_visible
		counter_sprites[2].visible = false
		_set_number_sprite_glyph(counter_sprites[1], DIGIT_GLYPH_OFFSET + value)
		return

	counter_sprites[1].visible = dynamic_hud_visible
	counter_sprites[2].visible = dynamic_hud_visible
	_set_number_sprite_glyph(counter_sprites[1], DIGIT_GLYPH_OFFSET + int(value / 10))
	_set_number_sprite_glyph(counter_sprites[2], DIGIT_GLYPH_OFFSET + value % 10)


func _set_number_sprite_glyph(number_sprite: Sprite2D, glyph_index: int) -> void:
	number_sprite.region_rect = Rect2(
		Vector2(1.0 + glyph_index * NUMBER_GLYPH_STEP, NUMBER_GLYPH_Y),
		NUMBER_GLYPH_SIZE
	)


func _refresh_minimap_room_cells() -> void:
	minimap_cell_masks.clear()
	for room_half_coord in minimap_room_half_coords:
		var map_cell := _get_minimap_sprite_cell(room_half_coord)
		var mask := int(minimap_cell_masks.get(map_cell, 0))
		if room_half_coord.y % 2 == 0:
			mask |= MINIMAP_TOP_HALF
		else:
			mask |= MINIMAP_BOTTOM_HALF
		minimap_cell_masks[map_cell] = mask

	for map_cell in minimap_cell_sprites.keys():
		var cell_sprite := minimap_cell_sprites[map_cell] as Sprite2D
		var cell_mask := int(minimap_cell_masks.get(map_cell, 0))
		if cell_mask == 0:
			cell_sprite.visible = false
			continue

		cell_sprite.region_rect = Rect2(Vector2(_get_minimap_room_tile_index(cell_mask) * 8.0, 0.0), MINIMAP_CELL_SIZE)


func _refresh_start_menu_map_cells() -> void:
	for map_coord in start_menu_map_sprites.keys():
		var map_sprite := start_menu_map_sprites[map_coord] as Sprite2D
		var frame_index := _get_start_menu_map_room_frame_index(map_coord)
		map_sprite.region_rect = Rect2(
			Vector2(frame_index * START_MENU_MAP_CELL_SIZE.x, 0.0),
			START_MENU_MAP_CELL_SIZE
		)


func _get_start_menu_map_room_frame_index(map_coord: Vector2i) -> int:
	if not minimap_room_half_coords.has(map_coord):
		return 0

	var frame_index := 0
	if minimap_room_half_coords.has(map_coord + Vector2i(1, 0)):
		frame_index |= START_MENU_MAP_DOOR_RIGHT
	if minimap_room_half_coords.has(map_coord + Vector2i(-1, 0)):
		frame_index |= START_MENU_MAP_DOOR_LEFT
	if minimap_room_half_coords.has(map_coord + Vector2i(0, 1)):
		frame_index |= START_MENU_MAP_DOOR_DOWN
	if minimap_room_half_coords.has(map_coord + Vector2i(0, -1)):
		frame_index |= START_MENU_MAP_DOOR_UP

	return frame_index


func _update_minimap_visibility() -> void:
	for map_cell in minimap_cell_sprites.keys():
		var cell_sprite := minimap_cell_sprites[map_cell] as Sprite2D
		cell_sprite.visible = dynamic_hud_visible and has_dungeon_map and minimap_cell_masks.has(map_cell)

	_update_minimap_marker(
		current_marker_sprite,
		current_minimap_half_coord,
		MINIMAP_CURRENT_MARKER_BASE,
		dynamic_hud_visible
			and current_room_shows_minimap_marker
			and _is_valid_minimap_half_coord(current_minimap_half_coord)
	)

	var compass_marker_base := MINIMAP_COMPASS_RED_BASE if compass_marker_is_red else MINIMAP_COMPASS_DARK_BASE
	_update_minimap_marker(
		compass_marker_sprite,
		triforce_minimap_half_coord,
		compass_marker_base,
		dynamic_hud_visible
			and has_dungeon_compass
			and _is_valid_minimap_half_coord(triforce_minimap_half_coord)
	)


func _update_minimap_marker(
	marker_sprite: Sprite2D,
	room_half_coord: Vector2i,
	marker_base_index: int,
	should_show: bool
) -> void:
	if marker_sprite == null:
		return

	marker_sprite.visible = should_show
	if not should_show:
		return

	marker_sprite.position = minimap_origin + Vector2(room_half_coord.x, int(room_half_coord.y / 2)) * MINIMAP_CELL_SIZE
	marker_sprite.region_rect = Rect2(
		Vector2((marker_base_index + room_half_coord.y % 2) * 8.0, 0.0),
		MINIMAP_CELL_SIZE
	)


func _get_minimap_sprite_cell(room_half_coord: Vector2i) -> Vector2i:
	return Vector2i(room_half_coord.x, int(room_half_coord.y / 2))


func _get_minimap_room_tile_index(cell_mask: int) -> int:
	if cell_mask == (MINIMAP_TOP_HALF | MINIMAP_BOTTOM_HALF):
		return MINIMAP_ROOM_BOTH_TILE
	if cell_mask == MINIMAP_BOTTOM_HALF:
		return MINIMAP_ROOM_BOTTOM_TILE

	return MINIMAP_ROOM_TOP_TILE


func _is_valid_minimap_half_coord(room_half_coord: Vector2i) -> bool:
	return (
		room_half_coord.x >= 0
		and room_half_coord.x < MINIMAP_COLUMNS
		and room_half_coord.y >= 0
		and room_half_coord.y < MINIMAP_HALF_ROWS
	)


func _update_start_menu_visibility() -> void:
	if start_menu_root == null:
		return

	var has_bomb_item := _get_available_secondary_items().has(SECONDARY_ITEM_BOMB)
	var has_bow_item := _get_available_secondary_items().has(SECONDARY_ITEM_BOW)
	start_menu_inventory_bomb_sprite.visible = dynamic_hud_visible and has_bomb_item
	start_menu_inventory_arrow_sprite.visible = dynamic_hud_visible and has_bow_item
	start_menu_inventory_bow_sprite.visible = dynamic_hud_visible and has_bow_item
	_update_start_menu_use_b_item_visibility(has_bomb_item, has_bow_item)
	_update_start_menu_selector_visibility(has_bomb_item, has_bow_item)
	start_menu_map_icon_sprite.visible = dynamic_hud_visible and has_dungeon_map
	start_menu_compass_icon_sprite.visible = dynamic_hud_visible and has_dungeon_compass

	for map_coord in start_menu_map_sprites.keys():
		var map_sprite := start_menu_map_sprites[map_coord] as Sprite2D
		map_sprite.visible = dynamic_hud_visible and has_dungeon_map and minimap_room_half_coords.has(map_coord)

	_update_start_menu_current_marker()
	_update_start_menu_compass_marker()


func _update_start_menu_current_marker() -> void:
	if start_menu_current_marker_sprite == null:
		return

	var should_show := (
		dynamic_hud_visible
		and current_room_shows_minimap_marker
		and _is_valid_minimap_half_coord(current_minimap_half_coord)
	)
	start_menu_current_marker_sprite.visible = should_show
	if not should_show:
		return

	_update_start_menu_marker(
		start_menu_current_marker_sprite,
		current_minimap_half_coord,
		MINIMAP_CURRENT_MARKER_BASE
	)


func _update_start_menu_compass_marker() -> void:
	if start_menu_compass_marker_sprite == null:
		return

	var should_show := (
		dynamic_hud_visible
		and has_dungeon_compass
		and _is_valid_minimap_half_coord(triforce_minimap_half_coord)
	)
	start_menu_compass_marker_sprite.visible = should_show
	if not should_show:
		return

	var compass_marker_base := MINIMAP_COMPASS_RED_BASE if compass_marker_is_red else MINIMAP_COMPASS_DARK_BASE
	_update_start_menu_marker(start_menu_compass_marker_sprite, triforce_minimap_half_coord, compass_marker_base)


func _update_start_menu_marker(
	marker_sprite: Sprite2D,
	room_half_coord: Vector2i,
	marker_base_index: int
) -> void:
	marker_sprite.position = (
		START_MENU_MAP_ORIGIN
		+ Vector2(room_half_coord.x, room_half_coord.y) * START_MENU_MAP_CELL_SIZE
		+ START_MENU_MARKER_OFFSET
	)
	marker_sprite.region_rect = Rect2(
		Vector2(marker_base_index * 8.0, 0.0),
		START_MENU_MAP_CELL_SIZE
	)


func _update_start_menu_use_b_item_visibility(has_bomb_item: bool, has_bow_item: bool) -> void:
	if start_menu_use_b_item_sprite == null:
		return

	var should_show_bomb := selected_secondary_item == SECONDARY_ITEM_BOMB and has_bomb_item
	var should_show_bow := selected_secondary_item == SECONDARY_ITEM_BOW and has_bow_item
	start_menu_use_b_item_sprite.visible = dynamic_hud_visible and (should_show_bomb or should_show_bow)
	if should_show_bomb:
		_configure_as_bomb_icon(start_menu_use_b_item_sprite, START_MENU_USE_B_ITEM_POSITION)
	elif should_show_bow:
		_configure_as_bow_arrow_icon(
			start_menu_use_b_item_sprite,
			START_MENU_USE_B_ITEM_POSITION,
			BOW_ARROW_ARROW_RECT
		)


func _update_start_menu_selector_visibility(has_bomb_item: bool, has_bow_item: bool) -> void:
	if start_menu_selector_sprite == null:
		return

	var should_show_bomb := selected_secondary_item == SECONDARY_ITEM_BOMB and has_bomb_item
	var should_show_bow := selected_secondary_item == SECONDARY_ITEM_BOW and has_bow_item
	start_menu_selector_sprite.visible = dynamic_hud_visible and (should_show_bomb or should_show_bow)
	if should_show_bomb:
		start_menu_selector_sprite.position = START_MENU_SELECTOR_BOMB_POSITION
	elif should_show_bow:
		start_menu_selector_sprite.position = START_MENU_SELECTOR_BOW_POSITION
	_update_start_menu_selector_frame()


func _update_start_menu_selector_flash(delta: float) -> void:
	if start_menu_selector_sprite == null or not start_menu_selector_sprite.visible:
		return

	start_menu_selector_flash_time += delta
	if start_menu_selector_flash_time < START_MENU_SELECTOR_FLASH_INTERVAL:
		return

	start_menu_selector_flash_time = 0.0
	start_menu_selector_is_blue = not start_menu_selector_is_blue
	_update_start_menu_selector_frame()


func _update_start_menu_selector_frame() -> void:
	if start_menu_selector_sprite == null:
		return

	start_menu_selector_sprite.region_rect = (
		START_MENU_SELECTOR_BLUE_RECT
		if start_menu_selector_is_blue
		else START_MENU_SELECTOR_RED_RECT
	)


func _set_gameplay_item_slots_hidden_for_start_menu(should_hide: bool) -> void:
	start_menu_hides_gameplay_item_slots = should_hide
	_update_gameplay_item_slot_visibility()


func _update_gameplay_item_slot_visibility() -> void:
	for slot_sprite in gameplay_item_slot_sprites:
		if slot_sprite != null:
			slot_sprite.visible = (
				dynamic_hud_visible
				and not start_menu_hides_gameplay_item_slots
				and not ending_hides_gameplay_item_slots
			)

	if secondary_item_slot_sprite != null:
		_configure_gameplay_secondary_icon(selected_secondary_item)
		var selected_item_is_available := (
			(selected_secondary_item == SECONDARY_ITEM_BOMB and last_bombs > 0)
			or (selected_secondary_item == SECONDARY_ITEM_BOW and last_has_bow)
		)
		secondary_item_slot_sprite.visible = (
			dynamic_hud_visible
			and not start_menu_hides_gameplay_item_slots
			and not ending_hides_gameplay_item_slots
			and selected_item_is_available
		)


func _get_available_secondary_items() -> Array[String]:
	var available_items: Array[String] = []
	if last_bombs > 0:
		available_items.append(SECONDARY_ITEM_BOMB)
	if last_has_bow:
		available_items.append(SECONDARY_ITEM_BOW)

	return available_items


func _validate_secondary_item_selection() -> void:
	var available_items := _get_available_secondary_items()
	if available_items.is_empty():
		_set_selected_secondary_item(SECONDARY_ITEM_NONE)
		return

	if not available_items.has(selected_secondary_item):
		_set_selected_secondary_item(available_items[0])


func _set_selected_secondary_item(item_id: String) -> void:
	if selected_secondary_item == item_id:
		return

	selected_secondary_item = item_id
	if has_node("/root/InventoryState"):
		var inventory := get_node("/root/InventoryState")
		if inventory.has_method("set_selected_secondary_item"):
			inventory.call("set_selected_secondary_item", item_id)


func _tween_menu_offset(target_y: float) -> void:
	if start_menu_slide_duration <= 0.0:
		offset = Vector2(0.0, target_y)
		return

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_LINEAR)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "offset", Vector2(0.0, target_y), start_menu_slide_duration)
	await tween.finished


func _on_player_health_changed(current_halves: int, max_halves: int) -> void:
	last_health_halves = current_halves
	last_max_health_halves = max_halves
	var heart_count := int(ceil(float(max_halves) / 2.0))
	_ensure_heart_sprites(heart_count)

	for heart_index in range(heart_sprites.size()):
		var heart_sprite := heart_sprites[heart_index]
		heart_sprite.visible = dynamic_hud_visible and heart_index < heart_count

		var heart_halves := clampi(current_halves - heart_index * 2, 0, 2)
		heart_sprite.region_rect = _get_heart_region(heart_halves)


func _ensure_heart_sprites(heart_count: int) -> void:
	while heart_sprites.size() < heart_count:
		var heart_sprite := Sprite2D.new()
		heart_sprite.name = "Heart" + str(heart_sprites.size() + 1)
		heart_sprite.texture = HEARTS_TEXTURE
		heart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart_sprite.centered = false
		heart_sprite.region_enabled = true
		heart_sprite.position = first_heart_position + Vector2(heart_sprites.size(), 0.0) * heart_slot_size
		heart_sprite.z_index = 110
		heart_sprites.append(heart_sprite)
		add_child(heart_sprite)
		dynamic_sprites.append(heart_sprite)


func _get_heart_region(heart_halves: int) -> Rect2:
	if heart_halves >= 2:
		return HEART_FULL_RECT
	if heart_halves == 1:
		return HEART_HALF_RECT

	return HEART_EMPTY_RECT
