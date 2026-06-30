extends Area2D

signal picked_up(pickup: Node)

const HEART_CONTAINER_TEXTURE := preload("res://assets/placeholders/heart_container_placeholder.png")
const HEART_CONTAINER_REGION := Rect2(0.0, 0.0, 13.0, 13.0)

@export var pickup_id := "room_13_boss_heart_container"
@export var pickup_body_name := "Player"
@export var heart_container_halves := 2
@export var dungeon_state_path := NodePath("/root/DungeonState")

var active := true
var collected := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_sync_collected_from_state()
	set_active(not collected)


func set_active(is_active: bool) -> void:
	if collected:
		active = false
		visible = false
		_set_monitoring_enabled(false)
		set_physics_process(false)
		return

	active = is_active
	visible = active
	_set_monitoring_enabled(active)
	set_physics_process(active)


func is_collected() -> bool:
	return collected


func get_hold_texture() -> Texture2D:
	return HEART_CONTAINER_TEXTURE


func get_hold_region_rect() -> Rect2:
	return HEART_CONTAINER_REGION


func _physics_process(_delta: float) -> void:
	if not active or collected:
		return
	if not monitoring:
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
	if not _grant_heart_container(body):
		return

	collected = true
	active = false
	visible = false
	_set_monitoring_enabled(false)
	set_physics_process(false)
	_mark_collected_in_state()
	_play_audio_manager_sound("play_basic_pickup_or_text")
	picked_up.emit(self)


func _body_can_pick_up(body: Node) -> bool:
	if body == null:
		return false
	if pickup_body_name != "" and body.name != pickup_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false

	return true


func _grant_heart_container(body: Node) -> bool:
	if not body.has_method("add_heart_container"):
		push_warning("Heart container pickup could not find Player.add_heart_container().")
		return false

	return bool(body.call("add_heart_container", heart_container_halves, true))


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


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
