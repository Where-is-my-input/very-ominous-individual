extends "res://tests/run_case.gd"
## The four levers, and the way to the void they open: each turns off its own lamp
## of the start corridor, for the rest of the run, and what is still lit burns.

## Which of the corridor's lamps are on, by the area of the lever of each.
func lit() -> Array[int]:
	var found: Array[int] = []
	for number: int in LEVERS:
		if isLitAt(LEVERS[number]):
			found.append(number)
	return found

func test_each_lever_turns_off_its_own_lamp_for_the_run() -> void:
	var on: Array[int] = LEVERS.keys()
	check_eq(lit(), on, "a run starts with the four on")
	var pulled := 0
	for number: int in LEVERS:
		await pull(number)
		pulled += 1
		check_eq(Stats.collected, pulled as float, "area %d's lever counts" % number)
		await press(GRAB)
		check_eq(Stats.collected, pulled as float, "area %d's lever counts once" % number)
		on.erase(number)
		for time in 2:
			await only([1])
			check_eq(lit(), on, "area %d's lever pulled, area 1 made anew, time %d" % [number, time + 1])
		await pull(number)
		check_eq(Stats.collected, pulled as float, "area %d's lever is still pulled on coming back" % number)
	await start()
	await only([1])
	# Once made anew: at the very start they are as the last run left them, a bug
	# told of when this was written.
	check_eq(lit(), LEVERS.keys(), "the next run has the four on")
	await pull(6)
	check_eq(Stats.collected, 1.0, "and with its levers to pull")

func test_the_way_to_the_void() -> void:
	for on: Array in [[1, 2, 3, 4], [1], [2], [3], [4], []]:
		var label := "lamps on: %s" % [on]
		await start()
		player.call("jumpPowerUp")
		for number in range(1, 5):
			Stats.set("light%d" % number, number in on)
		var from: Vector2 = world.get("checkPoint")
		await only([1])
		await put(from)
		var least := await walkToTheVoid()
		if on.size() == 4:
			check_eq(Stats.deaths, 1, "%s: kills" % label)
			await physics_frames(3)
			check_near(player.global_position, from, 12.0, "%s: back at the start" % label)
			check_eq(player.get("health"), player.get("maxHealth"), "%s: with full health" % label)
			check_eq(lit().size(), 4, "%s: still on" % label)
		elif on.size() == 1:
			check_lt(least, 90.0, "%s: burns" % label)
		else:
			check_eq(least, 100.0, "%s: never burns" % label)
			check(await arrived(ENDING), "%s: reaches the void" % label)
