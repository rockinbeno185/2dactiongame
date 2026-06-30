extends CharacterBody2D

signal retreated(wallmaster: Node)
signal defeated(wallmaster: Node)
signal capture_finished(wallmaster: Node)

const ROOM_ENEMY_GROUP := "room_enemy"
const WALLMASTER_TEXTURE := preload("res://assets/placeholders/wallmaster.png")
const DEATH_TEXTURE := preload("res://assets/placeholders/enemy_death.png")
const ENEMY_DROP_TABLE := preload("res://scripts/enemy_drop_table.gd")
const FRAME_SIZE := Vector2i(16, 16)
const FRAME_STEP_X := 17
const FRAME_COUNT := 2
const DEATH_FRAME_SIZE := Vector2i(16, 16)
const DEATH_FRAME_STEP_X := 16
const DEATH_FRAME_COUNT := 4
const HURT_RECT := Rect2(Vector2(-8.0, -8.0), Vector2(16.0, 16.0))
const DAMAGE_PALETTE_PHASE_COUNT := 4
const DAMAGE_FLASH_COLORS := [
	Color.WHITE,
	Color(0.72, 1.0, 1.0),
	Color(1.0, 0.76, 0.45),
	Color(0.66, 0.66, 1.0),
]

enum EnemyState {
	HIDDEN,
	EMERGING,
	PAUSING,
	RETURNING,
	KNOCKBACK,
	DYING,
	DEAD,
	CAPTURING,
}

@export var move_speed := 44.0
@export var travel_tiles := 2.5
@export var pause_duration := 0.22
@export var hand_frames_per_second := 5.0
@export var death_frame_duration := 0.05
@export var contact_damage_halves := 1
@export var health_units := 2
@export var knockback_distance := 18.0
@export var knockback_duration := 0.14
@export var knockback_stun_duration := 0.12
@export var capture_speed := 112.0
@export var capture_clear_y := -24.0
@export var random_drops_enabled := true
@export var hit_flash_duration := 0.28
@export var damage_palette_frame_duration := 0.06

@onready var sprite: Sprite2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var state := EnemyState.HIDDEN
var wall_start_position := Vector2.ZERO
var outward_direction := Vector2.DOWN
var distance_from_wall := 0.0
var max_travel_distance := 40.0
var pause_time_remaining := 0.0
var animation_time := 0.0
var death_time := 0.0
var health_units_remaining := 2
var knockback_direction := Vector2.ZERO
var knockback_move_time_remaining := 0.0
var knockback_stun_time_remaining := 0.0
var state_after_knockback := EnemyState.RETURNING
var captured_player: Node2D
var capture_reported := false
var hit_flash_time_remaining := 0.0
var damage_palette_time := 0.0


func _ready() -> void:
	health_units_remaining = maxi(health_units, 1)
	collision_layer = 0
	collision_mask = 0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.modulate = Color.WHITE
	_set_collision_enabled(false)
	sleep()


func sleep() -> void:
	remove_from_group(ROOM_ENEMY_GROUP)
	state = EnemyState.HIDDEN
	velocity = Vector2.ZERO
	visible = false
	captured_player = null
	capture_reported = false
	distance_from_wall = 0.0
	pause_time_remaining = 0.0
	animation_time = 0.0
	death_time = 0.0
	_reset_damage_palette()
	knockback_direction = Vector2.ZERO
	knockback_move_time_remaining = 0.0
	knockback_stun_time_remaining = 0.0
	_set_collision_enabled(false)
	set_physics_process(false)
	_set_wallmaster_frame(0)


func spawn_from_wall(start_position: Vector2, direction: Vector2) -> void:
	wall_start_position = start_position
	outward_direction = _get_cardinal_direction(direction)
	if outward_direction == Vector2.ZERO:
		outward_direction = Vector2.DOWN

	max_travel_distance = maxf(travel_tiles, 0.25) * 16.0
	distance_from_wall = 0.0
	position = wall_start_position
	velocity = Vector2.ZERO
	health_units_remaining = maxi(health_units, 1)
	_reset_damage_palette()
	captured_player = null
	capture_reported = false
	state = EnemyState.EMERGING
	visible = true
	_set_collision_enabled(true)
	add_to_group(ROOM_ENEMY_GROUP)
	set_physics_process(true)
	_set_wallmaster_frame(0)


func _physics_process(delta: float) -> void:
	_update_damage_palette(delta)

	match state:
		EnemyState.EMERGING:
			_update_straight_motion(delta, 1.0)
		EnemyState.PAUSING:
			_update_pausing(delta)
		EnemyState.RETURNING:
			_update_straight_motion(delta, -1.0)
		EnemyState.KNOCKBACK:
			_update_knockback(delta)
		EnemyState.DYING:
			_update_dying(delta)
		EnemyState.CAPTURING:
			_update_capturing(delta)

	if visible and state != EnemyState.DYING:
		_update_hand_animation(delta)


func can_be_hit_by_player_attack() -> bool:
	return visible and (
		state == EnemyState.EMERGING
		or state == EnemyState.PAUSING
		or state == EnemyState.RETURNING
		or state == EnemyState.KNOCKBACK
	)


func get_player_attack_hurt_rect() -> Rect2:
	return Rect2(global_position + HURT_RECT.position, HURT_RECT.size)


func can_damage_player() -> bool:
	return can_be_hit_by_player_attack()


func get_player_contact_rect() -> Rect2:
	return get_player_attack_hurt_rect()


func get_player_contact_damage_halves() -> int:
	return contact_damage_halves


func handle_player_contact(player: Node) -> bool:
	if not can_damage_player():
		return false
	if player == null or not player.has_method("begin_wallmaster_capture"):
		return false

	if bool(player.call("begin_wallmaster_capture", self)):
		_enter_capturing(player as Node2D)
		return true

	return false


func receive_player_attack(attacker: Node, damage_units := 1) -> void:
	if not can_be_hit_by_player_attack():
		return

	health_units_remaining = maxi(health_units_remaining - maxi(damage_units, 1), 0)
	if health_units_remaining <= 0:
		_enter_dying()
		return

	_start_damage_palette_cycle()
	_enter_knockback(_get_knockback_direction(attacker))


func is_defeated() -> bool:
	return state == EnemyState.DEAD


func is_available_for_spawn() -> bool:
	return state == EnemyState.HIDDEN or state == EnemyState.DEAD


func is_active_in_pool() -> bool:
	return visible and not is_available_for_spawn()


func _update_straight_motion(delta: float, direction_scale: float) -> void:
	var step_distance := maxf(move_speed, 0.0) * delta
	if step_distance <= 0.0:
		return

	if direction_scale > 0.0:
		step_distance = minf(step_distance, max_travel_distance - distance_from_wall)
	else:
		step_distance = minf(step_distance, distance_from_wall)

	position += outward_direction * direction_scale * step_distance
	distance_from_wall += direction_scale * step_distance
	distance_from_wall = clampf(distance_from_wall, 0.0, max_travel_distance)
	velocity = outward_direction * direction_scale * maxf(move_speed, 0.0)

	if direction_scale > 0.0 and distance_from_wall >= max_travel_distance:
		_enter_pausing()
	elif direction_scale < 0.0 and distance_from_wall <= 0.0:
		_enter_retreated()


func _enter_pausing() -> void:
	state = EnemyState.PAUSING
	velocity = Vector2.ZERO
	pause_time_remaining = maxf(pause_duration, 0.0)


func _update_pausing(delta: float) -> void:
	velocity = Vector2.ZERO
	pause_time_remaining = maxf(pause_time_remaining - delta, 0.0)
	if pause_time_remaining <= 0.0:
		_enter_returning()


func _enter_returning() -> void:
	state = EnemyState.RETURNING
	velocity = Vector2.ZERO


func _enter_retreated() -> void:
	retreated.emit(self)
	sleep()


func _enter_knockback(direction: Vector2) -> void:
	if state == EnemyState.KNOCKBACK:
		return

	state_after_knockback = state
	state = EnemyState.KNOCKBACK
	velocity = Vector2.ZERO
	knockback_direction = _get_cardinal_direction(direction)
	knockback_move_time_remaining = maxf(knockback_duration, 0.0)
	knockback_stun_time_remaining = knockback_move_time_remaining + maxf(knockback_stun_duration, 0.0)


func _update_knockback(delta: float) -> void:
	knockback_stun_time_remaining = maxf(knockback_stun_time_remaining - delta, 0.0)

	if knockback_move_time_remaining > 0.0 and knockback_direction != Vector2.ZERO:
		var step_duration := minf(delta, knockback_move_time_remaining)
		var knockback_speed := knockback_distance / maxf(knockback_duration, 0.001)
		position += knockback_direction * knockback_speed * step_duration
		knockback_move_time_remaining = maxf(knockback_move_time_remaining - delta, 0.0)
		_update_distance_from_wall()
		if distance_from_wall <= 0.0:
			_enter_retreated()
			return

	if knockback_stun_time_remaining <= 0.0:
		if state_after_knockback == EnemyState.EMERGING and distance_from_wall < max_travel_distance:
			state = EnemyState.EMERGING
		else:
			_enter_returning()


func _enter_dying() -> void:
	state = EnemyState.DYING
	velocity = Vector2.ZERO
	death_time = 0.0
	_reset_damage_palette()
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
	visible = false
	remove_from_group(ROOM_ENEMY_GROUP)
	_set_collision_enabled(false)
	set_physics_process(false)
	_spawn_random_drop()
	defeated.emit(self)


func _enter_capturing(player: Node2D) -> void:
	state = EnemyState.CAPTURING
	velocity = Vector2.UP * capture_speed
	captured_player = player
	capture_reported = false
	if captured_player != null:
		global_position = captured_player.global_position
		if captured_player.has_method("set_wallmaster_capture_position"):
			captured_player.call("set_wallmaster_capture_position", global_position)


func _update_capturing(delta: float) -> void:
	position += Vector2.UP * maxf(capture_speed, 0.0) * delta
	velocity = Vector2.UP * maxf(capture_speed, 0.0)

	if captured_player != null and captured_player.has_method("set_wallmaster_capture_position"):
		captured_player.call("set_wallmaster_capture_position", global_position)

	if not capture_reported and global_position.y <= capture_clear_y:
		capture_reported = true
		capture_finished.emit(self)


func _update_distance_from_wall() -> void:
	distance_from_wall = (position - wall_start_position).dot(outward_direction)


func _spawn_random_drop() -> void:
	if not random_drops_enabled:
		return

	ENEMY_DROP_TABLE.spawn_random_drop(self, "Wallmaster")


func _update_hand_animation(delta: float) -> void:
	animation_time += delta * maxf(hand_frames_per_second, 0.001)
	_set_wallmaster_frame(int(animation_time) % FRAME_COUNT)


func _set_wallmaster_frame(frame_index: int) -> void:
	if sprite.texture != WALLMASTER_TEXTURE:
		sprite.texture = WALLMASTER_TEXTURE
	sprite.position = Vector2.ZERO
	sprite.flip_h = false
	sprite.flip_v = false
	sprite.rotation = _get_sprite_rotation_for_direction(outward_direction)
	sprite.region_rect = Rect2(
		Vector2(clampi(frame_index, 0, FRAME_COUNT - 1) * FRAME_STEP_X, 0),
		FRAME_SIZE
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


func _get_sprite_rotation_for_direction(direction: Vector2) -> float:
	if direction == Vector2.UP:
		return PI
	if direction == Vector2.RIGHT:
		return -PI * 0.5
	if direction == Vector2.LEFT:
		return PI * 0.5

	return 0.0


func _start_damage_palette_cycle() -> void:
	hit_flash_time_remaining = maxf(hit_flash_duration, 0.0)
	damage_palette_time = 0.0
	_apply_damage_palette_phase(0)


func _reset_damage_palette() -> void:
	hit_flash_time_remaining = 0.0
	damage_palette_time = 0.0
	if sprite != null:
		sprite.modulate = Color.WHITE


func _update_damage_palette(delta: float) -> void:
	if hit_flash_time_remaining <= 0.0:
		if sprite != null and sprite.modulate != Color.WHITE:
			sprite.modulate = Color.WHITE
		return

	hit_flash_time_remaining = maxf(hit_flash_time_remaining - delta, 0.0)
	if hit_flash_time_remaining <= 0.0:
		_reset_damage_palette()
		return

	damage_palette_time += delta
	var frame_duration := maxf(damage_palette_frame_duration, 0.001)
	var phase_index := int(damage_palette_time / frame_duration) % DAMAGE_PALETTE_PHASE_COUNT
	_apply_damage_palette_phase(phase_index)


func _apply_damage_palette_phase(phase_index: int) -> void:
	if sprite == null:
		return

	sprite.modulate = DAMAGE_FLASH_COLORS[clampi(phase_index, 0, DAMAGE_FLASH_COLORS.size() - 1)]


func _get_knockback_direction(attacker: Node) -> Vector2:
	var direction := Vector2.ZERO
	if attacker != null:
		var attack_facing = attacker.get("attack_facing")
		if attack_facing is Vector2:
			direction = attack_facing

		var attacker_2d := attacker as Node2D
		if direction.length_squared() <= 0.01 and attacker_2d != null:
			direction = global_position - attacker_2d.global_position

	return _get_cardinal_direction(direction)


func _get_cardinal_direction(direction: Vector2) -> Vector2:
	if direction.length_squared() <= 0.01:
		return Vector2.ZERO
	if absf(direction.x) > absf(direction.y):
		return Vector2(1.0 if direction.x > 0.0 else -1.0, 0.0)

	return Vector2(0.0, 1.0 if direction.y > 0.0 else -1.0)


func _set_collision_enabled(is_enabled: bool) -> void:
	if collision_shape != null:
		collision_shape.disabled = not is_enabled


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
