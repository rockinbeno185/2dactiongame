extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const PLAYER_ARROW_GROUP := "player_arrow"
const SECONDARY_ITEM_BOMB := "bomb"
const SECONDARY_ITEM_BOW := "bow"
const STARTING_RUPEES := 20
const STARTING_BOMBS := 5
const PLAYER_ITEM_ORIGIN_OFFSET := Vector2(0.0, -8.0)
const ARROW_LAUNCH_DISTANCE := 16.0
const ARROW_FACING := Vector2.RIGHT
const GAMEPLAY_ARROW_SLOT_POSITION := Vector2(126.0, 33.0)
const FRAME_LIMIT := 180


class DummyEnemy:
	extends Node2D

	var damage_received := 0

	func _ready() -> void:
		add_to_group("room_enemy")

	func can_be_hit_by_player_attack() -> bool:
		return damage_received == 0

	func get_player_attack_hurt_rect() -> Rect2:
		return Rect2(global_position - Vector2(4.0, 4.0), Vector2(8.0, 8.0))

	func receive_player_attack(_attacker: Node, damage_units := 1) -> void:
		damage_received += damage_units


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
	await physics_frame

	var inventory := root.get_node("/root/InventoryState")
	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	var player := root.get_node("Player") as CharacterBody2D
	player.call("set_controls_enabled", true)
	_disable_existing_static_collisions(root)

	if not _check_entry_inventory(root, inventory, hud_layer):
		return
	if not _check_start_menu_item_layout(root, inventory, hud_layer):
		return
	if not await _check_arrow_hits_enemy(root, inventory, player, hud_layer):
		return
	if not await _check_arrow_requires_rupee(root, inventory, player):
		return
	if not await _check_arrow_disappears_on_wall(root, inventory, player):
		return

	root.free()
	print("Player arrow check passed.")
	quit(0)


func _check_entry_inventory(root: Node, inventory: Node, hud_layer: CanvasLayer) -> bool:
	if int(inventory.call("get_rupees")) != STARTING_RUPEES:
		_fail(root, "Dungeon entry should seed rupees for arrow testing.")
		return false
	if int(inventory.call("get_bombs")) != STARTING_BOMBS:
		_fail(root, "Dungeon entry should still seed exactly 5 bombs.")
		return false
	if bool(inventory.call("get_has_bow")):
		_fail(root, "Dungeon entry should not grant the bow before the Room 18 pickup.")
		return false
	if str(inventory.call("get_selected_secondary_item")) != SECONDARY_ITEM_BOMB:
		_fail(root, "Dungeon entry should keep bomb equipped before item switching.")
		return false
	if not (hud_layer.get_node("BButtonBomb") as Sprite2D).visible:
		_fail(root, "B-slot item icon should be visible for the equipped bomb.")
		return false

	return true


func _check_start_menu_item_layout(root: Node, inventory: Node, hud_layer: CanvasLayer) -> bool:
	inventory.call("set_has_bow", true)
	inventory.call("set_selected_secondary_item", SECONDARY_ITEM_BOMB)

	var start_menu := hud_layer.get_node("StartMenu") as Node2D
	var inventory_bomb := start_menu.get_node("StartMenuInventoryBomb") as Sprite2D
	var inventory_arrow := start_menu.get_node("StartMenuInventoryArrow") as Sprite2D
	var inventory_bow := start_menu.get_node("StartMenuInventoryBow") as Sprite2D
	var selector := start_menu.get_node("StartMenuItemSelector") as Sprite2D

	if not inventory_bomb.visible:
		_fail(root, "Start menu should show the bomb in the slot left of bow/arrow.")
		return false
	if not inventory_arrow.visible or not inventory_bow.visible:
		_fail(root, "Start menu should show both arrow and bow while the bow is owned.")
		return false
	if inventory_arrow.position.x >= inventory_bow.position.x:
		_fail(root, "Start menu arrow should be placed to the left of the bow.")
		return false
	if selector.position != Vector2(152.0, 55.0):
		_fail(root, "Start menu selector should begin around the equipped bomb slot.")
		return false

	hud_layer.call("move_start_menu_selection", 1)
	if str(inventory.call("get_selected_secondary_item")) != SECONDARY_ITEM_BOW:
		_fail(root, "Moving the start-menu selection should equip bow/arrow after bomb.")
		return false
	if selector.position != Vector2(180.0, 55.0):
		_fail(root, "Start menu selector should move to the bow/arrow slot.")
		return false
	var gameplay_arrow_slot := hud_layer.get_node("BButtonBomb") as Sprite2D
	if not gameplay_arrow_slot.visible:
		_fail(root, "Normal B-slot icon should remain visible after selecting bow/arrow.")
		return false
	if gameplay_arrow_slot.position != GAMEPLAY_ARROW_SLOT_POSITION:
		_fail(root, "Gameplay B-slot arrow icon should be centered in the HUD slot.")
		return false

	return true


func _check_arrow_hits_enemy(
	root: Node,
	inventory: Node,
	player: CharacterBody2D,
	hud_layer: CanvasLayer
) -> bool:
	inventory.call("set_counts", STARTING_RUPEES, STARTING_BOMBS, 0)
	inventory.call("set_has_bow", true)
	inventory.call("set_selected_secondary_item", SECONDARY_ITEM_BOW)
	await process_frame

	var enemy := DummyEnemy.new()
	root.add_child(enemy)

	player.position = Vector2(128.0, 152.0)
	player.call("set_scripted_walk_direction", ARROW_FACING)
	player.call("set_scripted_walk_direction", Vector2.ZERO)
	enemy.global_position = _get_expected_arrow_start(player) + Vector2(42.0, 0.0)

	if not bool(player.call("try_use_secondary_item")):
		_fail(root, "Player could not fire the selected bow/arrow.")
		return false
	await physics_frame

	if int(inventory.call("get_rupees")) != STARTING_RUPEES - 1:
		_fail(root, "Firing one arrow should spend exactly one rupee.")
		return false

	var arrow := _find_active_arrow()
	if arrow == null:
		_fail(root, "Firing bow/arrow should spawn one arrow projectile.")
		return false
	if (arrow as Node2D).global_position != _get_expected_arrow_start(player):
		_fail(
			root,
			"Arrow should spawn in the block in front of the player, found "
			+ str((arrow as Node2D).global_position)
			+ "."
		)
		return false
	if arrow.has_method("is_bursting"):
		_fail(root, "Arrow should not share the sword beam burst/ricochet state.")
		return false

	var frame_limit := FRAME_LIMIT
	while enemy.damage_received == 0 and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if enemy.damage_received != 2:
		_fail(root, "Arrow should deal 2 damage units, found " + str(enemy.damage_received) + ".")
		return false

	await process_frame
	if is_instance_valid(arrow):
		_fail(root, "Arrow should disappear immediately after hitting an enemy.")
		return false
	if not (hud_layer.get_node("BButtonBomb") as Sprite2D).visible:
		_fail(root, "B-slot arrow icon should stay visible after firing while the bow is owned.")
		return false

	enemy.queue_free()
	return true


func _check_arrow_requires_rupee(root: Node, inventory: Node, player: CharacterBody2D) -> bool:
	inventory.call("set_counts", 0, STARTING_BOMBS, 0)
	inventory.call("set_has_bow", true)
	inventory.call("set_selected_secondary_item", SECONDARY_ITEM_BOW)
	await process_frame

	player.position = Vector2(128.0, 152.0)
	player.call("set_scripted_walk_direction", ARROW_FACING)
	player.call("set_scripted_walk_direction", Vector2.ZERO)

	if bool(player.call("try_use_secondary_item")):
		_fail(root, "Bow/arrow should not fire when the player has zero rupees.")
		return false
	await physics_frame

	if _find_active_arrow() != null:
		_fail(root, "Zero-rupee bow use should not spawn an arrow.")
		return false

	return true


func _check_arrow_disappears_on_wall(root: Node, inventory: Node, player: CharacterBody2D) -> bool:
	inventory.call("set_counts", 1, STARTING_BOMBS, 0)
	inventory.call("set_has_bow", true)
	inventory.call("set_selected_secondary_item", SECONDARY_ITEM_BOW)
	await process_frame

	var obstacle := StaticBody2D.new()
	var obstacle_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(8.0, 24.0)
	obstacle_shape.shape = rectangle
	obstacle.add_child(obstacle_shape)
	root.add_child(obstacle)

	player.position = Vector2(128.0, 152.0)
	player.call("set_scripted_walk_direction", ARROW_FACING)
	player.call("set_scripted_walk_direction", Vector2.ZERO)
	obstacle.global_position = _get_expected_arrow_start(player) + Vector2(40.0, 0.0)

	if not bool(player.call("try_use_secondary_item")):
		_fail(root, "Player could not fire bow/arrow for wall collision check.")
		return false
	await physics_frame

	var arrow := _find_active_arrow()
	if arrow == null:
		_fail(root, "Wall collision check did not spawn an arrow.")
		return false

	var frame_limit := FRAME_LIMIT
	while is_instance_valid(arrow) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if is_instance_valid(arrow):
		_fail(root, "Arrow should disappear when it hits a wall.")
		return false

	obstacle.queue_free()
	return true


func _find_active_arrow() -> Node:
	for arrow in get_nodes_in_group(PLAYER_ARROW_GROUP):
		if is_instance_valid(arrow):
			return arrow

	return null


func _get_expected_arrow_start(player: Node2D) -> Vector2:
	return player.global_position + PLAYER_ITEM_ORIGIN_OFFSET + ARROW_FACING * ARROW_LAUNCH_DISTANCE


func _disable_existing_static_collisions(node: Node) -> void:
	for child in node.get_children():
		if child is StaticBody2D:
			_disable_collision_shapes(child)
		_disable_existing_static_collisions(child)


func _disable_collision_shapes(node: Node) -> void:
	for child in node.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = true
		_disable_collision_shapes(child)


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
