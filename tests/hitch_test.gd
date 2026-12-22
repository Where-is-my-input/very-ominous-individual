extends "res://tests/pad_case.gd"
## One long frame, on the real clock: it burns and cools down no more than the
## player could have moved in it.

const LONG_FRAME_MSEC := 1500

func test_a_long_frame_does_not_kill() -> void:
	var player: CharacterBody2D = load("res://Scenes/player.tscn").instantiate()
	player.set_script(load("res://tests/lit_player.gd"))
	add_child(player)
	player.brightness = 1.0
	await wait_until(func() -> bool: return player.health < 100.0, 2.0)
	player.health = 100.0
	player.jumpCD = 0.0
	var tick := Engine.get_physics_frames()
	OS.delay_msec(LONG_FRAME_MSEC)
	await frames(2)
	var ticks := Engine.get_physics_frames() - tick
	print("  %d ms frame: %d ticks, health %.1f, jump cooldown %.1f" % [LONG_FRAME_MSEC, ticks, player.health, player.jumpCD])
	check_between(ticks, 1, 2 * Engine.max_physics_steps_per_frame, "the engine caps a frame's ticks")
	check_near(player.health, 100.0 - ticks, 0.01, "burns by the tick")
	check_near(player.jumpCD, float(ticks), 0.01, "cools down by the tick")
