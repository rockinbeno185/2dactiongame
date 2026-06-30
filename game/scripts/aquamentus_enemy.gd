extends Node2D

const ROOM_ENEMY_GROUP := "room_enemy"
const AQUAMENTUS_TEXTURE := preload("res://assets/placeholders/aquamentus_placeholder.png")
const APPEAR_TEXTURE := preload("res://assets/placeholders/enemy_appear_placeholder.png")
const DEATH_TEXTURE := preload("res://assets/placeholders/enemy_death.png")
const FIREBALL_SCRIPT := preload("res://scripts/aquamentus_fireball.gd")
const HEART_CONTAINER_PICKUP_SCENE := preload("res://scenes/pickups/heart_container_pickup.tscn")
const DAMAGE_PALETTE_SHADER := preload("res://shaders/player_damage_palette.gdshader")
const BOSS_FRAME_SIZE := Vector2i(24, 32)
const BOSS_FRAME_STEP_X := 25
const MOVE_FRAMES := [0, 1]
const ATTACK_FRAMES := [2, 3]
const APPEAR_FRAME_SIZE := Vector2i(16, 16)
const APPEAR_FRAME_STEP_X := 17
const APPEAR_FRAME_COUNT := 3
const DEATH_FRAME_SIZE := Vector2i(16, 16)
const DEATH_FRAME_STEP_X := 16
const DEATH_FRAME_COUNT := 4
const FIREBALL_DIRECTIONS := [
	Vector2(-0.912, -0.410),
	Vector2.LEFT,
	Vector2(-0.912, 0.410),
]
const DAMAGE_PALETTE_PHASE_COUNT := 4
const DAMAGE_GRAY_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_GRAY_ORANGE := Color(188.0 / 255.0, 188.0 / 255.0, 188.0 / 255.0)
const DAMAGE_GRAY_GREEN := Color(116.0 / 255.0, 116.0 / 255.0, 116.0 / 255.0)
const DAMAGE_CYAN_BROWN := Color(0.0, 232.0 / 255.0, 216.0 / 255.0)
const DAMAGE_CYAN_ORANGE := Color(0.0, 128.0 / 255.0, 136.0 / 255.0)
const DAMAGE_CYAN_GREEN := Color(24.0 / 255.0, 60.0 / 255.0, 92.0 / 255.0)
const DAMAGE_ORANGE_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_ORANGE_ORANGE := Color(252.0 / 255.0, 152.0 / 255.0, 56.0 / 255.0)
const DAMAGE_ORANGE_GREEN := Color(216.0 / 255.0, 40.0 / 255.0, 0.0)
const DAMAGE_BLUE_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_BLUE_ORANGE := Color(92.0 / 255.0, 148.0 / 255.0, 252.0 / 255.0)
const DAMAGE_BLUE_GREEN := Color(0.0, 0.0, 168.0 / 255.0)

enum BossState {
	HIDDEN,
	APPEARING,
	SHUFFLING,
	ATTACKING,
	DYING,
	DEAD,
}

@export var appear_frame_duration := 0.08
@export var death_frame_duration := 0.05
@export var patrol_left_x := 184.0
@export var patrol_right_x := 208.0
@export var shuffle_speed := 16.0
@export var edge_pause_duration := 0.18
@export var shuffle_frames_per_second := 5.0
@export var attack_interval := 2.5
@export var attack_pause_duration := 0.42
@export var fireball_speed := 84.0
@export var hit_invincibility_duration := 0.25
@export var damage_palette_frame_duration := 0.06
@export var contact_damage_halves := 1
@export var health_units := 6
@export var head_hurt_rect := Rect2(Vector2(-16.0, -16.0), Vector2(17.0, 17.0))
@export var contact_rect := Rect2(Vector2(-16.0, -16.0), Vector2(32.0, 32.0))
@export var mouth_offset := Vector2(-13.0, -7.0)
@export var drops_heart_container := true
@export var heart_container_position := Vector2(208.0, 88.0)
@export var heart_container_pickup_id := "room_13_boss_heart_container"

@onready var sprite: Sprite2D = $Sprite

var spawn_position := Vector2.ZERO
var state := BossState.HIDDEN
var patrol_direction := -1.0
var pause_time_remaining := 0.0
var attack_time_remaining := 0.0
var attack_time := 0.0
var attack_spawned := false
var animation_time := 0.0
var appear_time := 0.0
var death_time := 0.0
var health_units_remaining := 6
var active_fireballs: Array[Node] = []
var heart_container_spawned := false
var hit_invincibility_time_remaining := 0.0
var damage_palette_time := 0.0
var damage_palette_phase := -1
var damage_palette_material: ShaderMaterial


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	spawn_position = position
	health_units_remaining = maxi(health_units, 1)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.region_enabled = true
	_setup_damage_palette_material()
	start_hidden()


func start_hidden() -> void:
	_clear_fireballs()
	state = BossState.HIDDEN
	position = spawn_position
	patrol_direction = -1.0
	pause_time_remaining = 0.0
	attack_time_remaining = 0.0
	attack_time = 0.0
	attack_spawned = false
	animation_time = 0.0
	appear_time = 0.0
	death_time = 0.0
	_reset_damage_palette()
	heart_container_spawned = false
	visible = false
	set_process(false)
	_set_boss_frame(MOVE_FRAMES[0])


func sleep() -> void:
	start_hidden()


func appear() -> void:
	_clear_fireballs()
	position = spawn_position
	visible = true
	set_process(true)
	_enter_appearing()


func _process(delta: float) -> void:
	_update_damage_palette(delta)

	match state:
		BossState.APPEARING:
			_update_appearing(delta)
		BossState.SHUFFLING:
			_update_shuffling(delta)
		BossState.ATTACKING:
			_update_attacking(delta)
		BossState.DYING:
			_update_dying(delta)


func can_be_hit_by_player_attack() -> bool:
	return (
		visible
		and hit_invincibility_time_remaining <= 0.0
		and (
			state == BossState.APPEARING
			or state == BossState.SHUFFLING
			or state == BossState.ATTACKING
		)
	)


func get_player_attack_hurt_rect() -> Rect2:
	return Rect2(global_position + head_hurt_rect.position, head_hurt_rect.size)


func can_damage_player() -> bool:
	return visible and (
		state == BossState.APPEARING
		or state == BossState.SHUFFLING
		or state == BossState.ATTACKING
	)


func get_player_contact_rect() -> Rect2:
	return Rect2(global_position + contact_rect.position, contact_rect.size)


func get_player_contact_damage_halves() -> int:
	return contact_damage_halves


func receive_player_attack(_attacker: Node, damage_units := 1) -> void:
	if not can_be_hit_by_player_attack():
		return

	health_units_remaining = maxi(health_units_remaining - maxi(damage_units, 1), 0)
	if health_units_remaining <= 0:
		_enter_dying()
		return

	_play_audio_manager_sound("play_boss_damage")
	_start_hit_invincibility()


func is_defeated() -> bool:
	return state == BossState.DEAD


func _enter_appearing() -> void:
	state = BossState.APPEARING
	health_units_remaining = maxi(health_units, 1)
	appear_time = 0.0
	animation_time = 0.0
	_set_appear_sprite_frame(0)


func _update_appearing(delta: float) -> void:
	appear_time += delta
	var frame := mini(int(appear_time / appear_frame_duration), APPEAR_FRAME_COUNT - 1)
	_set_appear_sprite_frame(frame)

	if appear_time >= appear_frame_duration * APPEAR_FRAME_COUNT:
		_enter_shuffling(true)


func _enter_shuffling(should_reset_attack_timer: bool) -> void:
	state = BossState.SHUFFLING
	pause_time_remaining = 0.0
	attack_time = 0.0
	attack_spawned = false
	if should_reset_attack_timer:
		attack_time_remaining = maxf(attack_interval, 0.0)
	animation_time = 0.0
	_set_boss_frame(MOVE_FRAMES[0])


func _update_shuffling(delta: float) -> void:
	attack_time_remaining -= delta
	if attack_time_remaining <= 0.0:
		_enter_attacking()
		return

	if pause_time_remaining > 0.0:
		pause_time_remaining = maxf(pause_time_remaining - delta, 0.0)
		_update_frame_sequence(delta, MOVE_FRAMES)
		return

	position.x += patrol_direction * maxf(shuffle_speed, 0.0) * delta
	if position.x <= patrol_left_x:
		position.x = patrol_left_x
		patrol_direction = 1.0
		pause_time_remaining = maxf(edge_pause_duration, 0.0)
	elif position.x >= patrol_right_x:
		position.x = patrol_right_x
		patrol_direction = -1.0
		pause_time_remaining = maxf(edge_pause_duration, 0.0)

	_update_frame_sequence(delta, MOVE_FRAMES)


func _enter_attacking() -> void:
	state = BossState.ATTACKING
	attack_time = 0.0
	attack_spawned = false
	animation_time = 0.0
	_set_boss_frame(ATTACK_FRAMES[0])


func _update_attacking(delta: float) -> void:
	attack_time += delta
	_update_frame_sequence(delta, ATTACK_FRAMES)

	if not attack_spawned:
		attack_spawned = true
		_spawn_fireball_spread()

	if attack_time >= maxf(attack_pause_duration, 0.0):
		attack_time_remaining = maxf(attack_interval, 0.0)
		_enter_shuffling(false)


func _enter_dying() -> void:
	_clear_fireballs()
	_set_pre_boss_roar_active(false)
	state = BossState.DYING
	death_time = 0.0
	_reset_damage_palette()
	_play_audio_manager_sound("play_boss_death")
	_set_death_sprite_frame(0)


func _update_dying(delta: float) -> void:
	death_time += delta
	var frame := mini(int(death_time / death_frame_duration), DEATH_FRAME_COUNT - 1)
	_set_death_sprite_frame(frame)

	if death_time >= death_frame_duration * DEATH_FRAME_COUNT:
		_enter_dead()


func _enter_dead() -> void:
	state = BossState.DEAD
	visible = false
	set_process(false)
	_spawn_heart_container_reward()


func _spawn_fireball_spread() -> void:
	var projectile_parent := get_parent()
	if projectile_parent == null:
		return

	_play_audio_manager_sound("play_boss_attack")
	var start_position := global_position + mouth_offset
	for fireball_direction in FIREBALL_DIRECTIONS:
		var fireball := FIREBALL_SCRIPT.new()
		fireball.set("flight_speed", fireball_speed)
		fireball.set("projectile_damage_halves", contact_damage_halves)
		projectile_parent.add_child(fireball)
		active_fireballs.append(fireball)
		fireball.call("launch", start_position, fireball_direction)


func _spawn_heart_container_reward() -> void:
	if heart_container_spawned or not drops_heart_container:
		return

	var pickup_parent := _get_or_create_pickup_parent()
	if pickup_parent == null:
		return

	var heart_container := HEART_CONTAINER_PICKUP_SCENE.instantiate() as Node2D
	if heart_container == null:
		return

	heart_container_spawned = true
	heart_container.name = "HeartContainer"
	heart_container.position = heart_container_position
	heart_container.set("pickup_id", heart_container_pickup_id)
	pickup_parent.add_child(heart_container)
	if heart_container.has_method("set_active"):
		heart_container.call("set_active", true)
	_play_audio_manager_sound("play_reward_appears")


func _get_or_create_pickup_parent() -> Node2D:
	var room_node := _find_room_node()
	if room_node == null:
		return get_parent() as Node2D

	var pickup_parent := room_node.get_node_or_null("Pickups") as Node2D
	if pickup_parent != null:
		return pickup_parent

	pickup_parent = Node2D.new()
	pickup_parent.name = "Pickups"
	room_node.add_child(pickup_parent)
	return pickup_parent


func _find_room_node() -> Node:
	var current := get_parent()
	while current != null:
		if current.name == "Room":
			return current
		current = current.get_parent()

	return null


func _clear_fireballs() -> void:
	for fireball in active_fireballs:
		if not is_instance_valid(fireball):
			continue
		if fireball.has_method("despawn"):
			fireball.call("despawn")
		else:
			fireball.queue_free()

	active_fireballs.clear()


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)


func _set_pre_boss_roar_active(is_active: bool) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("set_pre_boss_roar_active"):
		audio_manager.call("set_pre_boss_roar_active", is_active)


func _setup_damage_palette_material() -> void:
	damage_palette_material = ShaderMaterial.new()
	damage_palette_material.shader = DAMAGE_PALETTE_SHADER
	sprite.material = damage_palette_material
	_set_damage_palette_phase(-1)


func _start_hit_invincibility() -> void:
	hit_invincibility_time_remaining = maxf(hit_invincibility_duration, 0.0)
	damage_palette_time = 0.0
	_set_damage_palette_phase(0)


func _reset_damage_palette() -> void:
	hit_invincibility_time_remaining = 0.0
	damage_palette_time = 0.0
	_set_damage_palette_phase(-1)


func _update_damage_palette(delta: float) -> void:
	if hit_invincibility_time_remaining <= 0.0:
		if damage_palette_phase != -1:
			damage_palette_time = 0.0
			_set_damage_palette_phase(-1)
		return

	hit_invincibility_time_remaining = maxf(hit_invincibility_time_remaining - delta, 0.0)
	if hit_invincibility_time_remaining <= 0.0:
		damage_palette_time = 0.0
		_set_damage_palette_phase(-1)
		return

	damage_palette_time += delta
	var frame_duration := maxf(damage_palette_frame_duration, 0.001)
	var phase_index := int(damage_palette_time / frame_duration) % DAMAGE_PALETTE_PHASE_COUNT
	_set_damage_palette_phase(phase_index)


func _set_damage_palette_phase(phase_index: int) -> void:
	if damage_palette_material == null or damage_palette_phase == phase_index:
		return

	damage_palette_phase = phase_index
	if phase_index < 0:
		damage_palette_material.set_shader_parameter("enabled", false)
		return

	damage_palette_material.set_shader_parameter("enabled", true)
	match phase_index:
		0:
			_apply_damage_palette_colors(DAMAGE_GRAY_BROWN, DAMAGE_GRAY_ORANGE, DAMAGE_GRAY_GREEN)
		1:
			_apply_damage_palette_colors(DAMAGE_CYAN_BROWN, DAMAGE_CYAN_ORANGE, DAMAGE_CYAN_GREEN)
		2:
			_apply_damage_palette_colors(DAMAGE_ORANGE_BROWN, DAMAGE_ORANGE_ORANGE, DAMAGE_ORANGE_GREEN)
		_:
			_apply_damage_palette_colors(DAMAGE_BLUE_BROWN, DAMAGE_BLUE_ORANGE, DAMAGE_BLUE_GREEN)


func _apply_damage_palette_colors(brown_color: Color, orange_color: Color, green_color: Color) -> void:
	damage_palette_material.set_shader_parameter("brown_color", brown_color)
	damage_palette_material.set_shader_parameter("orange_color", orange_color)
	damage_palette_material.set_shader_parameter("green_color", green_color)


func _update_frame_sequence(delta: float, frame_indices: Array) -> void:
	if frame_indices.is_empty():
		return

	animation_time += delta * maxf(shuffle_frames_per_second, 0.0)
	var frame_index := int(animation_time) % frame_indices.size()
	_set_boss_frame(int(frame_indices[frame_index]))


func _set_boss_frame(frame_index: int) -> void:
	if sprite.texture != AQUAMENTUS_TEXTURE:
		sprite.texture = AQUAMENTUS_TEXTURE
	sprite.position = Vector2.ZERO
	sprite.flip_h = false
	sprite.flip_v = false
	sprite.rotation = 0.0
	sprite.region_rect = Rect2(
		Vector2(frame_index * BOSS_FRAME_STEP_X, 0),
		BOSS_FRAME_SIZE
	)


func _set_appear_sprite_frame(frame_index: int) -> void:
	if sprite.texture != APPEAR_TEXTURE:
		sprite.texture = APPEAR_TEXTURE
	sprite.position = Vector2.ZERO
	sprite.flip_h = false
	sprite.flip_v = false
	sprite.rotation = 0.0
	sprite.region_rect = Rect2(
		Vector2(frame_index * APPEAR_FRAME_STEP_X, 0),
		APPEAR_FRAME_SIZE
	)


func _set_death_sprite_frame(frame_index: int) -> void:
	if sprite.texture != DEATH_TEXTURE:
		sprite.texture = DEATH_TEXTURE
	sprite.position = Vector2.ZERO
	sprite.flip_h = false
	sprite.flip_v = false
	sprite.rotation = 0.0
	sprite.region_rect = Rect2(
		Vector2(frame_index * DEATH_FRAME_STEP_X, 0),
		DEATH_FRAME_SIZE
	)
