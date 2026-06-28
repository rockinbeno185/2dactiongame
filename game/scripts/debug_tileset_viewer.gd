extends Control

const TilesetCanvas := preload("res://scripts/debug_tileset_canvas.gd")

var info_label: Label


func _ready() -> void:
	_build_layout()


func _build_layout() -> void:
	var split := HSplitContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(split)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	var canvas: Control = TilesetCanvas.new()
	scroll.add_child(canvas)
	canvas.tile_focus_changed.connect(_on_tile_focus_changed)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(230, 0)
	split.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.text = "Move the mouse over the tileset."
	margin.add_child(info_label)


func _on_tile_focus_changed(info_text: String) -> void:
	info_label.text = info_text
