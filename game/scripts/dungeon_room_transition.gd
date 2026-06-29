extends Node2D

const ROOM_WIDTH := 256.0
const ROOM_HEIGHT := 176.0
const HUD_HEIGHT := 64.0
const ROOM_GRID_ORIGIN := Vector2(0.0, HUD_HEIGHT)
const DOOR_CENTER_Y := HUD_HEIGHT + 88.0
const DOOR_MIN_Y := HUD_HEIGHT + 64.0
const DOOR_MAX_Y := HUD_HEIGHT + 120.0
const SIDE_EXIT_TRIGGER_MARGIN := 6.0
const SIDE_ENTRY_OFFSET := 8.0
const VERTICAL_DOOR_CENTER_X := 128.0
const VERTICAL_DOOR_MIN_X := 112.0
const VERTICAL_DOOR_MAX_X := 144.0
const VERTICAL_EXIT_TRIGGER_MARGIN := 6.0
const VERTICAL_ENTRY_OFFSET := 8.0
const START_ROOM := Vector2i(0, 0)
const ROOM_GRID_TOLERANCE := 0.5
const DUNGEON_ENTRY_START := Vector2(128.0, HUD_HEIGHT + ROOM_HEIGHT + VERTICAL_EXIT_TRIGGER_MARGIN)
const DUNGEON_ENTRY_END := Vector2(128.0, 212.0)
const ROOM_ENEMY_GROUP := "room_enemy"

@export var world_path: NodePath = NodePath("World")
@export var player_path: NodePath = NodePath("Player")
@export var hud_path: NodePath = NodePath("HudLayer/Hud")
@export var hud_layer_path: NodePath = NodePath("HudLayer")
@export var intro_wipe_path: NodePath = NodePath("IntroWipe")
@export var play_start_intro := true
@export var intro_black_hold_duration := 5.0
@export var intro_wipe_duration := 1.0
@export var intro_entry_walk_duration := 0.48
@export var doorway_walk_duration := 0.28
@export var room_slide_duration := 2.0
@export var scroll_pause_duration := 0.08

@onready var world: Node2D = get_node(world_path)
@onready var player = get_node(player_path)
@onready var hud: CanvasItem = get_node_or_null(hud_path) as CanvasItem
@onready var hud_layer: CanvasLayer = get_node_or_null(hud_layer_path) as CanvasLayer
@onready var intro_wipe: Node2D = get_node_or_null(intro_wipe_path) as Node2D
@onready var player_collision: CollisionShape2D = player.get_node_or_null("CollisionShape2D")

var current_room_x := START_ROOM.x
var current_room_y := START_ROOM.y
var transitioning := false
var transition_entry_y := DOOR_CENTER_Y
var available_room_coords := {}


func _ready() -> void:
	_remove_embedded_scene_helpers()
	_refresh_available_room_coords()
	_hide_all_room_enemies()
	world.position = Vector2.ZERO
	player.position = DUNGEON_ENTRY_END

	if play_start_intro:
		_begin_start_intro()
	else:
		_set_intro_wipe_visible(false)
		player.visible = true
		player.set_controls_enabled(true)
		_set_hud_dynamic_visible(true)
		_set_player_collision_enabled(true)
		_reveal_current_room_enemies()


func _physics_process(_delta: float) -> void:
	if transitioning:
		return

	if _player_is_attack_locked() or _player_attack_button_pressed():
		return

	if _player_is_at_left_door() and _left_pressed() and _can_transition_direction(-1):
		_begin_horizontal_transition(-1)
	elif _player_is_at_right_door() and _right_pressed() and _can_transition_direction(1):
		_begin_horizontal_transition(1)
	elif _player_is_at_top_door() and _up_pressed() and _can_transition_to(Vector2i(0, -1)):
		_begin_vertical_transition(-1)
	elif _player_is_at_bottom_door() and _down_pressed() and _can_transition_to(Vector2i(0, 1)):
		_begin_vertical_transition(1)


func _remove_embedded_scene_helpers() -> void:
	for room_scene in world.get_children():
		if not room_scene is Node:
			continue

		for child_name in [
			"ScreenMatte",
			"Hud",
			"Player",
			"Camera2D",
		]:
			var child := room_scene.get_node_or_null(child_name)
			if child != null:
				child.queue_free()


func _refresh_available_room_coords() -> void:
	available_room_coords.clear()

	for child in world.get_children():
		if not child is Node2D:
			continue

		var room_node := child as Node2D
		_warn_if_room_has_offset_layer(room_node)

		var room_coords := _room_coords_from_world_position(room_node.position)
		available_room_coords[room_coords] = room_node

		var expected_position := Vector2(
			room_coords.x * ROOM_WIDTH,
			room_coords.y * ROOM_HEIGHT
		) + ROOM_GRID_ORIGIN
		if room_node.position.distance_to(expected_position) > ROOM_GRID_TOLERANCE:
			push_warning(
				room_node.name
				+ " is not snapped to the dungeon room grid. Expected near "
				+ str(expected_position)
				+ " but found "
				+ str(room_node.position)
				+ "."
			)


func _warn_if_room_has_offset_layer(room_node: Node2D) -> void:
	var room_layer := room_node.get_node_or_null("Room") as Node2D
	if room_layer == null:
		push_warning(room_node.name + " is missing its inner Room node.")
		return

	if room_layer.position.distance_to(Vector2.ZERO) > ROOM_GRID_TOLERANCE:
		push_warning(
			room_node.name
			+ " has an offset inner Room node. Expected Vector2(0, 0) but found "
			+ str(room_layer.position)
			+ "."
		)


func _room_coords_from_world_position(world_position: Vector2) -> Vector2i:
	var grid_position := world_position - ROOM_GRID_ORIGIN
	return Vector2i(
		int(round(grid_position.x / ROOM_WIDTH)),
		int(round(grid_position.y / ROOM_HEIGHT))
	)


func _begin_horizontal_transition(direction: int) -> void:
	_begin_room_transition(Vector2i(direction, 0))


func _begin_vertical_transition(direction: int) -> void:
	_begin_room_transition(Vector2i(0, direction))


func _begin_room_transition(direction: Vector2i) -> void:
	if not _can_transition_to(direction):
		return

	transitioning = true
	_hide_all_room_enemies()
	_run_room_transition(direction)


func _begin_start_intro() -> void:
	transitioning = true
	player.position = DUNGEON_ENTRY_START
	player.visible = false
	player.set_controls_enabled(false)
	player.set_scripted_walk_direction(Vector2.ZERO)
	_set_player_collision_enabled(false)
	_set_hud_visible(false)
	_set_hud_dynamic_visible(false)
	_set_intro_wipe_visible(true)
	_set_intro_cover_hud(true)
	_set_intro_reveal_width(0.0)
	_run_start_intro()


func _run_start_intro() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(intro_black_hold_duration).timeout

	_set_intro_cover_hud(false)
	_set_hud_visible(true)
	await get_tree().process_frame

	if intro_wipe != null:
		await _tween_node_property(intro_wipe, "reveal_width", ROOM_WIDTH, intro_wipe_duration)
	_set_intro_wipe_visible(false)

	player.visible = true
	player.set_scripted_walk_direction(Vector2.UP)
	await _tween_node_property(player, "position", DUNGEON_ENTRY_END, intro_entry_walk_duration)

	player.set_scripted_walk_direction(Vector2.ZERO)
	player.set_controls_enabled(true)
	_set_hud_dynamic_visible(true)
	_set_player_collision_enabled(true)
	transitioning = false
	_reveal_current_room_enemies()


func _run_room_transition(direction: Vector2i) -> void:
	var entry_position := _get_entry_position(direction)

	_set_player_collision_enabled(false)
	player.set_controls_enabled(false)
	player.visible = false
	player.set_scripted_walk_direction(Vector2.ZERO)
	await get_tree().create_timer(scroll_pause_duration).timeout

	current_room_x += direction.x
	current_room_y += direction.y
	var target_world_position := Vector2(
		-current_room_x * ROOM_WIDTH,
		-current_room_y * ROOM_HEIGHT
	)
	await _tween_node_property(world, "position", target_world_position, room_slide_duration)

	player.position = entry_position
	player.visible = true

	player.set_scripted_walk_direction(Vector2.ZERO)
	player.set_controls_enabled(true)
	_set_player_collision_enabled(true)
	transitioning = false
	_reveal_current_room_enemies()


func _tween_node_property(node: Node, property: NodePath, value: Variant, duration: float) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_LINEAR)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, property, value, duration)
	await tween.finished


func _set_player_collision_enabled(is_enabled: bool) -> void:
	if player_collision != null:
		player_collision.disabled = not is_enabled


func _set_hud_visible(is_visible: bool) -> void:
	if hud != null:
		hud.visible = is_visible


func _set_hud_dynamic_visible(is_visible: bool) -> void:
	if hud_layer != null and hud_layer.has_method("set_dynamic_visible"):
		hud_layer.set_dynamic_visible(is_visible)


func _set_intro_wipe_visible(is_visible: bool) -> void:
	if intro_wipe != null:
		intro_wipe.visible = is_visible


func _set_intro_reveal_width(width: float) -> void:
	if intro_wipe != null:
		intro_wipe.set("reveal_width", width)


func _set_intro_cover_hud(should_cover_hud: bool) -> void:
	if intro_wipe != null:
		intro_wipe.set("cover_hud", should_cover_hud)


func _hide_all_room_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(ROOM_ENEMY_GROUP):
		if enemy.has_method("sleep"):
			enemy.sleep()
		elif enemy is CanvasItem:
			(enemy as CanvasItem).visible = false


func _reveal_current_room_enemies() -> void:
	var current_room := _get_current_room_node()
	if current_room == null:
		return

	for enemy in get_tree().get_nodes_in_group(ROOM_ENEMY_GROUP):
		if not _node_is_descendant_of(enemy, current_room):
			continue

		if enemy.has_method("appear"):
			enemy.appear()
		elif enemy is CanvasItem:
			(enemy as CanvasItem).visible = true


func _get_current_room_node() -> Node:
	var current_room_coords := Vector2i(current_room_x, current_room_y)
	if not available_room_coords.has(current_room_coords):
		return null

	return available_room_coords[current_room_coords] as Node


func _node_is_descendant_of(node: Node, possible_parent: Node) -> bool:
	var current := node.get_parent()
	while current != null:
		if current == possible_parent:
			return true
		current = current.get_parent()

	return false


func _player_is_at_left_door() -> bool:
	return player.position.x <= -SIDE_EXIT_TRIGGER_MARGIN and _player_is_in_side_door_y_range()


func _player_is_at_right_door() -> bool:
	return player.position.x >= ROOM_WIDTH + SIDE_EXIT_TRIGGER_MARGIN and _player_is_in_side_door_y_range()


func _player_is_at_top_door() -> bool:
	return player.position.y <= HUD_HEIGHT - VERTICAL_EXIT_TRIGGER_MARGIN and _player_is_in_vertical_door_x_range()


func _player_is_at_bottom_door() -> bool:
	return player.position.y >= HUD_HEIGHT + ROOM_HEIGHT + VERTICAL_EXIT_TRIGGER_MARGIN and _player_is_in_vertical_door_x_range()


func _player_is_in_side_door_y_range() -> bool:
	return player.position.y >= DOOR_MIN_Y and player.position.y <= DOOR_MAX_Y


func _player_is_in_vertical_door_x_range() -> bool:
	return player.position.x >= VERTICAL_DOOR_MIN_X and player.position.x <= VERTICAL_DOOR_MAX_X


func _can_transition_direction(direction: int) -> bool:
	return _can_transition_to(Vector2i(direction, 0))


func _can_transition_to(direction: Vector2i) -> bool:
	return _has_room_at(Vector2i(current_room_x + direction.x, current_room_y + direction.y))


func _has_room_at(room_coords: Vector2i) -> bool:
	return available_room_coords.has(room_coords)


func _player_is_attack_locked() -> bool:
	return player.has_method("is_attack_locked") and player.is_attack_locked()


func _player_attack_button_pressed() -> bool:
	return player.has_method("is_attack_button_pressed") and player.is_attack_button_pressed()


func _get_entry_position(direction: Vector2i) -> Vector2:
	if direction.x != 0:
		transition_entry_y = clampf(player.position.y, DOOR_MIN_Y, DOOR_MAX_Y)
		var entry_x := ROOM_WIDTH - SIDE_ENTRY_OFFSET if direction.x < 0 else SIDE_ENTRY_OFFSET
		return Vector2(entry_x, transition_entry_y)

	var entry_x := clampf(player.position.x, VERTICAL_DOOR_MIN_X, VERTICAL_DOOR_MAX_X)
	var entry_y := HUD_HEIGHT + ROOM_HEIGHT - VERTICAL_ENTRY_OFFSET if direction.y < 0 else HUD_HEIGHT + VERTICAL_ENTRY_OFFSET
	return Vector2(entry_x, entry_y)


func _left_pressed() -> bool:
	return Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)


func _right_pressed() -> bool:
	return Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)


func _up_pressed() -> bool:
	return Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)


func _down_pressed() -> bool:
	return Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
