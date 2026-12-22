extends "res://tests/run_case.gd"
## Floor buttons: held down by the player, a box or a spider, one at a time, they
## switch their lamps and their moving platforms, and switch them back when left.
## With two on it, it stays down until both have left (N6).

const PLATFORM := "res://Scenes/moving_platform.tscn"
const LAMP := "res://Scenes/light_1.tscn"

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

## The lamps stay like this through so many ticks, without a flicker.
func stays(button_: Node2D, states: Array[bool], ticks: int, label: String) -> void:
	for tick in ticks:
		if lamps(button_) != states:
			fail("%s: switched, tick %d" % [label, tick])
			return
		await physics_frames(1)
	check_eq(lamps(button_), states, label)

## A button with one lamp, lit, on the open floor, and the player away from it.
func buttonOnOpenFloor() -> Node2D:
	await onOpenFloor()
	await away()
	var one := (load(FLOOR_BUTTON) as PackedScene).instantiate() as Node2D
	var lamp := (load(LAMP) as PackedScene).instantiate() as Node2D
	lamp.set("state", true)
	lamp.position = Vector2(0, -400)
	one.get_node("lights").add_child(lamp)
	one.position = OPEN_FLOOR + Vector2(0, 20)
	world.add_child(one)
	await physics_frames(3)
	return one

## A spider that stands where it is put.
func stillSpider(place: Vector2) -> Node2D:
	var spider := add(SPIDER, place)
	spider.set("speed", 0.0)
	spider.set("chaseSpeed", 0.0)
	return spider

func bodiesOn(button_: Node2D) -> int:
	return (button_.get_node("Area2D") as Area2D).get_overlapping_bodies().filter(func(body: Node) -> bool: return body.is_in_group("switch")).size()

## In either order of leaving, and with the box lifted by the player who stays.
func test_the_player_and_a_box_on_one_button() -> void:
	await only([4])
	await clear(4, [SPIDER, BOX])
	for one: Node2D in things(4, FLOOR_BUTTON):
		var label := String(one.name)
		var up := lamps(one)
		var down := opposite(up)
		var moved := await moving(one)
		var box := add(BOX, one.global_position + Vector2(22, -30)) as RigidBody2D
		check(await soon(func() -> bool: return bodiesOn(one) == 1), "%s: the box lies on it" % label)
		await put(one.global_position + Vector2(-20, -40))
		await stays(one, down, 30, "%s: the player joins the box" % label)
		check_eq(bodiesOn(one), 2, "%s: both on it" % label)
		check_eq(await moving(one), opposite(moved), "%s: its platforms under both" % label)
		await away()
		await stays(one, down, 10, "%s: the player left, the box is still there" % label)
		check_eq(await moving(one), opposite(moved), "%s: its platforms under the box" % label)
		await put(one.global_position + Vector2(-20, -40))
		await physics_frames(20)
		key(GRAB, true)
		check(await soon(func() -> bool: return box.get("held"), 60), "%s: the box picked up" % label)
		await stays(one, down, 20, "%s: the box left, the player is still there" % label)
		check_eq(bodiesOn(one), 1, "%s: only the player on it" % label)
		await away()
		await stays(one, up, 10, "%s: both left" % label)
		check_eq(await moving(one), moved, "%s: its platforms, both gone" % label)
		key(GRAB, false)
		await physics_frames(2)
		box.free()

func test_a_spider_that_dies_on_a_button() -> void:
	var one := await buttonOnOpenFloor()
	var up := lamps(one)
	var down := opposite(up)
	var spider := stillSpider(one.position + Vector2(-20, -24))
	check(await soon(func() -> bool: return bodiesOn(one) == 1), "the spider stands on it")
	await stays(one, down, 10, "under the spider")
	spider.call("getHit", 99)
	await physics_frames(3)
	check(!is_instance_valid(spider), "dead")
	await stays(one, up, 10, "it was alone there")
	# Beside a box: whichever goes first, and both at once.
	for first: String in ["spider", "box", "both"]:
		var box := add(BOX, one.position + Vector2(24, -18))
		await physics_frames(30)
		spider = stillSpider(one.position + Vector2(-20, -24))
		await stays(one, down, 20, "%s first: under both" % first)
		check_eq(bodiesOn(one), 2, "%s first: both on it" % first)
		if first != "box":
			spider.call("getHit", 99)
		if first != "spider":
			box.queue_free()
		await physics_frames(3)
		if first != "both":
			await stays(one, down, 10, "%s first: the other is still there" % first)
			if first == "box":
				spider.call("getHit", 99)
			else:
				box.queue_free()
			await physics_frames(3)
		await stays(one, up, 10, "%s first: both gone" % first)

func test_the_player_dies_on_a_button() -> void:
	var one := await buttonOnOpenFloor()
	var up := lamps(one)
	for boxed: bool in [false, true]:
		var label := "beside a box" if boxed else "alone"
		var box: Node2D = add(BOX, one.position + Vector2(22, -18)) if boxed else null
		await physics_frames(30)
		await put(one.position + Vector2(-20, -30))
		await physics_frames(20)
		await stays(one, opposite(up), 5, "%s: stood on" % label)
		player.call("die")
		await physics_frames(5)
		check_gt(player.global_position.distance_to(one.position), 1000.0, "%s: back at the checkpoint" % label)
		await stays(one, opposite(up) if boxed else up, 10, "%s: the player died" % label)
		if boxed:
			box.free()
			await physics_frames(2)
			await stays(one, up, 10, "%s: and the box is gone" % label)

## Unloaded with things on its buttons, an area goes without an error, and comes back
## with the buttons up.
func test_an_area_unloaded_with_its_buttons_held() -> void:
	await only([4])
	var shone := things(4, FLOOR_BUTTON).map(lamps)
	var log_ := WimiErrorLog.new()
	log_.include_engine_errors = true
	for own: bool in [false, true]:
		var label := "a box of the area" if own else "a box from outside"
		var one := things(4, FLOOR_BUTTON)[1]
		var box := add(BOX, one.global_position + Vector2(22, -30))
		if own:
			box.reparent(area(4))
		await physics_frames(30)
		await put(one.global_position + Vector2(-20, -40))
		await physics_frames(20)
		check_eq(bodiesOn(one), 2, "%s: both on it" % label)
		OS.add_logger(log_)
		Stats.unload.emit(4)
		await physics_frames(3)
		OS.remove_logger(log_)
		check_eq(Array(log_.take()), [], "%s: no errors" % label)
		if !own:
			box.free()
		await only([4])
		await physics_frames(10)
		check_eq(things(4, FLOOR_BUTTON).map(lamps), shone, "%s: as at the start" % label)

## No area starts with something on a button (two would once have cancelled out).
func test_nothing_lies_on_a_button_at_the_start() -> void:
	for number in range(1, AREAS + 1):
		await only([number])
		if number != 6: # its spider walks over the button
			await physics_frames(120)
		for one: Node2D in things(number, FLOOR_BUTTON):
			check_eq(bodiesOn(one), 0, "area %d, %s" % [number, one.name])
