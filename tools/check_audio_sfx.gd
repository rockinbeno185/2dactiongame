extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const PRE_BOSS_ROOM_COORDS := Vector2i(2, -3)
const START_ROOM_COORDS := Vector2i(0, 0)
const SFX_METHODS := [
	"play_sword_beam",
	"play_sword_swing",
	"play_block_or_door",
	"play_bomb_explode",
	"play_boss_attack",
	"play_boss_damage",
	"play_boss_death",
	"play_enemy_death",
	"play_game_over_spin",
	"play_go_down_steps",
	"play_reward_appears",
	"play_basic_pickup_or_text",
	"play_special_pickup",
	"play_major_pickup",
	"play_player_damage",
	"play_secret_unlocked",
	"play_set_down_bomb",
]


func _initialize() -> void:
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager == null:
		push_error("AudioManager autoload is missing.")
		quit(1)
		return

	await process_frame
	audio_manager.call("stop_all")

	for method_name in SFX_METHODS:
		if not _check_sfx_method(audio_manager, method_name):
			return

	if not _check_rupee_repeat(audio_manager):
		return
	if not await _check_pre_boss_roar(audio_manager):
		return

	audio_manager.call("stop_all")
	print("Audio SFX check passed.")
	quit(0)


func _check_sfx_method(audio_manager: Node, method_name: String) -> bool:
	audio_manager.call("stop_all")
	if not audio_manager.has_method(method_name):
		return _fail("AudioManager is missing " + method_name + "().")

	audio_manager.call(method_name)
	if not _has_loaded_sound_effect_stream(audio_manager):
		return _fail(method_name + "() did not load a sound-effect stream.")

	return true


func _check_rupee_repeat(audio_manager: Node) -> bool:
	audio_manager.call("stop_all")
	if not audio_manager.has_method("play_rupee_pickup"):
		return _fail("AudioManager is missing play_rupee_pickup().")

	audio_manager.call("play_rupee_pickup", 5)
	if not _has_loaded_sound_effect_stream(audio_manager):
		return _fail("play_rupee_pickup() did not load a sound-effect stream.")

	return true


func _check_pre_boss_roar(audio_manager: Node) -> bool:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		return _fail("Could not load " + DUNGEON_SCENE_PATH + ".")

	audio_manager.call("stop_all")
	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	await process_frame

	dungeon.call("_move_to_room_coords", PRE_BOSS_ROOM_COORDS)
	await process_frame
	var roar_player := audio_manager.get_node_or_null("PreBossRoarPlayer") as AudioStreamPlayer
	if roar_player == null or not roar_player.playing:
		dungeon.free()
		return _fail("Room 12 should start the pre-boss roar.")

	dungeon.call("_move_to_room_coords", START_ROOM_COORDS)
	await process_frame
	if roar_player.playing:
		dungeon.free()
		return _fail("Leaving Room 12 should stop the pre-boss roar.")

	dungeon.free()
	return true


func _has_loaded_sound_effect_stream(audio_manager: Node) -> bool:
	for child in audio_manager.get_children():
		if not child is AudioStreamPlayer:
			continue
		if not child.name.begins_with("SoundEffectPlayer"):
			continue
		if (child as AudioStreamPlayer).stream != null:
			return true

	return false


func _fail(message: String) -> bool:
	push_error(message)
	quit(1)
	return false
