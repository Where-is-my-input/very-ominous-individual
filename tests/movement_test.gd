extends "res://tests/run_case.gd"
## How far the player gets: a jump, a dash and a run, in px and ticks. The areas are
## built for these: what only draws the player must not change them.

# As they were with the first picture of the player (22 December 2026).
const JUMP_HIGH := 159.0254
const JUMP_TICKS := 69
const RUN_FAR := 150.0
const DASHES: Dictionary[Vector2, Vector2] = {
	Vector2(1, 0): Vector2(180, 0), Vector2(-1, 0): Vector2(-180, 0), Vector2(1, -1): Vector2(180, -87.5),
}

func test_a_jump_is_as_high_and_as_long() -> void:
	await onOpenFloor()
	var from := player.global_position
	key(JUMP, true)
	await physics_frames(1)
	key(JUMP, false)
	var highest := 0.0
	var ticks := 0
	while ticks < 200 && (ticks < 5 || !player.is_on_floor()):
		await physics_frames(1)
		ticks += 1
		highest = maxf(highest, from.y - player.global_position.y)
	check_near(highest, JUMP_HIGH, 0.01, "how high")
	check_eq(ticks, JUMP_TICKS, "how long")
	check_near(player.global_position.distance_to(from), 0.0, 0.1, "and back where it was")

func test_a_run_and_a_dash_are_as_long() -> void:
	await onOpenFloor()
	var from := player.global_position.x
	key(RIGHT, true)
	await physics_frames(30)
	key(RIGHT, false)
	await physics_frames(5)
	check_near(player.global_position.x - from, RUN_FAR, 0.01, "half a second's run")
	player.call("dashPowerUp")
	await physics_frames(2)
	for way: Vector2 in DASHES:
		await onOpenFloor()
		player.set("health", 100.0)
		player.set("dashCD", 100.0)
		var stood := player.global_position
		var keys: Array[Key] = [RIGHT if way.x > 0.0 else LEFT]
		if way.y < 0.0:
			keys.append(KEY_W)
		for code in keys:
			key(code, true)
		key(DASH, true)
		await physics_frames(3)
		for code: Key in keys + [DASH]:
			key(code, false)
		await soon(func() -> bool: return !(player.get("isDashing") as bool), 30)
		check_near(player.global_position.x - stood.x, DASHES[way].x, 0.05, "a dash to %s" % way)
		check_near(player.global_position.y - stood.y, DASHES[way].y, 0.05, "and how high")

