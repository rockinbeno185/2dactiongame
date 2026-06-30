extends Node2D

const AFTER_ENEMY_PROCESS_PRIORITY := 10

@export var blocker_path := NodePath("Room/Blockers/LockedEastEventDoor")
@export var enemy_container_path := NodePath("Room/Enemies")
@export var player_path := NodePath("../../Player")
@export var transition_controller_path := NodePath("../..")
@export var starts_locked := false
@export var lock_after_entry := true
@export var open_when_enemy_container_empty := true
@export var trigger_when_entering_from_east := true
@export var trigger_when_entering_from_west := false
@export var trigger_when_entering_from_north := false
@export var trigger_when_entering_from_south := false
@export var east_entry_clear_x := 216.0
@export var west_entry_clear_x := 40.0
@export var north_entry_clear_y := 96.0
@export var south_entry_clear_y := 208.0
@export var player_node_name := "Player"

var blocker: Node
var player: Node2D
var room_enemies: Array[Node] = []
var active_entry_direction := Vector2i.ZERO
var waiting_for_player_to_clear_entry := false
var locked_until_room_clear := false


func _ready() -> void:
	process_priority = AFTER_ENEMY_PROCESS_PRIORITY
	blocker = get_node_or_null(blocker_path)
	player = _find_player()

	if blocker == null:
		push_warning(name + " is missing its event door blocker.")
		set_process(false)
		return

	if starts_locked:
		_collect_room_enemies()
		_set_blocker_open(false, false)
		locked_until_room_clear = true
		set_process(true)
	else:
		_set_blocker_open(true, false)
		set_process(false)

	if lock_after_entry:
		_connect_transition_signal.call_deferred()


func _process(_delta: float) -> void:
	if waiting_for_player_to_clear_entry and _player_has_cleared_entry():
		_lock_door_until_room_clear()

	if locked_until_room_clear and _all_room_enemies_defeated():
		_unlock_door()


func _connect_transition_signal() -> void:
	var transition_controller := get_node_or_null(transition_controller_path)
	if transition_controller == null or not transition_controller.has_signal("room_transition_finished"):
		transition_controller = _find_transition_controller()

	if transition_controller == null:
		push_warning(name + " could not find a room transition controller.")
		return

	var callback := Callable(self, "_on_room_transition_finished")
	if not transition_controller.is_connected("room_transition_finished", callback):
		transition_controller.connect("room_transition_finished", callback)


func _on_room_transition_finished(direction: Vector2i, current_room: Node) -> void:
	if current_room != self:
		return

	if not _direction_can_trigger_lock(direction):
		_reset_unarmed()
		return

	_arm_entry_lock(direction)


func _arm_entry_lock(direction: Vector2i) -> void:
	_collect_room_enemies()
	active_entry_direction = direction
	_set_blocker_open(true)
	waiting_for_player_to_clear_entry = true
	locked_until_room_clear = false
	set_process(true)


func _lock_door_until_room_clear() -> void:
	waiting_for_player_to_clear_entry = false
	locked_until_room_clear = true
	_set_blocker_open(false)


func _unlock_door() -> void:
	waiting_for_player_to_clear_entry = false
	locked_until_room_clear = false
	_set_blocker_open(true)
	set_process(false)


func _reset_unarmed() -> void:
	waiting_for_player_to_clear_entry = false
	locked_until_room_clear = false
	_set_blocker_open(true)
	set_process(false)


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
		_collect_room_enemies()
		if room_enemies.is_empty():
			return open_when_enemy_container_empty

	for enemy in room_enemies:
		if not is_instance_valid(enemy):
			return false
		if not enemy.has_method("is_defeated") or not bool(enemy.call("is_defeated")):
			return false

	return true


func _player_has_cleared_entry() -> bool:
	if player == null:
		player = _find_player()
	if player == null:
		return false

	if active_entry_direction.x < 0:
		return player.position.x <= east_entry_clear_x
	if active_entry_direction.x > 0:
		return player.position.x >= west_entry_clear_x
	if active_entry_direction.y > 0:
		return player.position.y >= north_entry_clear_y
	if active_entry_direction.y < 0:
		return player.position.y <= south_entry_clear_y

	return true


func _direction_can_trigger_lock(direction: Vector2i) -> bool:
	if direction.x < 0:
		return trigger_when_entering_from_east
	if direction.x > 0:
		return trigger_when_entering_from_west
	if direction.y > 0:
		return trigger_when_entering_from_north
	if direction.y < 0:
		return trigger_when_entering_from_south

	return false


func _set_blocker_open(should_open: bool, play_sound := true) -> void:
	if blocker != null and blocker.has_method("set_open"):
		blocker.call("set_open", should_open, false, play_sound)


func _find_player() -> Node2D:
	var path_player := get_node_or_null(player_path) as Node2D
	if path_player != null:
		return path_player

	var top_node: Node = self
	while top_node.get_parent() != null:
		top_node = top_node.get_parent()

	return top_node.find_child(player_node_name, true, false) as Node2D


func _find_transition_controller() -> Node:
	var current: Node = self
	while current != null:
		if current.has_signal("room_transition_finished"):
			return current
		current = current.get_parent()

	return null
