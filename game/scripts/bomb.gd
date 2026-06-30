extends Node2D

const ROOM_ENEMY_GROUP := "room_enemy"
const BOMB_TEXTURE := preload("res://assets/placeholders/bomb.png")
const EXPLOSION_TEXTURE := preload("res://assets/placeholders/enemy_appear_placeholder.png")
const FLASH_SHADER := preload("res://shaders/bomb_flash.gdshader")
const BOMB_FUSE_DURATION := 0.8
const EXPLOSION_STEP_DURATION := 1.0 / 60.0
const FIRST_EXPLOSION_STEPS := 18
const SECOND_EXPLOSION_STEPS := 8
const BLOCKER_REVEAL_FRAMES_FROM_END := 4
const EXPLOSION_CLOUD_COUNT := 3
const EXPLOSION_FRAME_SIZE := Vector2(16.0, 16.0)
const EXPLOSION_FRAME_STEP_X := 17.0
const BOMB_DAMAGE_UNITS := 4
const EXPLOSION_FRAME_FIRST := 0
const EXPLOSION_FRAME_LAST := 2
const FLASH_STRENGTH := 0.9
const FLASH_FRAMES := {
	3: true,
	4: true,
	5: true,
	9: true,
	10: true,
	11: true,
}
const FORMATION_LEFT := [
	Vector2(-16.0, -8.0),
	Vector2(-8.0, 8.0),
	Vector2(0.0, -8.0),
]
const FORMATION_RIGHT := [
	Vector2(0.0, -8.0),
	Vector2(8.0, 8.0),
	Vector2(16.0, -8.0),
]

enum BombState {
	FUSE,
	EXPLODING,
	DONE,
}

var state := BombState.FUSE
var fuse_time := 0.0
var explosion_time := 0.0
var explosion_step_index := -1
var blocker_hits_applied := false
var damaged_targets: Array[Node] = []
var bomb_sprite: Sprite2D
var explosion_sprites: Array[Sprite2D] = []
var flash_layer: CanvasLayer
var flash_rect: ColorRect


func _ready() -> void:
	add_to_group("placed_bomb")
	z_index = 35
	_create_sprites()
	_create_flash_overlay()
	set_process(true)


func place(bomb_global_position: Vector2, _owner: Node = null) -> void:
	global_position = bomb_global_position
	state = BombState.FUSE
	fuse_time = 0.0
	explosion_time = 0.0
	explosion_step_index = -1
	blocker_hits_applied = false
	damaged_targets.clear()
	_set_bomb_visible(true)
	_set_explosion_visible(false)
	_set_flash_active(false)


func is_bomb_explosion() -> bool:
	return state == BombState.EXPLODING


func get_current_explosion_rects() -> Array[Rect2]:
	if state != BombState.EXPLODING or explosion_step_index < 0:
		return []

	var rects: Array[Rect2] = []
	var offsets := _get_formation_offsets(explosion_step_index)
	for offset in offsets:
		rects.append(Rect2(global_position + offset - EXPLOSION_FRAME_SIZE * 0.5, EXPLOSION_FRAME_SIZE))

	return rects


func _process(delta: float) -> void:
	match state:
		BombState.FUSE:
			_update_fuse(delta)
		BombState.EXPLODING:
			_update_explosion(delta)


func _update_fuse(delta: float) -> void:
	fuse_time += delta
	if fuse_time >= BOMB_FUSE_DURATION:
		_start_explosion()


func _start_explosion() -> void:
	state = BombState.EXPLODING
	explosion_time = 0.0
	explosion_step_index = -1
	add_to_group("bomb_explosion")
	_play_audio_manager_sound("play_bomb_explode")
	_set_bomb_visible(false)
	_set_explosion_visible(true)
	_set_explosion_step(0)


func _update_explosion(delta: float) -> void:
	explosion_time += delta
	var total_steps := _get_total_explosion_steps()
	var next_step := mini(int(explosion_time / EXPLOSION_STEP_DURATION), total_steps - 1)
	if next_step != explosion_step_index:
		_set_explosion_step(next_step)

	if explosion_time >= float(total_steps) * EXPLOSION_STEP_DURATION:
		_finish_explosion()


func _set_explosion_step(step_index: int) -> void:
	explosion_step_index = step_index
	var texture_frame := EXPLOSION_FRAME_FIRST
	if step_index >= FIRST_EXPLOSION_STEPS:
		texture_frame = EXPLOSION_FRAME_LAST

	var frame_rect := Rect2(
		Vector2(float(texture_frame) * EXPLOSION_FRAME_STEP_X, 0.0),
		EXPLOSION_FRAME_SIZE
	)
	var offsets := _get_formation_offsets(step_index)
	for index in range(explosion_sprites.size()):
		var sprite := explosion_sprites[index]
		sprite.region_rect = frame_rect
		sprite.position = offsets[index]

	_set_flash_active(FLASH_FRAMES.has(step_index))
	_apply_enemy_hits()

	if step_index >= _get_blocker_reveal_step() and not blocker_hits_applied:
		blocker_hits_applied = true
		_apply_blocker_hits()


func _finish_explosion() -> void:
	state = BombState.DONE
	_set_flash_active(false)
	queue_free()


func _create_sprites() -> void:
	bomb_sprite = Sprite2D.new()
	bomb_sprite.name = "BombSprite"
	bomb_sprite.texture = BOMB_TEXTURE
	bomb_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bomb_sprite.centered = true
	add_child(bomb_sprite)

	for index in range(EXPLOSION_CLOUD_COUNT):
		var sprite := Sprite2D.new()
		sprite.name = "ExplosionCloud" + str(index + 1)
		sprite.texture = EXPLOSION_TEXTURE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = true
		sprite.region_enabled = true
		sprite.visible = false
		add_child(sprite)
		explosion_sprites.append(sprite)


func _create_flash_overlay() -> void:
	flash_layer = CanvasLayer.new()
	flash_layer.name = "BombScreenFlashLayer"
	flash_layer.layer = 100
	add_child(flash_layer)

	flash_rect = ColorRect.new()
	flash_rect.name = "BombScreenFlash"
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.size = get_viewport_rect().size
	flash_rect.visible = false
	var flash_material := ShaderMaterial.new()
	flash_material.shader = FLASH_SHADER
	flash_material.set_shader_parameter("strength", FLASH_STRENGTH)
	flash_rect.material = flash_material
	flash_layer.add_child(flash_rect)


func _set_bomb_visible(is_visible: bool) -> void:
	if bomb_sprite != null:
		bomb_sprite.visible = is_visible
		bomb_sprite.modulate = Color.WHITE


func _set_explosion_visible(is_visible: bool) -> void:
	for sprite in explosion_sprites:
		sprite.visible = is_visible


func _set_flash_active(is_active: bool) -> void:
	if flash_rect != null:
		flash_rect.visible = is_active
		if is_active:
			flash_rect.size = get_viewport_rect().size


func _get_formation_offsets(step_index: int) -> Array:
	return FORMATION_LEFT if step_index % 2 == 0 else FORMATION_RIGHT


func _get_total_explosion_steps() -> int:
	return FIRST_EXPLOSION_STEPS + SECOND_EXPLOSION_STEPS


func _get_blocker_reveal_step() -> int:
	return maxi(_get_total_explosion_steps() - BLOCKER_REVEAL_FRAMES_FROM_END, 0)


func _apply_enemy_hits() -> void:
	var explosion_rects := get_current_explosion_rects()
	for enemy in get_tree().get_nodes_in_group(ROOM_ENEMY_GROUP):
		if damaged_targets.has(enemy):
			continue
		if not enemy.has_method("can_be_hit_by_player_attack"):
			continue
		if not enemy.has_method("get_player_attack_hurt_rect"):
			continue
		if not enemy.has_method("receive_player_attack"):
			continue
		if not bool(enemy.call("can_be_hit_by_player_attack")):
			continue

		var enemy_rect: Rect2 = enemy.call("get_player_attack_hurt_rect")
		if _rects_intersect_any(explosion_rects, enemy_rect):
			damaged_targets.append(enemy)
			_deal_damage(enemy)


func _apply_blocker_hits() -> void:
	var explosion_rects := get_current_explosion_rects()
	for blocker in get_tree().get_nodes_in_group("dungeon_blocker"):
		if not blocker.has_method("try_open_from_bomb"):
			continue

		var trigger_rect := _get_blocker_bomb_trigger_rect(blocker)
		if trigger_rect.size == Vector2.ZERO:
			continue
		if _rects_intersect_any(explosion_rects, trigger_rect):
			blocker.call("try_open_from_bomb", self)


func _get_blocker_bomb_trigger_rect(blocker: Node) -> Rect2:
	var bomb_shape := blocker.get_node_or_null("BombTrigger/CollisionShape2D") as CollisionShape2D
	if bomb_shape == null or bomb_shape.disabled:
		return Rect2(Vector2.ZERO, Vector2.ZERO)

	var rectangle := bomb_shape.shape as RectangleShape2D
	if rectangle == null:
		return Rect2(Vector2.ZERO, Vector2.ZERO)

	return Rect2(bomb_shape.global_position - rectangle.size * 0.5, rectangle.size)


func _rects_intersect_any(rects: Array[Rect2], target_rect: Rect2) -> bool:
	for rect in rects:
		if rect.intersects(target_rect, true):
			return true

	return false


func _deal_damage(enemy: Node) -> void:
	for method_info in enemy.get_method_list():
		if str(method_info.get("name", "")) != "receive_player_attack":
			continue

		var args: Array = method_info.get("args", [])
		if args.size() >= 2:
			enemy.call("receive_player_attack", self, BOMB_DAMAGE_UNITS)
			return

	enemy.call("receive_player_attack", self)


func _play_audio_manager_sound(method_name: String) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method(method_name):
		audio_manager.call(method_name)
