extends Area2D

signal picked_up(pickup: Node)

const DROP_NONE := "NONE"
const DROP_HEART := "HEART"
const DROP_RUPEE_1 := "RUPEE_1"
const DROP_RUPEE_5 := "RUPEE_5"
const DROP_BOMB := "BOMB"
const DROP_FAIRY := "FAIRY"
const DROP_GROUP := "enemy_loot_drop"
const DROP_ITEMS_TEXTURE := preload("res://assets/placeholders/dropitems.png")
const BOMB_TEXTURE := preload("res://assets/placeholders/bomb.png")
const HEART_PULSE_SHADER := preload("res://shaders/player_damage_palette.gdshader")
const HEART_REGION := Rect2(Vector2(0.0, 16.0), Vector2(16.0, 16.0))
const RUPEE_1_REGION := Rect2(Vector2(32.0, 0.0), Vector2(8.0, 16.0))
const RUPEE_5_REGION := Rect2(Vector2(32.0, 16.0), Vector2(8.0, 16.0))
const FAIRY_FRAME_REGIONS := [
	Rect2(Vector2(0.0, 0.0), Vector2(8.0, 16.0)),
	Rect2(Vector2(8.0, 0.0), Vector2(8.0, 16.0)),
]
const HEART_HEAL_HALVES := 2
const FAIRY_ROOM_BOUNDS := Rect2(Vector2(8.0, 8.0), Vector2(240.0, 160.0))
const HEART_PULSE_RED := Color(181.0 / 255.0, 49.0 / 255.0, 33.0 / 255.0)
const HEART_PULSE_BLUE := Color(40.0 / 255.0, 0.0, 165.0 / 255.0)

@export_enum("HEART", "RUPEE_1", "RUPEE_5", "BOMB", "FAIRY") var drop_type := DROP_HEART
@export var pickup_body_name := "Player"
@export var inventory_state_path := NodePath("/root/InventoryState")
@export var blink_in_duration := 0.24
@export var blink_frame_duration := 0.04
@export var rupee_shimmer_frame_duration := 0.12
@export var heart_pulse_frame_duration := 0.12
@export var fairy_move_speed := 44.0
@export var fairy_turn_interval_range := Vector2(0.07, 0.18)
@export var fairy_frames_per_second := 12.0

@onready var sprite: Sprite2D = $Sprite

var active := false
var collected := false
var blink_time_remaining := 0.0
var blink_time := 0.0
var rupee_shimmer_time := 0.0
var heart_pulse_time := 0.0
var fairy_animation_time := 0.0
var fairy_turn_time_remaining := 0.0
var fairy_direction := Vector2.RIGHT
var rng := RandomNumberGenerator.new()
var heart_pulse_material: ShaderMaterial


func _ready() -> void:
	add_to_group(DROP_GROUP)
	rng.randomize()
	body_entered.connect(_on_body_entered)
	_configure_sprite()
	_reset_fairy_motion()
	set_active(visible)


func setup_drop(new_drop_type: String) -> void:
	drop_type = _normalize_drop_type(new_drop_type)
	_configure_sprite()
	_reset_fairy_motion()


func set_active(is_active: bool) -> void:
	collected = false
	active = is_active and drop_type != DROP_NONE
	visible = active
	blink_time_remaining = blink_in_duration if active else 0.0
	blink_time = 0.0
	rupee_shimmer_time = 0.0
	heart_pulse_time = 0.0
	fairy_animation_time = 0.0
	if sprite != null:
		sprite.modulate = Color.WHITE
		if _is_heart():
			_set_heart_pulse_color(HEART_PULSE_RED)
	_set_monitoring_enabled(active)
	set_physics_process(active)
	_update_sprite_visibility()


func set_room_active(is_room_active: bool) -> void:
	if collected or not active:
		visible = false
		_set_monitoring_enabled(false)
		set_physics_process(false)
		return

	visible = is_room_active
	_set_monitoring_enabled(is_room_active)
	set_physics_process(is_room_active)
	if is_room_active:
		_update_sprite_visibility()


func is_collected() -> bool:
	return collected


func _physics_process(delta: float) -> void:
	if not active or collected:
		return

	_update_blink(delta)
	_update_rupee_shimmer(delta)
	_update_heart_pulse(delta)
	if _is_fairy():
		_update_fairy(delta)

	if not monitoring:
		return

	for body in get_overlapping_bodies():
		_try_pick_up(body)
		if collected:
			return


func _on_body_entered(body: Node2D) -> void:
	_try_pick_up(body)


func _try_pick_up(body: Node) -> void:
	if not active or collected or not _body_can_pick_up(body):
		return
	if not _grant_pickup(body):
		return

	collected = true
	active = false
	visible = false
	_set_monitoring_enabled(false)
	set_physics_process(false)
	_play_pickup_sound()
	picked_up.emit(self)
	queue_free()


func _body_can_pick_up(body: Node) -> bool:
	if body == null:
		return false
	if pickup_body_name != "" and body.name != pickup_body_name:
		return false
	if body.has_method("is_dead_or_dying") and bool(body.call("is_dead_or_dying")):
		return false

	return true


func _grant_pickup(body: Node) -> bool:
	match drop_type:
		DROP_HEART:
			return _heal_player(body, HEART_HEAL_HALVES)
		DROP_RUPEE_1:
			return _add_inventory_count("add_rupees", 1)
		DROP_RUPEE_5:
			return _add_inventory_count("add_rupees", 5)
		DROP_BOMB:
			return _add_inventory_count("add_bombs", 1)
		DROP_FAIRY:
			return _restore_player_full_health(body)

	return false


func _heal_player(body: Node, healing_halves: int) -> bool:
	if not body.has_method("heal_halves"):
		push_warning("Heart drop could not find Player.heal_halves().")
		return false

	return bool(body.call("heal_halves", healing_halves))


func _restore_player_full_health(body: Node) -> bool:
	if not body.has_method("restore_full_health"):
		push_warning("Fairy drop could not find Player.restore_full_health().")
		return false

	return bool(body.call("restore_full_health"))


func _add_inventory_count(method_name: String, amount: int) -> bool:
	var inventory := get_node_or_null(inventory_state_path)
	if inventory == null or not inventory.has_method(method_name):
		push_warning(name + " could not find InventoryState." + method_name + "().")
		return false

	inventory.call(method_name, amount)
	return true


func _update_blink(delta: float) -> void:
	if blink_time_remaining <= 0.0:
		_update_sprite_visibility()
		return

	blink_time += delta
	blink_time_remaining = maxf(blink_time_remaining - delta, 0.0)
	_update_sprite_visibility()


func _update_sprite_visibility() -> void:
	if sprite == null:
		return
	if not active:
		sprite.visible = false
		return
	if blink_time_remaining <= 0.0:
		sprite.visible = true
		return

	var frame_duration := maxf(blink_frame_duration, 0.001)
	sprite.visible = int(blink_time / frame_duration) % 2 == 0


func _update_fairy(delta: float) -> void:
	fairy_animation_time += delta * maxf(fairy_frames_per_second, 0.001)
	var frame_index := int(fairy_animation_time) % FAIRY_FRAME_REGIONS.size()
	sprite.region_rect = FAIRY_FRAME_REGIONS[frame_index] as Rect2

	fairy_turn_time_remaining -= delta
	if fairy_turn_time_remaining <= 0.0:
		_pick_next_fairy_direction()

	position += fairy_direction * maxf(fairy_move_speed, 0.0) * delta
	_keep_fairy_inside_room()


func _keep_fairy_inside_room() -> void:
	var next_position := Vector2(
		clampf(position.x, FAIRY_ROOM_BOUNDS.position.x, FAIRY_ROOM_BOUNDS.end.x),
		clampf(position.y, FAIRY_ROOM_BOUNDS.position.y, FAIRY_ROOM_BOUNDS.end.y)
	)
	if next_position == position:
		return

	position = next_position
	_pick_next_fairy_direction()


func _update_rupee_shimmer(delta: float) -> void:
	if sprite == null:
		return
	if not _is_rupee():
		sprite.modulate = Color.WHITE
		return
	if blink_time_remaining > 0.0:
		sprite.modulate = Color.WHITE
		return

	rupee_shimmer_time += delta
	var phase := int(rupee_shimmer_time / maxf(rupee_shimmer_frame_duration, 0.001)) % 4
	var alpha := 1.0
	if phase == 1 or phase == 3:
		alpha = 0.62
	elif phase == 2:
		alpha = 0.84
	sprite.modulate = Color(1.0, 1.0, 1.0, alpha)


func _reset_fairy_motion() -> void:
	fairy_animation_time = 0.0
	fairy_turn_time_remaining = 0.0
	fairy_direction = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)).normalized()


func _pick_next_fairy_direction() -> void:
	fairy_direction = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)).normalized()
	var min_duration := minf(fairy_turn_interval_range.x, fairy_turn_interval_range.y)
	var max_duration := maxf(fairy_turn_interval_range.x, fairy_turn_interval_range.y)
	fairy_turn_time_remaining = rng.randf_range(min_duration, max_duration)


func _configure_sprite() -> void:
	if sprite == null:
		return

	sprite.modulate = Color.WHITE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.flip_h = false
	sprite.flip_v = false
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	sprite.material = null

	match drop_type:
		DROP_HEART:
			_set_drop_items_region(HEART_REGION)
			_setup_heart_pulse_material()
		DROP_RUPEE_1:
			_set_drop_items_region(RUPEE_1_REGION)
		DROP_RUPEE_5:
			_set_drop_items_region(RUPEE_5_REGION)
		DROP_BOMB:
			sprite.texture = BOMB_TEXTURE
			sprite.region_enabled = false
		DROP_FAIRY:
			_set_drop_items_region(FAIRY_FRAME_REGIONS[0] as Rect2)
		_:
			sprite.texture = null
			sprite.region_enabled = false


func _set_drop_items_region(region_rect: Rect2) -> void:
	sprite.texture = DROP_ITEMS_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = region_rect


func _is_fairy() -> bool:
	return drop_type == DROP_FAIRY


func _is_rupee() -> bool:
	return drop_type == DROP_RUPEE_1 or drop_type == DROP_RUPEE_5


func _play_pickup_sound() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager == null:
		return

	if _is_rupee() and audio_manager.has_method("play_rupee_pickup"):
		var amount := 5 if drop_type == DROP_RUPEE_5 else 1
		audio_manager.call("play_rupee_pickup", amount)
	elif audio_manager.has_method("play_basic_pickup_or_text"):
		audio_manager.call("play_basic_pickup_or_text")


func _is_heart() -> bool:
	return drop_type == DROP_HEART


func _setup_heart_pulse_material() -> void:
	if heart_pulse_material == null:
		heart_pulse_material = ShaderMaterial.new()
		heart_pulse_material.shader = HEART_PULSE_SHADER
		heart_pulse_material.set_shader_parameter("enabled", true)
		heart_pulse_material.set_shader_parameter("alpha", 1.0)

	sprite.material = heart_pulse_material
	_set_heart_pulse_color(HEART_PULSE_RED)


func _update_heart_pulse(delta: float) -> void:
	if sprite == null or not _is_heart():
		return
	if blink_time_remaining > 0.0:
		_set_heart_pulse_color(HEART_PULSE_RED)
		return

	heart_pulse_time += delta
	var phase := int(heart_pulse_time / maxf(heart_pulse_frame_duration, 0.001)) % 2
	_set_heart_pulse_color(HEART_PULSE_BLUE if phase == 1 else HEART_PULSE_RED)


func _set_heart_pulse_color(pulse_color: Color) -> void:
	if heart_pulse_material == null:
		return

	heart_pulse_material.set_shader_parameter("brown_color", pulse_color)
	heart_pulse_material.set_shader_parameter("orange_color", pulse_color)
	heart_pulse_material.set_shader_parameter("green_color", pulse_color)


func _normalize_drop_type(raw_drop_type: String) -> String:
	var normalized_type := raw_drop_type.strip_edges().to_upper().replace("-", "_").replace(" ", "_")
	match normalized_type:
		DROP_HEART, DROP_RUPEE_1, DROP_RUPEE_5, DROP_BOMB, DROP_FAIRY:
			return normalized_type

	return DROP_NONE


func _set_monitoring_enabled(is_enabled: bool) -> void:
	if is_inside_tree():
		set_deferred("monitoring", is_enabled)
	else:
		monitoring = is_enabled
