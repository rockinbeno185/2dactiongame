extends CanvasLayer

@export var player_path: NodePath = NodePath("../Player")
@export var sword_slot_position := Vector2(152.0, 32.0)
@export var first_heart_position := Vector2(176.0, 40.0)
@export var heart_slot_size := Vector2(8.0, 8.0)
@export var level_number := 1
@export var level_digit_position := Vector2(64.0, 16.0)
@export var rupee_counter_position := Vector2(96.0, 24.0)
@export var key_counter_position := Vector2(96.0, 40.0)
@export var bomb_counter_position := Vector2(96.0, 48.0)

const HUD_SWORD_TEXTURE := preload("res://assets/placeholders/hud_sword.png")
const HEARTS_TEXTURE := preload("res://assets/placeholders/hearts_hp.png")
const NUMBERS_TEXTURE := preload("res://assets/placeholders/hud_numbers.png")
const HEART_EMPTY_RECT := Rect2(1.0, 1.0, 7.0, 8.0)
const HEART_HALF_RECT := Rect2(10.0, 1.0, 7.0, 8.0)
const HEART_FULL_RECT := Rect2(19.0, 1.0, 7.0, 8.0)
const NUMBER_GLYPH_SIZE := Vector2(8.0, 8.0)
const NUMBER_GLYPH_STEP := 9.0
const NUMBER_GLYPH_Y := 1.0
const X_GLYPH_INDEX := 0
const DIGIT_GLYPH_OFFSET := 1

var dynamic_sprites: Array[CanvasItem] = []
var heart_sprites: Array[Sprite2D] = []
var level_digit_sprite: Sprite2D
var rupee_counter_sprites: Array[Sprite2D] = []
var key_counter_sprites: Array[Sprite2D] = []
var bomb_counter_sprites: Array[Sprite2D] = []
var dynamic_hud_visible := true
var last_health_halves := 6
var last_max_health_halves := 6
var last_rupees := 0
var last_bombs := 0
var last_keys := 0


func _ready() -> void:
	_create_sword_sprite()
	level_digit_sprite = _create_number_sprite("LevelNumber", level_digit_position)
	rupee_counter_sprites = _create_counter_sprites("Rupees", rupee_counter_position)
	key_counter_sprites = _create_counter_sprites("Keys", key_counter_position)
	bomb_counter_sprites = _create_counter_sprites("Bombs", bomb_counter_position)
	_update_level_number(level_number)
	_connect_inventory_state()

	var player := get_node_or_null(player_path)
	if player != null and player.has_signal("health_changed"):
		player.health_changed.connect(_on_player_health_changed)

	if player != null and player.has_method("get_health_halves") and player.has_method("get_max_health_halves"):
		_on_player_health_changed(player.get_health_halves(), player.get_max_health_halves())
	else:
		_on_player_health_changed(6, 6)


func set_dynamic_visible(is_visible: bool) -> void:
	dynamic_hud_visible = is_visible
	for item in dynamic_sprites:
		if item != null:
			item.visible = is_visible
	_update_level_number(level_number)
	_on_inventory_counters_changed(last_rupees, last_bombs, last_keys)
	_on_player_health_changed(last_health_halves, last_max_health_halves)


func _create_sword_sprite() -> void:
	var sword_sprite := Sprite2D.new()
	sword_sprite.name = "AButtonSword"
	sword_sprite.texture = HUD_SWORD_TEXTURE
	sword_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sword_sprite.centered = false
	sword_sprite.position = sword_slot_position
	sword_sprite.z_index = 110
	add_child(sword_sprite)
	dynamic_sprites.append(sword_sprite)


func _create_counter_sprites(counter_name: String, counter_position: Vector2) -> Array[Sprite2D]:
	var sprites: Array[Sprite2D] = []
	for glyph_index in range(3):
		var glyph_sprite := _create_number_sprite(
			counter_name + str(glyph_index + 1),
			counter_position + Vector2(glyph_index * 8.0, 0.0)
		)
		sprites.append(glyph_sprite)

	return sprites


func _create_number_sprite(sprite_name: String, sprite_position: Vector2) -> Sprite2D:
	var number_sprite := Sprite2D.new()
	number_sprite.name = sprite_name
	number_sprite.texture = NUMBERS_TEXTURE
	number_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	number_sprite.centered = false
	number_sprite.region_enabled = true
	number_sprite.position = sprite_position
	number_sprite.z_index = 110
	add_child(number_sprite)
	dynamic_sprites.append(number_sprite)
	return number_sprite


func _connect_inventory_state() -> void:
	if not has_node("/root/InventoryState"):
		_on_inventory_counters_changed(0, 0, 0)
		return

	var inventory := get_node("/root/InventoryState")
	if inventory.has_signal("counters_changed"):
		inventory.counters_changed.connect(_on_inventory_counters_changed)

	_on_inventory_counters_changed(
		int(inventory.call("get_rupees")),
		int(inventory.call("get_bombs")),
		int(inventory.call("get_keys"))
	)


func _on_inventory_counters_changed(rupees: int, bombs: int, keys: int) -> void:
	last_rupees = rupees
	last_bombs = bombs
	last_keys = keys
	_update_counter(rupee_counter_sprites, rupees)
	_update_counter(bomb_counter_sprites, bombs)
	_update_counter(key_counter_sprites, keys)


func _update_level_number(level: int) -> void:
	level_digit_sprite.visible = dynamic_hud_visible
	_set_number_sprite_glyph(level_digit_sprite, DIGIT_GLYPH_OFFSET + clampi(level, 0, 9))


func _update_counter(counter_sprites: Array[Sprite2D], value: int) -> void:
	if counter_sprites.size() < 3:
		return

	value = clampi(value, 0, 99)
	counter_sprites[0].visible = dynamic_hud_visible
	_set_number_sprite_glyph(counter_sprites[0], X_GLYPH_INDEX)

	if value < 10:
		counter_sprites[1].visible = dynamic_hud_visible
		counter_sprites[2].visible = false
		_set_number_sprite_glyph(counter_sprites[1], DIGIT_GLYPH_OFFSET + value)
		return

	counter_sprites[1].visible = dynamic_hud_visible
	counter_sprites[2].visible = dynamic_hud_visible
	_set_number_sprite_glyph(counter_sprites[1], DIGIT_GLYPH_OFFSET + int(value / 10))
	_set_number_sprite_glyph(counter_sprites[2], DIGIT_GLYPH_OFFSET + value % 10)


func _set_number_sprite_glyph(number_sprite: Sprite2D, glyph_index: int) -> void:
	number_sprite.region_rect = Rect2(
		Vector2(1.0 + glyph_index * NUMBER_GLYPH_STEP, NUMBER_GLYPH_Y),
		NUMBER_GLYPH_SIZE
	)


func _on_player_health_changed(current_halves: int, max_halves: int) -> void:
	last_health_halves = current_halves
	last_max_health_halves = max_halves
	var heart_count := int(ceil(float(max_halves) / 2.0))
	_ensure_heart_sprites(heart_count)

	for heart_index in range(heart_sprites.size()):
		var heart_sprite := heart_sprites[heart_index]
		heart_sprite.visible = dynamic_hud_visible and heart_index < heart_count

		var heart_halves := clampi(current_halves - heart_index * 2, 0, 2)
		heart_sprite.region_rect = _get_heart_region(heart_halves)


func _ensure_heart_sprites(heart_count: int) -> void:
	while heart_sprites.size() < heart_count:
		var heart_sprite := Sprite2D.new()
		heart_sprite.name = "Heart" + str(heart_sprites.size() + 1)
		heart_sprite.texture = HEARTS_TEXTURE
		heart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart_sprite.centered = false
		heart_sprite.region_enabled = true
		heart_sprite.position = first_heart_position + Vector2(heart_sprites.size(), 0.0) * heart_slot_size
		heart_sprite.z_index = 110
		heart_sprites.append(heart_sprite)
		add_child(heart_sprite)
		dynamic_sprites.append(heart_sprite)


func _get_heart_region(heart_halves: int) -> Rect2:
	if heart_halves >= 2:
		return HEART_FULL_RECT
	if heart_halves == 1:
		return HEART_HALF_RECT

	return HEART_EMPTY_RECT
