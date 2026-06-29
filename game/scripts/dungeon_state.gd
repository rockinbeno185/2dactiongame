extends Node

signal blocker_opened(blocker_id: String)

var opened_blockers := {}


func reset() -> void:
	opened_blockers.clear()


func is_blocker_open(blocker_id: String) -> bool:
	return blocker_id != "" and opened_blockers.has(blocker_id)


func mark_blocker_open(blocker_id: String) -> void:
	if blocker_id == "" or opened_blockers.has(blocker_id):
		return

	opened_blockers[blocker_id] = true
	blocker_opened.emit(blocker_id)
