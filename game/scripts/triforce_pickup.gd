extends Area2D

signal picked_up(pickup: Node)

const TRIFORCE_TEXTURE := preload("res://assets/placeholders/triforce_pickup_placeholder.png")
const TRIFORCE_HOLD_POSE_TEXTURE := preload("res://assets/placeholders/link_hold_triforce_placeholder.png")
const TRIFORCE_FRAME_RECTS := [
	Rect2(0.0, 0.0, 10.0, 10.0),
	Rect2(0.0, 16.0, 10.0, 10.0),
]
const PICKUP_SEQUENCE_TYPE := "triforce_demo_end"
const HOLD_SPRITE_POSITION := Vector2(0.0, -18.0)
const HOLD_POSE_SPRITE_POSITION := Vector2(0.0, -7.0)

@export var pickup_id := "room_14_triforce"
@export var pickup_body_name := "Player"
@export var dungeon_state_path := NodePath("/root/DungeonState")
@export var blink_interval := 0.12
@export var pickup_center_tolerance := 4.0

@onready var sprite: Sprite2D = $Sprite

var active := true
var collected := false
var frame_index := 0
var blink_timer := 0.0


func _ready() -> void:
	add_to_group("dungeon_item_pickup")
	body_entered.connect(_on_body_entered)
	_sync_collected_from_state()
	_set_frame_index(0)
	set_active(not collected)


func set_active(is_active: bool) -> void:
	if collected:
		active = false
		visible = false
		_set_monitoring_enabled(false)
		set_physics_process(false)
		set_process(false)
		return

	active = is_active
	visible = active
	_set_monitoring_enabled(active)
	set_physics_process(active)
	set_process(active)


func is_collected() -> bool:
	return collected


func get_pickup_sequence_type() -> String:
	return PICKUP_SEQUENCE_TYPE


func get_hold_pose_texture() -> Texture2D:
	return TRIFORCE_HOLD_POSE_TEXTURE


func get_hold_texture() -> Texture2D:
	return TRIFORCE_TEXTURE


func get_hold_frame_count() -> int:
	return TRIFORCE_FRAME_RECTS.size()


func get_hold_frame_rect(requested_frame_index: int) -> Rect2:
	return TRIFORCE_FRAME_RECTS[posmod(requested_frame_index, TRIFORCE_FRAME_RECTS.size())]


func get_hold_frame_interval() -> float:
	return blink_interval


func get_hold_sprite_position() -> Vector2:
	return HOLD_SPRITE_POSITION


func get_hold_pose_sprite_position() -> Vector2:
	return HOLD_POSE_SPRITE_POSITION


func _process(delta: float) -> void:
	if not active or collected:
		return

	_update_blink(delta)


func _physics_process(_delta: float) -> void:
	if not active or collected:
		return

	for body in get_overlapping_bodies():
		_try_pick_up(body)
		if collected:
			return


func _on_body_entered(body: Node2D) -> void:
	_try_pick_up(body)


func _try_pick_up(body: Node) -> void:
	if not active or collected or not _body_can_pick_up(body):
		return

	collected = true
	active = false
	visible = false
	_set_monitoring_enabled(false)
	set_physics_process(false)
	set_process(false)
	_mark_collected_in_state()
	picked_up.emit(self)


func _body_can_pick_up(body: Node) -> bool:
	if body == null:
		return false
	if pickup_body_name != "" and body.name != pickup_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false
	if body is Node2D:
		var body_2d := body as Node2D
		if body_2d.global_position.distance_to(global_position) > maxf(pickup_center_tolerance, 0.0):
			return false

	return true


func _update_blink(delta: float) -> void:
	blink_timer += delta
	if blink_timer < blink_interval:
		return

	blink_timer = 0.0
	_set_frame_index(frame_index + 1)


func _set_frame_index(next_frame_index: int) -> void:
	frame_index = posmod(next_frame_index, TRIFORCE_FRAME_RECTS.size())
	if sprite == null:
		return

	sprite.region_rect = TRIFORCE_FRAME_RECTS[frame_index]


func _sync_collected_from_state() -> void:
	var dungeon_state := get_node_or_null(dungeon_state_path)
	if dungeon_state == null or not dungeon_state.has_method("is_pickup_collected"):
		return

	collected = bool(dungeon_state.call("is_pickup_collected", pickup_id))


func _mark_collected_in_state() -> void:
	var dungeon_state := get_node_or_null(dungeon_state_path)
	if dungeon_state == null or not dungeon_state.has_method("mark_pickup_collected"):
		return

	dungeon_state.call("mark_pickup_collected", pickup_id)


func _set_monitoring_enabled(is_enabled: bool) -> void:
	if is_inside_tree():
		set_deferred("monitoring", is_enabled)
	else:
		monitoring = is_enabled
