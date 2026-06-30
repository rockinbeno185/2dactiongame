extends Node2D

const ROOM_ENEMY_GROUP := "room_enemy"
const KEESE_TEXTURE := preload("res://assets/placeholders/keese_placeholder.png")
const APPEAR_TEXTURE := preload("res://assets/placeholders/enemy_appear_placeholder.png")
const DEATH_TEXTURE := preload("res://assets/placeholders/enemy_death.png")
const FRAME_SIZE := Vector2i(16, 16)
const FRAME_STEP_X := 17
const DEATH_FRAME_SIZE := Vector2i(16, 16)
const DEATH_FRAME_STEP_X := 16
const REST_FRAME := 1
const APPEAR_FRAME_COUNT := 3
const DEATH_FRAME_COUNT := 4

enum EnemyState {
	HIDDEN,
	APPEARING,
	RESTING,
	FLYING,
	DYING,
	DEAD,
}

@export var appear_frame_duration := 0.08
@export var death_frame_duration := 0.05
@export var rest_duration_range := Vector2(0.5, 1.5)
@export var flight_duration_range := Vector2(5.4, 7.4)
@export var turn_interval_range := Vector2(0.28, 0.46)
@export var sharp_turn_degrees_range := Vector2(75.0, 145.0)
@export var flight_start_speed := 18.0
@export var flight_speed := 46.0
@export var flight_acceleration_duration := 0.9
@export var flap_start_frames_per_second := 5.0
@export var flap_frames_per_second := 11.0
@export var random_redirect_chance := 0.10
@export var stay_inside_room_bounds := true
@export var room_bounds := Rect2(Vector2(32.0, 32.0), Vector2(192.0, 120.0))
@export var room_edge_padding := 8.0
@export var contact_damage_halves := 1
@export var health_units := 1

@onready var sprite: Sprite2D = $Sprite

var spawn_position := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var state := EnemyState.HIDDEN
var velocity := Vector2.ZERO
var flight_direction := Vector2.RIGHT
var zigzag_side := 1.0
var current_flight_speed := 0.0
var state_time_remaining := 0.0
var turn_time_remaining := 0.0
var appear_time := 0.0
var death_time := 0.0
var flight_time := 0.0
var flap_time := 0.0
var health_units_remaining := 1


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	spawn_position = position
	health_units_remaining = maxi(health_units, 1)
	rng.randomize()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	start_hidden()


func start_hidden() -> void:
	state = EnemyState.HIDDEN
	velocity = Vector2.ZERO
	current_flight_speed = 0.0
	position = spawn_position
	visible = false
	set_process(false)


func sleep() -> void:
	start_hidden()


func appear() -> void:
	position = spawn_position
	visible = true
	set_process(true)
	_enter_appearing()


func _process(delta: float) -> void:
	match state:
		EnemyState.APPEARING:
			_update_appearing(delta)
		EnemyState.RESTING:
			_update_resting(delta)
		EnemyState.FLYING:
			_update_flying(delta)
		EnemyState.DYING:
			_update_dying(delta)


func can_be_hit_by_player_attack() -> bool:
	return (
		visible
		and (
			state == EnemyState.APPEARING
			or state == EnemyState.RESTING
			or state == EnemyState.FLYING
		)
	)


func get_player_attack_hurt_rect() -> Rect2:
	return Rect2(global_position - Vector2(8.0, 8.0), Vector2(16.0, 16.0))


func can_damage_player() -> bool:
	return can_be_hit_by_player_attack()


func get_player_contact_rect() -> Rect2:
	return get_player_attack_hurt_rect()


func get_player_contact_damage_halves() -> int:
	return contact_damage_halves


func receive_player_attack(_attacker: Node, damage_units := 1) -> void:
	if not can_be_hit_by_player_attack():
		return

	health_units_remaining = maxi(health_units_remaining - maxi(damage_units, 1), 0)
	if health_units_remaining <= 0:
		_enter_dying()


func is_defeated() -> bool:
	return state == EnemyState.DEAD


func _enter_appearing() -> void:
	state = EnemyState.APPEARING
	velocity = Vector2.ZERO
	health_units_remaining = maxi(health_units, 1)
	appear_time = 0.0
	_set_sprite_frame(APPEAR_TEXTURE, 0)


func _update_appearing(delta: float) -> void:
	appear_time += delta
	var frame := mini(int(appear_time / appear_frame_duration), APPEAR_FRAME_COUNT - 1)
	_set_sprite_frame(APPEAR_TEXTURE, frame)

	if appear_time >= appear_frame_duration * APPEAR_FRAME_COUNT:
		_enter_resting()


func _enter_resting() -> void:
	state = EnemyState.RESTING
	velocity = Vector2.ZERO
	current_flight_speed = 0.0
	state_time_remaining = rng.randf_range(rest_duration_range.x, rest_duration_range.y)
	_set_sprite_frame(KEESE_TEXTURE, REST_FRAME)


func _update_resting(delta: float) -> void:
	state_time_remaining -= delta
	if state_time_remaining <= 0.0:
		_enter_flying()


func _enter_flying() -> void:
	state = EnemyState.FLYING
	state_time_remaining = rng.randf_range(flight_duration_range.x, flight_duration_range.y)
	turn_time_remaining = 0.0
	flight_time = 0.0
	flap_time = 0.0
	current_flight_speed = flight_start_speed
	zigzag_side = 1.0 if rng.randf() >= 0.5 else -1.0
	flight_direction = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)).normalized()


func _update_flying(delta: float) -> void:
	state_time_remaining -= delta
	turn_time_remaining -= delta
	flight_time += delta

	if turn_time_remaining <= 0.0:
		_pick_next_flight_direction()
		turn_time_remaining = rng.randf_range(turn_interval_range.x, turn_interval_range.y)

	var acceleration_weight := _get_flight_acceleration_weight()
	current_flight_speed = lerpf(flight_start_speed, flight_speed, acceleration_weight)
	velocity = flight_direction * current_flight_speed
	position += velocity * delta
	_keep_inside_room()

	var current_flap_frames_per_second := lerpf(
		flap_start_frames_per_second,
		flap_frames_per_second,
		acceleration_weight
	)
	flap_time += delta * current_flap_frames_per_second
	var frame := int(flap_time) % 2
	_set_sprite_frame(KEESE_TEXTURE, frame)

	if state_time_remaining <= 0.0:
		_enter_resting()


func _enter_dying() -> void:
	state = EnemyState.DYING
	velocity = Vector2.ZERO
	current_flight_speed = 0.0
	death_time = 0.0
	_play_audio_manager_sound("play_enemy_death")
	_set_death_sprite_frame(0)


func _update_dying(delta: float) -> void:
	death_time += delta
	var frame := mini(int(death_time / death_frame_duration), DEATH_FRAME_COUNT - 1)
	_set_death_sprite_frame(frame)

	if death_time >= death_frame_duration * DEATH_FRAME_COUNT:
		_enter_dead()


func _enter_dead() -> void:
	state = EnemyState.DEAD
	velocity = Vector2.ZERO
	current_flight_speed = 0.0
	visible = false
	set_process(false)


func _pick_next_flight_direction() -> void:
	if rng.randf() < random_redirect_chance:
		flight_direction = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)).normalized()
		return

	zigzag_side *= -1.0
	var turn_degrees := rng.randf_range(sharp_turn_degrees_range.x, sharp_turn_degrees_range.y)
	flight_direction = flight_direction.rotated(deg_to_rad(turn_degrees) * zigzag_side).normalized()


func _get_flight_acceleration_weight() -> float:
	if flight_acceleration_duration <= 0.0:
		return 1.0

	var weight := clampf(flight_time / flight_acceleration_duration, 0.0, 1.0)
	return weight * weight * (3.0 - 2.0 * weight)


func _keep_inside_room() -> void:
	if not stay_inside_room_bounds:
		return

	var min_position := room_bounds.position + Vector2.ONE * room_edge_padding
	var max_position := room_bounds.position + room_bounds.size - Vector2.ONE * room_edge_padding
	var corrected_position := Vector2(
		clampf(position.x, min_position.x, max_position.x),
		clampf(position.y, min_position.y, max_position.y)
	)

	if corrected_position == position:
		return

	position = corrected_position
	var room_center := room_bounds.position + room_bounds.size * 0.5
	var direction_to_center := (room_center - position).normalized()
	if direction_to_center == Vector2.ZERO:
		direction_to_center = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)).normalized()

	flight_direction = direction_to_center.rotated(rng.randf_range(-0.5, 0.5)).normalized()


func _set_sprite_frame(texture: Texture2D, frame_index: int) -> void:
	if sprite.texture != texture:
		sprite.texture = texture

	sprite.region_rect = Rect2(
		Vector2(frame_index * FRAME_STEP_X, 0),
		FRAME_SIZE
	)


func _set_death_sprite_frame(frame_index: int) -> void:
	if sprite.texture != DEATH_TEXTURE:
		sprite.texture = DEATH_TEXTURE

	sprite.region_rect = Rect2(
		Vector2(frame_index * DEATH_FRAME_STEP_X, 0),
		DEATH_FRAME_SIZE
	)


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
