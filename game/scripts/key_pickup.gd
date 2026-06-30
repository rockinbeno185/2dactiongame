extends Area2D

signal picked_up

@export var key_amount := 1
@export var pickup_body_name := "Player"
@export var inventory_state_path := NodePath("/root/InventoryState")

var active := false
var collected := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	set_active(visible)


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

	collected = true
	active = false
	visible = false
	_set_monitoring_enabled(false)
	set_physics_process(false)
	_add_keys_to_inventory()
	_play_audio_manager_sound("play_basic_pickup_or_text")
	picked_up.emit()


func _body_can_pick_up(body: Node) -> bool:
	if body == null:
		return false
	if pickup_body_name != "" and body.name != pickup_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false

	return true


func _add_keys_to_inventory() -> void:
	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null or not inventory.has_method("add_keys"):
		push_warning("Key pickup could not find InventoryState.add_keys().")
		return

	inventory.call("add_keys", key_amount)


func _set_monitoring_enabled(is_enabled: bool) -> void:
	if is_inside_tree():
		set_deferred("monitoring", is_enabled)
	else:
		monitoring = is_enabled


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
