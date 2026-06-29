extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const NORTH_POSITION := Vector2(120, 16)
const SOUTH_POSITION := Vector2(120, 144)
const NORTH_REGION := Rect2(112, 96, 8, 8)
const SOUTH_REGION := Rect2(112, 104, 8, 8)
const ROOM10_ROOM5_ID := "room_10_room_5_bomb_wall"
const ROOM11_ROOM6_ID := "room_11_room_6_bomb_wall"


func _initialize() -> void:
	var room10_room5 := {
		"id": ROOM10_ROOM5_ID,
		"first_path": NodePath("World/Room10Scene/Room/Blockers/BombableSouthWall"),
		"first_label": "Room 10 south",
		"first_position": SOUTH_POSITION,
		"first_region": SOUTH_REGION,
		"second_path": NodePath("World/Room5Scene/Room/Blockers/BombableNorthWall"),
		"second_label": "Room 5 north",
		"second_position": NORTH_POSITION,
		"second_region": NORTH_REGION,
	}
	var room11_room6 := {
		"id": ROOM11_ROOM6_ID,
		"first_path": NodePath("World/Room11scene/Room/Blockers/BombableSouthWall"),
		"first_label": "Room 11 south",
		"first_position": SOUTH_POSITION,
		"first_region": SOUTH_REGION,
		"second_path": NodePath("World/Room6Scene/Room/Blockers/BombableNorthWall"),
		"second_label": "Room 6 north",
		"second_position": NORTH_POSITION,
		"second_region": NORTH_REGION,
	}

	if not await _check_pair(room10_room5):
		quit(1)
		return
	if not await _check_pair(room11_room6):
		quit(1)
		return

	print("Bombable wall paired checks passed.")
	quit()


func _make_dungeon() -> Node:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	return dungeon


func _check_pair(pair: Dictionary) -> bool:
	var first_pass := _make_dungeon()
	await process_frame
	await process_frame

	var inventory := first_pass.get_node("/root/InventoryState")
	var dungeon_state := first_pass.get_node("/root/DungeonState")
	inventory.call("set_counts", 0, 0, 2)
	dungeon_state.call("reset")

	if not _check_pair_setup(first_pass, pair):
		return false
	if not await _check_direct_bomb_open(first_pass, pair, pair["first_path"], pair["second_path"], pair["first_label"]):
		return false

	first_pass.queue_free()
	await process_frame

	var reload_after_first := _make_dungeon()
	await process_frame
	if not _check_pair_open(reload_after_first, pair):
		return false

	reload_after_first.queue_free()
	await process_frame
	dungeon_state.call("reset")
	inventory.call("set_counts", 0, 0, 2)

	var second_pass := _make_dungeon()
	await process_frame
	await process_frame

	if not _check_pair_setup(second_pass, pair):
		return false
	if not await _check_fake_bomb_signal_open(second_pass, pair, pair["second_path"], pair["first_path"], pair["second_label"]):
		return false

	second_pass.queue_free()
	await process_frame

	var reload_after_second := _make_dungeon()
	await process_frame
	if not _check_pair_open(reload_after_second, pair):
		return false

	reload_after_second.queue_free()
	await process_frame
	dungeon_state.call("reset")
	return true


func _check_pair_setup(dungeon: Node, pair: Dictionary) -> bool:
	var first_blocker := dungeon.get_node(pair["first_path"])
	var second_blocker := dungeon.get_node(pair["second_path"])

	if not _check_wall_setup(first_blocker, pair["first_position"], pair["first_region"], pair["first_label"]):
		return false
	if not _check_wall_setup(second_blocker, pair["second_position"], pair["second_region"], pair["second_label"]):
		return false
	if first_blocker.get("blocker_id") != pair["id"]:
		push_error(pair["first_label"] + " bomb wall should use shared blocker_id " + str(pair["id"]) + ".")
		return false
	if second_blocker.get("blocker_id") != pair["id"]:
		push_error(pair["second_label"] + " bomb wall should use shared blocker_id " + str(pair["id"]) + ".")
		return false
	if not _check_closed(first_blocker, pair["first_label"]):
		return false
	if not _check_closed(second_blocker, pair["second_label"]):
		return false

	return true


func _check_direct_bomb_open(dungeon: Node, pair: Dictionary, opening_path: NodePath, paired_path: NodePath, label: String) -> bool:
	var inventory := dungeon.get_node("/root/InventoryState")
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	var opener := dungeon.get_node(opening_path)
	var paired := dungeon.get_node(paired_path)

	if bool(opener.call("try_open_with_key")):
		push_error(label + " bomb wall opened from a key call.")
		return false
	if int(inventory.call("get_keys")) != 2:
		push_error(label + " bomb wall spent a key.")
		return false
	if not _check_closed(opener, label):
		return false

	if not bool(opener.call("try_open_from_bomb")):
		push_error(label + " bomb wall did not open from the bomb hook.")
		return false

	await process_frame
	return _check_opened_pair(opener, paired, dungeon_state, pair["id"], label)


func _check_fake_bomb_signal_open(dungeon: Node, pair: Dictionary, opening_path: NodePath, paired_path: NodePath, label: String) -> bool:
	var dungeon_state := dungeon.get_node("/root/DungeonState")
	var opener := dungeon.get_node(opening_path)
	var paired := dungeon.get_node(paired_path)
	var fake_bomb := Area2D.new()
	fake_bomb.add_to_group("bomb_explosion")
	dungeon.add_child(fake_bomb)
	await process_frame

	var bomb_trigger := opener.get_node("BombTrigger") as Area2D
	bomb_trigger.area_entered.emit(fake_bomb)
	await process_frame
	fake_bomb.queue_free()

	return _check_opened_pair(opener, paired, dungeon_state, pair["id"], label)


func _check_opened_pair(opener: Node, paired: Node, dungeon_state: Node, blocker_id: String, label: String) -> bool:
	if not _check_open(opener, label):
		return false
	if not _check_open(paired, "paired " + label):
		return false
	if not bool(dungeon_state.call("is_blocker_open", blocker_id)):
		push_error(label + " bomb wall open state was not remembered.")
		return false

	return true


func _check_pair_open(dungeon: Node, pair: Dictionary) -> bool:
	var first_blocker := dungeon.get_node(pair["first_path"])
	var second_blocker := dungeon.get_node(pair["second_path"])
	if not _check_open(first_blocker, pair["first_label"]):
		return false
	if not _check_open(second_blocker, pair["second_label"]):
		return false

	return true


func _check_wall_setup(blocker: Node, expected_position: Vector2, expected_region: Rect2, label: String) -> bool:
	if (blocker as Node2D).position != expected_position:
		push_error(label + " bomb wall should be at " + str(expected_position) + ", found " + str((blocker as Node2D).position) + ".")
		return false
	if bool(blocker.get("requires_key")):
		push_error(label + " bomb wall should not require a key.")
		return false
	if bool(blocker.get("open_on_player_touch")):
		push_error(label + " bomb wall should not open on player touch.")
		return false
	if not bool(blocker.get("open_on_bomb_hit")):
		push_error(label + " bomb wall should open on bomb hits.")
		return false

	var bomb_shape := blocker.get_node("BombTrigger/CollisionShape2D") as CollisionShape2D
	var rectangle := bomb_shape.shape as RectangleShape2D
	if rectangle == null:
		push_error(label + " bomb wall trigger should use a rectangle shape.")
		return false
	if rectangle.size != Vector2(16, 16):
		push_error(label + " bomb wall trigger should cover the 16 x 16 wall, found " + str(rectangle.size) + ".")
		return false
	if bomb_shape.position != Vector2(8, 8):
		push_error(label + " bomb wall trigger should be centered on the wall, found " + str(bomb_shape.position) + ".")
		return false

	for sprite_name in ["TopLeft", "TopRight", "BottomLeft", "BottomRight"]:
		var sprite := blocker.get_node("Visuals/" + sprite_name) as Sprite2D
		if sprite.region_rect != expected_region:
			push_error(label + " " + sprite_name + " region should be " + str(expected_region) + ", found " + str(sprite.region_rect) + ".")
			return false

	return true


func _check_closed(blocker: Node, label: String) -> bool:
	if bool(blocker.call("is_open")):
		push_error(label + " bomb wall should be closed.")
		return false
	if not blocker.get_node("Visuals").visible:
		push_error(label + " bomb wall visuals should be visible while closed.")
		return false
	if (blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " bomb wall collision should be enabled while closed.")
		return false
	if (blocker.get_node("BombTrigger/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " bomb wall trigger should be enabled while closed.")
		return false

	return true


func _check_open(blocker: Node, label: String) -> bool:
	if not bool(blocker.call("is_open")):
		push_error(label + " bomb wall should be open.")
		return false
	if blocker.get_node("Visuals").visible:
		push_error(label + " bomb wall visuals should be hidden while open.")
		return false
	if not (blocker.get_node("BlockerBody/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " bomb wall collision should be disabled while open.")
		return false
	if not (blocker.get_node("BombTrigger/CollisionShape2D") as CollisionShape2D).disabled:
		push_error(label + " bomb wall trigger should be disabled while open.")
		return false

	return true
