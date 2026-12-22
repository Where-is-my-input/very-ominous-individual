extends "res://tests/run_case.gd"
## Spiders walk their floor to and fro, run at a player in front of them, bite and
## throw them back; and boxes: carried, thrown, and what one does to a spider.

func spiderAt(gap: float) -> CharacterBody2D:
	return add(SPIDER, player.position + Vector2(gap, 0)) as CharacterBody2D

func boxAt(gap: float) -> RigidBody2D:
	return add(BOX, player.position + Vector2(gap, 0)) as RigidBody2D

func test_every_spider_walks_to_and_fro() -> void:
	await only([1, 2, 3, 4, 5, 6, 7, 8])
	var spiders: Array[Node2D] = []
	for number in range(1, AREAS + 1):
		spiders.append_array(things(number, SPIDER))
	check_eq(spiders.size(), 9, "every spider")
	# To their floors.
	await physics_frames(60)
	var from := spiders.map(func(spider: Node2D) -> Vector2: return spider.global_position)
	var ways: Array[Dictionary] = []
	for spider in spiders:
		ways.append({})
	var last := from.duplicate()
	for tick in 1500:
		await physics_frames(1)
		for i in spiders.size():
			var now := spiders[i].global_position
			ways[i][signf(now.x - (last[i] as Vector2).x)] = true
			last[i] = now
	for i in spiders.size():
		var label := "the spider at %s" % (from[i] as Vector2).round()
		check(ways[i].has(1.0) && ways[i].has(-1.0), "%s goes both ways" % label)
		check((spiders[i] as CharacterBody2D).is_on_floor(), "%s is on a floor" % label)

func test_it_runs_at_a_player_in_front_of_it() -> void:
	await onOpenFloor()
	var spider := spiderAt(400.0)
	await physics_frames(10)
	var from := spider.global_position.x
	await physics_frames(20)
	var walked := from - spider.global_position.x
	check(await soon(func() -> bool: return spider.global_position.x - player.global_position.x < 180.0, 300), "comes closer")
	from = spider.global_position.x
	await physics_frames(20)
	check_gt(from - spider.global_position.x, walked * 1.3, "faster with the player in front")
	await away()
	from = spider.global_position.x
	await physics_frames(20)
	check_near(from - spider.global_position.x, walked, 3.0, "as before with nobody there")

func test_its_sound_races_when_it_sees_someone() -> void:
	await onOpenFloor()
	var spider := spiderAt(400.0)
	var sound := spider.get_node("AudioStreamPlayer2D") as AudioStreamPlayer2D
	var calm := sound.pitch_scale
	check_near(calm * (sound.stream as AudioStreamWAV).mix_rate, 44100.0, 1.0, "as it was made")
	check(await soon(func() -> bool: return sound.pitch_scale > calm, 300), "it sees the player")
	check_near(sound.pitch_scale / calm, 5.0, 0.01, "five times as fast")
	check_le(sound.pitch_scale, 4.0, "and no faster than a browser can")
	await away()
	check_near(sound.pitch_scale, calm, 0.001, "calm again")

func test_a_bite_and_the_one_that_kills() -> void:
	for side: float in [1.0, -1.0]:
		await start()
		var start_ := player.global_position
		var spider := spiderAt(100.0 * side)
		if side < 0.0:
			spider.call("flip")
		check(await soon(func() -> bool: return player.get("health") < 90.0, 180), "bitten")
		check_between(player.get("health"), 24.0, 30.0, "a bite takes 75 of 100")
		check_eq(Stats.deaths, 0, "and doesn't kill")
		var from := player.global_position.x
		await physics_frames(5)
		check_gt((from - player.global_position.x) * side, 20.0, "thrown away from it")
		check(await soon(func() -> bool: return Stats.deaths > 0, 300), "bitten again before healing: dead")
		spider.free()
		await physics_frames(3)
		check_eq(Stats.deaths, 1, "one death")
		check_eq(player.get("health"), player.get("maxHealth"), "full health on coming back")
		check_near(player.global_position, world.get("checkPoint"), 12.0, "at the checkpoint")
		check_near(player.global_position.x, start_.x, 12.0, "which is where the run started")

func test_a_box_is_carried_on_the_side_faced() -> void:
	await onOpenFloor()
	var box := boxAt(40.0)
	await physics_frames(10)
	key(GRAB, true)
	check(await soon(func() -> bool: return box.get("held"), 60), "picked up")
	for way: Key in [RIGHT, LEFT, RIGHT]:
		var side := 1.0 if way == RIGHT else -1.0
		var from := player.global_position.x
		key(way, true)
		await physics_frames(12)
		key(way, false)
		await physics_frames(2)
		check_gt((player.global_position.x - from) * side, 40.0, "walks with it")
		check_near(box.global_position - player.global_position, Vector2(25.0 * side, -15), 1.0, "in front, going %d" % side)
	key(GRAB, false)
	await physics_frames(40)
	var left := box.global_position
	check(!box.get("held"), "let go of")
	key(LEFT, true)
	await physics_frames(20)
	check_near(box.global_position, left, 1.0, "it stays where it fell")

## Let go of on the run, a box flies ahead and kills the spider it
## meets.
func test_a_thrown_box_kills_a_spider() -> void:
	await onOpenFloor()
	var box := boxAt(40.0)
	await physics_frames(10)
	key(GRAB, true)
	check(await soon(func() -> bool: return box.get("held"), 60), "picked up")
	key(RIGHT, true)
	await physics_frames(5)
	var spider := spiderAt(260.0)
	await physics_frames(3)
	key(GRAB, false)
	var thrown := box.global_position.x
	var flown := 0.0
	for tick in 60:
		if !is_instance_valid(spider):
			break
		flown = maxf(flown, box.global_position.x - thrown)
		await physics_frames(1)
	check(!is_instance_valid(spider), "the spider is dead")
	key(RIGHT, false)
	check_gt(flown, 60.0, "hit from afar")
	check_eq(player.get("health"), 100.0, "and nobody was bitten")

## In hand or lying still, a box hurts nobody: a spider turns round at it.
func test_a_box_that_lies_still_kills_nothing() -> void:
	await onOpenFloor()
	var box := boxAt(120.0)
	await physics_frames(40)
	await away()
	var spider := add(SPIDER, box.position + Vector2(100, -10)) as CharacterBody2D
	var nearest := 999.0
	for tick in 120:
		await physics_frames(1)
		if !is_instance_valid(spider):
			fail("killed by a box lying still")
			return
		nearest = minf(nearest, spider.global_position.x - box.global_position.x)
	check_lt(nearest, 50.0, "came up to the box")
	check_gt(spider.global_position.x - box.global_position.x, nearest + 50.0, "and turned back")
