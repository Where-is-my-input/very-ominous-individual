extends "res://tests/run_case.gd"
## The objects in the hand-drawn look (N18): each shows what it is doing, as it is
## played, stands still while the game is paused, and hides nobody. And the void: walking
## into it ends the run, and nothing does before that.

const PLATFORM := "res://Scenes/moving_platform.tscn"
const VOID := "res://Scenes/void.tscn"
const Drawn := preload("res://Scenes/drawn.gd")
const SpiderLook := preload("res://Scenes/spider_look.gd")
const Remains := preload("res://Scenes/spider_remains.gd")
const Switch := preload("res://Scenes/switch.gd")

func picture(of: Node) -> Drawn:
	return of.find_child("Picture", true, false) as Drawn

## Whether it shows one of `count` drawings, from one on.
func shows(of: Node, from: int, count: int) -> bool:
	return picture(of).frame >= from && picture(of).frame < from + count

func test_a_button_goes_down_and_up() -> void:
	await only([4])
	for one: Node2D in things(4, FLOOR_BUTTON):
		var threads := one.get_node("Threads") as Node2D
		check(shows(one, 0, 3), "%s: up" % one.name)
		await put(one.global_position - Vector2(0, 40))
		check(await soon(func() -> bool: return shows(one, 3, 3)), "%s: down under the player" % one.name)
		check_eq((threads.get("targets") as Array).size(), one.get_node("lights").get_child_count() + one.get_node("platforms").get_child_count(), "%s: a thread to all it switches" % one.name)
		check(threads.is_physics_processing(), "%s: they show" % one.name)
		check(await soon(func() -> bool: return !threads.is_physics_processing(), 40), "%s: and are gone" % one.name)
		await away()
		check(shows(one, 0, 3), "%s: up again" % one.name)

func test_a_lever_shuts_its_eye() -> void:
	await only([5])
	var lever := things(5, LEVER)[0]
	check(shows(lever, 0, 3), "open")
	await put(lever.global_position)
	await press(GRAB)
	check(shows(lever, Switch.PULLING, 3), "on its way")
	check(await soon(func() -> bool: return shows(lever, Switch.PULLED, 3), 30), "shut")
	await only([5])
	check(shows(things(5, LEVER)[0], Switch.PULLED, 3), "still, in the area made anew")

## Whichever way the areas load: nothing one stands at is in front of the player.
func test_nothing_hides_the_player() -> void:
	await only([1, 2, 4, 5])
	for scene: String in [LEVER, FLOOR_BUTTON, PLATFORM, SPIDER, VOID]:
		for number: int in [1, 2, 4, 5]:
			for thing in things(number, scene):
				check_lt((thing.find_child("Picture", true, false) as Node2D).z_index, player.z_index, "%s in area %d" % [scene.get_file(), number])

func test_every_platform_shows_if_it_moves() -> void:
	var found := 0
	for number: int in [2, 3, 4, 6, 7]:
		await only([number])
		for platform in things(number, PLATFORM):
			found += 1
			for time in 2:
				check(shows(platform, 3 if platform.get("state") else 0, 3), "area %d: its eye" % number)
				platform.call("switch")
			var stands := platform.find_child("CollisionShape2D", true, false) as CollisionShape2D
			var wide := (stands.shape as RectangleShape2D).size.x * stands.global_scale.x
			var drawing := picture(platform)
			var margin := 16.0 * drawing.global_scale.x * 3.0
			check_near(drawing.get_rect().size.x * drawing.global_scale.x - margin, wide, 0.5, "area %d: drawn as wide as it is" % number)
			check_between(drawing.global_scale.x / drawing.global_scale.y, 0.85, 1.15, "area %d: and not squeezed" % number)
	check_eq(found, 6, "every platform")

func test_a_spider_walks_runs_and_bites() -> void:
	await onOpenFloor()
	var spider := add(SPIDER, player.position + Vector2(420, 0))
	await physics_frames(20)
	var seen := {}
	for tick in 20:
		await physics_frames(1)
		seen[picture(spider).frame] = true
		check(shows(spider, SpiderLook.WALK, SpiderLook.STEPS), "walks")
	check_gt(seen.size(), 4, "step by step")
	check(await soon(func() -> bool: return shows(spider, SpiderLook.CHASE, SpiderLook.STEPS), 300), "runs at the player")
	var health: float = player.get("health")
	check(await soon(func() -> bool: return shows(spider, SpiderLook.BITE, 4), 300), "bites")
	check_lt(player.get("health"), health, "when it does")

func test_a_spider_struck_dead_is_out_of_the_way() -> void:
	await onOpenFloor()
	var spider := add(SPIDER, player.position + Vector2(300, 0))
	spider.set("hp", 8)
	await physics_frames(10)
	spider.call("getHit", 5)
	await physics_frames(2)
	check(shows(spider, SpiderLook.STRUCK, 1), "struck, and not dead")
	var spot := spider.global_position
	spider.call("getHit", 5)
	await physics_frames(2)
	check(!is_instance_valid(spider), "dead at once")
	var remains := world.get_children().filter(func(node: Node) -> bool: return node is Remains)
	check_eq(remains.size(), 1, "what is left of it")
	check_near((remains[0] as Node2D).global_position, spot, 14.0, "where it was")
	check(!(remains[0] is CollisionObject2D) && (remains[0] as Node).get_child_count() == 0, "is only drawn")
	check(await soon(func() -> bool: return !is_instance_valid(remains[0]), 180), "and goes")

func test_all_stand_still_while_paused() -> void:
	await only([1, 4])
	var things_: Array[Node2D] = []
	for scene: String in [SPIDER, BOX, FLOOR_BUTTON, PLATFORM, "res://Scenes/jump_power_up.tscn"]:
		things_.append(things(4, scene)[0])
	var frames_ := func() -> Array: return things_.map(func(thing: Node2D) -> int: return picture(thing).frame)
	var ending := things(1, VOID)[0]
	get_tree().paused = true
	await physics_frames(2)
	var before: Array = frames_.call()
	var clock: float = ending.get("clock")
	await physics_frames(30)
	check_eq(frames_.call(), before, "paused")
	check_eq(ending.get("clock"), clock, "the void, too")
	get_tree().paused = false
	var moved := {}
	for tick in 30:
		await physics_frames(1)
		var now: Array = frames_.call()
		for i in now.size():
			if now[i] != before[i]:
				moved[i] = true
	check_eq(moved.size(), things_.size(), "each goes on after")

## On foot along the corridor, never jumping: from the ground, too, the void takes
## the player where its picture begins, and not before.
func test_walking_into_the_void_ends_the_run() -> void:
	for number in range(1, 5):
		Stats.set("light%d" % number, false)
	await only([1])
	var ending := things(1, VOID)[0]
	var trigger := ending.get_node("Area2D/CollisionShape2D") as CollisionShape2D
	var edge := trigger.global_position.x + (trigger.shape as RectangleShape2D).size.x / 2.0
	check_near(edge - ending.global_position.x, 142.6, 0.2, "its edge is where it always was")
	await put(ending.global_position + Vector2(620, 200))
	check(await soon(player.is_on_floor), "on the ground")
	key(LEFT, true)
	var furthest := player.global_position.x
	for tick in 200:
		if !is_instance_valid(player) || !player.is_inside_tree():
			break
		furthest = player.global_position.x
		check(player.is_on_floor(), "never off the ground")
		await physics_frames(1)
	key(LEFT, false)
	check(await arrived(ENDING), "the run ends")
	check_between(furthest - edge, -10.0, 24.0, "as the player steps into it")

func test_the_void_looks_at_who_comes() -> void:
	await only([1])
	var ending := things(1, VOID)[0]
	await physics_frames(200)
	check_eq(ending.get("near"), 0.0, "asleep, nobody there")
	player.global_position = ending.global_position + Vector2(230, 200)
	check(await soon(func() -> bool: return float(ending.get("near")) > 0.7, 240), "awake")
