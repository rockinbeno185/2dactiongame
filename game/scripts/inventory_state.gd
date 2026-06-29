extends Node

signal counters_changed(rupees: int, bombs: int, keys: int)

var rupees := 0
var bombs := 0
var keys := 0


func get_rupees() -> int:
	return rupees


func get_bombs() -> int:
	return bombs


func get_keys() -> int:
	return keys


func set_counts(new_rupees: int, new_bombs: int, new_keys: int) -> void:
	rupees = maxi(new_rupees, 0)
	bombs = maxi(new_bombs, 0)
	keys = maxi(new_keys, 0)
	_emit_counters_changed()


func add_rupees(amount: int) -> void:
	rupees = maxi(rupees + amount, 0)
	_emit_counters_changed()


func add_bombs(amount: int) -> void:
	bombs = maxi(bombs + amount, 0)
	_emit_counters_changed()


func add_keys(amount: int) -> void:
	keys = maxi(keys + amount, 0)
	_emit_counters_changed()


func _emit_counters_changed() -> void:
	counters_changed.emit(rupees, bombs, keys)
