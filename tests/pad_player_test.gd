extends "res://tests/pad_case.gd"
## The player on a stick moves exactly as on the keys: the same speeds, no
## flicker, no falling through a platform by accident.

const SPEED := 300.0

var player: CharacterBody2D

## A one way platform high above a floor, and the player standing on it.
func before_each() -> void:
	add_child(ground(Vector2(0, 0), true))
	add_child(ground(Vector2(0, 400), false))
	player = load("res://Scenes/player.tscn").instantiate()
	player.position = Vector2(0, -40)
	withoutLight(player)
	add_child(player)
	check(await wait_until(player.is_on_floor, 3.0), "stands on the platform")

func ground(at: Vector2, oneWay: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(4000, 20)
	shape.shape = box
	shape.one_way_collision = oneWay
	body.add_child(shape)
	body.position = at
	return body

func test_a_stick_walks_at_full_speed_and_never_flickers() -> void:
	var sprite := player.get_node("Sprite2D") as Node2D
	for x: float in [0.55, 0.9, 0.62, 1.0, 0.71]:
		stick(x, 0.1)
		await physics_frames(2)
		check_eq(player.velocity.x, SPEED, "pushed %.2f right" % x)
		check_eq(player.facing, 1, "faces right at %.2f" % x)
		check_gt(sprite.global_transform.x.x, 0.0, "drawn facing right at %.2f" % x)
	for x: float in [-0.55, -0.9, -0.62, -1.0]:
		stick(x, 0.1)
		await physics_frames(2)
		check_eq(player.velocity.x, -SPEED, "pushed %.2f" % x)
		check_eq(player.facing, -1, "faces left at %.2f" % x)
		check_lt(sprite.global_transform.x.x, 0.0, "drawn facing left at %.2f" % x)
	for x: float in [0.2, -0.1, 0.3]:
		stick(x, 0.0)
		await physics_frames(2)
		check_eq(player.velocity.x, 0.0, "a stick near its centre stands still")
		check_eq(player.facing, -1, "and turns nobody")

func test_the_d_pad_and_the_keys_walk_the_same() -> void:
	button(JOY_BUTTON_DPAD_LEFT, true)
	await physics_frames(2)
	check_eq(player.velocity.x, -SPEED, "d-pad left")
	button(JOY_BUTTON_DPAD_LEFT, false)
	key(KEY_D, true)
	await physics_frames(2)
	check_eq(player.velocity.x, SPEED, "D")
	key(KEY_A, true)
	await physics_frames(2)
	check_eq(player.velocity.x, 0.0, "both keys cancel out")
	key(KEY_A, false)
	key(KEY_D, false)

func test_a_jumps() -> void:
	button(JOY_BUTTON_A, true)
	await physics_frames(2)
	button(JOY_BUTTON_A, false)
	check_lt(player.velocity.y, 0.0, "goes up")

func test_a_dash_goes_one_of_the_keyboards_ways() -> void:
	player.dashPowerUp()
	var ways := {
		Vector2(0.8, 0.3): Vector2(1, 0), Vector2(-0.95, -0.2): Vector2(-1, 0),
		Vector2(0.7, -0.7): Vector2(1, -1), Vector2(-0.6, -0.75): Vector2(-1, -1),
	}
	for lean: Vector2 in ways:
		for dashButton: JoyButton in [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER]:
			player.dashCD = 100
			player.dashes = 1
			player.isDashing = false
			stick(lean.x, lean.y)
			await physics_frames(1)
			button(dashButton, true)
			await physics_frames(2)
			button(dashButton, false)
			check(player.isDashing, "dashes leaning %s" % lean)
			check_eq(player.dashDirection, ways[lean], "leaning %s" % lean)
			stick(0.0, 0.0)
			await wait_until(func() -> bool: return !player.isDashing, 2.0)

func test_a_low_stick_keeps_the_player_on_the_platform() -> void:
	for lean: Vector2 in [Vector2(0.8, 0.55), Vector2(-0.75, 0.65), Vector2(0.9, 0.0), Vector2(0.0, 0.4)]:
		for i in 6:
			stick(lean.x, lean.y + 0.01 * (i % 2))
			await physics_frames(1)
		check(onPlatform(), "leaning %s" % lean)
	# Let go of from a low lean: both axes shrink together.
	for left: float in [0.9, 0.75, 0.6, 0.4, 0.2, 0.0]:
		stick(0.75 * left, 0.7 * left)
		await physics_frames(1)
	await physics_frames(3)
	check(onPlatform(), "letting go of the stick")

func test_down_falls_through_on_every_device() -> void:
	stick(0.1, 0.9)
	check(await falls(), "the stick")
	stick(0.0, 0.0)
	await backUp()
	button(JOY_BUTTON_DPAD_DOWN, true)
	check(await falls(), "the d-pad")
	button(JOY_BUTTON_DPAD_DOWN, false)
	await backUp()
	key(KEY_S, true)
	check(await falls(), "the key")
	key(KEY_S, false)

func test_a_stick_held_down_counts_once() -> void:
	var pushes := 0
	for i in 20:
		stick(0.0, 0.9 - 0.05 * (i % 3))
		if player.stickPushedDown():
			pushes += 1
	check_eq(pushes, 1, "one push, however many events")

func test_b_or_the_trigger_carries_a_box() -> void:
	for pulled: bool in [false, true]:
		var box := load("res://Scenes/rb_box.tscn").instantiate() as RigidBody2D
		box.position = player.position + Vector2(36, 0)
		add_child(box)
		await physics_frames(2)
		if pulled:
			push(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		else:
			button(JOY_BUTTON_B, true)
		check(await wait_until(func() -> bool: return box.held, 2.0), "picks the box up")
		push(JOY_AXIS_TRIGGER_RIGHT, 0.9 if pulled else 0.1)
		await physics_frames(3)
		check(box.held, "a trigger that moves a little drops nothing")
		check_near(box.global_position.x - player.global_position.x, 25.0, 1.0, "held in front")
		button(JOY_BUTTON_B, false)
		push(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await physics_frames(3)
		check(!box.held, "lets it go")
		box.queue_free()
		await physics_frames(2)

func test_b_pulls_a_lever() -> void:
	var lever := load("res://Scenes/switch.tscn").instantiate() as Node2D
	lever.position = player.position + Vector2(40, 0)
	add_child(lever)
	await physics_frames(2)
	check(Stats.light1, "the lamp is on")
	button(JOY_BUTTON_B, true)
	check(await wait_until(func() -> bool: return !Stats.light1, 2.0), "the lever turns it off")
	button(JOY_BUTTON_B, false)

func onPlatform() -> bool:
	return player.is_on_floor() && player.position.y < 0.0

func falls() -> bool:
	return await wait_until(func() -> bool: return player.position.y > 20.0, 1.0)

func backUp() -> void:
	player.velocity = Vector2.ZERO
	player.position = Vector2(0, -40)
	await physics_frames(2)
	check(await wait_until(onPlatform, 3.0), "back on the platform")
