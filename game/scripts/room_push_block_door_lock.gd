extends Node2D

@export var blocker_path := NodePath("Room/Blockers/LockedWestEventDoor")
@export var push_block_path := NodePath("Room/Interactables/Room8PushBlock")
@export var save_open_state := true

var blocker: Node
var push_block: Node


func _ready() -> void:
	blocker = get_node_or_null(blocker_path)
	push_block = get_node_or_null(push_block_path)

	if blocker == null:
		push_warning(name + " is missing its push-block door blocker.")
	if push_block == null:
		push_warning(name + " is missing its push block.")
		return

	if push_block.has_signal("pushed"):
		push_block.connect("pushed", Callable(self, "_on_push_block_pushed"))


func _on_push_block_pushed(_direction: Vector2i) -> void:
	if blocker != null and blocker.has_method("open_blocker"):
		blocker.call("open_blocker", save_open_state)
