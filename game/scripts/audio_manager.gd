extends Node

const DUNGEON_THEME_PATH := "res://assets/placeholders/audio/dungeon_theme_orchestral_placeholder.ogg"
const TRIFORCE_FANFARE_PATH := "res://assets/placeholders/audio/triforce_fanfare_orchestral_placeholder.ogg"
const SFX_SWORD_SWING_PATH := "res://assets/placeholders/audio/sfx/sword_slash.wav"
const SFX_BEAM_SWORD_PATH := "res://assets/placeholders/audio/sfx/beam_saber_sword_slash.wav"
const SFX_BLOCK_DOOR_PATH := "res://assets/placeholders/audio/sfx/block_push_door_open_close.wav"
const SFX_BOMB_EXPLODE_PATH := "res://assets/placeholders/audio/sfx/bomb_explodes.wav"
const SFX_BOSS_ATTACK_PATH := "res://assets/placeholders/audio/sfx/boss_attack_fire_breath.wav"
const SFX_BOSS_DAMAGE_PATH := "res://assets/placeholders/audio/sfx/boss_damaged.wav"
const SFX_BOSS_DEATH_PATH := "res://assets/placeholders/audio/sfx/boss_death.wav"
const SFX_ENEMY_HIT_PATH := "res://assets/placeholders/audio/sfx/enemy_death.wav"
const SFX_GAME_OVER_SPIN_PATH := "res://assets/placeholders/audio/sfx/game_over_spin.wav"
const SFX_GO_DOWN_STEPS_PATH := "res://assets/placeholders/audio/sfx/go_down_steps.wav"
const SFX_REWARD_APPEARS_PATH := "res://assets/placeholders/audio/sfx/reward_appears.wav"
const SFX_BASIC_PICKUP_TEXT_PATH := "res://assets/placeholders/audio/sfx/pick_up_basic_item_text.wav"
const SFX_SPECIAL_PICKUP_PATH := "res://assets/placeholders/audio/sfx/pick_up_special_compass_oldman_triforce.wav"
const SFX_MAJOR_PICKUP_PATH := "res://assets/placeholders/audio/sfx/pick_up_major_item.wav"
const SFX_RUPEE_PICKUP_PATH := "res://assets/placeholders/audio/sfx/pick_up_rupee.wav"
const SFX_PLAYER_DAMAGE_PATH := "res://assets/placeholders/audio/sfx/player_damage.wav"
const SFX_PRE_BOSS_ROAR_PATH := "res://assets/placeholders/audio/sfx/pre_boss_roar.wav"
const SFX_SECRET_UNLOCKED_PATH := "res://assets/placeholders/audio/sfx/secret_unlocked_door_block.wav"
const SFX_SET_DOWN_BOMB_PATH := "res://assets/placeholders/audio/sfx/set_down_bomb.wav"
const SOUND_EFFECT_PLAYER_COUNT := 12
const RUPEE_REPEAT_INTERVAL := 0.055
const PRE_BOSS_ROAR_PAUSE_SECONDS := 5.0

var dungeon_music_player: AudioStreamPlayer
var fanfare_player: AudioStreamPlayer
var pre_boss_roar_player: AudioStreamPlayer
var sound_effect_players: Array[AudioStreamPlayer] = []
var dungeon_music_should_loop := false
var next_sound_effect_player_index := 0
var pre_boss_roar_active := false
var pre_boss_roar_loop_token := 0
var rupee_sequence_token := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_players()
	play_dungeon_theme()


func play_dungeon_theme() -> void:
	dungeon_music_should_loop = true
	_stop_player(fanfare_player)
	_play_stream(dungeon_music_player, DUNGEON_THEME_PATH)


func play_triforce_fanfare() -> void:
	dungeon_music_should_loop = false
	_stop_player(dungeon_music_player)
	_play_stream(fanfare_player, TRIFORCE_FANFARE_PATH)


func stop_all() -> void:
	dungeon_music_should_loop = false
	pre_boss_roar_active = false
	pre_boss_roar_loop_token += 1
	rupee_sequence_token += 1
	_stop_player(dungeon_music_player)
	_stop_player(fanfare_player)
	_stop_player(pre_boss_roar_player)
	for player in sound_effect_players:
		_stop_player(player)


func play_sound_effect(path: String) -> void:
	if sound_effect_players.is_empty():
		push_warning("AudioManager has no sound effect players available.")
		return

	_play_stream(_get_next_sound_effect_player(), path)


func play_sword_beam() -> void:
	play_sound_effect(SFX_BEAM_SWORD_PATH)


func play_sword_swing() -> void:
	play_sound_effect(SFX_SWORD_SWING_PATH)


func play_block_or_door() -> void:
	play_sound_effect(SFX_BLOCK_DOOR_PATH)


func play_bomb_explode() -> void:
	play_sound_effect(SFX_BOMB_EXPLODE_PATH)


func play_boss_attack() -> void:
	play_sound_effect(SFX_BOSS_ATTACK_PATH)


func play_boss_damage() -> void:
	play_sound_effect(SFX_BOSS_DAMAGE_PATH)


func play_boss_death() -> void:
	play_sound_effect(SFX_BOSS_DEATH_PATH)


func play_enemy_hit() -> void:
	play_sound_effect(SFX_ENEMY_HIT_PATH)


func play_enemy_death() -> void:
	play_enemy_hit()


func play_game_over_spin() -> void:
	play_sound_effect(SFX_GAME_OVER_SPIN_PATH)


func play_go_down_steps() -> void:
	play_sound_effect(SFX_GO_DOWN_STEPS_PATH)


func play_reward_appears() -> void:
	play_sound_effect(SFX_REWARD_APPEARS_PATH)


func play_basic_pickup_or_text() -> void:
	play_sound_effect(SFX_BASIC_PICKUP_TEXT_PATH)


func play_special_pickup() -> void:
	play_sound_effect(SFX_SPECIAL_PICKUP_PATH)


func play_major_pickup() -> void:
	play_sound_effect(SFX_MAJOR_PICKUP_PATH)


func play_rupee_pickup(amount := 1) -> void:
	rupee_sequence_token += 1
	_run_rupee_pickup_sequence(maxi(amount, 1), rupee_sequence_token)


func play_player_damage() -> void:
	play_sound_effect(SFX_PLAYER_DAMAGE_PATH)


func play_secret_unlocked() -> void:
	play_sound_effect(SFX_SECRET_UNLOCKED_PATH)


func play_set_down_bomb() -> void:
	play_sound_effect(SFX_SET_DOWN_BOMB_PATH)


func set_pre_boss_roar_active(is_active: bool) -> void:
	if pre_boss_roar_active == is_active:
		return

	pre_boss_roar_active = is_active
	pre_boss_roar_loop_token += 1
	if not pre_boss_roar_active:
		_stop_player(pre_boss_roar_player)
		return

	_run_pre_boss_roar_loop(pre_boss_roar_loop_token)


func is_dungeon_theme_playing() -> bool:
	return dungeon_music_should_loop and dungeon_music_player.playing


func is_triforce_fanfare_playing() -> bool:
	return fanfare_player.playing


func _create_players() -> void:
	dungeon_music_player = AudioStreamPlayer.new()
	dungeon_music_player.name = "DungeonMusicPlayer"
	dungeon_music_player.finished.connect(_on_dungeon_music_finished)
	add_child(dungeon_music_player)

	fanfare_player = AudioStreamPlayer.new()
	fanfare_player.name = "TriforceFanfarePlayer"
	add_child(fanfare_player)

	pre_boss_roar_player = AudioStreamPlayer.new()
	pre_boss_roar_player.name = "PreBossRoarPlayer"
	add_child(pre_boss_roar_player)

	for index in range(SOUND_EFFECT_PLAYER_COUNT):
		var sound_effect_player := AudioStreamPlayer.new()
		sound_effect_player.name = "SoundEffectPlayer" + str(index + 1)
		add_child(sound_effect_player)
		sound_effect_players.append(sound_effect_player)


func _play_stream(player: AudioStreamPlayer, path: String) -> AudioStream:
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("AudioManager could not load placeholder audio at " + path + ".")
		return null

	player.stream = stream
	player.play()
	return stream


func _stop_player(player: AudioStreamPlayer) -> void:
	if player == null:
		return

	player.stop()
	player.stream = null


func _run_rupee_pickup_sequence(amount: int, sequence_token: int) -> void:
	for index in range(amount):
		if sequence_token != rupee_sequence_token:
			return
		play_sound_effect(SFX_RUPEE_PICKUP_PATH)
		if index < amount - 1:
			await get_tree().create_timer(RUPEE_REPEAT_INTERVAL).timeout


func _run_pre_boss_roar_loop(loop_token: int) -> void:
	while pre_boss_roar_active and loop_token == pre_boss_roar_loop_token:
		var stream := _play_stream(pre_boss_roar_player, SFX_PRE_BOSS_ROAR_PATH)
		var roar_duration := 0.5
		if stream != null and stream.has_method("get_length"):
			roar_duration = maxf(float(stream.call("get_length")), roar_duration)

		await get_tree().create_timer(roar_duration).timeout
		_stop_player(pre_boss_roar_player)
		if not pre_boss_roar_active or loop_token != pre_boss_roar_loop_token:
			return

		await get_tree().create_timer(PRE_BOSS_ROAR_PAUSE_SECONDS).timeout


func _get_next_sound_effect_player() -> AudioStreamPlayer:
	var player := sound_effect_players[next_sound_effect_player_index]
	next_sound_effect_player_index = posmod(next_sound_effect_player_index + 1, sound_effect_players.size())
	return player


func _on_dungeon_music_finished() -> void:
	if not dungeon_music_should_loop or dungeon_music_player.stream == null:
		return

	dungeon_music_player.play()
