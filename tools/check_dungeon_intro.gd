extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const PLAYER_FINAL_POSITION := Vector2(128.0, 212.0)
const POSITION_TOLERANCE := 1.0


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("intro_black_hold_duration", 0.01)
	root.set("intro_wipe_duration", 0.01)
	root.set("intro_entry_walk_duration", 0.01)
	get_root().add_child(root)

	await process_frame

	if not bool(root.get("transitioning")):
		push_error("Dungeon intro did not start with controls locked.")
		root.free()
		quit(1)
		return

	var hud_layer := root.get_node("HudLayer") as CanvasLayer
	var sword := hud_layer.get_node("AButtonSword") as CanvasItem
	var first_heart := hud_layer.get_node("Heart1") as CanvasItem
	if sword.visible or first_heart.visible:
		push_error("Dynamic HUD appeared during the black dungeon intro.")
		root.free()
		quit(1)
		return

	var frame_limit := 120
	while bool(root.get("transitioning")) and frame_limit > 0:
		await process_frame
		frame_limit -= 1

	var player := root.get_node("Player") as Node2D
	var hud := root.get_node("HudLayer/Hud") as CanvasItem
	var intro_wipe := root.get_node("IntroWipe") as CanvasItem

	var passed := not bool(root.get("transitioning"))
	passed = passed and player.visible
	passed = passed and bool(player.get("controls_enabled"))
	passed = passed and player.position.distance_to(PLAYER_FINAL_POSITION) <= POSITION_TOLERANCE
	passed = passed and hud.visible
	passed = passed and sword.visible
	passed = passed and first_heart.visible
	passed = passed and not intro_wipe.visible

	if not passed:
		push_error(
			"Dungeon intro failed. "
			+ "transitioning="
			+ str(root.get("transitioning"))
			+ " player_visible="
			+ str(player.visible)
			+ " controls_enabled="
			+ str(player.get("controls_enabled"))
			+ " player_position="
			+ str(player.position)
			+ " hud_visible="
			+ str(hud.visible)
			+ " sword_visible="
			+ str(sword.visible)
			+ " first_heart_visible="
			+ str(first_heart.visible)
			+ " intro_wipe_visible="
			+ str(intro_wipe.visible)
		)
		root.free()
		quit(1)
		return

	root.free()
	print("Dungeon intro check passed.")
	quit()
