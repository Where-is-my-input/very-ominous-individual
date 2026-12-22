extends "res://tests/run_case.gd"
## Floor buttons: held down by the player, a box or a spider, one at a time, they
## switch their lamps and their moving platforms, and switch them back when left.
## Two things on one button are not covered: that rule is still open (N6).

const PLATFORM := "res://Scenes/moving_platform.tscn"

func of(button_: Node2D, scene: String) -> Array[Node]:
	return button_.find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node.scene_file_path == scene)

## Whether each lamp of the button shines.
func lamps(button_: Node2D) -> Array[bool]:
	var found: Array[bool] = []
	for lamp: Node in get_tree().get_nodes_in_group(LightMeter.LAMPS):
		if button_.is_ancestor_of(lamp):
			found.append((lamp as PointLight2D).enabled)
	return found

## Whether each platform of the button moves.
func moving(button_: Node2D) -> Array[bool]:
	var bodies := button_.find_children("*", "AnimatableBody2D", true, false)
	var from := bodies.map(func(body: Node) -> Vector2: return (body as Node2D).global_position)
	await physics_frames(4)
	var found: Array[bool] = []
	for i in bodies.size():
		found.append(((bodies[i] as Node2D).global_position - (from[i] as Vector2)).length() > 1.0)
	return found

func opposite(states: Array[bool]) -> Array[bool]:
	var found: Array[bool] = []
	for state: bool in states:
		found.append(!state)
	return found

func clear(number: int, scenes: Array[String]) -> void:
	for scene: String in scenes:
		for thing: Node2D in things(number, scene):
			thing.free()

func test_the_player_on_every_button() -> void:
	var buttons := 0
	for number in range(1, AREAS + 1):
		await only([number])
		await clear(number, [SPIDER, BOX])
		for one: Node2D in things(number, FLOOR_BUTTON):
			var label := "area %d, %s" % [number, one.name]
			await away()
			var shone := lamps(one)
			var moved := await moving(one)
			check_gt(shone.size() + moved.size(), 0, "%s does something" % label)
			for time in 2:
				await put(one.global_position - Vector2(0, 40))
				await physics_frames(20)
				check(player.is_on_floor(), "%s: stood on" % label)
				check_eq(lamps(one), opposite(shone), "%s: its lamps, stood on" % label)
				check_eq(await moving(one), opposite(moved), "%s: its platforms, stood on" % label)
				await away()
				check_eq(lamps(one), shone, "%s: its lamps, left" % label)
				check_eq(await moving(one), moved, "%s: its platforms, left" % label)
			buttons += 1
	check_eq(buttons, 9, "every button")

## Dropped on it, a box holds it for as long as it lies there; carried off by the
## player, who doesn't step on it, it lets go.
func test_a_box_on_a_button() -> void:
	await only([4])
	await clear(4, [SPIDER, BOX])
	for one: Node2D in things(4, FLOOR_BUTTON):
		var label := String(one.name)
		var shone := lamps(one)
		var moved := await moving(one)
		var box := add(BOX, one.global_position - Vector2(0, 40)) as RigidBody2D
		await physics_frames(40)
		for time in 2:
			check_eq(lamps(one), opposite(shone), "%s: its lamps under the box" % label)
			check_eq(await moving(one), opposite(moved), "%s: its platforms under the box" % label)
			await physics_frames(60)
		await put(box.global_position - Vector2(34, 4))
		check_eq(lamps(one), opposite(shone), "%s: the player beside it changes nothing" % label)
		key(GRAB, true)
		check(await soon(func() -> bool: return box.get("held"), 60), "%s: picked up" % label)
		await physics_frames(3)
		check_eq(lamps(one), shone, "%s: its lamps, the box gone" % label)
		check_eq(await moving(one), moved, "%s: its platforms, the box gone" % label)
		key(GRAB, false)
		await away()
		box.free()

## The spider that walks over the button of area 6 switches its lamps and its
## platform, there and back.
func test_a_spider_walking_over_a_button() -> void:
	await only([6])
	var one := things(6, FLOOR_BUTTON)[0]
	var shone := lamps(one)
	var changes := 0
	var last := false
	for tick in 600:
		var near := things(6, SPIDER).any(func(spider: Node2D) -> bool:
			return absf(spider.global_position.x - one.global_position.x) < 25.0 && absf(spider.global_position.y - one.global_position.y) < 60.0)
		var far := !things(6, SPIDER).any(func(spider: Node2D) -> bool:
			return absf(spider.global_position.x - one.global_position.x) < 40.0 && absf(spider.global_position.y - one.global_position.y) < 60.0)
		var now := lamps(one)
		if near && now != opposite(shone):
			fail("tick %d: a spider on it, and not switched" % tick)
			break
		if far && tick > 60 && now != shone:
			fail("tick %d: no spider on it, and still switched" % tick)
			break
		if (now != shone) != last:
			last = !last
			changes += 1
		await physics_frames(1)
	check_ge(changes, 4, "walked over, there and back")
