extends CharacterBody2D

const ROOM_ENEMY_GROUP := "room_enemy"
const PLAYER_GROUP := "player"
const BLADE_TRAP_GROUP := "blade_trap"
const BLADE_TRAP_TEXTURE := preload("res://assets/placeholders/blade_trap_placeholder.png")
const HURT_RECT := Rect2(Vector2(-8.0, -8.0), Vector2(16.0, 16.0))
const HALF_SIZE := 8.0
const FULL_SIZE := 16.0
const ENEMY_EXIT_BOUNDS_COLLISION_MASK := 4

enum TrapState {
	HIDDEN,
	IDLE,
	ATTACKING,
	RETRACTING,
}

@export var attack_speed := 144.0
@export var retract_speed := 48.0
@export var contact_damage_halves := 1
@export var room_bounds := Rect2(Vector2.ZERO, Vector2(256.0, 176.0))
@export var solid_collision_mask := 1 | ENEMY_EXIT_BOUNDS_COLLISION_MASK
@export var movement_probe_step := 2.0
@export var solid_probe_step := 4.0
@export var collision_query_shrink := 0.5
@export var player_body_name := "Player"

@onready var sprite: Sprite2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var spawn_position := Vector2.ZERO
var state := TrapState.HIDDEN
var move_direction := Vector2.ZERO
var collision_query_shape: Shape2D


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	add_to_group(BLADE_TRAP_GROUP)
	spawn_position = position
	collision_layer = 0
	collision_mask = 0
	sprite.texture = BLADE_TRAP_TEXTURE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.region_enabled = false
	collision_query_shape = _make_collision_query_shape()
	start_hidden()


func start_hidden() -> void:
	state = TrapState.HIDDEN
	position = spawn_position
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	visible = false
	_set_collision_shape_disabled(true)
	set_physics_process(false)


func sleep() -> void:
	start_hidden()


func appear() -> void:
	position = spawn_position
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO
	visible = true
	_set_collision_shape_disabled(false)
	set_physics_process(true)
	_enter_idle()


func _physics_process(delta: float) -> void:
	match state:
		TrapState.IDLE:
			_update_idle()
		TrapState.ATTACKING:
			_update_attacking(delta)
		TrapState.RETRACTING:
			_update_retracting(delta)


func can_be_hit_by_player_attack() -> bool:
	return false


func get_player_attack_hurt_rect() -> Rect2:
	return get_player_contact_rect()


func receive_player_attack(_attacker: Node, _damage_units := 1) -> void:
	pass


func can_damage_player() -> bool:
	return visible and state != TrapState.HIDDEN


func get_player_contact_rect() -> Rect2:
	return Rect2(global_position + HURT_RECT.position, HURT_RECT.size)


func get_player_contact_damage_halves() -> int:
	return contact_damage_halves


func _enter_idle() -> void:
	state = TrapState.IDLE
	velocity = Vector2.ZERO
	move_direction = Vector2.ZERO


func _update_idle() -> void:
	var trigger_direction := _get_trigger_direction()
	if trigger_direction == Vector2.ZERO:
		return

	move_direction = trigger_direction
	state = TrapState.ATTACKING


func _update_attacking(delta: float) -> void:
	velocity = move_direction * maxf(attack_speed, 0.0)
	if _move_until_blocked(velocity.length() * delta):
		_enter_retracting()


func _enter_retracting() -> void:
	state = TrapState.RETRACTING
	velocity = -move_direction * maxf(retract_speed, 0.0)


func _update_retracting(delta: float) -> void:
	var to_spawn := spawn_position - position
	var remaining_distance := to_spawn.length()
	var travel_distance := maxf(retract_speed, 0.0) * delta

	if remaining_distance <= travel_distance or remaining_distance <= 0.01:
		position = spawn_position
		_enter_idle()
		return

	position += to_spawn.normalized() * travel_distance
	velocity = to_spawn.normalized() * maxf(retract_speed, 0.0)


func _get_trigger_direction() -> Vector2:
	var player_rect := _get_player_rect()
	if player_rect.size == Vector2.ZERO:
		return Vector2.ZERO

	var trap_center := global_position
	var player_center := player_rect.get_center()
	var delta_to_player := player_center - trap_center
	var horizontal_match := (
		player_rect.position.y <= trap_center.y
		and player_rect.end.y >= trap_center.y
		and absf(delta_to_player.x) > 0.01
	)
	var vertical_match := (
		player_rect.position.x <= trap_center.x
		and player_rect.end.x >= trap_center.x
		and absf(delta_to_player.y) > 0.01
	)

	if horizontal_match and vertical_match:
		if absf(delta_to_player.x) >= absf(delta_to_player.y):
			vertical_match = false
		else:
			horizontal_match = false

	if horizontal_match:
		var horizontal_direction := Vector2.RIGHT if delta_to_player.x > 0.0 else Vector2.LEFT
		if _axis_path_is_clear(horizontal_direction, player_rect):
			return horizontal_direction

	if vertical_match:
		var vertical_direction := Vector2.DOWN if delta_to_player.y > 0.0 else Vector2.UP
		if _axis_path_is_clear(vertical_direction, player_rect):
			return vertical_direction

	return Vector2.ZERO


func _axis_path_is_clear(direction: Vector2, player_rect: Rect2) -> bool:
	var path_distance := maxf(_axis_distance_to_rect(direction, player_rect) - HALF_SIZE, 0.0)
	if path_distance <= 0.0:
		return true

	var step := maxf(solid_probe_step, 1.0)
	var current_distance := step
	while current_distance < path_distance:
		if _solid_overlaps_at_global(global_position + direction * current_distance):
			return false
		current_distance += step

	return true


func _axis_distance_to_rect(direction: Vector2, rect: Rect2) -> float:
	if direction.x > 0.0:
		return maxf(rect.position.x - global_position.x, 0.0)
	if direction.x < 0.0:
		return maxf(global_position.x - rect.end.x, 0.0)
	if direction.y > 0.0:
		return maxf(rect.position.y - global_position.y, 0.0)
	if direction.y < 0.0:
		return maxf(global_position.y - rect.end.y, 0.0)

	return 0.0


func _move_until_blocked(distance: float) -> bool:
	if move_direction == Vector2.ZERO:
		return true

	var remaining_distance := maxf(distance, 0.0)
	var step_size := maxf(movement_probe_step, 0.5)
	while remaining_distance > 0.001:
		var step_distance := minf(remaining_distance, step_size)
		var candidate_position := position + move_direction * step_distance
		var candidate_global_position := _get_candidate_global_position(candidate_position)

		if not _candidate_inside_room_bounds(candidate_position):
			return true
		if _other_trap_overlaps_at_global(candidate_global_position):
			return true
		if _solid_overlaps_at_global(candidate_global_position):
			return true

		position = candidate_position
		remaining_distance -= step_distance

	return false


func _candidate_inside_room_bounds(candidate_position: Vector2) -> bool:
	var trap_rect := Rect2(
		candidate_position - Vector2.ONE * HALF_SIZE,
		Vector2.ONE * FULL_SIZE
	)
	var bounds_end := room_bounds.position + room_bounds.size
	var trap_end := trap_rect.position + trap_rect.size

	return (
		trap_rect.position.x >= room_bounds.position.x
		and trap_rect.position.y >= room_bounds.position.y
		and trap_end.x <= bounds_end.x
		and trap_end.y <= bounds_end.y
	)


func get_blade_trap_block_rect() -> Rect2:
	return Rect2(global_position - Vector2.ONE * HALF_SIZE, Vector2.ONE * FULL_SIZE)


func _other_trap_overlaps_at_global(candidate_global_position: Vector2) -> bool:
	var candidate_rect := Rect2(candidate_global_position - Vector2.ONE * HALF_SIZE, Vector2.ONE * FULL_SIZE)
	for trap in get_tree().get_nodes_in_group(BLADE_TRAP_GROUP):
		if trap == self or not is_instance_valid(trap):
			continue
		var trap_canvas_item := trap as CanvasItem
		if trap_canvas_item != null and not trap_canvas_item.visible:
			continue

		var other_rect := Rect2()
		if trap.has_method("get_blade_trap_block_rect"):
			other_rect = trap.call("get_blade_trap_block_rect")
		else:
			var trap_2d := trap as Node2D
			if trap_2d == null:
				continue
			other_rect = Rect2(trap_2d.global_position - Vector2.ONE * HALF_SIZE, Vector2.ONE * FULL_SIZE)

		if candidate_rect.intersects(other_rect, true):
			return true

	return false


func _solid_overlaps_at_global(candidate_global_position: Vector2) -> bool:
	if collision_query_shape == null:
		return false

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision_query_shape
	query.transform = Transform2D(0.0, candidate_global_position)
	query.collision_mask = solid_collision_mask
	query.exclude = _get_query_exclusions()
	query.collide_with_bodies = true
	query.collide_with_areas = false

	return not get_world_2d().direct_space_state.intersect_shape(query, 8).is_empty()


func _get_query_exclusions() -> Array:
	var exclusions := [get_rid()]
	var player := _get_player_node()
	var player_collision := player as CollisionObject2D
	if player_collision != null:
		exclusions.append(player_collision.get_rid())

	return exclusions


func _get_player_rect() -> Rect2:
	var player := _get_player_node()
	if player == null:
		return Rect2()

	if player.has_method("get_player_projectile_hurt_rect"):
		var projectile_hurt_rect = player.call("get_player_projectile_hurt_rect")
		if projectile_hurt_rect is Rect2:
			return projectile_hurt_rect

	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision != null:
		var rectangle := collision.shape as RectangleShape2D
		if rectangle != null:
			return Rect2(
				collision.global_position - rectangle.size * 0.5,
				rectangle.size
			)

	return Rect2(player.global_position - Vector2.ONE * HALF_SIZE, Vector2.ONE * FULL_SIZE)


func _get_player_node() -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null

	var grouped_player := tree.get_first_node_in_group(PLAYER_GROUP) as Node2D
	if grouped_player != null:
		return grouped_player

	return tree.root.find_child(player_body_name, true, false) as Node2D


func _get_candidate_global_position(candidate_position: Vector2) -> Vector2:
	var parent_2d := get_parent() as Node2D
	if parent_2d != null:
		return parent_2d.to_global(candidate_position)

	return candidate_position


func _make_collision_query_shape() -> Shape2D:
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2.ONE * maxf(FULL_SIZE - collision_query_shrink, 1.0)

	if collision_shape != null:
		var source_rectangle := collision_shape.shape as RectangleShape2D
		if source_rectangle != null:
			rectangle.size = Vector2(
				maxf(source_rectangle.size.x - collision_query_shrink, 1.0),
				maxf(source_rectangle.size.y - collision_query_shrink, 1.0)
			)

	return rectangle


func _set_collision_shape_disabled(is_disabled: bool) -> void:
	if collision_shape != null:
		collision_shape.disabled = is_disabled
