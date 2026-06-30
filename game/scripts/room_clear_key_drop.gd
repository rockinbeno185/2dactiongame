extends Node2D

const AFTER_ENEMY_PROCESS_PRIORITY := 10

@export var enemy_container_path := NodePath("Room/Enemies")
@export var drop_path := NodePath("Room/KeyDrop")

var clear_reward_released := false
var room_enemies: Array[Node] = []
var drop_node: Node


func _ready() -> void:
	process_priority = AFTER_ENEMY_PROCESS_PRIORITY
	_collect_room_enemies()
	drop_node = get_node_or_null(drop_path)
	if drop_node == null:
		push_warning(name + " is missing its room-clear drop node.")
		set_process(false)
		return

	if drop_node.has_method("set_active"):
		drop_node.call("set_active", false)
	elif drop_node is CanvasItem:
		(drop_node as CanvasItem).visible = false

	if drop_node.has_signal("picked_up"):
		drop_node.connect("picked_up", _on_drop_picked_up)

	set_process(not room_enemies.is_empty())


func _process(_delta: float) -> void:
	if clear_reward_released:
		return
	if not _all_room_enemies_defeated():
		return

	clear_reward_released = true
	if drop_node.has_method("set_active"):
		drop_node.call("set_active", true)
	elif drop_node is CanvasItem:
		(drop_node as CanvasItem).visible = true
	_play_audio_manager_sound("play_reward_appears")


func _collect_room_enemies() -> void:
	room_enemies.clear()

	var enemy_container := get_node_or_null(enemy_container_path)
	if enemy_container == null:
		push_warning(name + " is missing its room enemy container.")
		return

	for child in enemy_container.get_children():
		if child is Node and child.has_method("is_defeated"):
			room_enemies.append(child)


func _all_room_enemies_defeated() -> bool:
	if room_enemies.is_empty():
		return false

	for enemy in room_enemies:
		if not is_instance_valid(enemy):
			return false
		if not enemy.has_method("is_defeated") or not bool(enemy.call("is_defeated")):
			return false

	return true


func _on_drop_picked_up() -> void:
	set_process(false)


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
