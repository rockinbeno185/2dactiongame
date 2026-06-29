extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"


func _initialize() -> void:
	var scene := load(DUNGEON_TEST_SCENE) as PackedScene
	if scene == null:
		push_error("Could not load " + DUNGEON_TEST_SCENE + ".")
		quit(1)
		return

	var root := scene.instantiate()
	root.set("play_start_intro", false)
	get_root().add_child(root)

	await process_frame
	await physics_frame

	var player := root.get_node("Player") as CharacterBody2D
	player.set("contact_damage_cooldown", 0.2)
	player.call("set_controls_enabled", true)

	var starting_health := int(player.call("get_health_halves"))
	if not bool(player.call("take_damage", 1)):
		_fail(root, "Normal damage did not register.")
		return
	if int(player.call("get_health_halves")) != starting_health - 1:
		_fail(root, "Normal damage should lower hearts when debug invincibility is off.")
		return

	player.call("restore_full_health")
	player.set("contact_damage_cooldown_remaining", 0.0)
	player.set("damage_knockback_time_remaining", 0.0)
	player.call("set_debug_invincibility_enabled", true)

	starting_health = int(player.call("get_health_halves"))
	if not bool(player.call("take_damage", 1)):
		_fail(root, "Debug invincibility damage should still register a hit reaction.")
		return

	var passed := int(player.call("get_health_halves")) == starting_health
	passed = passed and bool(player.call("is_damage_recoiling"))
	passed = passed and bool(player.call("is_invincible"))

	player.call("set_debug_invincibility_enabled", false)
	player.set("contact_damage_cooldown_remaining", 0.0)
	player.set("damage_knockback_time_remaining", 0.0)

	if not bool(player.call("take_damage", 1)):
		_fail(root, "Damage did not register after debug invincibility was turned off.")
		return
	passed = passed and int(player.call("get_health_halves")) == starting_health - 1

	if passed:
		root.free()
		print("Debug invincibility check passed.")
		quit(0)
	else:
		_fail(
			root,
			"Debug invincibility check failed. "
			+ "health="
			+ str(player.call("get_health_halves"))
			+ " recoiling="
			+ str(player.call("is_damage_recoiling"))
			+ " invincible="
			+ str(player.call("is_invincible"))
		)


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
