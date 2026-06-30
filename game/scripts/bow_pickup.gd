extends Area2D

signal picked_up(pickup: Node)

const BOW_ARROW_TEXTURE := preload("res://assets/placeholders/bow_arrow_items.png")
const BOW_REGION_RECT := Rect2(0.0, 0.0, 8.0, 16.0)

@export var pickup_id := "room_18_bow"
@export var pickup_body_name := "Player"
@export var inventory_state_path := NodePath("/root/InventoryState")
@export var dungeon_state_path := NodePath("/root/DungeonState")

var active := true
var collected := false


func _ready() -> void:
	add_to_group("dungeon_item_pickup")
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
	return BOW_ARROW_TEXTURE


func get_hold_region_rect() -> Rect2:
	return BOW_REGION_RECT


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
	_add_bow_to_inventory()
	_mark_collected_in_state()
	_play_audio_manager_sound("play_major_pickup")
	picked_up.emit(self)


func _body_can_pick_up(body: Node) -> bool:
	if body == null:
		return false
	if pickup_body_name != "" and body.name != pickup_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false

	return true


func _add_bow_to_inventory() -> void:
	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null or not inventory.has_method("set_has_bow"):
		push_warning("Bow pickup could not find InventoryState.set_has_bow().")
		return

	inventory.call("set_has_bow", true)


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
