extends CharacterBody2D

const ROOM_ENEMY_GROUP := "room_enemy"
const PLAYER_SWORD_BEAM_GROUP := "player_sword_beam"
const BEAM_ATLAS := preload("res://assets/placeholders/sword_beam_sprites.png")
const PALETTE_SHADER := preload("res://shaders/player_damage_palette.gdshader")
const FLYING_VERTICAL_RECT := Rect2(1.0, 1.0, 7.0, 16.0)
const FLYING_HORIZONTAL_RECT := Rect2(10.0, 6.0, 16.0, 7.0)
const BURST_SHARD_RECT := Rect2(27.0, 4.0, 8.0, 10.0)
const HORIZONTAL_HIT_SIZE := Vector2(12.0, 4.0)
const VERTICAL_HIT_SIZE := Vector2(4.0, 12.0)
const BURST_INITIAL_OFFSET := 2.0
const DAMAGE_PALETTE_PHASE_COUNT := 4
const DAMAGE_GRAY_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_GRAY_ORANGE := Color(188.0 / 255.0, 188.0 / 255.0, 188.0 / 255.0)
const DAMAGE_GRAY_GREEN := Color(116.0 / 255.0, 116.0 / 255.0, 116.0 / 255.0)
const DAMAGE_CYAN_BROWN := Color(0.0, 232.0 / 255.0, 216.0 / 255.0)
const DAMAGE_CYAN_ORANGE := Color(0.0, 128.0 / 255.0, 136.0 / 255.0)
const DAMAGE_CYAN_GREEN := Color(24.0 / 255.0, 60.0 / 255.0, 92.0 / 255.0)
const DAMAGE_ORANGE_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_ORANGE_ORANGE := Color(252.0 / 255.0, 152.0 / 255.0, 56.0 / 255.0)
const DAMAGE_ORANGE_GREEN := Color(216.0 / 255.0, 40.0 / 255.0, 0.0)
const DAMAGE_BLUE_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_BLUE_ORANGE := Color(92.0 / 255.0, 148.0 / 255.0, 252.0 / 255.0)
const DAMAGE_BLUE_GREEN := Color(0.0, 0.0, 168.0 / 255.0)

enum BeamState {
	FLYING,
	BURSTING,
}

@export var flight_speed := 224.0
@export var max_lifetime := 2.0
@export var burst_duration := 0.32
@export var burst_fade_start := 0.18
@export var burst_piece_speed := 54.0
@export var emerge_duration := 0.18
@export var emerge_start_alpha := 0.25
@export var palette_frame_duration := 0.06

var direction := Vector2.RIGHT
var source_player: Node
var state := BeamState.FLYING
var lifetime := 0.0
var emerge_time := 0.0
var burst_time := 0.0
var palette_time := 0.0
var palette_phase := -1
var sprite: Sprite2D
var collision_shape: CollisionShape2D
var palette_material: ShaderMaterial
var burst_pieces: Array[Sprite2D] = []
var burst_directions: Array[Vector2] = []


func _ready() -> void:
	add_to_group(PLAYER_SWORD_BEAM_GROUP)
	z_index = 9
	collision_layer = 0
	collision_mask = 1
	_setup_palette_material()
	_setup_sprite()
	_setup_collision_shape()
	_set_palette_phase(0)
	set_physics_process(true)


func launch(start_position: Vector2, launch_direction: Vector2, attacker: Node) -> void:
	global_position = start_position
	direction = _get_cardinal_direction(launch_direction)
	source_player = attacker
	if source_player is CollisionObject2D:
		add_collision_exception_with(source_player as CollisionObject2D)

	lifetime = 0.0
	emerge_time = 0.0
	palette_material.set_shader_parameter("alpha", emerge_start_alpha)
	_update_flying_visuals()


func get_beam_hit_rect() -> Rect2:
	var hit_size := HORIZONTAL_HIT_SIZE if direction.x != 0.0 else VERTICAL_HIT_SIZE
	return Rect2(global_position - hit_size * 0.5, hit_size)


func is_bursting() -> bool:
	return state == BeamState.BURSTING


func get_burst_piece_count() -> int:
	return burst_pieces.size()


func get_burst_piece(index: int) -> Sprite2D:
	if index < 0 or index >= burst_pieces.size():
		return null

	return burst_pieces[index]


func get_palette_alpha() -> float:
	if palette_material == null:
		return 1.0

	return float(palette_material.get_shader_parameter("alpha"))


func _physics_process(delta: float) -> void:
	_update_palette(delta)

	match state:
		BeamState.FLYING:
			_update_flying(delta)
		BeamState.BURSTING:
			_update_burst(delta)


func _setup_palette_material() -> void:
	palette_material = ShaderMaterial.new()
	palette_material.shader = PALETTE_SHADER
	palette_material.set_shader_parameter("alpha", 1.0)


func _setup_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.texture = BEAM_ATLAS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.material = palette_material
	add_child(sprite)


func _setup_collision_shape() -> void:
	var shape := RectangleShape2D.new()
	collision_shape = CollisionShape2D.new()
	collision_shape.shape = shape
	add_child(collision_shape)
	_update_collision_shape()


func _update_flying(delta: float) -> void:
	lifetime += delta
	_update_emerge(delta)
	if lifetime >= max_lifetime:
		queue_free()
		return

	var collision := move_and_collide(direction * flight_speed * delta)
	if collision != null:
		_start_burst()
		return

	_apply_enemy_hit()


func _update_burst(delta: float) -> void:
	burst_time += delta
	for piece_index in range(burst_pieces.size()):
		burst_pieces[piece_index].position += burst_directions[piece_index] * burst_piece_speed * delta
	_update_burst_fade()

	if burst_time >= burst_duration:
		queue_free()


func _apply_enemy_hit() -> void:
	var beam_rect := get_beam_hit_rect()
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
		if beam_rect.intersects(enemy_rect, true):
			enemy.call("receive_player_attack", source_player)
			_start_burst()
			return


func _start_burst() -> void:
	if state == BeamState.BURSTING:
		return

	state = BeamState.BURSTING
	velocity = Vector2.ZERO
	burst_time = 0.0
	palette_material.set_shader_parameter("alpha", 1.0)
	sprite.visible = false
	collision_shape.disabled = true
	_create_burst_piece(Vector2(-1.0, -1.0), false, false)
	_create_burst_piece(Vector2(1.0, -1.0), true, false)
	_create_burst_piece(Vector2(-1.0, 1.0), false, true)
	_create_burst_piece(Vector2(1.0, 1.0), true, true)


func _create_burst_piece(piece_direction: Vector2, flip_h: bool, flip_v: bool) -> void:
	var piece := Sprite2D.new()
	piece.texture = BEAM_ATLAS
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	piece.region_enabled = true
	piece.region_rect = BURST_SHARD_RECT
	piece.material = palette_material
	piece.flip_h = flip_h
	piece.flip_v = flip_v
	piece.position = piece_direction.normalized() * BURST_INITIAL_OFFSET
	add_child(piece)
	burst_pieces.append(piece)
	burst_directions.append(piece_direction.normalized())


func _update_burst_fade() -> void:
	if burst_fade_start >= burst_duration:
		return

	var fade_weight := clampf((burst_time - burst_fade_start) / (burst_duration - burst_fade_start), 0.0, 1.0)
	palette_material.set_shader_parameter("alpha", 1.0 - fade_weight)


func _update_emerge(delta: float) -> void:
	if emerge_time >= emerge_duration:
		palette_material.set_shader_parameter("alpha", 1.0)
		return

	emerge_time = minf(emerge_time + delta, emerge_duration)
	var emerge_weight := emerge_time / maxf(emerge_duration, 0.001)
	palette_material.set_shader_parameter("alpha", lerpf(emerge_start_alpha, 1.0, emerge_weight))


func _update_flying_visuals() -> void:
	sprite.flip_h = direction.x < 0.0
	sprite.flip_v = direction.y > 0.0
	if direction.x != 0.0:
		sprite.region_rect = FLYING_HORIZONTAL_RECT
	else:
		sprite.region_rect = FLYING_VERTICAL_RECT

	_update_collision_shape()


func _update_collision_shape() -> void:
	if collision_shape == null or collision_shape.shape == null:
		return

	var rectangle := collision_shape.shape as RectangleShape2D
	if direction.x != 0.0:
		rectangle.size = HORIZONTAL_HIT_SIZE
	else:
		rectangle.size = VERTICAL_HIT_SIZE


func _get_cardinal_direction(input_direction: Vector2) -> Vector2:
	if input_direction.length_squared() <= 0.01:
		return Vector2.RIGHT
	if absf(input_direction.x) > absf(input_direction.y):
		return Vector2(1.0 if input_direction.x > 0.0 else -1.0, 0.0)

	return Vector2(0.0, 1.0 if input_direction.y > 0.0 else -1.0)


func _update_palette(delta: float) -> void:
	palette_time += delta
	var frame_duration := maxf(palette_frame_duration, 0.001)
	var phase_index := int(palette_time / frame_duration) % DAMAGE_PALETTE_PHASE_COUNT
	_set_palette_phase(phase_index)


func _set_palette_phase(phase_index: int) -> void:
	if palette_material == null or palette_phase == phase_index:
		return

	palette_phase = phase_index
	palette_material.set_shader_parameter("enabled", true)
	match phase_index:
		0:
			_apply_palette_colors(DAMAGE_GRAY_BROWN, DAMAGE_GRAY_ORANGE, DAMAGE_GRAY_GREEN)
		1:
			_apply_palette_colors(DAMAGE_CYAN_BROWN, DAMAGE_CYAN_ORANGE, DAMAGE_CYAN_GREEN)
		2:
			_apply_palette_colors(DAMAGE_ORANGE_BROWN, DAMAGE_ORANGE_ORANGE, DAMAGE_ORANGE_GREEN)
		_:
			_apply_palette_colors(DAMAGE_BLUE_BROWN, DAMAGE_BLUE_ORANGE, DAMAGE_BLUE_GREEN)


func _apply_palette_colors(brown_color: Color, orange_color: Color, green_color: Color) -> void:
	palette_material.set_shader_parameter("brown_color", brown_color)
	palette_material.set_shader_parameter("orange_color", orange_color)
	palette_material.set_shader_parameter("green_color", green_color)
