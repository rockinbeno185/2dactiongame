extends Node2D

signal room_transition_finished(direction: Vector2i, current_room: Node)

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
const ENEMY_LOOT_DROP_GROUP := "enemy_loot_drop"
const DUNGEON_CONTROLLER_GROUP := "dungeon_controller"
const GAME_OVER_MAP_EFFECT_Z_INDEX := 25
const GAME_OVER_PLAYER_Z_INDEX := 30
const GAME_OVER_TEXT_Z_INDEX := 35
const STAIR_FADE_Z_INDEX := 80
const TRIFORCE_BACKGROUND_EFFECT_Z_INDEX := 80
const TRIFORCE_WIPE_Z_INDEX := 90
const TRIFORCE_PLAYER_Z_INDEX := 100
const TRIFORCE_FINAL_BLACK_LAYER := 20
const GAME_OVER_FONT_PATH := "res://assets/placeholders/game_over_font.png"
const GAME_OVER_TEXT := "GAME OVER"
const GAME_OVER_GLYPH_SIZE := Vector2(8.0, 8.0)
const GAME_OVER_GLYPH_STEP := 8.0
const GAME_OVER_GLYPH_COORDS := {
	"A": Vector2i(5, 0),
	"E": Vector2i(7, 0),
	"G": Vector2i(8, 0),
	"M": Vector2i(11, 0),
	"O": Vector2i(12, 0),
	"R": Vector2i(13, 1),
	"V": Vector2i(15, 1),
}
const MINIMAP_COLUMN_OFFSET := 3
const MINIMAP_HALF_ROW_OFFSET := 5
const MINIMAP_COLUMNS := 8
const MINIMAP_HALF_ROWS := 8
const SIDESCROLLER_ROOM_NAME := "sidescroller"
const TRIFORCE_ROOM_NAME := "triforce"
const ITEM_PICKUP_GROUP := "dungeon_item_pickup"
const SECONDARY_ITEM_BOMB := "bomb"
const SECONDARY_ITEM_BOW := "bow"
const TRIFORCE_PICKUP_SEQUENCE_TYPE := "triforce_demo_end"
const DEBUG_START_ARG := "--debug-start"
const DEBUG_START_ROOM17_STAIR := "room17-stair"
const DEBUG_START_ROOM17_RETURN := "room17-return"
const DEBUG_START_ROOM18_TOP := "room18-top"
const DEBUG_START_ROOM18_BOTTOM := "room18-bottom"
const DEBUG_ROOM17_STAIR_POSITION := Vector2(132.0, 152.0)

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
@export var stair_fade_duration := 0.18
@export var starting_rupees := 20
@export var starting_bombs := 5
@export var starting_has_bow := false
@export var item_pickup_hold_duration := 1.0
@export var stair_room17_coords := Vector2i(-1, -5)
@export var stair_sidescroller_coords := Vector2i(-2, -5)
@export var pre_boss_room_coords := Vector2i(2, -3)
@export var stair_room17_rect := Rect2(128.0, 80.0, 8.0, 16.0)
@export var stair_room17_spawn_position := Vector2(104.0, 140.0)
@export var stair_sidescroller_ladder_rect := Rect2(48.0, 0.0, 16.0, 18.0)
@export var stair_sidescroller_ladder_start := Vector2(56.0, 78.0)
@export var stair_sidescroller_ladder_end := Vector2(56.0, 152.0)
@export var death_flash_duration := 1.0
@export var death_spin_duration := 1.5
@export var death_map_fade_duration := 0.8
@export var death_poof_frame_duration := 0.15
@export var death_black_hold_duration := 0.45
@export var death_red_overlay_alpha := 0.55
@export var triforce_pickup_hold_duration := 1.3
@export var triforce_pre_flash_hold_duration := 1.2
@export var triforce_flash_count := 3
@export var triforce_flash_visible_duration := 0.24
@export var triforce_flash_gap_duration := 0.24
@export var triforce_wipe_duration := 1.4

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
var start_menu_active := false
var start_menu_animating := false
var item_pickup_sequence_active := false
var menu_paused_process_nodes := {}
var game_over_active := false
var demo_ending_active := false
var triforce_demo_ending_complete := false
var triforce_flashes_completed := 0
var triforce_hold_frame_index := 0
var triforce_hold_frame_timer := 0.0
var game_over_red_overlay: ColorRect
var game_over_black_overlay: ColorRect
var game_over_text_root: Node2D
var game_over_font_texture: Texture2D
var stair_fade_overlay: ColorRect
var triforce_white_flash_overlay: ColorRect
var triforce_final_black_layer: CanvasLayer
var triforce_final_black_overlay: ColorRect


func _ready() -> void:
	add_to_group(DUNGEON_CONTROLLER_GROUP)
	_remove_embedded_scene_helpers()
	_refresh_available_room_coords()
	_prepare_dungeon_entry_inventory()
	_connect_item_pickups()
	_configure_hud_minimap()
	_sync_hud_minimap_current_room()
	_create_stair_fade_overlay()
	_create_triforce_demo_nodes()
	_create_game_over_nodes()
	_connect_player_death_signal()
	_hide_all_room_enemies()

	var debug_start_config := _get_debug_start_config_from_args()
	if not debug_start_config.is_empty():
		_apply_debug_start_config(debug_start_config)
		return

	world.position = Vector2.ZERO
	player.position = DUNGEON_ENTRY_END
	_sync_player_side_scroller_mode()
	_sync_pre_boss_roar()

	if play_start_intro:
		_begin_start_intro()
	else:
		_set_intro_wipe_visible(false)
		player.visible = true
		player.set_controls_enabled(true)
		_set_hud_dynamic_visible(true)
		_set_player_collision_enabled(true)
		_reveal_current_room_enemies()


func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event != null and key_event.echo:
		return
	if not event.is_pressed():
		return

	if _handle_debug_room_warp_input(event):
		get_viewport().set_input_as_handled()
		return

	if game_over_active:
		return
	if demo_ending_active:
		return
	if item_pickup_sequence_active:
		return

	if event.is_action_pressed("debug_invincibility"):
		_toggle_debug_invincibility()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("start_menu"):
		_toggle_start_menu()
		get_viewport().set_input_as_handled()
		return

	if not start_menu_active or start_menu_animating:
		return

	if event.is_action_pressed("menu_previous"):
		_move_start_menu_selection(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu_next"):
		_move_start_menu_selection(1)
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if game_over_active:
		return
	if demo_ending_active:
		return
	if item_pickup_sequence_active:
		return
	if transitioning:
		return
	if start_menu_active:
		return

	if _player_is_attack_locked() or _player_attack_button_pressed():
		return

	if _should_enter_sidescroller_stairs():
		_begin_stair_transition_to_sidescroller()
	elif _should_leave_sidescroller_stairs():
		_begin_stair_transition_to_room17()
	elif _player_is_at_left_door() and _left_pressed() and _can_transition_direction(-1):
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
	if game_over_active:
		return
	if not _can_transition_to(direction):
		return

	transitioning = true
	_set_pre_boss_roar_active(false)
	_hide_all_room_enemies()
	_hide_all_transient_room_drops()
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
	_sync_hud_minimap_current_room()
	_sync_player_side_scroller_mode()

	player.set_scripted_walk_direction(Vector2.ZERO)
	player.set_controls_enabled(true)
	_set_player_collision_enabled(true)
	transitioning = false
	_sync_pre_boss_roar()
	_reveal_current_room_enemies()
	room_transition_finished.emit(direction, _get_current_room_node())


func _begin_stair_transition_to_sidescroller() -> void:
	if game_over_active or transitioning:
		return
	if not _has_room_at(stair_sidescroller_coords):
		return

	transitioning = true
	_set_pre_boss_roar_active(false)
	_play_audio_manager_sound("play_go_down_steps")
	_run_stair_transition_to_sidescroller()


func _run_stair_transition_to_sidescroller() -> void:
	_hide_all_room_enemies()
	_hide_all_transient_room_drops()
	_set_player_collision_enabled(false)
	player.set_controls_enabled(false)
	player.visible = false
	player.set_scripted_walk_direction(Vector2.ZERO)

	await _fade_gameplay_to_black()
	_move_to_room_coords(stair_sidescroller_coords)
	player.position = stair_sidescroller_ladder_start
	player.visible = true
	await _fade_gameplay_from_black()

	player.set_scripted_walk_direction(Vector2.ZERO)
	player.set_controls_enabled(true)
	_set_player_collision_enabled(true)
	transitioning = false
	_sync_pre_boss_roar()
	_reveal_current_room_enemies()
	room_transition_finished.emit(Vector2i.LEFT, _get_current_room_node())


func _begin_stair_transition_to_room17() -> void:
	if game_over_active or transitioning:
		return
	if not _has_room_at(stair_room17_coords):
		return

	transitioning = true
	_set_pre_boss_roar_active(false)
	_run_stair_transition_to_room17()


func _run_stair_transition_to_room17() -> void:
	_hide_all_room_enemies()
	_hide_all_transient_room_drops()
	_set_player_collision_enabled(false)
	player.set_controls_enabled(false)

	player.visible = false
	player.set_scripted_walk_direction(Vector2.ZERO)
	await _fade_gameplay_to_black()
	_move_to_room_coords(stair_room17_coords)
	player.position = stair_room17_spawn_position
	player.set("velocity", Vector2.ZERO)
	await _fade_gameplay_from_black()

	player.visible = true
	_clear_directional_input()
	await get_tree().process_frame
	player.set_controls_enabled(true)
	_set_player_collision_enabled(true)
	transitioning = false
	_sync_pre_boss_roar()
	_reveal_current_room_enemies()
	room_transition_finished.emit(Vector2i.RIGHT, _get_current_room_node())


func begin_wallmaster_reset() -> void:
	if game_over_active or transitioning:
		return

	transitioning = true
	_set_pre_boss_roar_active(false)
	_run_wallmaster_reset()


func _run_wallmaster_reset() -> void:
	_hide_all_room_enemies()
	_hide_all_transient_room_drops()
	_clear_gameplay_nodes_for_game_over()
	_set_player_collision_enabled(false)
	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(false)
	if player.has_method("set_scripted_walk_direction"):
		player.set_scripted_walk_direction(Vector2.ZERO)

	player.visible = false
	await _fade_gameplay_to_black()

	_move_to_room_coords(START_ROOM)
	player.position = DUNGEON_ENTRY_END
	if player.has_method("end_wallmaster_capture"):
		player.end_wallmaster_capture()
	player.visible = true
	if player.has_method("set_scripted_walk_direction"):
		player.set_scripted_walk_direction(Vector2.ZERO)

	await _fade_gameplay_from_black()

	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(true)
	_set_player_collision_enabled(true)
	transitioning = false
	_sync_pre_boss_roar()
	_reveal_current_room_enemies()
	room_transition_finished.emit(Vector2i.ZERO, _get_current_room_node())


func _move_to_room_coords(room_coords: Vector2i) -> void:
	current_room_x = room_coords.x
	current_room_y = room_coords.y
	world.position = Vector2(
		-current_room_x * ROOM_WIDTH,
		-current_room_y * ROOM_HEIGHT
	)
	_sync_hud_minimap_current_room()
	_sync_player_side_scroller_mode()
	_sync_pre_boss_roar()


func _sync_player_side_scroller_mode() -> void:
	if not player.has_method("set_side_scroller_lane"):
		return

	if Vector2i(current_room_x, current_room_y) == stair_sidescroller_coords:
		player.call(
			"set_side_scroller_lane",
			true,
			stair_sidescroller_ladder_end.y,
			_get_sidescroller_ladder_screen_rect()
		)
	else:
		player.call("set_side_scroller_lane", false)


func _sync_pre_boss_roar() -> void:
	_set_pre_boss_roar_active(Vector2i(current_room_x, current_room_y) == pre_boss_room_coords)


func debug_warp_to_room(room_coords: Vector2i, player_position: Vector2) -> void:
	if transitioning:
		return

	_hide_all_room_enemies()
	_hide_all_transient_room_drops()
	_move_to_room_coords(room_coords)
	player.position = player_position
	player.visible = true
	player.set_scripted_walk_direction(Vector2.ZERO)
	player.set_controls_enabled(true)
	_set_player_collision_enabled(true)
	_set_hud_visible(true)
	_set_hud_dynamic_visible(true)
	_set_hud_layer_visible(true)
	transitioning = false
	_sync_pre_boss_roar()
	_reveal_current_room_enemies()


func _handle_debug_room_warp_input(event: InputEvent) -> bool:
	if not OS.is_debug_build():
		return false

	var key_event := event as InputEventKey
	if key_event == null:
		return false

	if (
		transitioning
		or start_menu_active
		or start_menu_animating
		or game_over_active
		or demo_ending_active
		or item_pickup_sequence_active
	):
		return false

	match key_event.keycode:
		KEY_F6:
			debug_warp_to_room(stair_room17_coords, DEBUG_ROOM17_STAIR_POSITION)
			print("Debug warped to Room 17 stair.")
			return true
		KEY_F7:
			debug_warp_to_room(stair_sidescroller_coords, stair_sidescroller_ladder_start)
			print("Debug warped to Room 18 ladder top.")
			return true
		KEY_F8:
			debug_warp_to_room(stair_sidescroller_coords, stair_sidescroller_ladder_end)
			print("Debug warped to Room 18 ladder bottom.")
			return true
		KEY_F9:
			debug_warp_to_room(stair_room17_coords, stair_room17_spawn_position)
			print("Debug warped to Room 17 return spawn.")
			return true

	return false


func _get_debug_start_config_from_args() -> Dictionary:
	var user_args := OS.get_cmdline_user_args()
	for index in range(user_args.size()):
		var argument := str(user_args[index])
		var preset_name := ""

		if argument == DEBUG_START_ARG and index + 1 < user_args.size():
			preset_name = str(user_args[index + 1])
		elif argument.begins_with(DEBUG_START_ARG + "="):
			preset_name = argument.trim_prefix(DEBUG_START_ARG + "=")
		else:
			continue

		return _make_debug_start_config(preset_name)

	return {}


func _make_debug_start_config(preset_name: String) -> Dictionary:
	match preset_name:
		DEBUG_START_ROOM17_STAIR:
			return {
				"room_coords": stair_room17_coords,
				"player_position": DEBUG_ROOM17_STAIR_POSITION,
				"label": "Room 17 stair",
			}
		DEBUG_START_ROOM17_RETURN:
			return {
				"room_coords": stair_room17_coords,
				"player_position": stair_room17_spawn_position,
				"label": "Room 17 return spawn",
			}
		DEBUG_START_ROOM18_TOP:
			return {
				"room_coords": stair_sidescroller_coords,
				"player_position": stair_sidescroller_ladder_start,
				"label": "Room 18 ladder top",
			}
		DEBUG_START_ROOM18_BOTTOM:
			return {
				"room_coords": stair_sidescroller_coords,
				"player_position": stair_sidescroller_ladder_end,
				"label": "Room 18 ladder bottom",
			}

	push_warning(
		"Unknown debug start preset '"
		+ preset_name
		+ "'. Supported values: "
		+ ", ".join(
			PackedStringArray([
				DEBUG_START_ROOM17_STAIR,
				DEBUG_START_ROOM17_RETURN,
				DEBUG_START_ROOM18_TOP,
				DEBUG_START_ROOM18_BOTTOM,
			])
		)
	)
	return {}


func _apply_debug_start_config(debug_start_config: Dictionary) -> void:
	play_start_intro = false
	transitioning = false
	debug_warp_to_room(
		debug_start_config.get("room_coords", START_ROOM),
		debug_start_config.get("player_position", DUNGEON_ENTRY_END)
	)
	print("Debug start preset: " + str(debug_start_config.get("label", "custom")) + ".")


func _set_pre_boss_roar_active(is_active: bool) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("set_pre_boss_roar_active"):
		audio_manager.call("set_pre_boss_roar_active", is_active)


func _get_sidescroller_ladder_screen_rect() -> Rect2:
	var top := HUD_HEIGHT + stair_sidescroller_ladder_rect.position.y
	var bottom := maxf(
		HUD_HEIGHT + stair_sidescroller_ladder_rect.end.y,
		stair_sidescroller_ladder_end.y + 1.0
	)
	return Rect2(
		Vector2(stair_sidescroller_ladder_rect.position.x, top),
		Vector2(stair_sidescroller_ladder_rect.size.x, bottom - top)
	)


func _tween_node_property(node: Node, property: NodePath, value: Variant, duration: float) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_LINEAR)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, property, value, duration)
	await tween.finished


func _create_stair_fade_overlay() -> void:
	stair_fade_overlay = ColorRect.new()
	stair_fade_overlay.name = "StairGameplayFade"
	stair_fade_overlay.position = Vector2(0.0, HUD_HEIGHT)
	stair_fade_overlay.size = Vector2(ROOM_WIDTH, ROOM_HEIGHT)
	stair_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	stair_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stair_fade_overlay.z_index = STAIR_FADE_Z_INDEX
	stair_fade_overlay.visible = false
	add_child(stair_fade_overlay)


func _create_triforce_demo_nodes() -> void:
	triforce_white_flash_overlay = ColorRect.new()
	triforce_white_flash_overlay.name = "TriforceWhiteFlash"
	triforce_white_flash_overlay.position = Vector2(0.0, HUD_HEIGHT)
	triforce_white_flash_overlay.size = Vector2(ROOM_WIDTH, ROOM_HEIGHT)
	triforce_white_flash_overlay.color = Color.WHITE
	triforce_white_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	triforce_white_flash_overlay.z_index = TRIFORCE_BACKGROUND_EFFECT_Z_INDEX
	triforce_white_flash_overlay.visible = false
	add_child(triforce_white_flash_overlay)

	triforce_final_black_layer = CanvasLayer.new()
	triforce_final_black_layer.name = "TriforceFinalBlackLayer"
	triforce_final_black_layer.layer = TRIFORCE_FINAL_BLACK_LAYER
	triforce_final_black_layer.visible = false
	add_child(triforce_final_black_layer)

	triforce_final_black_overlay = ColorRect.new()
	triforce_final_black_overlay.name = "FinalBlack"
	triforce_final_black_overlay.position = Vector2.ZERO
	triforce_final_black_overlay.size = Vector2(ROOM_WIDTH, HUD_HEIGHT + ROOM_HEIGHT)
	triforce_final_black_overlay.color = Color.BLACK
	triforce_final_black_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	triforce_final_black_layer.add_child(triforce_final_black_overlay)


func _fade_gameplay_to_black() -> void:
	await _tween_stair_fade_alpha(1.0)


func _fade_gameplay_from_black() -> void:
	await _tween_stair_fade_alpha(0.0)


func _tween_stair_fade_alpha(target_alpha: float) -> void:
	if stair_fade_overlay == null:
		return

	stair_fade_overlay.visible = true
	var target_color := stair_fade_overlay.color
	target_color.a = clampf(target_alpha, 0.0, 1.0)
	await _tween_node_property(stair_fade_overlay, "color", target_color, stair_fade_duration)
	stair_fade_overlay.visible = target_color.a > 0.0


func _clear_directional_input() -> void:
	for action_name in [
		"move_left",
		"move_right",
		"move_up",
		"move_down",
	]:
		Input.action_release(action_name)


func _set_player_collision_enabled(is_enabled: bool) -> void:
	if player_collision != null:
		player_collision.disabled = not is_enabled


func _set_hud_visible(is_visible: bool) -> void:
	if hud != null:
		hud.visible = is_visible


func _set_hud_dynamic_visible(is_visible: bool) -> void:
	if hud_layer != null and hud_layer.has_method("set_dynamic_visible"):
		hud_layer.set_dynamic_visible(is_visible)


func _set_hud_layer_visible(is_visible: bool) -> void:
	if hud_layer != null:
		hud_layer.visible = is_visible


func _set_hud_gameplay_item_slots_hidden_for_ending(should_hide: bool) -> void:
	if hud_layer != null and hud_layer.has_method("set_gameplay_item_slots_hidden_for_ending"):
		hud_layer.call("set_gameplay_item_slots_hidden_for_ending", should_hide)


func _toggle_start_menu() -> void:
	if game_over_active:
		return
	if demo_ending_active:
		return
	if start_menu_animating:
		return
	if transitioning and not start_menu_active:
		return

	start_menu_animating = true
	if start_menu_active:
		await _close_start_menu()
	else:
		await _open_start_menu()
	start_menu_animating = false


func _open_start_menu() -> void:
	start_menu_active = true
	_set_gameplay_menu_paused(true)
	if hud_layer != null and hud_layer.has_method("open_start_menu"):
		await hud_layer.open_start_menu()


func _close_start_menu() -> void:
	if hud_layer != null and hud_layer.has_method("close_start_menu"):
		await hud_layer.close_start_menu()
	_set_gameplay_menu_paused(false)
	start_menu_active = false


func _move_start_menu_selection(direction: int) -> void:
	if hud_layer != null and hud_layer.has_method("move_start_menu_selection"):
		hud_layer.move_start_menu_selection(direction)


func _connect_item_pickups() -> void:
	for pickup in get_tree().get_nodes_in_group(ITEM_PICKUP_GROUP):
		if not pickup is Node:
			continue
		if not pickup.has_signal("picked_up"):
			continue

		var callback := Callable(self, "_on_item_pickup_picked_up")
		if not pickup.is_connected("picked_up", callback):
			pickup.connect("picked_up", callback)


func _on_item_pickup_picked_up(pickup: Node) -> void:
	if item_pickup_sequence_active or game_over_active:
		return

	if _pickup_uses_triforce_demo_end(pickup):
		_run_triforce_demo_end_sequence(pickup)
		return

	_run_item_pickup_sequence(pickup)


func _pickup_uses_triforce_demo_end(pickup: Node) -> bool:
	if pickup == null or not pickup.has_method("get_pickup_sequence_type"):
		return false

	return str(pickup.call("get_pickup_sequence_type")) == TRIFORCE_PICKUP_SEQUENCE_TYPE


func _run_triforce_demo_end_sequence(pickup: Node) -> void:
	_set_pre_boss_roar_active(false)
	_play_audio_manager_sound("play_special_pickup")
	_play_triforce_fanfare()
	demo_ending_active = true
	item_pickup_sequence_active = true
	transitioning = true
	triforce_demo_ending_complete = false
	triforce_flashes_completed = 0
	triforce_hold_frame_index = 0
	triforce_hold_frame_timer = 0.0
	_set_hud_gameplay_item_slots_hidden_for_ending(true)
	_set_triforce_white_flash_visible(false)
	_set_triforce_final_black_visible(false)

	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(false)
	if player.has_method("set_menu_paused"):
		player.set_menu_paused(true)
	if player.has_method("set_scripted_walk_direction"):
		player.set_scripted_walk_direction(Vector2.ZERO)

	if player.has_method("begin_custom_hold_pose"):
		player.call(
			"begin_custom_hold_pose",
			_get_pickup_hold_pose_texture(pickup),
			_get_pickup_hold_texture(pickup),
			_get_pickup_hold_frame_rect(pickup, triforce_hold_frame_index),
			_get_pickup_hold_sprite_position(pickup),
			_get_pickup_hold_pose_sprite_position(pickup)
		)

	await get_tree().process_frame

	_hide_all_room_enemies()
	_hide_all_transient_room_drops()
	_clear_gameplay_nodes_for_game_over()
	_set_process_groups_menu_paused(true)
	_set_player_collision_enabled(false)

	if player is CanvasItem:
		(player as CanvasItem).z_index = TRIFORCE_PLAYER_Z_INDEX
	if intro_wipe != null:
		intro_wipe.z_index = TRIFORCE_WIPE_Z_INDEX

	await _hold_triforce_pose_for_duration(pickup, triforce_pickup_hold_duration)
	await _hold_triforce_pose_for_duration(pickup, triforce_pre_flash_hold_duration)
	await _play_triforce_white_flashes(pickup)
	await _play_triforce_closing_wipe(pickup)

	_set_triforce_final_black_visible(true)
	player.visible = false
	if player.has_method("end_item_get_pose"):
		player.call("end_item_get_pose")
	_set_hud_layer_visible(false)
	_set_hud_visible(false)
	_set_intro_wipe_visible(false)
	_set_triforce_white_flash_visible(false)
	triforce_demo_ending_complete = true


func _play_triforce_fanfare() -> void:
	_play_audio_manager_sound("play_triforce_fanfare")


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)


func _hold_triforce_pose_for_duration(pickup: Node, duration: float) -> void:
	var elapsed := 0.0
	while elapsed < duration:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		elapsed += delta
		_advance_triforce_hold_frame(pickup, delta)


func _play_triforce_white_flashes(pickup: Node) -> void:
	for _flash_index in range(maxi(triforce_flash_count, 0)):
		_set_triforce_white_flash_visible(true)
		await _hold_triforce_pose_for_duration(pickup, triforce_flash_visible_duration)
		_set_triforce_white_flash_visible(false)
		triforce_flashes_completed += 1
		await _hold_triforce_pose_for_duration(pickup, triforce_flash_gap_duration)


func _play_triforce_closing_wipe(pickup: Node) -> void:
	_set_intro_cover_hud(false)
	_set_intro_reveal_width(ROOM_WIDTH)
	_set_intro_wipe_visible(true)

	var elapsed := 0.0
	var duration := maxf(triforce_wipe_duration, 0.0)
	while elapsed < duration:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		elapsed += delta
		var progress := clampf(elapsed / duration, 0.0, 1.0)
		_set_intro_reveal_width(lerpf(ROOM_WIDTH, 0.0, progress))
		_advance_triforce_hold_frame(pickup, delta)

	_set_intro_reveal_width(0.0)


func _advance_triforce_hold_frame(pickup: Node, delta: float) -> void:
	var frame_count := _get_pickup_hold_frame_count(pickup)
	if frame_count <= 1:
		return

	triforce_hold_frame_timer += delta
	var frame_interval := _get_pickup_hold_frame_interval(pickup)
	while triforce_hold_frame_timer >= frame_interval:
		triforce_hold_frame_timer -= frame_interval
		triforce_hold_frame_index = posmod(triforce_hold_frame_index + 1, frame_count)
		if player.has_method("set_item_get_held_region"):
			player.call("set_item_get_held_region", _get_pickup_hold_frame_rect(pickup, triforce_hold_frame_index))


func _set_triforce_white_flash_visible(is_visible: bool) -> void:
	if triforce_white_flash_overlay != null:
		triforce_white_flash_overlay.visible = is_visible


func _set_triforce_final_black_visible(is_visible: bool) -> void:
	if triforce_final_black_layer != null:
		triforce_final_black_layer.visible = is_visible


func _run_item_pickup_sequence(pickup: Node) -> void:
	item_pickup_sequence_active = true
	_set_gameplay_menu_paused(true)

	if player.has_method("begin_item_get_pose"):
		player.call("begin_item_get_pose", _get_pickup_hold_texture(pickup), _get_pickup_hold_region_rect(pickup))

	await get_tree().create_timer(item_pickup_hold_duration).timeout

	if player.has_method("end_item_get_pose"):
		player.call("end_item_get_pose")

	_set_gameplay_menu_paused(false)
	item_pickup_sequence_active = false


func _get_pickup_hold_pose_texture(pickup: Node) -> Texture2D:
	if pickup != null and pickup.has_method("get_hold_pose_texture"):
		var texture = pickup.call("get_hold_pose_texture")
		if texture is Texture2D:
			return texture

	return null


func _get_pickup_hold_texture(pickup: Node) -> Texture2D:
	if pickup != null and pickup.has_method("get_hold_texture"):
		var texture = pickup.call("get_hold_texture")
		if texture is Texture2D:
			return texture

	return null


func _get_pickup_hold_frame_count(pickup: Node) -> int:
	if pickup != null and pickup.has_method("get_hold_frame_count"):
		return int(pickup.call("get_hold_frame_count"))

	return 1


func _get_pickup_hold_frame_rect(pickup: Node, frame_index: int) -> Rect2:
	if pickup != null and pickup.has_method("get_hold_frame_rect"):
		var region_rect = pickup.call("get_hold_frame_rect", frame_index)
		if region_rect is Rect2:
			return region_rect

	return _get_pickup_hold_region_rect(pickup)


func _get_pickup_hold_frame_interval(pickup: Node) -> float:
	if pickup != null and pickup.has_method("get_hold_frame_interval"):
		return maxf(float(pickup.call("get_hold_frame_interval")), 0.001)

	return 0.12


func _get_pickup_hold_sprite_position(pickup: Node) -> Vector2:
	if pickup != null and pickup.has_method("get_hold_sprite_position"):
		var sprite_position = pickup.call("get_hold_sprite_position")
		if sprite_position is Vector2:
			return sprite_position

	return Vector2(0.0, -26.0)


func _get_pickup_hold_pose_sprite_position(pickup: Node) -> Vector2:
	if pickup != null and pickup.has_method("get_hold_pose_sprite_position"):
		var sprite_position = pickup.call("get_hold_pose_sprite_position")
		if sprite_position is Vector2:
			return sprite_position

	return Vector2(0.0, -8.0)


func _get_pickup_hold_region_rect(pickup: Node) -> Rect2:
	if pickup != null and pickup.has_method("get_hold_region_rect"):
		var region_rect = pickup.call("get_hold_region_rect")
		if region_rect is Rect2:
			return region_rect

	return Rect2()


func _set_gameplay_menu_paused(is_paused: bool) -> void:
	if player.has_method("set_menu_paused"):
		player.set_menu_paused(is_paused)
	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(not is_paused)

	_set_process_groups_menu_paused(is_paused)


func _set_process_groups_menu_paused(is_paused: bool) -> void:
	if is_paused:
		menu_paused_process_nodes.clear()
		for group_name in [
			ROOM_ENEMY_GROUP,
			"enemy_projectile",
			"player_sword_beam",
			"player_arrow",
			"placed_bomb",
		]:
			for node in get_tree().get_nodes_in_group(group_name):
				if not node is Node:
					continue

				menu_paused_process_nodes[node] = [
					node.is_processing(),
					node.is_physics_processing(),
				]
				node.set_process(false)
				node.set_physics_process(false)
		return

	for node in menu_paused_process_nodes.keys():
		if not is_instance_valid(node):
			continue

		var process_state: Array = menu_paused_process_nodes[node]
		node.set_process(bool(process_state[0]))
		node.set_physics_process(bool(process_state[1]))

	menu_paused_process_nodes.clear()


func _create_game_over_nodes() -> void:
	game_over_font_texture = _load_game_over_font_texture()

	game_over_red_overlay = ColorRect.new()
	game_over_red_overlay.name = "GameOverRedPalette"
	game_over_red_overlay.position = Vector2(0.0, HUD_HEIGHT)
	game_over_red_overlay.size = Vector2(ROOM_WIDTH, ROOM_HEIGHT)
	game_over_red_overlay.color = Color(1.0, 0.0, 0.0, 0.0)
	game_over_red_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_over_red_overlay.z_index = GAME_OVER_MAP_EFFECT_Z_INDEX
	game_over_red_overlay.visible = false
	add_child(game_over_red_overlay)

	game_over_black_overlay = ColorRect.new()
	game_over_black_overlay.name = "GameOverBlackFade"
	game_over_black_overlay.position = Vector2(0.0, HUD_HEIGHT)
	game_over_black_overlay.size = Vector2(ROOM_WIDTH, ROOM_HEIGHT)
	game_over_black_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	game_over_black_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_over_black_overlay.z_index = GAME_OVER_MAP_EFFECT_Z_INDEX
	game_over_black_overlay.visible = false
	add_child(game_over_black_overlay)

	game_over_text_root = Node2D.new()
	game_over_text_root.name = "GameOverText"
	game_over_text_root.z_index = GAME_OVER_TEXT_Z_INDEX
	game_over_text_root.visible = false
	add_child(game_over_text_root)
	_create_game_over_text_sprites()


func _create_game_over_text_sprites() -> void:
	if game_over_font_texture == null:
		push_warning("Game-over font placeholder is missing at " + GAME_OVER_FONT_PATH + ".")
		return

	var text_width := float(GAME_OVER_TEXT.length()) * GAME_OVER_GLYPH_STEP
	var glyph_position := Vector2(
		(ROOM_WIDTH - text_width) * 0.5,
		HUD_HEIGHT + (ROOM_HEIGHT - GAME_OVER_GLYPH_SIZE.y) * 0.5
	)
	var glyph_index := 0

	for character_index in range(GAME_OVER_TEXT.length()):
		var character := GAME_OVER_TEXT.substr(character_index, 1)
		if character == " ":
			glyph_position.x += GAME_OVER_GLYPH_STEP
			continue
		if not GAME_OVER_GLYPH_COORDS.has(character):
			glyph_position.x += GAME_OVER_GLYPH_STEP
			continue

		var glyph_coord: Vector2i = GAME_OVER_GLYPH_COORDS[character]
		var sprite := Sprite2D.new()
		sprite.name = "Glyph" + str(glyph_index)
		sprite.texture = game_over_font_texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = Rect2(
			Vector2(
				float(glyph_coord.x) * GAME_OVER_GLYPH_SIZE.x,
				float(glyph_coord.y) * GAME_OVER_GLYPH_SIZE.y
			),
			GAME_OVER_GLYPH_SIZE
		)
		sprite.position = glyph_position
		game_over_text_root.add_child(sprite)

		glyph_index += 1
		glyph_position.x += GAME_OVER_GLYPH_STEP


func _load_game_over_font_texture() -> Texture2D:
	var imported_texture := load(GAME_OVER_FONT_PATH) as Texture2D
	if imported_texture != null:
		return imported_texture

	var image := Image.new()
	if image.load(GAME_OVER_FONT_PATH) != OK:
		return null

	return ImageTexture.create_from_image(image)


func _connect_player_death_signal() -> void:
	if player != null and player.has_signal("died"):
		player.died.connect(_on_player_died)


func _prepare_dungeon_entry_inventory() -> void:
	var inventory := get_node_or_null("/root/InventoryState")
	if inventory == null:
		return

	var rupees := 0
	var keys := 0
	if inventory.has_method("get_rupees"):
		rupees = int(inventory.call("get_rupees"))
	if inventory.has_method("get_keys"):
		keys = int(inventory.call("get_keys"))
	if inventory.has_method("set_counts"):
		inventory.call("set_counts", maxi(rupees, starting_rupees), starting_bombs, keys)
	if inventory.has_method("set_has_bow"):
		inventory.call("set_has_bow", starting_has_bow)
	if starting_bombs > 0 and inventory.has_method("set_selected_secondary_item"):
		inventory.call("set_selected_secondary_item", SECONDARY_ITEM_BOMB)
	elif starting_has_bow and inventory.has_method("set_selected_secondary_item"):
		inventory.call("set_selected_secondary_item", SECONDARY_ITEM_BOW)


func _on_player_died() -> void:
	if game_over_active:
		return

	game_over_active = true
	transitioning = true
	_set_pre_boss_roar_active(false)
	_run_game_over_sequence()


func _toggle_debug_invincibility() -> void:
	if player == null or not player.has_method("toggle_debug_invincibility"):
		return

	var is_enabled := bool(player.call("toggle_debug_invincibility"))
	print("Debug invincibility " + ("enabled" if is_enabled else "disabled") + ".")


func _run_game_over_sequence() -> void:
	_hide_all_room_enemies()
	_clear_gameplay_nodes_for_game_over()
	_set_player_collision_enabled(false)
	_raise_player_for_game_over()
	_reset_game_over_visuals()

	if player.has_method("set_controls_enabled"):
		player.set_controls_enabled(false)
	if player.has_method("set_scripted_walk_direction"):
		player.set_scripted_walk_direction(Vector2.ZERO)
	if player.has_method("begin_death_flash"):
		player.begin_death_flash(death_flash_duration)

	await get_tree().create_timer(death_flash_duration).timeout

	if player.has_method("begin_death_spin"):
		player.begin_death_spin()
	_play_audio_manager_sound("play_game_over_spin")
	_set_game_over_overlay_alpha(game_over_red_overlay, death_red_overlay_alpha)
	await _spin_player_for_game_over()

	if player.has_method("set_death_monochrome_enabled"):
		player.set_death_monochrome_enabled(true)
	await _tween_game_over_overlay_alpha(game_over_black_overlay, 1.0, death_map_fade_duration)
	await _play_death_poof()

	await get_tree().create_timer(death_black_hold_duration).timeout
	game_over_text_root.visible = true
	transitioning = false


func _raise_player_for_game_over() -> void:
	if player is CanvasItem:
		(player as CanvasItem).z_index = GAME_OVER_PLAYER_Z_INDEX


func _reset_game_over_visuals() -> void:
	_set_game_over_overlay_alpha(game_over_red_overlay, 0.0)
	_set_game_over_overlay_alpha(game_over_black_overlay, 0.0)
	game_over_text_root.visible = false


func _spin_player_for_game_over() -> void:
	var spin_step_count := 16
	var spin_step_duration := death_spin_duration / float(spin_step_count)
	for step_index in range(spin_step_count):
		if player.has_method("set_death_spin_step"):
			player.set_death_spin_step(step_index)
		await get_tree().create_timer(spin_step_duration).timeout

	if player.has_method("set_death_spin_step"):
		player.set_death_spin_step(spin_step_count)


func _play_death_poof() -> void:
	for frame_index in [2, 1]:
		if player.has_method("set_death_poof_frame"):
			player.set_death_poof_frame(frame_index)
		await get_tree().create_timer(death_poof_frame_duration).timeout

	if player.has_method("hide_after_death_poof"):
		player.hide_after_death_poof()


func _clear_gameplay_nodes_for_game_over() -> void:
	for group_name in [
		"enemy_projectile",
		"player_sword_beam",
		"player_arrow",
		"placed_bomb",
		ENEMY_LOOT_DROP_GROUP,
	]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is Node:
				(node as Node).queue_free()

	menu_paused_process_nodes.clear()


func _set_game_over_overlay_alpha(overlay: ColorRect, alpha: float) -> void:
	if overlay == null:
		return

	var next_color := overlay.color
	next_color.a = clampf(alpha, 0.0, 1.0)
	overlay.color = next_color
	overlay.visible = next_color.a > 0.0


func _tween_game_over_overlay_alpha(overlay: ColorRect, target_alpha: float, duration: float) -> void:
	if overlay == null:
		return

	overlay.visible = true
	var target_color := overlay.color
	target_color.a = clampf(target_alpha, 0.0, 1.0)
	await _tween_node_property(overlay, "color", target_color, duration)
	overlay.visible = target_color.a > 0.0


func _configure_hud_minimap() -> void:
	if hud_layer == null or not hud_layer.has_method("set_minimap_rooms"):
		return

	var room_half_coords: Array[Vector2i] = []
	var triforce_half_coord := Vector2i(-1, -1)

	for room_coords_variant in available_room_coords.keys():
		var room_coords: Vector2i = room_coords_variant
		var room_node := available_room_coords[room_coords] as Node
		if room_node == null or _room_is_sidescroller(room_node):
			continue

		var room_half_coord := _get_minimap_half_coord(room_coords)
		if not _is_minimap_half_coord_in_bounds(room_half_coord):
			continue

		room_half_coords.append(room_half_coord)
		if _room_name_contains(room_node, TRIFORCE_ROOM_NAME):
			triforce_half_coord = room_half_coord

	hud_layer.call("set_minimap_rooms", room_half_coords, triforce_half_coord)


func _sync_hud_minimap_current_room() -> void:
	if hud_layer == null or not hud_layer.has_method("set_current_minimap_room"):
		return

	var current_room_coords := Vector2i(current_room_x, current_room_y)
	var room_half_coord := _get_minimap_half_coord(current_room_coords)
	var current_room := _get_current_room_node()
	var should_show_marker := (
		current_room != null
		and not _room_is_sidescroller(current_room)
		and _is_minimap_half_coord_in_bounds(room_half_coord)
	)
	hud_layer.call("set_current_minimap_room", room_half_coord, should_show_marker)


func _get_minimap_half_coord(room_coords: Vector2i) -> Vector2i:
	return Vector2i(room_coords.x + MINIMAP_COLUMN_OFFSET, room_coords.y + MINIMAP_HALF_ROW_OFFSET)


func _is_minimap_half_coord_in_bounds(room_half_coord: Vector2i) -> bool:
	return (
		room_half_coord.x >= 0
		and room_half_coord.x < MINIMAP_COLUMNS
		and room_half_coord.y >= 0
		and room_half_coord.y < MINIMAP_HALF_ROWS
	)


func _room_is_sidescroller(room_node: Node) -> bool:
	return _room_name_contains(room_node, SIDESCROLLER_ROOM_NAME)


func _room_name_contains(room_node: Node, needle: String) -> bool:
	var searchable_name := room_node.name.to_lower()
	if room_node.scene_file_path != "":
		searchable_name += " " + room_node.scene_file_path.to_lower()

	return searchable_name.contains(needle)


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


func _hide_all_transient_room_drops() -> void:
	for drop in get_tree().get_nodes_in_group(ENEMY_LOOT_DROP_GROUP):
		if drop.has_method("set_room_active"):
			drop.call("set_room_active", false)
		elif drop is CanvasItem:
			(drop as CanvasItem).visible = false


func _clear_transient_room_drops() -> void:
	for drop in get_tree().get_nodes_in_group(ENEMY_LOOT_DROP_GROUP):
		if drop is Node:
			(drop as Node).queue_free()


func _reveal_current_room_enemies() -> void:
	if game_over_active:
		return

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

	_reveal_current_room_drops()


func _reveal_current_room_drops() -> void:
	var current_room := _get_current_room_node()
	if current_room == null:
		return

	for drop in get_tree().get_nodes_in_group(ENEMY_LOOT_DROP_GROUP):
		if not _node_is_descendant_of(drop, current_room):
			continue

		if drop.has_method("set_room_active"):
			drop.call("set_room_active", true)
		elif drop is CanvasItem:
			(drop as CanvasItem).visible = true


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
	if player.has_method("is_attack_button_pressed") and player.is_attack_button_pressed():
		return true
	return player.has_method("is_secondary_item_button_pressed") and player.is_secondary_item_button_pressed()


func _should_enter_sidescroller_stairs() -> bool:
	if Vector2i(current_room_x, current_room_y) != stair_room17_coords:
		return false

	return _rect_has_point_inclusive(stair_room17_rect, _get_player_room_local_position())


func _should_leave_sidescroller_stairs() -> bool:
	if Vector2i(current_room_x, current_room_y) != stair_sidescroller_coords:
		return false
	if not _up_pressed():
		return false

	return _rect_has_point_inclusive(stair_sidescroller_ladder_rect, _get_player_room_local_position())


func _get_player_room_local_position() -> Vector2:
	return Vector2(player.position.x, player.position.y - HUD_HEIGHT)


func _rect_has_point_inclusive(rect: Rect2, point: Vector2) -> bool:
	return (
		point.x >= rect.position.x
		and point.x <= rect.end.x
		and point.y >= rect.position.y
		and point.y <= rect.end.y
	)


func _get_entry_position(direction: Vector2i) -> Vector2:
	if direction.x != 0:
		transition_entry_y = clampf(player.position.y, DOOR_MIN_Y, DOOR_MAX_Y)
		var entry_x := ROOM_WIDTH - SIDE_ENTRY_OFFSET if direction.x < 0 else SIDE_ENTRY_OFFSET
		return Vector2(entry_x, transition_entry_y)

	var entry_x := clampf(player.position.x, VERTICAL_DOOR_MIN_X, VERTICAL_DOOR_MAX_X)
	var entry_y := HUD_HEIGHT + ROOM_HEIGHT - VERTICAL_ENTRY_OFFSET if direction.y < 0 else HUD_HEIGHT + VERTICAL_ENTRY_OFFSET
	return Vector2(entry_x, entry_y)


func _left_pressed() -> bool:
	return Input.is_action_pressed("move_left")


func _right_pressed() -> bool:
	return Input.is_action_pressed("move_right")


func _up_pressed() -> bool:
	return Input.is_action_pressed("move_up")


func _down_pressed() -> bool:
	return Input.is_action_pressed("move_down")
