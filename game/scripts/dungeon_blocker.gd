extends Node2D

signal opened(blocker_id: String)

@export var blocker_id := ""
@export var starts_open := false
@export var requires_key := false
@export var key_cost := 1
@export var open_on_player_touch := true
@export var player_body_name := "Player"
@export var inventory_state_path := NodePath("/root/InventoryState")
@export var dungeon_state_path := NodePath("/root/DungeonState")
@export var visual_path := NodePath("Visuals")
@export var collision_root_path := NodePath("BlockerBody")
@export var trigger_path := NodePath("UnlockTrigger")

var is_opened := false
var visual: CanvasItem
var collision_root: Node
var trigger: Area2D


func _ready() -> void:
	add_to_group("dungeon_blocker")
	visual = get_node_or_null(visual_path) as CanvasItem
	collision_root = get_node_or_null(collision_root_path)
	trigger = get_node_or_null(trigger_path) as Area2D

	if blocker_id == "":
		push_warning(name + " has no blocker_id, so its open state cannot be remembered.")

	if trigger != null:
		trigger.body_entered.connect(_on_trigger_body_entered)

	set_open(starts_open or _saved_as_open(), false)


func is_open() -> bool:
	return is_opened


func open_blocker(save_state := true) -> bool:
	if is_opened:
		return true

	set_open(true, save_state)
	return true


func set_open(should_open: bool, save_state := true) -> void:
	is_opened = should_open
	_apply_open_state()

	if is_opened and save_state:
		_mark_saved_open()
		opened.emit(blocker_id)


func try_open_from_actor(actor: Node = null) -> bool:
	if is_opened:
		return true
	if actor != null and not _body_can_open(actor):
		return false
	if requires_key:
		return try_open_with_key()

	return open_blocker()


func try_open_with_key() -> bool:
	if is_opened:
		return true
	if not _spend_key():
		return false

	return open_blocker()


func _physics_process(_delta: float) -> void:
	if is_opened or not open_on_player_touch or trigger == null:
		return

	for body in trigger.get_overlapping_bodies():
		if try_open_from_actor(body):
			return


func _on_trigger_body_entered(body: Node2D) -> void:
	try_open_from_actor(body)


func _body_can_open(body: Node) -> bool:
	if body == null:
		return false
	if player_body_name != "" and body.name != player_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false

	return true


func _apply_open_state() -> void:
	if visual != null:
		visual.visible = not is_opened

	_set_collision_disabled(collision_root, is_opened)

	if trigger != null:
		_set_trigger_enabled(open_on_player_touch and not is_opened)

	set_physics_process(open_on_player_touch and not is_opened and trigger != null)


func _set_collision_disabled(root: Node, disabled: bool) -> void:
	if root == null:
		return

	if root is CollisionShape2D:
		(root as CollisionShape2D).disabled = disabled

	for child in root.get_children():
		_set_collision_disabled(child, disabled)


func _set_trigger_enabled(enabled: bool) -> void:
	for child in trigger.get_children():
		_set_collision_disabled(child, not enabled)

	if trigger.is_inside_tree():
		trigger.set_deferred("monitoring", enabled)
	else:
		trigger.monitoring = enabled


func _spend_key() -> bool:
	if key_cost <= 0:
		return true

	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null:
		push_warning(name + " could not find InventoryState.")
		return false

	if inventory.has_method("spend_keys"):
		return bool(inventory.call("spend_keys", key_cost))

	if not inventory.has_method("get_keys") or not inventory.has_method("add_keys"):
		push_warning(name + " could not spend keys from InventoryState.")
		return false

	var current_keys := int(inventory.call("get_keys"))
	if current_keys < key_cost:
		return false

	inventory.call("add_keys", -key_cost)
	return true


func _saved_as_open() -> bool:
	if blocker_id == "":
		return false

	var dungeon_state := get_node_or_null(dungeon_state_path)
	if dungeon_state == null or not dungeon_state.has_method("is_blocker_open"):
		return false

	return bool(dungeon_state.call("is_blocker_open", blocker_id))


func _mark_saved_open() -> void:
	if blocker_id == "":
		return

	var dungeon_state := get_node_or_null(dungeon_state_path)
	if dungeon_state == null or not dungeon_state.has_method("mark_blocker_open"):
		return

	dungeon_state.call("mark_blocker_open", blocker_id)
