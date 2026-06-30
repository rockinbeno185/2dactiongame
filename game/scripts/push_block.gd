extends StaticBody2D

signal push_started(direction: Vector2i)
signal pushed(direction: Vector2i)

@export var player_body_name := "Player"
@export var can_push_left := true
@export var can_push_right := true
@export var can_push_up := true
@export var can_push_down := true
@export var single_use := true
@export var push_hold_time := 0.22
@export var push_distance := 16.0
@export var slide_duration := 0.52
@export var plays_secret_unlocked_sound := true
@export var collision_shape_path := NodePath("CollisionShape2D")

const CLEARANCE_QUERY_SHRINK := 1.0

var push_hold_direction := Vector2i.ZERO
var push_hold_elapsed := 0.0
var is_sliding := false
var was_pushed := false


func _ready() -> void:
	add_to_group("push_block")


func _physics_process(delta: float) -> void:
	if is_sliding or (single_use and was_pushed):
		return

	var direction := _get_active_push_direction()
	if direction == Vector2i.ZERO or not _can_push_direction(direction):
		_reset_push_hold()
		return

	if direction != push_hold_direction:
		push_hold_direction = direction
		push_hold_elapsed = 0.0

	push_hold_elapsed += delta
	if push_hold_elapsed >= push_hold_time:
		_start_push(direction)


func _start_push(direction: Vector2i) -> void:
	if is_sliding or not _can_push_direction(direction) or not _destination_is_clear(direction):
		_reset_push_hold()
		return

	is_sliding = true
	was_pushed = true
	_play_audio_manager_sound("play_block_or_door")
	push_started.emit(direction)

	var tween := create_tween()
	tween.tween_property(self, "position", position + Vector2(direction) * push_distance, slide_duration)
	tween.finished.connect(_on_slide_finished.bind(direction))


func _on_slide_finished(direction: Vector2i) -> void:
	is_sliding = false
	_reset_push_hold()
	if plays_secret_unlocked_sound:
		_play_audio_manager_sound("play_secret_unlocked")
	pushed.emit(direction)


func _reset_push_hold() -> void:
	push_hold_direction = Vector2i.ZERO
	push_hold_elapsed = 0.0


func _get_active_push_direction() -> Vector2i:
	if _right_pressed() and _sensor_has_player("PushSensors/Left"):
		return Vector2i.RIGHT
	if _left_pressed() and _sensor_has_player("PushSensors/Right"):
		return Vector2i.LEFT
	if _down_pressed() and _sensor_has_player("PushSensors/Top"):
		return Vector2i.DOWN
	if _up_pressed() and _sensor_has_player("PushSensors/Bottom"):
		return Vector2i.UP

	return Vector2i.ZERO


func _sensor_has_player(sensor_path: NodePath) -> bool:
	var sensor := get_node_or_null(sensor_path) as Area2D
	if sensor == null:
		return false

	for body in sensor.get_overlapping_bodies():
		if _is_player_body(body):
			return true

	return false


func _is_player_body(body: Node) -> bool:
	if body == null:
		return false
	if player_body_name != "" and body.name != player_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false

	return true


func _can_push_direction(direction: Vector2i) -> bool:
	if direction == Vector2i.LEFT:
		return can_push_left
	if direction == Vector2i.RIGHT:
		return can_push_right
	if direction == Vector2i.UP:
		return can_push_up
	if direction == Vector2i.DOWN:
		return can_push_down

	return false


func _destination_is_clear(direction: Vector2i) -> bool:
	var collision_shape := get_node_or_null(collision_shape_path) as CollisionShape2D
	if collision_shape == null or collision_shape.shape == null:
		return true

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _make_clearance_query_shape(collision_shape.shape)
	query.transform = collision_shape.global_transform.translated(Vector2(direction) * push_distance)
	query.exclude = [get_rid()]
	query.collide_with_bodies = true
	query.collide_with_areas = false

	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _make_clearance_query_shape(source_shape: Shape2D) -> Shape2D:
	var rectangle := source_shape as RectangleShape2D
	if rectangle == null:
		return source_shape

	var query_shape := RectangleShape2D.new()
	query_shape.size = Vector2(
		maxf(rectangle.size.x - CLEARANCE_QUERY_SHRINK, 1.0),
		maxf(rectangle.size.y - CLEARANCE_QUERY_SHRINK, 1.0)
	)
	return query_shape


func _left_pressed() -> bool:
	return Input.is_action_pressed("move_left")


func _right_pressed() -> bool:
	return Input.is_action_pressed("move_right")


func _up_pressed() -> bool:
	return Input.is_action_pressed("move_up")


func _down_pressed() -> bool:
	return Input.is_action_pressed("move_down")


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
