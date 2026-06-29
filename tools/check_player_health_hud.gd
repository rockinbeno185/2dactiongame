extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const ROOM_ENEMY_GROUP := "room_enemy"
const STATIC_HUD_PATH := "res://assets/placeholders/top_hud_placeholder.png"
const HUD_SWORD_PATH := "res://assets/placeholders/hud_sword.png"
const HEARTS_PATH := "res://assets/placeholders/hearts_hp.png"
const NUMBERS_PATH := "res://assets/placeholders/hud_numbers.png"
const HEART_EMPTY_RECT := Rect2(1.0, 1.0, 7.0, 8.0)
const HEART_HALF_RECT := Rect2(10.0, 1.0, 7.0, 8.0)
const HEART_FULL_RECT := Rect2(19.0, 1.0, 7.0, 8.0)
const X_RECT := Rect2(1.0, 1.0, 8.0, 8.0)
const ZERO_RECT := Rect2(10.0, 1.0, 8.0, 8.0)
const ONE_RECT := Rect2(19.0, 1.0, 8.0, 8.0)
const NINE_RECT := Rect2(91.0, 1.0, 8.0, 8.0)
const FRAME_LIMIT := 180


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
	get_root().add_child(root)

	await process_frame
	await process_frame

	var inventory := root.get_node("/root/InventoryState")
	inventory.call("set_counts", 0, 0, 0)

	var player := root.get_node("Player") as CharacterBody2D
	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	player.set("contact_damage_cooldown", 0.05)

	if not _check_initial_hud(root, player, hud_layer):
		return

	inventory.call("set_counts", 1, 10, 9)
	await process_frame
	if not _check_counter(hud_layer, "Rupees", Vector2(96.0, 24.0), ONE_RECT, false, Rect2(), root):
		return
	if not _check_counter(hud_layer, "Bombs", Vector2(96.0, 48.0), ONE_RECT, true, ZERO_RECT, root):
		return
	if not _check_counter(hud_layer, "Keys", Vector2(96.0, 40.0), NINE_RECT, false, Rect2(), root):
		return

	if not bool(player.call("take_damage", 1)):
		_fail(root, "Player did not accept direct half-heart damage.")
		return

	if int(player.call("get_health_halves")) != 5:
		_fail(root, "Direct damage did not reduce health to 5 half-hearts.")
		return

	var heart3 := hud_layer.get_node("Heart3") as Sprite2D
	if heart3.region_rect != HEART_HALF_RECT:
		_fail(root, "Third heart did not switch to half after direct damage.")
		return

	await _wait_for_contact_damage_cooldown(player)
	root.call("_begin_room_transition", Vector2i.LEFT)
	await _wait_for_transition(root)
	await process_frame

	var keese := _find_visible_keese()
	if keese == null:
		_fail(root, "Could not find a visible Keese for contact damage.")
		return

	player.position = keese.global_position
	await physics_frame
	await physics_frame

	if int(player.call("get_health_halves")) != 4:
		_fail(
			root,
			"Keese contact did not deal exactly one half-heart. "
			+ "health="
			+ str(player.call("get_health_halves"))
			+ " player_position="
			+ str(player.position)
			+ " player_hurt_rect="
			+ str(player.call("_get_player_hurt_rect"))
			+ " keese_position="
			+ str(keese.global_position)
			+ " keese_rect="
			+ str(keese.call("get_player_contact_rect"))
			+ " keese_can_damage="
			+ str(keese.call("can_damage_player"))
			+ " cooldown="
			+ str(player.get("contact_damage_cooldown_remaining"))
			+ " controls="
			+ str(player.get("controls_enabled"))
		)
		return

	if heart3.region_rect != HEART_EMPTY_RECT:
		_fail(root, "Third heart did not empty after Keese contact damage.")
		return

	await physics_frame
	if int(player.call("get_health_halves")) != 4:
		_fail(root, "Keese contact damage repeated before the cooldown finished.")
		return

	root.free()
	print("Player health HUD check passed.")
	quit(0)


func _check_initial_hud(root: Node, player: Node, hud_layer: CanvasLayer) -> bool:
	var static_hud := hud_layer.get_node_or_null("Hud") as Sprite2D
	var sword := hud_layer.get_node_or_null("AButtonSword") as Sprite2D
	if static_hud == null:
		_fail(root, "Static HUD strip was not found.")
		return false
	if sword == null:
		_fail(root, "HUD sword sprite was not created.")
		return false

	var passed := int(player.call("get_health_halves")) == 6
	passed = passed and int(player.call("get_max_health_halves")) == 6
	passed = passed and static_hud.texture != null
	passed = passed and static_hud.texture.resource_path == STATIC_HUD_PATH
	passed = passed and sword.texture != null
	passed = passed and sword.texture.resource_path == HUD_SWORD_PATH
	passed = passed and sword.position == Vector2(152.0, 32.0)

	for heart_index in range(3):
		var heart := hud_layer.get_node_or_null("Heart" + str(heart_index + 1)) as Sprite2D
		if heart == null:
			_fail(root, "HUD heart " + str(heart_index + 1) + " was not created.")
			return false

		passed = passed and heart.texture != null
		passed = passed and heart.texture.resource_path == HEARTS_PATH
		passed = passed and heart.position == Vector2(176.0 + float(heart_index * 8), 40.0)
		passed = passed and heart.region_rect == HEART_FULL_RECT

	passed = passed and hud_layer.get_node_or_null("Heart4") == null

	if not passed:
		_fail(root, "Initial HUD sword or heart state is wrong.")
		return false

	return true


func _check_counter(
	hud_layer: CanvasLayer,
	counter_name: String,
	expected_position: Vector2,
	first_digit_rect: Rect2,
	has_second_digit: bool,
	second_digit_rect: Rect2,
	root: Node
) -> bool:
	var x_sprite := hud_layer.get_node(counter_name + "1") as Sprite2D
	var digit_1 := hud_layer.get_node(counter_name + "2") as Sprite2D
	var digit_2 := hud_layer.get_node(counter_name + "3") as Sprite2D

	var passed := x_sprite.texture.resource_path == NUMBERS_PATH
	passed = passed and x_sprite.position == expected_position
	passed = passed and digit_1.position == expected_position + Vector2(8.0, 0.0)
	passed = passed and digit_2.position == expected_position + Vector2(16.0, 0.0)
	passed = passed and x_sprite.region_rect == X_RECT
	passed = passed and digit_1.region_rect == first_digit_rect
	passed = passed and digit_2.visible == has_second_digit
	if has_second_digit:
		passed = passed and digit_2.region_rect == second_digit_rect

	if not passed:
		_fail(root, counter_name + " counter did not render in the expected Xn/Xnn format.")
		return false

	return true



func _wait_for_contact_damage_cooldown(player: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while float(player.get("contact_damage_cooldown_remaining")) > 0.0 and frame_limit > 0:
		await physics_frame
		frame_limit -= 1


func _wait_for_transition(root: Node) -> void:
	var frame_limit := FRAME_LIMIT
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1


func _find_visible_keese() -> Node2D:
	for enemy in get_nodes_in_group(ROOM_ENEMY_GROUP):
		var keese := enemy as Node2D
		if keese != null and keese.visible:
			return keese

	return null


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
