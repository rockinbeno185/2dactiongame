@tool
extends Node2D

const GLYPH_COORDS := {
	"0": Vector2i(0, 0),
	"1": Vector2i(0, 1),
	"2": Vector2i(1, 0),
	"3": Vector2i(1, 1),
	"4": Vector2i(2, 0),
	"5": Vector2i(2, 1),
	"6": Vector2i(3, 0),
	"7": Vector2i(3, 1),
	"8": Vector2i(4, 0),
	"9": Vector2i(4, 1),
	"A": Vector2i(5, 0),
	"B": Vector2i(5, 1),
	"C": Vector2i(6, 0),
	"D": Vector2i(6, 1),
	"E": Vector2i(7, 0),
	"F": Vector2i(7, 1),
	"G": Vector2i(8, 0),
	"H": Vector2i(8, 1),
	"I": Vector2i(9, 0),
	"J": Vector2i(9, 1),
	"K": Vector2i(10, 0),
	"L": Vector2i(10, 1),
	"M": Vector2i(11, 0),
	"N": Vector2i(11, 1),
	"O": Vector2i(12, 0),
	"P": Vector2i(12, 1),
	"Q": Vector2i(13, 0),
	"R": Vector2i(13, 1),
	"S": Vector2i(14, 0),
	"T": Vector2i(14, 1),
	"U": Vector2i(15, 0),
	"V": Vector2i(15, 1),
	"W": Vector2i(0, 2),
	"X": Vector2i(0, 3),
	"Y": Vector2i(1, 2),
	"Z": Vector2i(1, 3),
	".": Vector2i(6, 2),
	"!": Vector2i(4, 3),
	"?": Vector2i(7, 2),
	"-": Vector2i(7, 3),
}

@export var font_texture: Texture2D:
	set(value):
		font_texture = value
		queue_redraw()

@export var lines: PackedStringArray = PackedStringArray([""]):
	set(value):
		lines = value
		queue_redraw()

@export var visible_character_count := -1:
	set(value):
		visible_character_count = value
		queue_redraw()

@export var glyph_size := Vector2(8.0, 8.0):
	set(value):
		glyph_size = value
		queue_redraw()

@export var glyph_step := 8.0:
	set(value):
		glyph_step = value
		queue_redraw()

@export var line_height := 8.0:
	set(value):
		line_height = value
		queue_redraw()

@export var center_lines := true:
	set(value):
		center_lines = value
		queue_redraw()

@export var preview_full_text_in_editor := true:
	set(value):
		preview_full_text_in_editor = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func reset() -> void:
	visible_character_count = 0
	visible = false
	queue_redraw()


func show_characters(count: int) -> void:
	visible_character_count = clampi(count, 0, get_total_character_count())
	visible = visible_character_count > 0
	queue_redraw()


func show_full() -> void:
	show_characters(get_total_character_count())


func get_total_character_count() -> int:
	var total := 0
	for line in lines:
		total += line.length()

	return total


func _draw() -> void:
	if font_texture == null:
		return

	var max_visible_characters := _get_draw_character_count()
	if max_visible_characters <= 0:
		return

	var block_width := _get_block_width()
	var character_index := 0
	for line_index in range(lines.size()):
		var line := lines[line_index]
		var draw_position := Vector2(0.0, float(line_index) * line_height)
		if center_lines:
			draw_position.x = (block_width - _get_line_width(line)) * 0.5

		for letter_index in range(line.length()):
			if character_index >= max_visible_characters:
				return

			var character := line.substr(letter_index, 1).to_upper()
			if character != " " and GLYPH_COORDS.has(character):
				_draw_glyph(character, draw_position)

			draw_position.x += glyph_step
			character_index += 1


func _draw_glyph(character: String, draw_position: Vector2) -> void:
	var glyph_coord: Vector2i = GLYPH_COORDS[character]
	draw_texture_rect_region(
		font_texture,
		Rect2(draw_position, glyph_size),
		Rect2(
			Vector2(
				float(glyph_coord.x) * glyph_size.x,
				float(glyph_coord.y) * glyph_size.y
			),
			glyph_size
		)
	)


func _get_draw_character_count() -> int:
	if Engine.is_editor_hint() and preview_full_text_in_editor:
		return get_total_character_count()
	if visible_character_count < 0:
		return get_total_character_count()

	return clampi(visible_character_count, 0, get_total_character_count())


func _get_block_width() -> float:
	var width := 0.0
	for line in lines:
		width = maxf(width, _get_line_width(line))

	return width


func _get_line_width(line: String) -> float:
	if line.is_empty():
		return 0.0

	return float(line.length()) * glyph_step
