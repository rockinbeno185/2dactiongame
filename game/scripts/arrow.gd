extends CharacterBody2D

const ROOM_ENEMY_GROUP := "room_enemy"
const PLAYER_ARROW_GROUP := "player_arrow"
const BOW_ARROW_TEXTURE := preload("res://assets/placeholders/bow_arrow_items.png")
const ARROW_RECT := Rect2(8.0, 0.0, 7.0, 16.0)
const HORIZONTAL_HIT_SIZE := Vector2(12.0, 4.0)
const VERTICAL_HIT_SIZE := Vector2(4.0, 12.0)

@export var flight_speed := 192.0
@export var max_lifetime := 2.0
@export var damage_units := 2

var direction := Vector2.RIGHT
var source_player: Node
var lifetime := 0.0
var sprite: Sprite2D
var collision_shape: CollisionShape2D


func _ready() -> void:
	add_to_group(PLAYER_ARROW_GROUP)
	z_index = 35
	collision_layer = 0
	collision_mask = 1
	_setup_sprite()
	_setup_collision_shape()
	set_physics_process(true)


func launch(start_position: Vector2, launch_direction: Vector2, attacker: Node) -> void:
	global_position = start_position
	direction = _get_cardinal_direction(launch_direction)
	source_player = attacker
	if source_player is CollisionObject2D:
		add_collision_exception_with(source_player as CollisionObject2D)

	lifetime = 0.0
	_update_flying_visuals()


func get_arrow_hit_rect() -> Rect2:
	var hit_size := HORIZONTAL_HIT_SIZE if direction.x != 0.0 else VERTICAL_HIT_SIZE
	return Rect2(global_position - hit_size * 0.5, hit_size)


func _physics_process(delta: float) -> void:
	lifetime += delta
	if lifetime >= max_lifetime:
		queue_free()
		return

	var collision := move_and_collide(direction * flight_speed * delta)
	if collision != null:
		queue_free()
		return

	_apply_enemy_hit()


func _setup_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.texture = BOW_ARROW_TEXTURE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.region_enabled = true
	sprite.region_rect = ARROW_RECT
	add_child(sprite)


func _setup_collision_shape() -> void:
	var shape := RectangleShape2D.new()
	collision_shape = CollisionShape2D.new()
	collision_shape.shape = shape
	add_child(collision_shape)
	_update_collision_shape()


func _update_flying_visuals() -> void:
	if direction.x > 0.0:
		sprite.rotation_degrees = 90.0
	elif direction.x < 0.0:
		sprite.rotation_degrees = -90.0
	elif direction.y > 0.0:
		sprite.rotation_degrees = 180.0
	else:
		sprite.rotation_degrees = 0.0

	_update_collision_shape()


func _update_collision_shape() -> void:
	if collision_shape == null or collision_shape.shape == null:
		return

	var rectangle := collision_shape.shape as RectangleShape2D
	if direction.x != 0.0:
		rectangle.size = HORIZONTAL_HIT_SIZE
	else:
		rectangle.size = VERTICAL_HIT_SIZE


func _apply_enemy_hit() -> void:
	var arrow_rect := get_arrow_hit_rect()
	for enemy in get_tree().get_nodes_in_group(ROOM_ENEMY_GROUP):
		if not enemy.has_method("can_be_hit_by_player_attack"):
			continue
		if not enemy.has_method("get_player_attack_hurt_rect"):
			continue
		if not enemy.has_method("receive_player_attack"):
			continue
		if not bool(enemy.call("can_be_hit_by_player_attack")):
			continue

		var enemy_rect = enemy.call("get_player_attack_hurt_rect")
		if arrow_rect.intersects(enemy_rect, true):
			_deal_damage(enemy)
			queue_free()
			return


func _deal_damage(enemy: Node) -> void:
	for method_info in enemy.get_method_list():
		if str(method_info.get("name", "")) != "receive_player_attack":
			continue

		var args: Array = method_info.get("args", [])
		if args.size() >= 2:
			enemy.call("receive_player_attack", source_player, damage_units)
			return

	enemy.call("receive_player_attack", source_player)


func _get_cardinal_direction(input_direction: Vector2) -> Vector2:
	if input_direction.length_squared() <= 0.01:
		return Vector2.RIGHT
	if absf(input_direction.x) > absf(input_direction.y):
		return Vector2(1.0 if input_direction.x > 0.0 else -1.0, 0.0)

	return Vector2(0.0, 1.0 if input_direction.y > 0.0 else -1.0)
