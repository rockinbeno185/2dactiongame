extends RefCounted

const DROP_NONE := "NONE"
const DROP_HEART := "HEART"
const DROP_RUPEE_1 := "RUPEE_1"
const DROP_RUPEE_5 := "RUPEE_5"
const DROP_BOMB := "BOMB"
const DROP_FAIRY := "FAIRY"
const TRANSIENT_DROP_CONTAINER_NAME := "TransientDrops"
const DROP_PICKUP_SCENE := preload("res://scenes/pickups/enemy_loot_pickup.tscn")

const RANDOM_DROP_ENEMY_TYPES := {
	"STALFOS": true,
	"GORIYA": true,
	"WALLMASTER": true,
}

const NO_DROP_ENEMY_TYPES := {
	"KEESE": true,
	"GEL": true,
	"BLADE_TRAP": true,
	"BOSS": true,
	"AQUAMENTUS": true,
}


static func get_random_drop(enemy_type: String, rng: RandomNumberGenerator = null) -> String:
	return get_drop_for_roll(enemy_type, _roll_0_to_99(rng))


static func get_drop_for_roll(enemy_type: String, roll: int) -> String:
	if not can_enemy_drop_random_item(enemy_type):
		return DROP_NONE

	var clamped_roll := clampi(roll, 0, 99)
	if clamped_roll < 55:
		return DROP_NONE
	if clamped_roll < 75:
		return DROP_HEART
	if clamped_roll < 90:
		return DROP_RUPEE_1
	if clamped_roll < 95:
		return DROP_BOMB
	if clamped_roll < 99:
		return DROP_RUPEE_5

	return DROP_FAIRY


static func can_enemy_drop_random_item(enemy_type: String) -> bool:
	var normalized_type := normalize_enemy_type(enemy_type)
	if NO_DROP_ENEMY_TYPES.has(normalized_type):
		return false

	return RANDOM_DROP_ENEMY_TYPES.has(normalized_type)


static func spawn_random_drop(enemy: Node, enemy_type: String) -> Node:
	var drop_type := get_random_drop(enemy_type, _get_enemy_rng(enemy))
	return spawn_drop_at_enemy(enemy, drop_type)


static func spawn_drop_at_enemy(enemy: Node, drop_type: String) -> Node:
	var normalized_drop_type := normalize_drop_type(drop_type)
	if normalized_drop_type == DROP_NONE:
		return null
	if enemy == null or not enemy is Node2D:
		return null

	var pickup_parent := _get_or_create_pickup_parent(enemy)
	if pickup_parent == null:
		return null

	var pickup := DROP_PICKUP_SCENE.instantiate() as Node2D
	if pickup == null:
		return null

	if pickup.has_method("setup_drop"):
		pickup.call("setup_drop", normalized_drop_type)

	pickup_parent.add_child(pickup)
	pickup.global_position = (enemy as Node2D).global_position
	if pickup.has_method("set_active"):
		pickup.call("set_active", true)
	elif pickup is CanvasItem:
		(pickup as CanvasItem).visible = true

	return pickup


static func normalize_enemy_type(enemy_type: String) -> String:
	return enemy_type.strip_edges().to_upper().replace("-", "_").replace(" ", "_")


static func normalize_drop_type(drop_type: String) -> String:
	var normalized_type := drop_type.strip_edges().to_upper().replace("-", "_").replace(" ", "_")
	match normalized_type:
		DROP_HEART, DROP_RUPEE_1, DROP_RUPEE_5, DROP_BOMB, DROP_FAIRY:
			return normalized_type

	return DROP_NONE


static func _roll_0_to_99(rng: RandomNumberGenerator = null) -> int:
	if rng != null:
		return rng.randi_range(0, 99)

	var local_rng := RandomNumberGenerator.new()
	local_rng.randomize()
	return local_rng.randi_range(0, 99)


static func _get_enemy_rng(enemy: Node) -> RandomNumberGenerator:
	if enemy == null:
		return null

	var possible_rng = enemy.get("rng")
	if possible_rng is RandomNumberGenerator:
		return possible_rng as RandomNumberGenerator

	return null


static func _get_or_create_pickup_parent(enemy: Node) -> Node:
	var room_node := _find_room_node(enemy)
	if room_node == null:
		return enemy.get_parent()

	var pickup_parent := room_node.get_node_or_null(TRANSIENT_DROP_CONTAINER_NAME) as Node2D
	if pickup_parent != null:
		return pickup_parent

	pickup_parent = Node2D.new()
	pickup_parent.name = TRANSIENT_DROP_CONTAINER_NAME
	room_node.add_child(pickup_parent)
	return pickup_parent


static func _find_room_node(enemy: Node) -> Node:
	var current := enemy.get_parent()
	while current != null:
		if current.name == "Room":
			return current
		current = current.get_parent()

	return null
