extends CharacterBody2D

const ROOM_ENEMY_GROUP := "room_enemy"
const STALFOS_TEXTURE := preload("res://assets/placeholders/stalfos_placeholder.png")
const APPEAR_TEXTURE := preload("res://assets/placeholders/enemy_appear_placeholder.png")
const DEATH_TEXTURE := preload("res://assets/placeholders/enemy_death.png")
const KEY_TEXTURE := preload("res://assets/placeholders/key_pickup_placeholder.png")
const SMALL_KEY_PICKUP_SCENE := preload("res://scenes/pickups/small_key_pickup.tscn")
const ENEMY_DROP_TABLE := preload("res://scripts/enemy_drop_table.gd")
const DAMAGE_PALETTE_SHADER := preload("res://shaders/player_damage_palette.gdshader")
const FRAME_SIZE := Vector2i(16, 16)
const FRAME_STEP_X := 17
const FRAME_COUNT := 2
const APPEAR_FRAME_COUNT := 3
const DEATH_FRAME_SIZE := Vector2i(16, 16)
const DEATH_FRAME_STEP_X := 16
const DEATH_FRAME_COUNT := 4
const TILE_SIZE := 16.0
const HURT_RECT := Rect2(Vector2(-8.0, -8.0), Vector2(16.0, 16.0))
const CARDINAL_DIRECTIONS := [
	Vector2.LEFT,
	Vector2.RIGHT,
	Vector2.UP,
	Vector2.DOWN,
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
const ENEMY_EXIT_BOUNDS_COLLISION_MASK := 4

enum EnemyState {
	HIDDEN,
	APPEARING,
	WALKING,
	KNOCKBACK,
	DYING,
	DEAD,
}

@export var appear_frame_duration := 0.08
@export var move_speed := 36.0
@export var travel_blocks_range := Vector2(2.0, 4.0)
@export var walk_frames_per_second := 6.0
@export var death_frame_duration := 0.05
@export var contact_damage_halves := 1
@export var health_units := 2
@export var collision_probe_distance := 2.0
@export var knockback_distance := 18.0
@export var knockback_duration := 0.14
@export var knockback_stun_duration := 0.2
@export var hit_invincibility_duration := 0.25
@export var damage_palette_frame_duration := 0.06
@export var holds_key := false
@export var held_key_offset := Vector2.ZERO
@export var random_drops_enabled := true

@onready var sprite: Sprite2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var spawn_position := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var state := EnemyState.HIDDEN
var move_direction := Vector2.ZERO
var decision_time_remaining := 0.0
var appear_time := 0.0
var walk_time := 0.0
var death_time := 0.0
var knockback_direction := Vector2.ZERO
var knockback_move_time_remaining := 0.0
var knockback_stun_time_remaining := 0.0
var health_units_remaining := 2
var held_key_sprite: Sprite2D
var key_dropped := false
var key_reward_claimed := false
var dropped_key_pickup: Node
var hit_invincibility_time_remaining := 0.0
var damage_palette_time := 0.0
var damage_palette_phase := -1
var damage_palette_material: ShaderMaterial


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	spawn_position = position
	health_units_remaining = maxi(health_units, 1)
	rng.randomize()
	collision_layer = 0
	collision_mask = 1 | ENEMY_EXIT_BOUNDS_COLLISION_MASK
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	_setup_damage_palette_material()
	_setup_held_key_sprite()
	start_hidden()


func start_hidden() -> void:
	state = EnemyState.HIDDEN
	position = spawn_position
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	decision_time_remaining = 0.0
	appear_time = 0.0
	walk_time = 0.0
	_reset_damage_palette()
	visible = false
	_set_held_key_visible(false)
	_set_collision_enabled(false)
	set_physics_process(false)
	_set_stalfos_frame(0)


func sleep() -> void:
	start_hidden()


func appear() -> void:
	position = spawn_position
	visible = true
	_set_held_key_visible(holds_key)
	_set_collision_enabled(true)
	set_physics_process(true)
	_enter_appearing()


func _physics_process(delta: float) -> void:
	_update_damage_palette(delta)

	match state:
		EnemyState.APPEARING:
			_update_appearing(delta)
		EnemyState.WALKING:
			_update_walking(delta)
		EnemyState.KNOCKBACK:
			_update_knockback(delta)
		EnemyState.DYING:
			_update_dying(delta)


func can_be_hit_by_player_attack() -> bool:
	return (
		visible
		and hit_invincibility_time_remaining <= 0.0
		and (
			state == EnemyState.APPEARING
			or state == EnemyState.WALKING
			or state == EnemyState.KNOCKBACK
		)
	)


func get_player_attack_hurt_rect() -> Rect2:
	return Rect2(global_position + HURT_RECT.position, HURT_RECT.size)


func can_damage_player() -> bool:
	return visible and (state == EnemyState.APPEARING or state == EnemyState.WALKING)


func get_player_contact_rect() -> Rect2:
	return get_player_attack_hurt_rect()


func get_player_contact_damage_halves() -> int:
	return contact_damage_halves


func receive_player_attack(attacker: Node, damage_units := 1) -> void:
	if not can_be_hit_by_player_attack():
		return

	health_units_remaining = maxi(health_units_remaining - maxi(damage_units, 1), 0)
	if health_units_remaining <= 0:
		_enter_dying()
		return

	_start_hit_invincibility()
	_enter_knockback(_get_knockback_direction(attacker))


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
		_enter_walking(false)


func _enter_walking(should_reset_health: bool) -> void:
	state = EnemyState.WALKING
	if should_reset_health:
		health_units_remaining = maxi(health_units, 1)
	velocity = Vector2.ZERO
	knockback_direction = Vector2.ZERO
	knockback_move_time_remaining = 0.0
	knockback_stun_time_remaining = 0.0
	_pick_new_direction(false)


func _update_walking(delta: float) -> void:
	decision_time_remaining -= delta
	if move_direction == Vector2.ZERO or decision_time_remaining <= 0.0:
		_pick_new_direction(false)

	velocity = move_direction * move_speed
	var collision := move_and_collide(velocity * delta)
	if collision != null:
		velocity = Vector2.ZERO
		_pick_new_direction(true)

	_update_walk_frame(delta)


func _enter_knockback(direction: Vector2) -> void:
	state = EnemyState.KNOCKBACK
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	decision_time_remaining = 0.0
	knockback_direction = _get_cardinal_direction(direction)
	knockback_move_time_remaining = maxf(knockback_duration, 0.0)
	knockback_stun_time_remaining = knockback_move_time_remaining + maxf(knockback_stun_duration, 0.0)


func _update_knockback(delta: float) -> void:
	knockback_stun_time_remaining = maxf(knockback_stun_time_remaining - delta, 0.0)

	if knockback_move_time_remaining > 0.0 and knockback_direction != Vector2.ZERO:
		var step_duration := minf(delta, knockback_move_time_remaining)
		var knockback_speed := knockback_distance / maxf(knockback_duration, 0.001)
		velocity = knockback_direction * knockback_speed
		var collision := move_and_collide(velocity * step_duration)
		knockback_move_time_remaining = maxf(knockback_move_time_remaining - delta, 0.0)
		if collision != null:
			knockback_move_time_remaining = 0.0
	else:
		velocity = Vector2.ZERO

	if knockback_stun_time_remaining <= 0.0:
		_enter_walking(false)


func _enter_dying() -> void:
	state = EnemyState.DYING
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	death_time = 0.0
	_drop_held_key()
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
	move_direction = Vector2.ZERO
	visible = false
	_set_collision_enabled(false)
	set_physics_process(false)
	_spawn_random_drop()


func _pick_new_direction(avoid_current_direction: bool) -> void:
	var fallback := Vector2.ZERO
	for raw_direction in _get_shuffled_directions():
		var candidate: Vector2 = raw_direction
		if avoid_current_direction and candidate == move_direction:
			continue
		if fallback == Vector2.ZERO:
			fallback = candidate
		if _direction_is_clear(candidate):
			move_direction = candidate
			_reset_decision_timer()
			return

	if fallback == Vector2.ZERO:
		fallback = CARDINAL_DIRECTIONS[rng.randi_range(0, CARDINAL_DIRECTIONS.size() - 1)]

	move_direction = fallback
	_reset_decision_timer()


func _get_shuffled_directions() -> Array:
	var directions := CARDINAL_DIRECTIONS.duplicate()
	for index in range(directions.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var swap_value = directions[index]
		directions[index] = directions[swap_index]
		directions[swap_index] = swap_value
	return directions


func _direction_is_clear(direction: Vector2) -> bool:
	if direction == Vector2.ZERO:
		return false

	return not test_move(global_transform, direction * collision_probe_distance)


func _reset_decision_timer() -> void:
	var min_blocks := minf(travel_blocks_range.x, travel_blocks_range.y)
	var max_blocks := maxf(travel_blocks_range.x, travel_blocks_range.y)
	var travel_blocks := rng.randf_range(min_blocks, max_blocks)
	decision_time_remaining = travel_blocks * TILE_SIZE / maxf(move_speed, 0.001)


func _update_walk_frame(delta: float) -> void:
	walk_time += delta * walk_frames_per_second
	_set_stalfos_frame(int(walk_time) % FRAME_COUNT)


func _set_appear_sprite_frame(frame_index: int) -> void:
	if sprite.texture != APPEAR_TEXTURE:
		sprite.texture = APPEAR_TEXTURE
	sprite.flip_h = false
	sprite.region_rect = Rect2(
		Vector2(frame_index * FRAME_STEP_X, 0),
		FRAME_SIZE
	)


func _set_stalfos_frame(frame_index: int) -> void:
	if sprite.texture != STALFOS_TEXTURE:
		sprite.texture = STALFOS_TEXTURE
	sprite.flip_h = false
	sprite.region_rect = Rect2(
		Vector2(frame_index * FRAME_STEP_X, 0),
		FRAME_SIZE
	)


func _set_death_sprite_frame(frame_index: int) -> void:
	if sprite.texture != DEATH_TEXTURE:
		sprite.texture = DEATH_TEXTURE
	sprite.flip_h = false
	sprite.region_rect = Rect2(
		Vector2(frame_index * DEATH_FRAME_STEP_X, 0),
		DEATH_FRAME_SIZE
	)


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


func _setup_held_key_sprite() -> void:
	held_key_sprite = Sprite2D.new()
	held_key_sprite.name = "HeldKey"
	held_key_sprite.texture = KEY_TEXTURE
	held_key_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held_key_sprite.position = held_key_offset
	held_key_sprite.z_index = 1
	held_key_sprite.visible = false
	add_child(held_key_sprite)


func _set_held_key_visible(is_visible: bool) -> void:
	if held_key_sprite == null:
		return

	held_key_sprite.position = held_key_offset
	held_key_sprite.visible = is_visible and holds_key and not key_dropped and not key_reward_claimed


func _drop_held_key() -> void:
	if not holds_key or key_dropped or key_reward_claimed:
		return

	key_dropped = true
	_set_held_key_visible(false)

	var drop_parent := _get_key_drop_parent()
	if drop_parent == null:
		return

	var key_pickup := SMALL_KEY_PICKUP_SCENE.instantiate() as Node2D
	if key_pickup == null:
		return

	drop_parent.add_child(key_pickup)
	key_pickup.global_position = global_position + held_key_offset
	dropped_key_pickup = key_pickup
	if key_pickup.has_signal("picked_up"):
		key_pickup.connect("picked_up", _on_held_key_picked_up)
	if key_pickup.has_method("set_active"):
		key_pickup.call("set_active", true)
	elif key_pickup is CanvasItem:
		(key_pickup as CanvasItem).visible = true
	_play_audio_manager_sound("play_reward_appears")


func _on_held_key_picked_up() -> void:
	key_reward_claimed = true
	dropped_key_pickup = null


func _spawn_random_drop() -> void:
	if not random_drops_enabled:
		return
	if holds_key:
		return

	ENEMY_DROP_TABLE.spawn_random_drop(self, "Stalfos")


func _get_key_drop_parent() -> Node:
	var parent_node := get_parent()
	if parent_node == null:
		return null
	if parent_node.name.begins_with("Enemies") and parent_node.get_parent() != null:
		return parent_node.get_parent()

	return parent_node


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)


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
		return Vector2.DOWN
	if absf(direction.x) > absf(direction.y):
		return Vector2(1.0 if direction.x > 0.0 else -1.0, 0.0)

	return Vector2(0.0, 1.0 if direction.y > 0.0 else -1.0)


func _set_collision_enabled(is_enabled: bool) -> void:
	if collision_shape != null:
		collision_shape.disabled = not is_enabled
