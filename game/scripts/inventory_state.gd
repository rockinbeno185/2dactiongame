extends Node

signal counters_changed(rupees: int, bombs: int, keys: int)
signal dungeon_items_changed(has_map: bool, has_compass: bool)
signal secondary_item_changed(item_id: String)
signal secondary_items_changed(has_bow: bool)

var rupees := 0
var bombs := 0
var keys := 0
var max_bombs := 16
var has_dungeon_map := false
var has_dungeon_compass := false
var has_bow := false
var selected_secondary_item := ""


func get_rupees() -> int:
	return rupees


func get_bombs() -> int:
	return bombs


func get_max_bombs() -> int:
	return max_bombs


func get_keys() -> int:
	return keys


func get_has_dungeon_map() -> bool:
	return has_dungeon_map


func get_has_dungeon_compass() -> bool:
	return has_dungeon_compass


func get_selected_secondary_item() -> String:
	return selected_secondary_item


func get_has_bow() -> bool:
	return has_bow


func set_counts(new_rupees: int, new_bombs: int, new_keys: int) -> void:
	rupees = maxi(new_rupees, 0)
	bombs = clampi(new_bombs, 0, max_bombs)
	keys = maxi(new_keys, 0)
	_emit_counters_changed()


func add_rupees(amount: int) -> void:
	rupees = maxi(rupees + amount, 0)
	_emit_counters_changed()


func can_spend_rupees(amount := 1) -> bool:
	return amount > 0 and rupees >= amount


func spend_rupees(amount := 1) -> bool:
	if not can_spend_rupees(amount):
		return false

	rupees -= amount
	_emit_counters_changed()
	return true


func add_bombs(amount: int) -> void:
	bombs = clampi(bombs + amount, 0, max_bombs)
	_emit_counters_changed()


func can_spend_bombs(amount := 1) -> bool:
	return amount > 0 and bombs >= amount


func spend_bombs(amount := 1) -> bool:
	if not can_spend_bombs(amount):
		return false

	bombs -= amount
	_emit_counters_changed()
	return true


func add_keys(amount: int) -> void:
	keys = maxi(keys + amount, 0)
	_emit_counters_changed()


func can_spend_keys(amount := 1) -> bool:
	return amount > 0 and keys >= amount


func spend_keys(amount := 1) -> bool:
	if not can_spend_keys(amount):
		return false

	keys -= amount
	_emit_counters_changed()
	return true


func set_dungeon_items(new_has_map: bool, new_has_compass: bool) -> void:
	var changed := has_dungeon_map != new_has_map or has_dungeon_compass != new_has_compass
	has_dungeon_map = new_has_map
	has_dungeon_compass = new_has_compass

	if changed:
		_emit_dungeon_items_changed()


func set_has_dungeon_map(new_has_map: bool) -> void:
	if has_dungeon_map == new_has_map:
		return

	has_dungeon_map = new_has_map
	_emit_dungeon_items_changed()


func set_has_dungeon_compass(new_has_compass: bool) -> void:
	if has_dungeon_compass == new_has_compass:
		return

	has_dungeon_compass = new_has_compass
	_emit_dungeon_items_changed()


func set_has_bow(new_has_bow: bool) -> void:
	if has_bow == new_has_bow:
		return

	has_bow = new_has_bow
	secondary_items_changed.emit(has_bow)


func set_selected_secondary_item(item_id: String) -> void:
	if selected_secondary_item == item_id:
		return

	selected_secondary_item = item_id
	secondary_item_changed.emit(selected_secondary_item)


func _emit_counters_changed() -> void:
	counters_changed.emit(rupees, bombs, keys)


func _emit_dungeon_items_changed() -> void:
	dungeon_items_changed.emit(has_dungeon_map, has_dungeon_compass)
