extends CharacterBody2D

signal health_changed(current_halves: int, max_halves: int)
signal died

@export var speed: float = 72.0
@export var corner_correction_distance := 6.0
@export var attack_frame_duration: float = 0.06
@export var max_health_halves := 6
@export var contact_damage_cooldown := 1.5
@export var damage_knockback_distance := 40.0
@export var damage_knockback_duration := 0.22
@export var damage_palette_frame_duration := 0.08
@export var secondary_item_use_duration := 0.18
@export var bomb_placement_distance := 16.0
@export var arrow_launch_distance := 16.0
@export var inventory_state_path := NodePath("/root/InventoryState")

const HERO_ATLAS := preload("res://assets/placeholders/hero_basic_movement.png")
const ATTACK_ATLAS := preload("res://assets/placeholders/woodsword_attack_sprites.png")
const ITEM_USE_ATLAS := preload("res://assets/placeholders/link_use_item.png")
const ITEM_GET_ATLAS := preload("res://assets/placeholders/item_pickup_pose.png")
const ENEMY_DEATH_TEXTURE := preload("res://assets/placeholders/enemy_death.png")
const DAMAGE_PALETTE_SHADER := preload("res://shaders/player_damage_palette.gdshader")
const SWORD_BEAM_SCRIPT := preload("res://scripts/sword_beam.gd")
const BOMB_SCRIPT := preload("res://scripts/bomb.gd")
const ARROW_SCRIPT := preload("res://scripts/arrow.gd")
const ROOM_ENEMY_GROUP := "room_enemy"
const PLAYER_GROUP := "player"
const SECONDARY_ITEM_BOMB := "bomb"
const SECONDARY_ITEM_BOW := "bow"
const WALK_FRAME_SIZE := Vector2i(16, 16)
const WALK_FRAMES_PER_SECOND := 8.0
const WALK_SPRITE_POSITION := Vector2(0.0, -7.0)
const ITEM_USE_FRAME_SIZE := Vector2i(18, 19)
const ITEM_USE_SPRITE_POSITION := Vector2(0.0, -7.5)
const ITEM_GET_SPRITE_POSITION := Vector2(0.0, -8.0)
const ITEM_GET_HELD_ITEM_POSITION := Vector2(0.0, -26.0)
const BOMB_PLACEMENT_ORIGIN_OFFSET := Vector2(0.0, -8.0)
const DEATH_POOF_FRAME_SIZE := Vector2i(16, 16)
const DEATH_POOF_FRAME_STEP_X := 16
const DEATH_SPIN_DIRECTIONS := [
	Vector2.DOWN,
	Vector2.RIGHT,
	Vector2.UP,
	Vector2.LEFT,
]
const PLAYER_HURT_RECT := Rect2(Vector2(-5.0, -14.0), Vector2(10.0, 14.0))
const DAMAGE_PALETTE_PHASE_COUNT := 4
const PLAYER_ONLY_SOLID_COLLISION_MASK := 2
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
const DEATH_MONO_BROWN := Color.BLACK
const DEATH_MONO_ORANGE := Color.WHITE
const DEATH_MONO_GREEN := Color(148.0 / 255.0, 148.0 / 255.0, 148.0 / 255.0)
const ATTACK_HITBOX_EMPTY := Rect2(Vector2.ZERO, Vector2.ZERO)
const ATTACK_HITBOX_UP_RECTS := [
	ATTACK_HITBOX_EMPTY,
	Rect2(Vector2(-3.0, -28.0), Vector2(6.0, 18.0)),
	Rect2(Vector2(-3.0, -27.0), Vector2(6.0, 17.0)),
	Rect2(Vector2(-5.0, -22.0), Vector2(10.0, 8.0)),
]
const ATTACK_HITBOX_DOWN_RECTS := [
	ATTACK_HITBOX_EMPTY,
	Rect2(Vector2(-3.0, 0.0), Vector2(6.0, 14.0)),
	Rect2(Vector2(-4.0, 0.0), Vector2(8.0, 12.0)),
	Rect2(Vector2(-6.0, -1.0), Vector2(12.0, 8.0)),
]
const ATTACK_HITBOX_RIGHT_RECTS := [
	ATTACK_HITBOX_EMPTY,
	Rect2(Vector2(8.0, -9.0), Vector2(13.0, 5.0)),
	Rect2(Vector2(8.0, -8.0), Vector2(13.0, 5.0)),
	Rect2(Vector2(8.0, -7.0), Vector2(10.0, 6.0)),
]
const ATTACK_DOWN_RECTS := [
	Rect2(1.0, 2.0, 16.0, 15.0),
	Rect2(18.0, 2.0, 16.0, 27.0),
	Rect2(35.0, 2.0, 15.0, 23.0),
	Rect2(53.0, 2.0, 13.0, 19.0),
]
const ATTACK_RIGHT_RECTS := [
	Rect2(1.0, 33.0, 15.0, 15.0),
	Rect2(18.0, 33.0, 27.0, 15.0),
	Rect2(46.0, 33.0, 23.0, 15.0),
	Rect2(70.0, 32.0, 19.0, 16.0),
]
const ATTACK_UP_RECTS := [
	Rect2(1.0, 64.0, 16.0, 16.0),
	Rect2(18.0, 52.0, 16.0, 28.0),
	Rect2(37.0, 53.0, 12.0, 27.0),
	Rect2(54.0, 61.0, 12.0, 19.0),
]

@onready var sprite: Sprite2D = $Sprite

var last_facing := Vector2.DOWN
var animation_time := 0.0
var controls_enabled := true
var scripted_input := Vector2.ZERO
var is_attacking := false
var attack_time := 0.0
var attack_frame_index := 0
var attack_facing := Vector2.DOWN
var attack_was_pressed := false
var attack_hit_targets := []
var is_using_secondary_item := false
var secondary_item_time := 0.0
var secondary_item_facing := Vector2.DOWN
var secondary_item_was_pressed := false
var health_halves := 6
var contact_damage_cooldown_remaining := 0.0
var damage_knockback_time_remaining := 0.0
var damage_knockback_direction := Vector2.ZERO
var damage_knockback_speed := 0.0
var damage_palette_time := 0.0
var damage_palette_phase := -1
var damage_palette_material: ShaderMaterial
var death_sequence_active := false
var death_monochrome_enabled := false
var wallmaster_capture_active := false
var menu_paused := false
var item_get_pose_active := false
var item_get_held_sprite: Sprite2D
var debug_invincibility_enabled := false
var side_scroller_lane_enabled := false
var side_scroller_lane_y := 0.0
var side_scroller_ladder_rect := Rect2()

func _ready() -> void:
	add_to_group(PLAYER_GROUP)
	collision_mask |= PLAYER_ONLY_SOLID_COLLISION_MASK
	health_halves = max_health_halves
	sprite.texture = HERO_ATLAS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	item_get_held_sprite = _create_item_get_held_sprite()
	_setup_damage_palette_material()
	_update_walk_sprite(Vector2.ZERO, 0.0)
	health_changed.emit(health_halves, max_health_halves)


func _physics_process(delta: float) -> void:
	if wallmaster_capture_active:
		velocity = Vector2.ZERO
		_update_contact_damage_cooldown(delta)
		return

	if death_sequence_active:
		velocity = Vector2.ZERO
		_update_contact_damage_cooldown(delta)
		return

	if menu_paused:
		velocity = Vector2.ZERO
		return

	var attack_pressed := is_attack_button_pressed()
	var secondary_item_pressed := is_secondary_item_button_pressed()

	_update_contact_damage_cooldown(delta)

	if damage_knockback_time_remaining > 0.0:
		_update_damage_knockback(delta)
	elif is_attacking:
		velocity = Vector2.ZERO
		_update_attack(delta)
	elif is_using_secondary_item:
		velocity = Vector2.ZERO
		_update_secondary_item_use(delta)
	elif controls_enabled:
		if attack_pressed and not attack_was_pressed and try_attack():
			velocity = Vector2.ZERO
		elif secondary_item_pressed and not secondary_item_was_pressed and try_use_secondary_item():
			velocity = Vector2.ZERO
		else:
			var input_vector := _read_cardinal_input()
			_move_with_corner_correction(input_vector, delta)
			_apply_side_scroller_lane()
			_update_walk_sprite(input_vector, delta)
	else:
		velocity = Vector2.ZERO
		_update_walk_sprite(scripted_input, delta)

	_apply_enemy_contact_damage()

	attack_was_pressed = attack_pressed
	secondary_item_was_pressed = secondary_item_pressed


func set_controls_enabled(is_enabled: bool) -> void:
	if death_sequence_active and is_enabled:
		return
	if wallmaster_capture_active and is_enabled:
		return

	controls_enabled = is_enabled
	if controls_enabled:
		scripted_input = Vector2.ZERO
	else:
		velocity = Vector2.ZERO
		_cancel_attack()
		_cancel_secondary_item_use()


func set_menu_paused(is_paused: bool) -> void:
	menu_paused = is_paused
	if menu_paused:
		velocity = Vector2.ZERO
		_cancel_attack()
		_cancel_secondary_item_use()


func set_scripted_walk_direction(direction: Vector2) -> void:
	scripted_input = direction
	if direction != Vector2.ZERO:
		last_facing = direction


func set_side_scroller_lane(is_enabled: bool, lane_y := 0.0, ladder_rect := Rect2()) -> void:
	side_scroller_lane_enabled = is_enabled
	side_scroller_lane_y = lane_y
	side_scroller_ladder_rect = ladder_rect
	if side_scroller_lane_enabled and not _is_inside_side_scroller_ladder():
		position.y = side_scroller_lane_y


func try_attack() -> bool:
	if (
		death_sequence_active
		or wallmaster_capture_active
		or not controls_enabled
		or is_attacking
		or is_using_secondary_item
		or damage_knockback_time_remaining > 0.0
	):
		return false

	_start_attack()
	return true


func is_attack_locked() -> bool:
	return wallmaster_capture_active or is_attacking or is_using_secondary_item


func is_attack_button_pressed() -> bool:
	return Input.is_action_pressed("attack")


func is_secondary_item_button_pressed() -> bool:
	return Input.is_action_pressed("secondary_item")


func try_use_secondary_item() -> bool:
	if (
		death_sequence_active
		or wallmaster_capture_active
		or not controls_enabled
		or is_attacking
		or is_using_secondary_item
		or damage_knockback_time_remaining > 0.0
	):
		return false
	if get_parent() == null:
		return false

	var selected_item := _get_selected_secondary_item()
	match selected_item:
		SECONDARY_ITEM_BOMB:
			if not _spend_bomb():
				return false

			_start_secondary_item_use()
			_spawn_bomb()
			return true
		SECONDARY_ITEM_BOW:
			if not _spend_arrow_rupee():
				return false

			_start_secondary_item_use()
			_spawn_arrow()
			return true

	return false


func get_health_halves() -> int:
	return health_halves


func get_max_health_halves() -> int:
	return max_health_halves


func add_heart_container(container_halves := 2, should_heal := true) -> bool:
	if death_sequence_active or wallmaster_capture_active:
		return false
	if container_halves <= 0:
		return false

	max_health_halves += container_halves
	if should_heal:
		health_halves = max_health_halves
	else:
		health_halves = mini(health_halves, max_health_halves)

	health_changed.emit(health_halves, max_health_halves)
	return true


func heal_halves(healing_halves := 2) -> bool:
	if death_sequence_active or wallmaster_capture_active:
		return false
	if healing_halves <= 0:
		return false

	health_halves = mini(health_halves + healing_halves, max_health_halves)
	health_changed.emit(health_halves, max_health_halves)
	return true


func restore_full_health() -> bool:
	if death_sequence_active or wallmaster_capture_active:
		return false

	health_halves = max_health_halves
	health_changed.emit(health_halves, max_health_halves)
	return true


func has_full_health() -> bool:
	return health_halves == max_health_halves


func is_damage_recoiling() -> bool:
	return damage_knockback_time_remaining > 0.0


func is_invincible() -> bool:
	return contact_damage_cooldown_remaining > 0.0


func is_debug_invincibility_enabled() -> bool:
	return debug_invincibility_enabled


func set_debug_invincibility_enabled(is_enabled: bool) -> void:
	debug_invincibility_enabled = is_enabled


func toggle_debug_invincibility() -> bool:
	set_debug_invincibility_enabled(not debug_invincibility_enabled)
	return debug_invincibility_enabled


func is_dead_or_dying() -> bool:
	return death_sequence_active


func is_wallmaster_captured() -> bool:
	return wallmaster_capture_active


func get_player_projectile_hurt_rect() -> Rect2:
	return _get_player_hurt_rect()


func is_blocking_projectile(projectile_direction: Vector2) -> bool:
	if (
		death_sequence_active
		or wallmaster_capture_active
		or is_attacking
		or is_using_secondary_item
		or damage_knockback_time_remaining > 0.0
	):
		return false

	var cardinal_direction := _get_cardinal_direction(projectile_direction)
	if cardinal_direction == Vector2.ZERO or last_facing == Vector2.ZERO:
		return false

	return last_facing == -cardinal_direction


func begin_item_get_pose(held_texture: Texture2D, held_region_rect := Rect2()) -> void:
	if death_sequence_active or wallmaster_capture_active:
		return

	_cancel_attack()
	_cancel_secondary_item_use()
	velocity = Vector2.ZERO
	last_facing = Vector2.DOWN
	item_get_pose_active = true
	sprite.texture = ITEM_GET_ATLAS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = false
	sprite.flip_h = false
	sprite.position = ITEM_GET_SPRITE_POSITION
	if item_get_held_sprite != null:
		item_get_held_sprite.position = ITEM_GET_HELD_ITEM_POSITION
	_configure_item_get_held_sprite(held_texture, held_region_rect)


func begin_custom_hold_pose(
	pose_texture: Texture2D,
	held_texture: Texture2D,
	held_region_rect := Rect2(),
	held_sprite_position := ITEM_GET_HELD_ITEM_POSITION,
	pose_sprite_position := WALK_SPRITE_POSITION
) -> void:
	if death_sequence_active or wallmaster_capture_active:
		return

	_cancel_attack()
	_cancel_secondary_item_use()
	velocity = Vector2.ZERO
	last_facing = Vector2.DOWN
	item_get_pose_active = true
	sprite.texture = pose_texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = false
	sprite.flip_h = false
	sprite.position = pose_sprite_position
	if item_get_held_sprite != null:
		item_get_held_sprite.position = held_sprite_position
	_configure_item_get_held_sprite(held_texture, held_region_rect)


func set_item_get_held_region(held_region_rect: Rect2) -> void:
	if item_get_held_sprite == null or not item_get_held_sprite.visible:
		return

	item_get_held_sprite.region_enabled = held_region_rect.size != Vector2.ZERO
	if item_get_held_sprite.region_enabled:
		item_get_held_sprite.region_rect = held_region_rect


func end_item_get_pose() -> void:
	if not item_get_pose_active:
		return

	item_get_pose_active = false
	if item_get_held_sprite != null:
		item_get_held_sprite.visible = false
		item_get_held_sprite.position = ITEM_GET_HELD_ITEM_POSITION
	_set_walk_sprite_frame(Vector2.DOWN, 0)


func is_item_get_pose_active() -> bool:
	return item_get_pose_active


func take_damage(damage_halves: int, _source: Node = null) -> bool:
	if wallmaster_capture_active:
		return false
	if damage_halves <= 0 or health_halves <= 0:
		return false
	if contact_damage_cooldown_remaining > 0.0:
		return false

	_play_audio_manager_sound("play_player_damage")
	if debug_invincibility_enabled:
		_start_damage_response(_source)
		health_changed.emit(health_halves, max_health_halves)
		return true

	health_halves = maxi(health_halves - damage_halves, 0)
	if health_halves <= 0:
		_start_death_response()
		health_changed.emit(health_halves, max_health_halves)
		died.emit()
		return true

	_start_damage_response(_source)
	health_changed.emit(health_halves, max_health_halves)
	return true


func begin_wallmaster_capture(_captor: Node = null) -> bool:
	if death_sequence_active or wallmaster_capture_active:
		return false

	_cancel_attack()
	_cancel_secondary_item_use()
	wallmaster_capture_active = true
	controls_enabled = false
	menu_paused = false
	scripted_input = Vector2.ZERO
	velocity = Vector2.ZERO
	damage_knockback_time_remaining = 0.0
	damage_knockback_speed = 0.0
	damage_knockback_direction = Vector2.ZERO
	contact_damage_cooldown_remaining = 0.0
	damage_palette_time = 0.0
	last_facing = Vector2.DOWN
	_set_damage_palette_phase(-1)
	_set_walk_sprite_frame(Vector2.DOWN, 0)
	return true


func set_wallmaster_capture_position(capture_position: Vector2) -> void:
	if not wallmaster_capture_active:
		return

	global_position = capture_position
	velocity = Vector2.ZERO
	_set_walk_sprite_frame(Vector2.DOWN, 0)


func end_wallmaster_capture() -> void:
	if not wallmaster_capture_active:
		return

	wallmaster_capture_active = false
	velocity = Vector2.ZERO
	_set_damage_palette_phase(-1)
	_set_walk_sprite_frame(Vector2.DOWN, 0)


func begin_death_flash(duration: float) -> void:
	if not death_sequence_active:
		_start_death_response()

	death_monochrome_enabled = false
	contact_damage_cooldown_remaining = maxf(duration, 0.0)
	damage_palette_time = 0.0
	_set_damage_palette_phase(0)
	_set_walk_sprite_frame(Vector2.DOWN, 0)


func begin_death_spin() -> void:
	death_monochrome_enabled = false
	contact_damage_cooldown_remaining = 0.0
	damage_palette_time = 0.0
	_set_damage_palette_phase(-1)


func set_death_spin_step(step_index: int) -> void:
	var direction: Vector2 = DEATH_SPIN_DIRECTIONS[posmod(step_index, DEATH_SPIN_DIRECTIONS.size())]
	_set_walk_sprite_frame(direction, 0)


func set_death_monochrome_enabled(is_enabled: bool) -> void:
	death_monochrome_enabled = is_enabled
	if damage_palette_material == null:
		return

	if is_enabled:
		damage_palette_phase = -2
		damage_palette_material.set_shader_parameter("enabled", true)
		_apply_damage_palette_colors(DEATH_MONO_BROWN, DEATH_MONO_ORANGE, DEATH_MONO_GREEN)
	else:
		_set_damage_palette_phase(-1)


func set_death_poof_frame(frame_index: int) -> void:
	sprite.texture = ENEMY_DEATH_TEXTURE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.region_rect = Rect2(
		Vector2(frame_index * DEATH_POOF_FRAME_STEP_X, 0),
		DEATH_POOF_FRAME_SIZE
	)
	sprite.position = WALK_SPRITE_POSITION
	sprite.flip_h = false


func hide_after_death_poof() -> void:
	visible = false


func _create_item_get_held_sprite() -> Sprite2D:
	var held_sprite := Sprite2D.new()
	held_sprite.name = "ItemGetHeldItem"
	held_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held_sprite.centered = true
	held_sprite.region_enabled = true
	held_sprite.position = ITEM_GET_HELD_ITEM_POSITION
	held_sprite.z_index = 1
	held_sprite.visible = false
	add_child(held_sprite)
	return held_sprite


func _configure_item_get_held_sprite(held_texture: Texture2D, held_region_rect: Rect2) -> void:
	if item_get_held_sprite == null:
		return

	item_get_held_sprite.texture = held_texture
	item_get_held_sprite.region_enabled = held_region_rect.size != Vector2.ZERO
	if item_get_held_sprite.region_enabled:
		item_get_held_sprite.region_rect = held_region_rect
	item_get_held_sprite.visible = held_texture != null


func _setup_damage_palette_material() -> void:
	damage_palette_material = ShaderMaterial.new()
	damage_palette_material.shader = DAMAGE_PALETTE_SHADER
	sprite.material = damage_palette_material
	_set_damage_palette_phase(-1)


func _start_damage_response(source: Node) -> void:
	_cancel_attack()
	_cancel_secondary_item_use()

	damage_knockback_direction = _get_damage_knockback_direction(source)
	if (
		damage_knockback_direction != Vector2.ZERO
		and damage_knockback_distance > 0.0
		and damage_knockback_duration > 0.0
	):
		damage_knockback_time_remaining = damage_knockback_duration
		damage_knockback_speed = damage_knockback_distance / damage_knockback_duration
	else:
		damage_knockback_time_remaining = 0.0
		damage_knockback_speed = 0.0

	contact_damage_cooldown_remaining = maxf(contact_damage_cooldown, damage_knockback_time_remaining)
	damage_palette_time = 0.0
	_set_damage_palette_phase(0)
	_update_walk_sprite(Vector2.ZERO, 0.0)


func _start_death_response() -> void:
	_cancel_attack()
	_cancel_secondary_item_use()
	wallmaster_capture_active = false
	death_sequence_active = true
	death_monochrome_enabled = false
	controls_enabled = false
	menu_paused = false
	scripted_input = Vector2.ZERO
	velocity = Vector2.ZERO
	damage_knockback_time_remaining = 0.0
	damage_knockback_speed = 0.0
	damage_knockback_direction = Vector2.ZERO
	contact_damage_cooldown_remaining = 0.0
	damage_palette_time = 0.0
	last_facing = Vector2.DOWN
	_set_walk_sprite_frame(Vector2.DOWN, 0)


func _get_damage_knockback_direction(source: Node) -> Vector2:
	var direction := Vector2.ZERO
	var source_2d := source as Node2D
	if source_2d != null:
		direction = global_position - source_2d.global_position

	if direction.length_squared() <= 0.01 and source != null:
		var source_velocity = source.get("velocity")
		if source_velocity is Vector2:
			direction = source_velocity

	if direction.length_squared() <= 0.01:
		direction = -last_facing

	return _get_cardinal_direction(direction)


func _get_cardinal_direction(direction: Vector2) -> Vector2:
	if direction.length_squared() <= 0.01:
		return Vector2.ZERO
	if absf(direction.x) > absf(direction.y):
		return Vector2(1.0 if direction.x > 0.0 else -1.0, 0.0)

	return Vector2(0.0, 1.0 if direction.y > 0.0 else -1.0)


func _update_damage_knockback(delta: float) -> void:
	var step_duration := minf(delta, damage_knockback_time_remaining)
	var motion := damage_knockback_direction * damage_knockback_speed * step_duration
	velocity = damage_knockback_direction * damage_knockback_speed
	_update_walk_sprite(Vector2.ZERO, 0.0)

	var collision := move_and_collide(motion)
	damage_knockback_time_remaining = maxf(damage_knockback_time_remaining - delta, 0.0)
	if collision != null:
		damage_knockback_time_remaining = 0.0

	if damage_knockback_time_remaining <= 0.0:
		velocity = Vector2.ZERO


func _move_with_corner_correction(input_vector: Vector2, delta: float) -> void:
	velocity = input_vector * speed
	if input_vector == Vector2.ZERO:
		return

	var motion := velocity * delta
	if not test_move(global_transform, motion):
		move_and_collide(motion)
		return

	if _try_corner_correction(motion, input_vector):
		return

	move_and_collide(motion)


func _try_corner_correction(motion: Vector2, input_vector: Vector2) -> bool:
	if corner_correction_distance <= 0.0:
		return false

	var correction_offsets: Array[Vector2] = []
	if input_vector.x != 0.0:
		correction_offsets = [Vector2.UP, Vector2.DOWN]
	elif input_vector.y != 0.0:
		correction_offsets = [Vector2.LEFT, Vector2.RIGHT]
	else:
		return false

	var max_steps := int(ceil(corner_correction_distance))
	for step in range(1, max_steps + 1):
		for direction in correction_offsets:
			var correction := direction * float(step)
			var corrected_transform := global_transform.translated(correction)
			if test_move(corrected_transform, Vector2.ZERO):
				continue
			if test_move(corrected_transform, motion):
				continue

			global_position += correction
			move_and_collide(motion)
			return true

	return false


func _read_cardinal_input() -> Vector2:
	var horizontal := int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	var vertical := int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up"))

	if horizontal != 0 and vertical != 0:
		vertical = 0

	if side_scroller_lane_enabled:
		if horizontal != 0:
			return Vector2(horizontal, 0.0)
		if vertical != 0 and _is_inside_side_scroller_ladder():
			return Vector2(0.0, vertical)
		return Vector2.ZERO

	return Vector2(horizontal, vertical)


func _apply_side_scroller_lane() -> void:
	if not side_scroller_lane_enabled:
		return
	if _is_inside_side_scroller_ladder():
		position.y = clampf(
			position.y,
			side_scroller_ladder_rect.position.y,
			maxf(side_scroller_ladder_rect.end.y, side_scroller_lane_y)
		)
		return

	position.y = side_scroller_lane_y


func _is_inside_side_scroller_ladder() -> bool:
	return (
		position.x >= side_scroller_ladder_rect.position.x
		and position.x <= side_scroller_ladder_rect.end.x
		and position.y >= side_scroller_ladder_rect.position.y
		and position.y <= side_scroller_ladder_rect.end.y
	)


func _update_walk_sprite(input_vector: Vector2, delta: float) -> void:
	var is_moving := input_vector != Vector2.ZERO

	if is_moving:
		last_facing = input_vector
		animation_time += delta
	else:
		animation_time = 0.0

	var frame_offset := 0
	if is_moving:
		frame_offset = int(animation_time * WALK_FRAMES_PER_SECOND) % 2

	_set_walk_sprite_frame(last_facing, frame_offset)


func _set_walk_sprite_frame(facing: Vector2, frame_offset: int) -> void:
	if facing != Vector2.ZERO:
		last_facing = facing

	var base_frame := 0
	sprite.texture = HERO_ATLAS
	sprite.region_enabled = true
	sprite.position = WALK_SPRITE_POSITION
	sprite.flip_h = false

	if last_facing.y < 0.0:
		base_frame = 4
	elif last_facing.x != 0.0:
		base_frame = 2
		sprite.flip_h = last_facing.x < 0.0

	sprite.region_rect = Rect2(
		Vector2((base_frame + clampi(frame_offset, 0, 1)) * WALK_FRAME_SIZE.x, 0),
		WALK_FRAME_SIZE
	)


func _start_attack() -> void:
	velocity = Vector2.ZERO
	is_attacking = true
	attack_time = 0.0
	attack_frame_index = 0
	attack_facing = last_facing
	attack_hit_targets.clear()
	animation_time = 0.0
	_update_attack_sprite()
	var sword_beam_spawned := has_full_health() and _spawn_sword_beam()
	if sword_beam_spawned:
		_play_audio_manager_sound("play_sword_beam")
	else:
		_play_audio_manager_sound("play_sword_swing")
	_apply_attack_hits()


func _update_attack(delta: float) -> void:
	attack_time += delta

	var attack_frames := _get_attack_frame_rects()
	var attack_duration := attack_frame_duration * float(attack_frames.size())
	if attack_time >= attack_duration:
		_finish_attack()
		return

	attack_frame_index = mini(int(attack_time / attack_frame_duration), attack_frames.size() - 1)
	_update_attack_sprite()
	_apply_attack_hits()


func _finish_attack() -> void:
	is_attacking = false
	attack_time = 0.0
	attack_frame_index = 0
	_update_walk_sprite(Vector2.ZERO, 0.0)


func _cancel_attack() -> void:
	if not is_attacking:
		return

	_finish_attack()


func _get_attack_frame_rects() -> Array:
	if attack_facing.y < 0.0:
		return ATTACK_UP_RECTS
	if attack_facing.x != 0.0:
		return ATTACK_RIGHT_RECTS

	return ATTACK_DOWN_RECTS


func _spawn_sword_beam() -> bool:
	var beam_parent := get_parent()
	if beam_parent == null:
		return false

	var beam = SWORD_BEAM_SCRIPT.new()
	beam_parent.add_child(beam)
	beam.call("launch", _get_sword_beam_start_position(), attack_facing, self)
	return true


func _get_sword_beam_start_position() -> Vector2:
	if attack_facing.y < 0.0:
		return global_position + Vector2(0.0, -18.0)
	if attack_facing.y > 0.0:
		return global_position + Vector2(0.0, 2.0)
	if attack_facing.x < 0.0:
		return global_position + Vector2(-9.0, -7.0)

	return global_position + Vector2(9.0, -7.0)


func _start_secondary_item_use() -> void:
	velocity = Vector2.ZERO
	is_using_secondary_item = true
	secondary_item_time = 0.0
	secondary_item_facing = last_facing
	if secondary_item_facing == Vector2.ZERO:
		secondary_item_facing = Vector2.DOWN
	animation_time = 0.0
	_update_secondary_item_sprite()


func _update_secondary_item_use(delta: float) -> void:
	secondary_item_time += delta
	if secondary_item_time >= secondary_item_use_duration:
		_finish_secondary_item_use()
		return

	_update_secondary_item_sprite()


func _finish_secondary_item_use() -> void:
	is_using_secondary_item = false
	secondary_item_time = 0.0
	_update_walk_sprite(Vector2.ZERO, 0.0)


func _cancel_secondary_item_use() -> void:
	if not is_using_secondary_item:
		return

	_finish_secondary_item_use()


func _spawn_bomb() -> void:
	var bomb_parent := get_parent()
	if bomb_parent == null:
		return

	var bomb = BOMB_SCRIPT.new()
	bomb_parent.add_child(bomb)
	bomb.call("place", _get_bomb_placement_position(), self)
	_play_audio_manager_sound("play_set_down_bomb")


func _spawn_arrow() -> void:
	var arrow_parent := get_parent()
	if arrow_parent == null:
		return

	var arrow = ARROW_SCRIPT.new()
	arrow_parent.add_child(arrow)
	arrow.call("launch", _get_arrow_start_position(), secondary_item_facing, self)


func _get_bomb_placement_position() -> Vector2:
	var facing := last_facing
	if facing == Vector2.ZERO:
		facing = Vector2.DOWN

	return global_position + BOMB_PLACEMENT_ORIGIN_OFFSET + facing * bomb_placement_distance


func _get_arrow_start_position() -> Vector2:
	var facing := secondary_item_facing
	if facing == Vector2.ZERO:
		facing = Vector2.DOWN

	return global_position + BOMB_PLACEMENT_ORIGIN_OFFSET + facing * arrow_launch_distance


func _get_selected_secondary_item() -> String:
	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null or not inventory.has_method("get_selected_secondary_item"):
		return ""

	return str(inventory.call("get_selected_secondary_item"))


func _spend_bomb() -> bool:
	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null:
		push_warning(name + " could not find InventoryState.")
		return false
	if inventory.has_method("spend_bombs"):
		return bool(inventory.call("spend_bombs", 1))

	if not inventory.has_method("get_bombs") or not inventory.has_method("add_bombs"):
		push_warning(name + " could not spend bombs from InventoryState.")
		return false

	var current_bombs := int(inventory.call("get_bombs"))
	if current_bombs < 1:
		return false

	inventory.call("add_bombs", -1)
	return true


func _spend_arrow_rupee() -> bool:
	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null:
		push_warning(name + " could not find InventoryState.")
		return false
	if inventory.has_method("spend_rupees"):
		return bool(inventory.call("spend_rupees", 1))

	if not inventory.has_method("get_rupees") or not inventory.has_method("add_rupees"):
		push_warning(name + " could not spend rupees from InventoryState.")
		return false

	var current_rupees := int(inventory.call("get_rupees"))
	if current_rupees < 1:
		return false

	inventory.call("add_rupees", -1)
	return true


func _get_attack_hit_rect() -> Rect2:
	var local_hitbox := _get_attack_frame_hit_rect()
	if attack_facing.y < 0.0:
		local_hitbox = ATTACK_HITBOX_UP_RECTS[attack_frame_index] as Rect2
	elif attack_facing.x < 0.0:
		local_hitbox = Rect2(
			Vector2(-local_hitbox.position.x - local_hitbox.size.x, local_hitbox.position.y),
			local_hitbox.size
		)

	return Rect2(global_position + local_hitbox.position, local_hitbox.size)


func _get_attack_frame_hit_rect() -> Rect2:
	if attack_facing.y < 0.0:
		return ATTACK_HITBOX_UP_RECTS[attack_frame_index] as Rect2
	if attack_facing.y > 0.0:
		return ATTACK_HITBOX_DOWN_RECTS[attack_frame_index] as Rect2

	return ATTACK_HITBOX_RIGHT_RECTS[attack_frame_index] as Rect2


func _get_player_hurt_rect() -> Rect2:
	return Rect2(global_position + PLAYER_HURT_RECT.position, PLAYER_HURT_RECT.size)


func _update_contact_damage_cooldown(delta: float) -> void:
	if contact_damage_cooldown_remaining > 0.0:
		contact_damage_cooldown_remaining = maxf(contact_damage_cooldown_remaining - delta, 0.0)

	_update_damage_palette(delta)


func _update_damage_palette(delta: float) -> void:
	if death_monochrome_enabled:
		return

	if contact_damage_cooldown_remaining <= 0.0:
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


func _apply_enemy_contact_damage() -> void:
	if not controls_enabled or not visible or contact_damage_cooldown_remaining > 0.0:
		return

	var player_rect := _get_player_hurt_rect()
	for enemy in get_tree().get_nodes_in_group(ROOM_ENEMY_GROUP):
		if not enemy.has_method("can_damage_player"):
			continue
		if not enemy.has_method("get_player_contact_rect"):
			continue
		if not enemy.has_method("get_player_contact_damage_halves"):
			continue
		if not bool(enemy.call("can_damage_player")):
			continue

		var enemy_rect = enemy.call("get_player_contact_rect")
		if player_rect.intersects(enemy_rect, true):
			if enemy.has_method("handle_player_contact") and bool(enemy.call("handle_player_contact", self)):
				return
			take_damage(int(enemy.call("get_player_contact_damage_halves")), enemy)
			return


func _apply_attack_hits() -> void:
	var attack_rect := _get_attack_hit_rect()
	if attack_rect.size == Vector2.ZERO:
		return

	for enemy in get_tree().get_nodes_in_group(ROOM_ENEMY_GROUP):
		if attack_hit_targets.has(enemy):
			continue
		if not enemy.has_method("can_be_hit_by_player_attack"):
			continue
		if not enemy.has_method("get_player_attack_hurt_rect"):
			continue
		if not enemy.has_method("receive_player_attack"):
			continue
		if not bool(enemy.call("can_be_hit_by_player_attack")):
			continue

		var enemy_rect = enemy.call("get_player_attack_hurt_rect")
		if attack_rect.intersects(enemy_rect, true):
			attack_hit_targets.append(enemy)
			enemy.call("receive_player_attack", self)


func _update_attack_sprite() -> void:
	var attack_frames := _get_attack_frame_rects()
	var frame_rect := attack_frames[attack_frame_index] as Rect2
	var flip_for_left := attack_facing.x < 0.0

	sprite.texture = ATTACK_ATLAS
	sprite.region_rect = frame_rect
	sprite.flip_h = flip_for_left
	sprite.position = WALK_SPRITE_POSITION + _get_attack_frame_offset(frame_rect, flip_for_left)


func _update_secondary_item_sprite() -> void:
	var frame_index := 0
	var flip_for_left := false
	if secondary_item_facing.y < 0.0:
		frame_index = 2
	elif secondary_item_facing.x != 0.0:
		frame_index = 1
		flip_for_left = secondary_item_facing.x < 0.0

	sprite.texture = ITEM_USE_ATLAS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(frame_index * ITEM_USE_FRAME_SIZE.x, 0), ITEM_USE_FRAME_SIZE)
	sprite.flip_h = flip_for_left
	sprite.position = ITEM_USE_SPRITE_POSITION


func _get_attack_frame_offset(frame_rect: Rect2, flip_for_left: bool) -> Vector2:
	var offset := Vector2.ZERO

	if attack_facing.y < 0.0:
		offset.y = 8.0 - frame_rect.size.y * 0.5
	elif attack_facing.y > 0.0:
		offset.y = frame_rect.size.y * 0.5 - 8.0
	else:
		offset.x = frame_rect.size.x * 0.5 - 8.0
		offset.y = frame_rect.size.y * 0.5 - 8.0
		if flip_for_left:
			offset.x *= -1.0

	return offset


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
