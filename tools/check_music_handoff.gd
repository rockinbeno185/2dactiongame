extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const TRIFORCE_PICKUP_PATH := NodePath("World/Room14_triforce_scene/Room/Pickups/TriforcePickup")
const ROOM14_COORDS := Vector2i(3, -4)


func _initialize() -> void:
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager == null:
		push_error("AudioManager autoload is missing.")
		quit(1)
		return

	await process_frame

	if not bool(audio_manager.call("is_dungeon_theme_playing")):
		push_error("Dungeon theme should start automatically and loop while the game is active.")
		quit(1)
		return
	if bool(audio_manager.call("is_triforce_fanfare_playing")):
		push_error("Triforce fanfare should not play before the Triforce is collected.")
		quit(1)
		return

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
	dungeon.call("_move_to_room_coords", ROOM14_COORDS)
	await process_frame
	await physics_frame

	var pickup := dungeon.get_node(TRIFORCE_PICKUP_PATH) as Area2D
	var player := dungeon.get_node("Player") as CharacterBody2D
	player.position = pickup.global_position
	await physics_frame

	var frame_limit := 120
	while not bool(dungeon.get("demo_ending_active")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if not bool(dungeon.get("demo_ending_active")):
		push_error("Triforce collection did not start the ending sequence.")
		dungeon.free()
		quit(1)
		return
	if bool(audio_manager.call("is_dungeon_theme_playing")):
		push_error("Dungeon theme should stop when the Triforce fanfare begins.")
		dungeon.free()
		quit(1)
		return
	if not bool(audio_manager.call("is_triforce_fanfare_playing")):
		push_error("Triforce fanfare should start when the Triforce is collected.")
		dungeon.free()
		quit(1)
		return

	dungeon.free()
	audio_manager.call("stop_all")
	print("Music handoff check passed.")
	quit(0)
