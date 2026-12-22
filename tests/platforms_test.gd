extends "res://tests/run_case.gd"
## Moving platforms: they carry whoever stands on them, there and back, let them
## up from below and down through.

## The moving part of an area's platform, which is on.
func platform(number: int) -> Node2D:
	await only([number])
	for spider: Node2D in things(number, SPIDER):
		spider.free()
	# In the dark: the lamps are not what is checked here.
	for lamp: Node in get_tree().get_nodes_in_group(LightMeter.LAMPS):
		(lamp as PointLight2D).enabled = false
	var one := things(number, "res://Scenes/moving_platform.tscn")[0]
	if !one.get("state"):
		one.call("switch")
	return one.get_node("Path2D/AnimatableBody2D") as Node2D

func board(body: Node2D) -> void:
	await put(body.global_position - Vector2(0, 45))
	check(await soon(player.is_on_floor, 60), "lands on it")
	await physics_frames(5)

func test_it_carries_the_player_there_and_back() -> void:
	# Level in 2 and 6, up a slope in 3.
	for number: int in [2, 3, 6]:
		var body := await platform(number)
		await board(body)
		var from := player.global_position - body.global_position
		var low := player.global_position.x
		var high := low
		var turns := 0
		var way := 0.0
		for tick in 260:
			var before := player.global_position.x
			await physics_frames(1)
			var now := player.global_position
			if (now - body.global_position - from).length() > 20.0:
				fail("area %d, tick %d: left behind, %s from it" % [number, tick, now - body.global_position])
				break
			if signf(now.x - before) != way && absf(now.x - before) > 1.0:
				way = signf(now.x - before)
				turns += 1
			low = minf(low, now.x)
			high = maxf(high, now.x)
		check_gt(high - low, 250.0, "area %d: carried far" % number)
		check_ge(turns, 2, "area %d: there and back" % number)

func test_dropping_through_and_jumping_up_through() -> void:
	var body := await platform(2)
	await board(body)
	await press(KEY_S)
	await physics_frames(16)
	check_gt(player.global_position.y, body.global_position.y + 20.0, "down through it")
	check(await soon(player.is_on_floor, 120), "to the floor below")
	var under := player.global_position.y
	# A jump comes down to its height 52 ticks later, 330 px further along.
	var comesBy := func() -> bool:
		var before := body.global_position.x
		await physics_frames(1)
		var way := signf(body.global_position.x - before)
		return absf((player.global_position.x - body.global_position.x) * way - 330.0) < 10.0
	check(await soon(comesBy, 300), "it comes by")
	key(JUMP, true)
	check(await soon(func() -> bool: return player.global_position.y < under - 40.0, 60), "jumps")
	check(await soon(player.is_on_floor, 120), "lands")
	check_lt(player.global_position.y, body.global_position.y, "up through it, onto it")
