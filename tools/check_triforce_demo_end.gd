extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const TRIFORCE_PICKUP_PATH := NodePath("World/Room14_triforce_scene/Room/Pickups/TriforcePickup")
const ROOM14_COORDS := Vector2i(3, -4)
const TRIFORCE_PICKUP_POSITION := Vector2(128.0, 88.0)
const TRIFORCE_TEXTURE := "res://assets/placeholders/triforce_pickup_placeholder.png"
const TRIFORCE_HOLD_POSE_TEXTURE := "res://assets/placeholders/link_hold_triforce_placeholder.png"
const NORMAL_ITEM_GET_TEXTURE := "res://assets/placeholders/item_pickup_pose.png"
const TRIFORCE_FRAME_0 := Rect2(0.0, 0.0, 10.0, 10.0)
const TRIFORCE_FRAME_1 := Rect2(0.0, 16.0, 10.0, 10.0)
const TRIFORCE_HOLD_SPRITE_POSITION := Vector2(0.0, -18.0)
const FRAME_LIMIT := 240


func _initialize() -> void:
	_reset_autoloads()

	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	dungeon.set("triforce_pickup_hold_duration", 0.05)
	dungeon.set("triforce_pre_flash_hold_duration", 0.05)
	dungeon.set("triforce_flash_visible_duration", 0.03)
	dungeon.set("triforce_flash_gap_duration", 0.03)
	dungeon.set("triforce_wipe_duration", 0.10)
	root.add_child(dungeon)

	await process_frame
	await physics_frame

	if not _check_triforce_placement(dungeon):
		return
	if not await _check_triforce_floor_blink(dungeon):
		return
	if not await _check_triforce_demo_sequence(dungeon):
		return

	dungeon.free()
	print("Triforce demo ending check passed.")
	quit(0)


func _reset_autoloads() -> void:
	var inventory := root.get_node_or_null("InventoryState")
	if inventory != null:
		if inventory.has_method("set_counts"):
			inventory.call("set_counts", 0, 0, 0)
		if inventory.has_method("set_dungeon_items"):
			inventory.call("set_dungeon_items", false, false)
		if inventory.has_method("set_has_bow"):
			inventory.call("set_has_bow", false)
		if inventory.has_method("set_selected_secondary_item"):
			inventory.call("set_selected_secondary_item", "")

	var dungeon_state := root.get_node_or_null("DungeonState")
	if dungeon_state != null and dungeon_state.has_method("reset"):
		dungeon_state.call("reset")


func _check_triforce_placement(dungeon: Node) -> bool:
	var pickup := dungeon.get_node_or_null(TRIFORCE_PICKUP_PATH) as Area2D
	if pickup == null:
		return _fail(dungeon, "Room 14 is missing the Triforce pickup.")
	if pickup.position != TRIFORCE_PICKUP_POSITION:
		return _fail(dungeon, "Triforce should sit at exact room center " + str(TRIFORCE_PICKUP_POSITION) + ".")
	if not pickup.visible:
		return _fail(dungeon, "Triforce should be visible before collection.")

	var sprite := pickup.get_node("Sprite") as Sprite2D
	if sprite.texture == null or sprite.texture.resource_path != TRIFORCE_TEXTURE:
		return _fail(dungeon, "Triforce pickup should use the provided Triforce placeholder sprite.")
	if not _is_triforce_frame(sprite.region_rect):
		return _fail(dungeon, "Triforce pickup should use one of the two fixed 10x10 frames.")

	return true


func _check_triforce_floor_blink(dungeon: Node) -> bool:
	var pickup := dungeon.get_node(TRIFORCE_PICKUP_PATH) as Area2D
	var sprite := pickup.get_node("Sprite") as Sprite2D
	var first_rect := sprite.region_rect

	await create_timer(0.14).timeout

	if sprite.region_rect == first_rect:
		return _fail(dungeon, "Triforce pickup should blink between its two color frames.")
	if not _is_triforce_frame(sprite.region_rect):
		return _fail(dungeon, "Triforce blink should stay on the two 10x10 sprite regions.")

	return true


func _check_triforce_demo_sequence(dungeon: Node) -> bool:
	dungeon.call("_move_to_room_coords", ROOM14_COORDS)
	await process_frame
	await physics_frame

	var pickup := dungeon.get_node(TRIFORCE_PICKUP_PATH) as Area2D
	var player := dungeon.get_node("Player") as CharacterBody2D
	var hud_layer := dungeon.get_node("HudLayer") as CanvasLayer
	var sword_slot := hud_layer.get_node("AButtonSword") as Sprite2D
	var secondary_slot := hud_layer.get_node("BButtonBomb") as Sprite2D

	if not sword_slot.visible or not secondary_slot.visible:
		return _fail(dungeon, "A and B item slots should be visible before collecting the Triforce.")

	player.position = pickup.global_position + Vector2(0.0, 8.0)
	await physics_frame
	if bool(dungeon.get("demo_ending_active")) or not pickup.visible:
		return _fail(dungeon, "Triforce should not collect from edge contact before Link walks onto it.")

	player.position = pickup.global_position
	await physics_frame

	var frame_limit := FRAME_LIMIT
	while not bool(dungeon.get("demo_ending_active")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if not bool(dungeon.get("demo_ending_active")):
		return _fail(dungeon, "Walking onto the Triforce should start the demo ending.")
	if pickup.visible:
		return _fail(dungeon, "Room Triforce pickup should hide immediately after collection.")
	if bool(player.get("controls_enabled")) or not bool(player.get("menu_paused")):
		return _fail(dungeon, "Player control should be locked during the Triforce hold.")
	if not bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Player should enter the Triforce hold pose.")

	if not _check_triforce_hold_pose(dungeon, player):
		return false
	if sword_slot.visible or secondary_slot.visible:
		return _fail(dungeon, "A and B item slot sprites should disappear as soon as the Triforce is collected.")
	if not hud_layer.visible or not (hud_layer.get_node("LevelNumber") as Sprite2D).visible:
		return _fail(dungeon, "The rest of the HUD should remain visible during the Triforce hold.")
	if not await _check_held_triforce_blink(dungeon, player):
		return false
	if not await _check_wipe_keeps_player_and_hud(dungeon, player, hud_layer):
		return false

	frame_limit = FRAME_LIMIT
	while not bool(dungeon.get("triforce_demo_ending_complete")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not bool(dungeon.get("triforce_demo_ending_complete")):
		return _fail(dungeon, "Triforce demo ending did not reach the final black state.")
	if int(dungeon.get("triforce_flashes_completed")) != 3:
		return _fail(dungeon, "Triforce ending should play exactly three white flashes.")
	if player.visible:
		return _fail(dungeon, "Player should disappear after the wipe completes.")
	if hud_layer.visible:
		return _fail(dungeon, "HUD should disappear after the wipe completes.")

	var final_black_layer := dungeon.get_node("TriforceFinalBlackLayer") as CanvasLayer
	if final_black_layer == null or not final_black_layer.visible:
		return _fail(dungeon, "Final black overlay should remain visible at the end of the demo.")

	return true


func _check_triforce_hold_pose(dungeon: Node, player: Node) -> bool:
	var player_sprite := player.get_node("Sprite") as Sprite2D
	if player_sprite.texture == null:
		return _fail(dungeon, "Player hold sprite should have a texture.")
	if player_sprite.texture.resource_path != TRIFORCE_HOLD_POSE_TEXTURE:
		return _fail(
			dungeon,
			"Triforce hold must use Linkholdtriforce.png, not the normal item pickup pose. found="
			+ player_sprite.texture.resource_path
		)
	if player_sprite.texture.resource_path == NORMAL_ITEM_GET_TEXTURE:
		return _fail(dungeon, "Triforce hold incorrectly used the normal item pickup pose.")

	var held_sprite := player.get_node("ItemGetHeldItem") as Sprite2D
	if not held_sprite.visible:
		return _fail(dungeon, "Held Triforce sprite should stay visible above Link.")
	if held_sprite.texture == null or held_sprite.texture.resource_path != TRIFORCE_TEXTURE:
		return _fail(dungeon, "Held sprite should use the provided Triforce placeholder.")
	if held_sprite.position != TRIFORCE_HOLD_SPRITE_POSITION:
		return _fail(dungeon, "Held Triforce should overlap the raised hands with no gap.")
	if not _is_triforce_frame(held_sprite.region_rect):
		return _fail(dungeon, "Held Triforce should use one of the two 10x10 Triforce frames.")

	return true


func _check_held_triforce_blink(dungeon: Node, player: Node) -> bool:
	var held_sprite := player.get_node("ItemGetHeldItem") as Sprite2D
	var first_rect := held_sprite.region_rect

	await create_timer(0.14).timeout

	if held_sprite.region_rect == first_rect:
		return _fail(dungeon, "Held Triforce should continue blinking during the hold.")
	if not _is_triforce_frame(held_sprite.region_rect):
		return _fail(dungeon, "Held Triforce blink should stay on the two 10x10 sprite regions.")

	return true


func _check_wipe_keeps_player_and_hud(dungeon: Node, player: Node, hud_layer: CanvasLayer) -> bool:
	var intro_wipe := dungeon.get_node("IntroWipe") as Node2D
	var frame_limit := FRAME_LIMIT
	while not intro_wipe.visible and not bool(dungeon.get("triforce_demo_ending_complete")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	if not intro_wipe.visible:
		return _fail(dungeon, "Triforce ending should use the inward split/wipe to black.")
	if not player.visible:
		return _fail(dungeon, "Player should remain visible during the split/wipe.")
	if not hud_layer.visible:
		return _fail(dungeon, "HUD should remain visible during the split/wipe.")
	if not bool(player.call("is_item_get_pose_active")):
		return _fail(dungeon, "Triforce hold pose should remain active during the split/wipe.")

	return true


func _is_triforce_frame(region_rect: Rect2) -> bool:
	return region_rect == TRIFORCE_FRAME_0 or region_rect == TRIFORCE_FRAME_1


func _fail(dungeon: Node, message: String) -> bool:
	push_error(message)
	if dungeon != null:
		dungeon.free()
	quit(1)
	return false
