extends SceneTree

const DUNGEON_TEST_SCENE := "res://scenes/dungeon_test.tscn"
const FRAME_LIMIT := 120
const POSITION_TOLERANCE := 0.01
const DAMAGE_GRAY_BROWN := Color(252.0 / 255.0, 252.0 / 255.0, 252.0 / 255.0)
const DAMAGE_GRAY_ORANGE := Color(188.0 / 255.0, 188.0 / 255.0, 188.0 / 255.0)
const DAMAGE_GRAY_GREEN := Color(116.0 / 255.0, 116.0 / 255.0, 116.0 / 255.0)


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
	var sprite := player.get_node("Sprite") as Sprite2D
	var collision := player.get_node("CollisionShape2D") as CollisionShape2D
	var material := sprite.material as ShaderMaterial
	if material == null:
		_fail(root, "Player sprite does not have a damage palette material.")
		return

	collision.disabled = true
	player.position = Vector2(128.0, 152.0)
	player.set("contact_damage_cooldown", 0.34)
	player.set("damage_knockback_distance", 32.0)
	player.set("damage_knockback_duration", 0.12)
	player.set("damage_palette_frame_duration", 0.05)
	player.call("set_controls_enabled", true)

	var source := Node2D.new()
	root.add_child(source)
	source.global_position = player.global_position - Vector2(16.0, 0.0)

	var start_position := player.position
	if not bool(player.call("take_damage", 1, source)):
		_fail(root, "Player did not accept damage from a source.")
		return

	var passed := int(player.call("get_health_halves")) == 5
	passed = passed and bool(player.call("is_invincible"))
	passed = passed and bool(player.call("is_damage_recoiling"))
	passed = passed and bool(material.get_shader_parameter("enabled"))
	passed = passed and _color_matches(material.get_shader_parameter("brown_color"), DAMAGE_GRAY_BROWN)
	passed = passed and _color_matches(material.get_shader_parameter("orange_color"), DAMAGE_GRAY_ORANGE)
	passed = passed and _color_matches(material.get_shader_parameter("green_color"), DAMAGE_GRAY_GREEN)
	if not passed:
		_fail(root, "Initial damage response did not enter recoil, invincibility, and gray palette.")
		return

	var frame_limit := FRAME_LIMIT
	while bool(player.call("is_damage_recoiling")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	if bool(player.call("is_damage_recoiling")):
		_fail(root, "Player damage recoil did not finish.")
		return

	passed = player.position.x > start_position.x + 20.0
	passed = passed and absf(player.position.y - start_position.y) <= POSITION_TOLERANCE
	passed = passed and bool(player.call("is_invincible"))
	passed = passed and bool(player.get("controls_enabled"))
	passed = passed and not _palette_matches(material, DAMAGE_GRAY_BROWN, DAMAGE_GRAY_ORANGE, DAMAGE_GRAY_GREEN)
	if not passed:
		_fail(
			root,
			"Player did not keep post-recoil invincibility and palette cycling. "
			+ "start="
			+ str(start_position)
			+ " current="
			+ str(player.position)
			+ " invincible="
			+ str(player.call("is_invincible"))
			+ " controls="
			+ str(player.get("controls_enabled"))
		)
		return

	frame_limit = FRAME_LIMIT
	while bool(player.call("is_invincible")) and frame_limit > 0:
		await physics_frame
		frame_limit -= 1

	passed = not bool(player.call("is_invincible"))
	passed = passed and not bool(material.get_shader_parameter("enabled"))
	if passed:
		root.free()
		print("Player damage response check passed.")
		quit(0)
	else:
		_fail(root, "Player did not return to normal after invincibility ended.")


func _color_matches(actual_variant, expected: Color) -> bool:
	var actual := actual_variant as Color
	return (
		is_equal_approx(actual.r, expected.r)
		and is_equal_approx(actual.g, expected.g)
		and is_equal_approx(actual.b, expected.b)
	)


func _palette_matches(material: ShaderMaterial, brown: Color, orange: Color, green: Color) -> bool:
	return (
		_color_matches(material.get_shader_parameter("brown_color"), brown)
		and _color_matches(material.get_shader_parameter("orange_color"), orange)
		and _color_matches(material.get_shader_parameter("green_color"), green)
	)


func _fail(root: Node, message: String) -> void:
	push_error(message)
	root.free()
	quit(1)
