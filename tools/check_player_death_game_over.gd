extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
const HEART_EMPTY_RECT := Rect2(1.0, 1.0, 7.0, 8.0)
const FRAME_LIMIT := 240


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("play_start_intro", false)
	root.set("room_slide_duration", 0.01)
	root.set("scroll_pause_duration", 0.0)
	root.set("death_flash_duration", 0.05)
	root.set("death_spin_duration", 0.08)
	root.set("death_map_fade_duration", 0.05)
	root.set("death_poof_frame_duration", 0.01)
	root.set("death_black_hold_duration", 0.02)
	get_root().add_child(root)

	await process_frame
	await process_frame

	root.call("_begin_room_transition", Vector2i.LEFT)
	await _wait_for_transition(root)
	await process_frame

	var visible_enemy := _find_visible_enemy()
	if visible_enemy == null:
		_fail(root, "Could not find a visible enemy before the death sequence.")
		return

	var player := root.get_node("Player") as CharacterBody2D
	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	var red_overlay := root.get_node("GameOverRedPalette") as ColorRect
	var black_overlay := root.get_node("GameOverBlackFade") as ColorRect
	var game_over_text := root.get_node("GameOverText") as Node2D
	var overhead_tiles := _get_enemy_room_overhead_tiles(visible_enemy)
	if overhead_tiles == null:
		_fail(root, "Could not find the current room overhead layer.")
		return

	if not bool(player.call("take_damage", int(player.call("get_health_halves")))):
		_fail(root, "Player did not accept lethal damage.")
		return

	await process_frame

	var passed := bool(root.get("game_over_active"))
	passed = passed and bool(player.call("is_dead_or_dying"))
	passed = passed and not bool(player.get("controls_enabled"))
	passed = passed and not bool(visible_enemy.visible)
	passed = passed and red_overlay.z_index > overhead_tiles.z_index
	passed = passed and black_overlay.z_index > overhead_tiles.z_index
	passed = passed and player.z_index > black_overlay.z_index
	passed = passed and game_over_text.z_index > player.z_index
	if not passed:
		_fail(root, "Lethal damage did not enter the locked game-over sequence.")
		return

	await _wait_for_game_over_text(game_over_text)

	var heart1 := hud_layer.get_node("Heart1") as Sprite2D
	var hud := hud_layer.get_node("Hud") as Sprite2D
	var sword := hud_layer.get_node("AButtonSword") as Sprite2D
	passed = int(player.call("get_health_halves")) == 0
	passed = passed and not player.visible
	passed = passed and not bool(root.get("transitioning"))
	passed = passed and bool(root.get("game_over_active"))
	passed = passed and red_overlay.visible
	passed = passed and black_overlay.visible
	passed = passed and black_overlay.color.a >= 0.99
	passed = passed and game_over_text.visible
	passed = passed and game_over_text.get_child_count() == 8
	passed = passed and hud.visible
	passed = passed and sword.visible
	passed = passed and heart1.visible
	passed = passed and heart1.region_rect == HEART_EMPTY_RECT

	if passed:
		root.free()
		print("Player death game-over check passed.")
		quit(0)
	else:
		_fail(root, "Final game-over hold state did not match the expected HUD/play-area state.")


func _wait_for_transition(root: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _wait_for_game_over_text(game_over_text: Node2D) -> void:
	var frame_limit := FRAME_LIMIT
	while not game_over_text.visible and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _find_visible_enemy() -> Node2D:
	for enemy in get_nodes_in_group(ROOM_ENEMY_GROUP):
		var enemy_2d := enemy as Node2D
		if enemy_2d != null and enemy_2d.visible:
			return enemy_2d

	return null


func _get_enemy_room_overhead_tiles(enemy: Node2D) -> CanvasItem:
	var enemies_root := enemy.get_parent()
	if enemies_root == null:
		return null

	var room_root := enemies_root.get_parent()
	if room_root == null:
		return null

	return room_root.get_node_or_null("OverheadTiles") as CanvasItem


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
