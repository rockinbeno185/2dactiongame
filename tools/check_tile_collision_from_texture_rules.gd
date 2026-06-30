extends SceneTree

const DUNGEON_SCENE_PATH := "res://scenes/dungeon_test.tscn"
const TileRules := preload("res://scripts/first_room_tile_rules.gd")


func _initialize() -> void:
	var scene := load(DUNGEON_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_SCENE_PATH + ".")
		quit(1)
		return

	var dungeon := scene.instantiate()
	dungeon.set("play_start_intro", false)
	root.add_child(dungeon)
	await process_frame
	await physics_frame

	var passed := _check_special_tile_rules()
	passed = _check_world_rooms(dungeon) and passed
	dungeon.free()
	if not passed:
		quit(1)
		return

	print("Tile collision texture-rule check passed.")
	quit()


func _check_special_tile_rules() -> bool:
	if TileRules.is_walkable_tile(0, Vector2i(10, 14)):
		push_error("Water atlas tile source 0 (10,14) should not be walkable.")
		return false
	if TileRules.is_player_only_solid_tile(0, Vector2i(10, 14)):
		push_error("Water atlas tile source 0 (10,14) should not be player-only; enemies need to be blocked too.")
		return false
	if not TileRules.is_actor_only_solid_tile(0, Vector2i(10, 14)):
		push_error("Water atlas tile source 0 (10,14) should block actors, not beams or arrows.")
		return false

	return true


func _check_world_rooms(dungeon: Node) -> bool:
	var world := dungeon.get_node_or_null("World")
	if world == null:
		push_error("Dungeon test scene is missing World.")
		return false

	var passed := true
	for room_scene in world.get_children():
		if not room_scene is Node:
			continue

		var room := room_scene.get_node_or_null("Room")
		if room == null:
			push_error(room_scene.name + " is missing Room.")
			passed = false
			continue

		var tiles := room.get_node_or_null("Tiles") as TileMapLayer
		var solids := room.get_node_or_null("Solids") as StaticBody2D
		if tiles == null:
			push_error(room_scene.name + " is missing Room/Tiles.")
			passed = false
			continue
		if solids == null:
			push_error(room_scene.name + " is missing Room/Solids.")
			passed = false
			continue

		passed = _check_room_tiles(room_scene.name, tiles, solids) and passed

	return passed


func _check_room_tiles(room_name: String, tiles: TileMapLayer, solids: StaticBody2D) -> bool:
	var solid_tile_centers := _direct_tile_collision_centers(solids)
	var player_only_tile_centers := {}
	var player_only_solids := solids.get_node_or_null("PlayerOnlySolids") as StaticBody2D
	if player_only_solids != null:
		player_only_tile_centers = _direct_tile_collision_centers(player_only_solids)
	var actor_only_tile_centers := {}
	var actor_only_solids := solids.get_node_or_null("ActorOnlySolids") as StaticBody2D
	if actor_only_solids != null:
		actor_only_tile_centers = _direct_tile_collision_centers(actor_only_solids)
	var clearance_cells: Array = solids.get("collision_clearance_cells")

	for cell in tiles.get_used_cells():
		if _solids_clears_cell(solids, clearance_cells, cell):
			continue
		var source_id := tiles.get_cell_source_id(cell)
		var atlas_coords := tiles.get_cell_atlas_coords(cell)
		if TileRules.is_walkable_tile(source_id, atlas_coords):
			continue

		var center_key := _cell_center_key(cell)
		if TileRules.is_player_only_solid_tile(source_id, atlas_coords):
			if not player_only_tile_centers.has(center_key):
				push_error(_missing_collision_message(room_name, cell, atlas_coords, "player-only"))
				return false
		elif TileRules.is_actor_only_solid_tile(source_id, atlas_coords):
			if not actor_only_tile_centers.has(center_key):
				push_error(_missing_collision_message(room_name, cell, atlas_coords, "actor-only"))
				return false
		elif not solid_tile_centers.has(center_key):
			push_error(_missing_collision_message(room_name, cell, atlas_coords, "solid"))
			return false

	return true


func _solids_clears_cell(solids: StaticBody2D, clearance_cells: Array, cell: Vector2i) -> bool:
	if clearance_cells.has(cell):
		return true
	if solids.has_method("_is_collision_clearance_cell"):
		return bool(solids.call("_is_collision_clearance_cell", cell))

	return false


func _direct_tile_collision_centers(root_node: Node) -> Dictionary:
	var centers := {}
	for child in root_node.get_children():
		var collision_shape := child as CollisionShape2D
		if collision_shape == null:
			continue

		var rectangle := collision_shape.shape as RectangleShape2D
		if rectangle == null:
			continue
		if rectangle.size != Vector2(TileRules.TILE_SIZE, TileRules.TILE_SIZE):
			continue

		centers[_position_key(collision_shape.position)] = true

	return centers


func _cell_center_key(cell: Vector2i) -> Vector2i:
	return Vector2i(
		cell.x * TileRules.TILE_SIZE + TileRules.TILE_SIZE / 2,
		cell.y * TileRules.TILE_SIZE + TileRules.TILE_SIZE / 2
	)


func _position_key(position: Vector2) -> Vector2i:
	return Vector2i(roundi(position.x), roundi(position.y))


func _missing_collision_message(room_name: String, cell: Vector2i, atlas_coords: Vector2i, label: String) -> String:
	return (
		room_name
		+ " tile "
		+ str(cell)
		+ " uses non-walkable atlas coord "
		+ str(atlas_coords)
		+ " but has no matching "
		+ label
		+ " collision."
	)
