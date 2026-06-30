extends CharacterBody2D

const ROOM_ENEMY_GROUP := "room_enemy"
const GEL_TEXTURE := preload("res://assets/placeholders/gel.png")
const APPEAR_TEXTURE := preload("res://assets/placeholders/enemy_appear_placeholder.png")
const DEATH_TEXTURE := preload("res://assets/placeholders/enemy_death.png")
const GEL_FRAME_SIZE := Vector2i(8, 9)
const GEL_FRAME_STEP_X := 8
const APPEAR_FRAME_SIZE := Vector2i(16, 16)
const APPEAR_FRAME_STEP_X := 17
const APPEAR_FRAME_COUNT := 3
const DEATH_FRAME_SIZE := Vector2i(16, 16)
const DEATH_FRAME_STEP_X := 16
const DEATH_FRAME_COUNT := 4
const REST_FRAME := 0
const HOP_FRAME := 1
const HURT_RECT := Rect2(Vector2(-4.0, -4.0), Vector2(8.0, 8.0))
const GEL_SPRITE_OFFSET := Vector2(0.0, -0.5)
const FULL_SPRITE_OFFSET := Vector2.ZERO
const CARDINAL_DIRECTIONS := [
	Vector2.LEFT,
	Vector2.RIGHT,
	Vector2.UP,
	Vector2.DOWN,
]
const ENEMY_EXIT_BOUNDS_COLLISION_MASK := 4

enum EnemyState {
	HIDDEN,
	APPEARING,
	RESTING,
	HOPPING,
	DYING,
	DEAD,
}

@export var appear_frame_duration := 0.08
@export var death_frame_duration := 0.05
@export var rest_duration_range := Vector2(0.55, 1.4)
@export var hop_distance := 16.0
@export var hop_speed := 96.0
@export var contact_damage_halves := 1
@export var health_units := 1

@onready var sprite: Sprite2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var spawn_position := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var state := EnemyState.HIDDEN
var move_direction := Vector2.ZERO
var rest_time_remaining := 0.0
var hop_distance_remaining := 0.0
var appear_time := 0.0
var death_time := 0.0
var health_units_remaining := 1


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	spawn_position = position
	health_units_remaining = maxi(health_units, 1)
	rng.randomize()
	collision_layer = 0
	collision_mask = 1 | ENEMY_EXIT_BOUNDS_COLLISION_MASK
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	start_hidden()


func start_hidden() -> void:
	state = EnemyState.HIDDEN
	position = spawn_position
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	rest_time_remaining = 0.0
	hop_distance_remaining = 0.0
	appear_time = 0.0
	death_time = 0.0
	visible = false
	_set_collision_enabled(false)
	set_physics_process(false)
	_set_gel_frame(REST_FRAME)


func sleep() -> void:
	start_hidden()


func appear() -> void:
	position = spawn_position
	visible = true
	_set_collision_enabled(true)
	set_physics_process(true)
	_enter_appearing()


func _physics_process(delta: float) -> void:
	match state:
		EnemyState.APPEARING:
			_update_appearing(delta)
		EnemyState.RESTING:
			_update_resting(delta)
		EnemyState.HOPPING:
			_update_hopping(delta)
		EnemyState.DYING:
			_update_dying(delta)


func can_be_hit_by_player_attack() -> bool:
	return visible and (
		state == EnemyState.APPEARING
		or state == EnemyState.RESTING
		or state == EnemyState.HOPPING
	)


func get_player_attack_hurt_rect() -> Rect2:
	return Rect2(global_position + HURT_RECT.position, HURT_RECT.size)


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
	move_direction = Vector2.ZERO
	health_units_remaining = maxi(health_units, 1)
	appear_time = 0.0
	_set_appear_sprite_frame(0)


func _update_appearing(delta: float) -> void:
	appear_time += delta
	var frame := mini(int(appear_time / appear_frame_duration), APPEAR_FRAME_COUNT - 1)
	_set_appear_sprite_frame(frame)

	if appear_time >= appear_frame_duration * APPEAR_FRAME_COUNT:
		_enter_resting()


func _enter_resting() -> void:
	state = EnemyState.RESTING
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	hop_distance_remaining = 0.0
	rest_time_remaining = _get_rest_duration()
	_set_gel_frame(REST_FRAME)


func _update_resting(delta: float) -> void:
	rest_time_remaining -= delta
	if rest_time_remaining <= 0.0:
		_enter_hopping()


func _enter_hopping() -> void:
	state = EnemyState.HOPPING
	velocity = Vector2.ZERO
	move_direction = CARDINAL_DIRECTIONS[rng.randi_range(0, CARDINAL_DIRECTIONS.size() - 1)]
	hop_distance_remaining = maxf(hop_distance, 0.0)
	_set_gel_frame(HOP_FRAME)

	if hop_distance_remaining <= 0.0 or move_direction == Vector2.ZERO:
		_enter_resting()


func _update_hopping(delta: float) -> void:
	var motion_distance := minf(maxf(hop_speed, 0.0) * delta, hop_distance_remaining)
	if motion_distance <= 0.0:
		_enter_resting()
		return

	velocity = move_direction * hop_speed
	var collision := move_and_collide(move_direction * motion_distance)
	if collision != null:
		_enter_resting()
		return

	hop_distance_remaining = maxf(hop_distance_remaining - motion_distance, 0.0)
	_set_gel_frame(HOP_FRAME)

	if hop_distance_remaining <= 0.0:
		_enter_resting()


func _enter_dying() -> void:
	state = EnemyState.DYING
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	rest_time_remaining = 0.0
	hop_distance_remaining = 0.0
	death_time = 0.0
	_set_collision_enabled(false)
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
	move_direction = Vector2.ZERO
	visible = false
	_set_collision_enabled(false)
	set_physics_process(false)


func _get_rest_duration() -> float:
	var min_duration := minf(rest_duration_range.x, rest_duration_range.y)
	var max_duration := maxf(rest_duration_range.x, rest_duration_range.y)
	return rng.randf_range(min_duration, max_duration)


func _set_gel_frame(frame_index: int) -> void:
	if sprite.texture != GEL_TEXTURE:
		sprite.texture = GEL_TEXTURE
	sprite.position = GEL_SPRITE_OFFSET
	sprite.flip_h = false
	sprite.flip_v = false
	rotation = 0.0
	sprite.region_rect = Rect2(
		Vector2(frame_index * GEL_FRAME_STEP_X, 0),
		GEL_FRAME_SIZE
	)


func _set_appear_sprite_frame(frame_index: int) -> void:
	if sprite.texture != APPEAR_TEXTURE:
		sprite.texture = APPEAR_TEXTURE
	sprite.position = FULL_SPRITE_OFFSET
	sprite.flip_h = false
	sprite.flip_v = false
	rotation = 0.0
	sprite.region_rect = Rect2(
		Vector2(frame_index * APPEAR_FRAME_STEP_X, 0),
		APPEAR_FRAME_SIZE
	)


func _set_death_sprite_frame(frame_index: int) -> void:
	if sprite.texture != DEATH_TEXTURE:
		sprite.texture = DEATH_TEXTURE
	sprite.position = FULL_SPRITE_OFFSET
	sprite.flip_h = false
	sprite.flip_v = false
	rotation = 0.0
	sprite.region_rect = Rect2(
		Vector2(frame_index * DEATH_FRAME_STEP_X, 0),
		DEATH_FRAME_SIZE
	)


func _set_collision_enabled(is_enabled: bool) -> void:
	if collision_shape != null:
		collision_shape.disabled = not is_enabled


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
