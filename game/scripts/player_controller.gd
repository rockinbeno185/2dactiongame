extends CharacterBody2D

@export var speed: float = 72.0

const HERO_ATLAS := preload("res://assets/placeholders/hero_basic_movement.png")
const FRAME_SIZE := Vector2i(16, 16)
const WALK_FRAMES_PER_SECOND := 8.0

@onready var sprite: Sprite2D = $Sprite

var last_facing := Vector2.DOWN
var animation_time := 0.0
var controls_enabled := true
var scripted_input := Vector2.ZERO


func _ready() -> void:
	sprite.texture = HERO_ATLAS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	_update_sprite(Vector2.ZERO, 0.0)


func _physics_process(delta: float) -> void:
	var input_vector := scripted_input
	if controls_enabled:
		input_vector = _read_cardinal_input()
		velocity = input_vector * speed
		move_and_slide()
	else:
		velocity = Vector2.ZERO

	_update_sprite(input_vector, delta)


func set_controls_enabled(is_enabled: bool) -> void:
	controls_enabled = is_enabled
	if controls_enabled:
		scripted_input = Vector2.ZERO
	else:
		velocity = Vector2.ZERO


func set_scripted_walk_direction(direction: Vector2) -> void:
	scripted_input = direction
	if direction != Vector2.ZERO:
		last_facing = direction


func _read_cardinal_input() -> Vector2:
	var horizontal := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var vertical := int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))

	if horizontal != 0 and vertical != 0:
		vertical = 0

	return Vector2(horizontal, vertical)


func _update_sprite(input_vector: Vector2, delta: float) -> void:
	var is_moving := input_vector != Vector2.ZERO

	if is_moving:
		last_facing = input_vector
		animation_time += delta
	else:
		animation_time = 0.0

	var frame_offset := 0
	if is_moving:
		frame_offset = int(animation_time * WALK_FRAMES_PER_SECOND) % 2

	var base_frame := 0
	sprite.flip_h = false

	if last_facing.y < 0.0:
		base_frame = 4
	elif last_facing.x != 0.0:
		base_frame = 2
		sprite.flip_h = last_facing.x < 0.0

	sprite.region_rect = Rect2(
		Vector2((base_frame + frame_offset) * FRAME_SIZE.x, 0),
		FRAME_SIZE
	)
