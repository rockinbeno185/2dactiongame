extends Node2D

const ROOM_ENEMY_GROUP := "room_enemy"
const APPEAR_FRAME_SIZE := Vector2(16.0, 16.0)
const APPEAR_FRAME_STEP_X := 17.0
const APPEAR_FRAME_COUNT := 3
const OLD_MAN_REGION := Rect2(1.0, 2.0, 16.0, 16.0)
const FIRE_FRAME_REGIONS := [
	Rect2(35.0, 2.0, 16.0, 16.0),
	Rect2(52.0, 2.0, 16.0, 16.0),
]

enum EventState {
	HIDDEN,
	APPEARING,
	TYPING,
	REVEALED,
	EXIT_TEXT_ONLY,
}

@export var character_texture: Texture2D
@export var appear_texture: Texture2D
@export var old_man_path := NodePath("OldMan")
@export var left_fire_path := NodePath("LeftFire")
@export var right_fire_path := NodePath("RightFire")
@export var message_path := NodePath("Message")
@export var event_solids_path := NodePath("EventSolids")
@export var appear_frame_duration := 0.08
@export var message_start_delay := 0.12
@export var letter_interval := 0.055
@export var fire_frame_duration := 0.14

@onready var old_man: Sprite2D = get_node_or_null(old_man_path) as Sprite2D
@onready var left_fire: Sprite2D = get_node_or_null(left_fire_path) as Sprite2D
@onready var right_fire: Sprite2D = get_node_or_null(right_fire_path) as Sprite2D
@onready var message: Node2D = get_node_or_null(message_path) as Node2D
@onready var event_solids: Node = get_node_or_null(event_solids_path)

var state := EventState.HIDDEN
var appear_time := 0.0
var message_delay_remaining := 0.0
var letter_time := 0.0
var visible_character_count := 0
var fire_time := 0.0
var poof_sprites: Array[Sprite2D] = []


func _ready() -> void:
	add_to_group(ROOM_ENEMY_GROUP)
	_configure_actor_sprite(old_man, OLD_MAN_REGION)
	_configure_actor_sprite(left_fire, FIRE_FRAME_REGIONS[0])
	_configure_actor_sprite(right_fire, FIRE_FRAME_REGIONS[0])
	_create_poof_sprites()
	start_hidden()


func start_hidden() -> void:
	state = EventState.HIDDEN
	appear_time = 0.0
	message_delay_remaining = 0.0
	letter_time = 0.0
	visible_character_count = 0
	fire_time = 0.0
	_hide_actors()
	_hide_poofs()
	_reset_message()
	_set_event_solids_enabled(false)
	set_process(false)


func sleep() -> void:
	_hide_actors()
	_hide_poofs()
	_set_event_solids_enabled(false)

	if _is_inside_active_room() and _message_has_visible_text():
		state = EventState.EXIT_TEXT_ONLY
		set_process(false)
		return

	start_hidden()


func appear() -> void:
	appear_time = 0.0
	message_delay_remaining = message_start_delay
	letter_time = 0.0
	visible_character_count = 0
	fire_time = 0.0
	state = EventState.APPEARING
	_reset_message()
	_hide_actors()
	_show_poofs()
	_set_poof_frame(0)
	_set_event_solids_enabled(true)
	_play_audio_manager_sound("play_special_pickup")
	set_process(true)


func _process(delta: float) -> void:
	match state:
		EventState.APPEARING:
			_update_appearing(delta)
		EventState.TYPING:
			_update_fire(delta)
			_update_typing(delta)
		EventState.REVEALED:
			_update_fire(delta)


func _update_appearing(delta: float) -> void:
	appear_time += delta
	var frame := mini(int(appear_time / appear_frame_duration), APPEAR_FRAME_COUNT - 1)
	_set_poof_frame(frame)

	if appear_time >= appear_frame_duration * APPEAR_FRAME_COUNT:
		_hide_poofs()
		_show_actors()
		_set_message_characters(0)
		state = EventState.TYPING


func _update_typing(delta: float) -> void:
	if message_delay_remaining > 0.0:
		message_delay_remaining = maxf(message_delay_remaining - delta, 0.0)
		return

	letter_time += delta
	var total_character_count := _get_total_message_characters()
	while letter_time >= letter_interval and visible_character_count < total_character_count:
		letter_time -= letter_interval
		visible_character_count += 1
		_set_message_characters(visible_character_count)
		_play_audio_manager_sound("play_basic_pickup_or_text")

	if visible_character_count >= total_character_count:
		state = EventState.REVEALED


func _update_fire(delta: float) -> void:
	fire_time += delta
	var frame := int(fire_time / fire_frame_duration) % FIRE_FRAME_REGIONS.size()
	_set_fire_frame(left_fire, frame)
	_set_fire_frame(right_fire, frame)


func _configure_actor_sprite(sprite: Sprite2D, region: Rect2) -> void:
	if sprite == null:
		return

	sprite.texture = character_texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.region_rect = region


func _create_poof_sprites() -> void:
	for actor in _get_actor_sprites():
		var poof := Sprite2D.new()
		poof.name = actor.name + "AppearPoof"
		poof.texture = appear_texture
		poof.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		poof.region_enabled = true
		poof.region_rect = Rect2(Vector2.ZERO, APPEAR_FRAME_SIZE)
		poof.visible = false
		add_child(poof)
		poof_sprites.append(poof)


func _show_actors() -> void:
	for actor in _get_actor_sprites():
		actor.visible = true


func _hide_actors() -> void:
	for actor in _get_actor_sprites():
		actor.visible = false


func _show_poofs() -> void:
	var actors := _get_actor_sprites()
	for index in range(poof_sprites.size()):
		var poof := poof_sprites[index]
		if index < actors.size():
			poof.position = actors[index].position
		poof.visible = true


func _hide_poofs() -> void:
	for poof in poof_sprites:
		poof.visible = false


func _set_event_solids_enabled(is_enabled: bool) -> void:
	_set_collision_disabled(event_solids, not is_enabled)


func _set_collision_disabled(root: Node, disabled: bool) -> void:
	if root == null:
		return
	if root is CollisionShape2D:
		var collision_shape := root as CollisionShape2D
		if collision_shape.is_inside_tree():
			collision_shape.set_deferred("disabled", disabled)
		else:
			collision_shape.disabled = disabled

	for child in root.get_children():
		_set_collision_disabled(child, disabled)


func _set_poof_frame(frame_index: int) -> void:
	for poof in poof_sprites:
		poof.region_rect = Rect2(
			Vector2(float(frame_index) * APPEAR_FRAME_STEP_X, 0.0),
			APPEAR_FRAME_SIZE
		)


func _set_fire_frame(sprite: Sprite2D, frame_index: int) -> void:
	if sprite == null:
		return

	sprite.region_rect = FIRE_FRAME_REGIONS[frame_index]


func _reset_message() -> void:
	if message == null:
		return

	if message.has_method("reset"):
		message.call("reset")
	else:
		message.visible = false


func _set_message_characters(count: int) -> void:
	if message == null:
		return

	if message.has_method("show_characters"):
		message.call("show_characters", count)
	else:
		message.visible = count > 0


func _message_has_visible_text() -> bool:
	if message == null:
		return false
	if not message.visible:
		return false
	if message.get("visible_character_count") == null:
		return true

	return int(message.get("visible_character_count")) > 0


func _get_total_message_characters() -> int:
	if message != null and message.has_method("get_total_character_count"):
		return int(message.call("get_total_character_count"))

	return 0


func _get_actor_sprites() -> Array[Sprite2D]:
	var actors: Array[Sprite2D] = []
	if left_fire != null:
		actors.append(left_fire)
	if old_man != null:
		actors.append(old_man)
	if right_fire != null:
		actors.append(right_fire)

	return actors


func _is_inside_active_room() -> bool:
	var transition_controller := _find_transition_controller()
	if transition_controller == null or not transition_controller.has_method("_get_current_room_node"):
		return false

	var current_room := transition_controller.call("_get_current_room_node") as Node
	if current_room == null:
		return false

	return _node_is_descendant_of(self, current_room)


func _find_transition_controller() -> Node:
	var current := get_parent()
	while current != null:
		if current.has_method("_get_current_room_node"):
			return current
		current = current.get_parent()

	return null


func _node_is_descendant_of(node: Node, possible_parent: Node) -> bool:
	var current := node
	while current != null:
		if current == possible_parent:
			return true
		current = current.get_parent()

	return false


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
