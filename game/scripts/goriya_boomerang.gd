extends CharacterBody2D

signal returned(projectile: Node)

const ENEMY_PROJECTILE_GROUP := "enemy_projectile"
const PLAYER_GROUP := "player"
const GORIYA_TEXTURE := preload("res://assets/placeholders/goriya_boomerang_placeholder.png")
const BOOMERANG_FRAME_RECTS := [
	Rect2(96.0, 0.0, 8.0, 8.0),
	Rect2(104.0, 0.0, 8.0, 8.0),
	Rect2(112.0, 0.0, 8.0, 8.0),
	Rect2(96.0, 9.0, 8.0, 8.0),
	Rect2(104.0, 9.0, 8.0, 8.0),
	Rect2(112.0, 9.0, 8.0, 8.0),
	Rect2(120.0, 9.0, 8.0, 8.0),
]
const BOOMERANG_FRAME_COUNT := 7
const TILE_SIZE := 16.0
const HIT_SIZE := Vector2(8.0, 8.0)

enum ProjectileState {
	OUTBOUND,
	PAUSING,
	RETURNING,
}

@export var flight_speed := 96.0
@export var return_speed := 112.0
@export var outward_tiles := 4.0
@export var pause_duration := 0.12
@export var spin_frames_per_second := 12.0
@export var projectile_damage_halves := 2
@export var catch_radius := 6.0

var owner_goriya: Node2D
var direction := Vector2.RIGHT
var state := ProjectileState.OUTBOUND
var outward_distance_remaining := 0.0
var pause_time_remaining := 0.0
var spin_time := 0.0
var sprite: Sprite2D
var collision_shape: CollisionShape2D


func _ready() -> void:
	add_to_group(ENEMY_PROJECTILE_GROUP)
	z_index = 12
	collision_layer = 0
	collision_mask = 1
	_setup_sprite()
	_setup_collision_shape()
	set_physics_process(true)


func launch(owner: Node2D, start_position: Vector2, launch_direction: Vector2) -> void:
	owner_goriya = owner
	global_position = start_position
	direction = _get_cardinal_direction(launch_direction)
	state = ProjectileState.OUTBOUND
	outward_distance_remaining = maxf(outward_tiles, 0.0) * TILE_SIZE
	pause_time_remaining = 0.0
	spin_time = 0.0
	_update_spin_frame(0)


func get_projectile_hit_rect() -> Rect2:
	return Rect2(global_position - HIT_SIZE * 0.5, HIT_SIZE)


func is_returning() -> bool:
	return state == ProjectileState.RETURNING


func despawn() -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	_update_spin(delta)

	match state:
		ProjectileState.OUTBOUND:
			_update_outbound(delta)
		ProjectileState.PAUSING:
			_update_pausing(delta)
		ProjectileState.RETURNING:
			_update_returning(delta)


func _update_outbound(delta: float) -> void:
	var motion_distance := minf(flight_speed * delta, outward_distance_remaining)
	if motion_distance > 0.0:
		var collision := move_and_collide(direction * motion_distance)
		outward_distance_remaining = maxf(outward_distance_remaining - motion_distance, 0.0)
		if collision != null:
			_begin_returning()
			return

	_apply_player_hit()
	if state != ProjectileState.OUTBOUND:
		return

	if outward_distance_remaining <= 0.0:
		state = ProjectileState.PAUSING
		pause_time_remaining = maxf(pause_duration, 0.0)


func _update_pausing(delta: float) -> void:
	pause_time_remaining = maxf(pause_time_remaining - delta, 0.0)
	_apply_player_hit()

	if pause_time_remaining <= 0.0 and state == ProjectileState.PAUSING:
		_begin_returning()


func _update_returning(delta: float) -> void:
	if owner_goriya == null or not is_instance_valid(owner_goriya):
		queue_free()
		return

	var to_owner := owner_goriya.global_position - global_position
	if to_owner.length() <= catch_radius:
		_finish_return()
		return

	var step_distance := minf(return_speed * delta, maxf(to_owner.length() - catch_radius, 0.0))
	if step_distance > 0.0:
		global_position += to_owner.normalized() * step_distance

	_apply_player_hit()

	if is_instance_valid(owner_goriya) and global_position.distance_to(owner_goriya.global_position) <= catch_radius:
		_finish_return()


func _begin_returning() -> void:
	state = ProjectileState.RETURNING
	outward_distance_remaining = 0.0
	pause_time_remaining = 0.0


func _finish_return() -> void:
	returned.emit(self)
	queue_free()


func _apply_player_hit() -> void:
	var player := _find_player()
	if player == null:
		return

	var player_rect := _get_player_rect(player)
	if player_rect.size == Vector2.ZERO:
		return
	if not get_projectile_hit_rect().intersects(player_rect, true):
		return

	if _player_blocks_with_shield(player):
		_begin_returning()
		return

	if player.has_method("take_damage"):
		player.call("take_damage", projectile_damage_halves, self)

	_begin_returning()


func _find_player() -> Node:
	for node in get_tree().get_nodes_in_group(PLAYER_GROUP):
		if node is Node:
			return node

	return null


func _get_player_rect(player: Node) -> Rect2:
	if player.has_method("get_player_projectile_hurt_rect"):
		var rect = player.call("get_player_projectile_hurt_rect")
		if rect is Rect2:
			return rect

	var player_2d := player as Node2D
	if player_2d == null:
		return Rect2()

	return Rect2(player_2d.global_position - HIT_SIZE * 0.5, HIT_SIZE)


func _player_blocks_with_shield(player: Node) -> bool:
	if state != ProjectileState.OUTBOUND:
		return false
	if not player.has_method("is_blocking_projectile"):
		return false

	return bool(player.call("is_blocking_projectile", direction))


func _setup_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = GORIYA_TEXTURE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.region_enabled = true
	add_child(sprite)


func _setup_collision_shape() -> void:
	var shape := RectangleShape2D.new()
	shape.size = HIT_SIZE
	collision_shape = CollisionShape2D.new()
	collision_shape.name = "CollisionShape2D"
	collision_shape.shape = shape
	add_child(collision_shape)


func _update_spin(delta: float) -> void:
	spin_time += delta * spin_frames_per_second
	_update_spin_frame(int(spin_time) % BOOMERANG_FRAME_COUNT)


func _update_spin_frame(frame_index: int) -> void:
	if sprite == null:
		return

	sprite.rotation = 0.0
	sprite.flip_h = false
	sprite.flip_v = false
	sprite.region_rect = BOOMERANG_FRAME_RECTS[posmod(frame_index, BOOMERANG_FRAME_COUNT)]


func _get_cardinal_direction(input_direction: Vector2) -> Vector2:
	if input_direction.length_squared() <= 0.01:
		return Vector2.RIGHT
	if absf(input_direction.x) > absf(input_direction.y):
		return Vector2(1.0 if input_direction.x > 0.0 else -1.0, 0.0)

	return Vector2(0.0, 1.0 if input_direction.y > 0.0 else -1.0)
