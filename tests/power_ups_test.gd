extends "res://tests/run_case.gd"
## The double jump and the dash: not there before they are picked up, there for the
## rest of the run after, counted once and gone from the map.

const JUMP_POWER := "res://Scenes/jump_power_up.tscn"
const DASH_POWER := "res://Scenes/dash_power_up.tscn"

## On a floor with room, with everything ready.
func ready_() -> void:
	await onOpenFloor()
	await physics_frames(110)

## The jumps a held-back player gets out of pressing jump again and again before
## landing.
func jumps() -> int:
	await ready_()
	var count := 0
	for i in 4:
		key(JUMP, true)
		await physics_frames(3)
		if player.velocity.y < -400.0:
			count += 1
		key(JUMP, false)
		await physics_frames(35)
		if player.is_on_floor():
			break
	return count

## How far the player goes in the ticks of a dash, pressing it while walking.
func reach() -> float:
	await ready_()
	key(RIGHT, true)
	await physics_frames(3)
	var from := player.global_position.x
	key(DASH, true)
	await physics_frames(8)
	key(DASH, false)
	key(RIGHT, false)
	return player.global_position.x - from

func test_the_double_jump() -> void:
	check_eq(await jumps(), 1, "one jump before it")
	await collect(4, JUMP_POWER)
	check_eq(Stats.collected, 1.0, "it counts")
	check_eq(await jumps(), 2, "two after it")
	await checkGone(4, JUMP_POWER)
	check_eq(await jumps(), 2, "still two")

func test_the_dash() -> void:
	check_lt(await reach(), 60.0, "a walk before it")
	await collect(2, DASH_POWER)
	check_eq(Stats.collected, 1.0, "it counts")
	check_gt(await reach(), 150.0, "a dash after it")
	await checkGone(2, DASH_POWER)
	check_gt(await reach(), 150.0, "still a dash")

## Its area made anew, and after dying there too.
func checkGone(number: int, scene: String) -> void:
	for how: String in ["made anew", "dying"]:
		if how == "dying":
			player.call("die")
			await physics_frames(5)
		await only([number])
		check_eq(things(number, scene).size(), 0, "%s: no longer there" % how)
	check_eq(Stats.collected, 1.0, "counted once")

func test_a_new_run_has_them_to_find_again() -> void:
	await collect(4, JUMP_POWER)
	await collect(2, DASH_POWER)
	check_eq(Stats.collected, 2.0, "both count")
	await start()
	check_eq(Stats.collected, 0.0, "none in the next run")
	check_eq(await jumps(), 1, "one jump")
	check_lt(await reach(), 60.0, "no dash")
	await collect(4, JUMP_POWER)
	await collect(2, DASH_POWER)
	check_eq(Stats.collected, 2.0, "there to find")
