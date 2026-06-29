extends CharacterBody2D

const ENEMY_PROJECTILE_GROUP := "enemy_projectile"
const PLAYER_GROUP := "player"
const AQUAMENTUS_TEXTURE := preload("res://assets/placeholders/aquamentus_placeholder.png")
const FIREBALL_FRAME_SIZE := Vector2i(8, 10)
const FIREBALL_START := Vector2i(100, 3)
const FIREBALL_FRAME_STEP_X := 9
const FIREBALL_FRAME_COUNT := 4
const HIT_SIZE := Vector2(8.0, 8.0)

@export var flight_speed := 84.0
@export var max_lifetime := 4.0
@export var animation_frames_per_second := 12.0
@export var projectile_damage_halves := 1
@export var room_bounds := Rect2(Vector2.ZERO, Vector2(256.0, 176.0))
@export var offscreen_padding := 16.0

var direction := Vector2.LEFT
var lifetime := 0.0
var animation_time := 0.0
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


func launch(start_position: Vector2, launch_direction: Vector2) -> void:
	global_position = start_position
	if launch_direction.length_squared() > 0.01:
		direction = launch_direction.normalized()
	else:
		direction = Vector2.LEFT

	lifetime = 0.0
	animation_time = 0.0
	_update_fireball_frame(0)


func get_projectile_hit_rect() -> Rect2:
	return Rect2(global_position - HIT_SIZE * 0.5, HIT_SIZE)


func despawn() -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	lifetime += delta
	if lifetime >= max_lifetime:
		queue_free()
		return

	_update_animation(delta)

	var collision := move_and_collide(direction * maxf(flight_speed, 0.0) * delta)
	if collision != null:
		queue_free()
		return

	_apply_player_hit()
	if not _is_inside_live_bounds():
		queue_free()


func _setup_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = AQUAMENTUS_TEXTURE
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


func _update_animation(delta: float) -> void:
	animation_time += delta * maxf(animation_frames_per_second, 0.0)
	_update_fireball_frame(int(animation_time) % FIREBALL_FRAME_COUNT)


func _update_fireball_frame(frame_index: int) -> void:
	if sprite == null:
		return

	sprite.region_rect = Rect2(
		Vector2(FIREBALL_START.x + frame_index * FIREBALL_FRAME_STEP_X, FIREBALL_START.y),
		FIREBALL_FRAME_SIZE
	)


func _apply_player_hit() -> void:
	var player := _find_player()
	if player == null:
		return

	var player_rect := _get_player_rect(player)
	if player_rect.size == Vector2.ZERO:
		return
	if not get_projectile_hit_rect().intersects(player_rect, true):
		return

	if _player_blocks_with_large_shield(player):
		queue_free()
		return

	if player.has_method("take_damage"):
		player.call("take_damage", projectile_damage_halves, self)

	queue_free()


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


func _player_blocks_with_large_shield(player: Node) -> bool:
	if not player.has_method("is_blocking_projectile"):
		return false
	if not bool(player.call("is_blocking_projectile", direction)):
		return false
	if player.has_method("has_large_shield"):
		return bool(player.call("has_large_shield"))

	var inventory := get_node_or_null("/root/InventoryState")
	if inventory != null and inventory.has_method("has_large_shield"):
		return bool(inventory.call("has_large_shield"))

	return false


func _is_inside_live_bounds() -> bool:
	var padded_bounds := room_bounds.grow(offscreen_padding)
	return padded_bounds.has_point(position)
