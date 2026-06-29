extends Node

signal blocker_opened(blocker_id: String)
signal pickup_collected(pickup_id: String)

var opened_blockers := {}
var collected_pickups := {}


func reset() -> void:
	opened_blockers.clear()
	collected_pickups.clear()


func is_blocker_open(blocker_id: String) -> bool:
	return blocker_id != "" and opened_blockers.has(blocker_id)


func mark_blocker_open(blocker_id: String) -> void:
	if blocker_id == "" or opened_blockers.has(blocker_id):
		return

	opened_blockers[blocker_id] = true
	blocker_opened.emit(blocker_id)


func is_pickup_collected(pickup_id: String) -> bool:
	return pickup_id != "" and collected_pickups.has(pickup_id)


func mark_pickup_collected(pickup_id: String) -> void:
	if pickup_id == "" or collected_pickups.has(pickup_id):
		return

	collected_pickups[pickup_id] = true
	pickup_collected.emit(pickup_id)
