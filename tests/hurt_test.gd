extends "res://tests/run_case.gd"
## What shows on the player who is hurt (N9): burning while the light burns and no
## longer, a bite as something else, nothing while paused or after coming back; and
## the health bar in the same tick.

var fx: Node2D

func playing() -> void:
	await super()
	fx = player.get_node("HurtFx")

func sprite() -> Sprite2D:
	return player.get_node("Sprite2D")

func camera() -> Camera2D:
	return world.get_node("Camera2D")

func bar() -> Range:
	return player.get_node("CanvasLayer/ctrlUI/pbHealth")

func isShowing() -> bool:
	return fx.call("isShowing")

func burning() -> float:
	return fx.get("burning")

func marks() -> Array:
	return fx.get("marks")

## Nothing of it left, on the player, the camera or in the world.
func checkNothing(when: String) -> void:
	check(!isShowing(), "%s: nothing shows" % when)
	check_eq(sprite().modulate, Color.WHITE, "%s: the player's own colours" % when)
	check_eq(sprite().position, Vector2.ZERO, "%s: and place" % when)
	check_eq(camera().offset, Vector2.ZERO, "%s: the camera still" % when)

## Another player, in a light the test chooses.
func inLight() -> CharacterBody2D:
	await away()
	var other := (load("res://Scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	other.set_script(load("res://tests/lit_player.gd"))
	other.position = NOWHERE * 2.0
	other.set("gravity", 0.0)
	world.add_child(other)
	fx = other.get_node("HurtFx")
	return other

func test_it_burns_exactly_while_the_light_does() -> void:
	var other := await inLight()
	var lit := 0
	for brightness: float in [0.0, 0.55, 0.5, 1.0, 0.0, 0.8, 0.8, 0.2, 0.51, 0.49]:
		other.set("health", 80.0)
		other.set("brightness", brightness)
		await physics_frames(2)
		var burns := (other.get("health") as float) < 80.0
		lit += int(burns)
		check_eq(burning() > 0.0, burns, "in a light of %.2f" % brightness)
		check_eq((fx.get_parent().get_node("Sprite2D") as Node2D).position != Vector2.ZERO, burns, "shivering at %.2f" % brightness)
	check_eq(lit, 5, "it burnt in half of them")

func test_it_burns_harder_in_more_light_and_near_death() -> void:
	var other := await inLight()
	var last := 0.0
	for brightness: float in [0.51, 0.65, 0.8, 0.95]:
		other.set("brightness", brightness)
		other.set("health", 100.0)
		await physics_frames(2)
		check_gt(burning(), last + 0.03, "stronger at %.2f" % brightness)
		last = burning()
	last = 0.0
	other.set("brightness", 0.7)
	for health: float in [100.0, 70.0, 40.0, 10.0]:
		other.set("health", health)
		await physics_frames(2)
		check_gt(burning(), last + 0.03, "stronger with %d left" % int(health))
		check_eq((fx.get("scribblesShown") as int) > 0, health < 50.0, "the head scribbled over with %d left" % int(health))
		last = burning()

func test_healing_in_the_dark_is_calm() -> void:
	await onOpenFloor()
	player.set("health", 60.0)
	await physics_frames(10)
	checkNothing("healing")
	player.set("health", 5.0)
	var before := 99
	for tick in 60:
		await physics_frames(1)
		var now: int = fx.get("scribblesShown")
		if tick > 0:
			check_le(now, before, "strokes only go")
		before = now
		check(marks().is_empty() && burning() == 0.0, "and nothing moves")
	checkNothing("over half of the health")

func test_a_bite_shows_once_and_is_not_burning() -> void:
	await onOpenFloor()
	var stars: Array[int] = []
	var bars: Array[float] = []
	player.connect("bitten", func(_from: Vector2) -> void:
		stars.append(fx.get("hitLeft") as int)
		bars.append(bar().value - (player.get("health") as float)))
	var spider := add(SPIDER, player.position + Vector2(100, 0))
	check(await soon(func() -> bool: return !stars.is_empty(), 180), "bitten")
	spider.free()
	check_gt(stars[0], 0, "a star, at once")
	check_eq(bars, [0.0] as Array[float], "the bar already told")
	await physics_frames(1)
	check_eq(burning(), 0.0, "not burning")
	check_eq(sprite().modulate, Color.BLACK, "all black")
	check_gt(camera().offset.length(), 1.0, "the camera jolts")
	var most := 0.0
	var flashes := 1
	var was := Color.BLACK
	for tick in 40:
		await physics_frames(1)
		most = maxf(most, camera().offset.length())
		flashes += int(sprite().modulate == Color.BLACK && was != Color.BLACK)
		was = sprite().modulate
	check_le(most, 7.0, "a small jolt")
	check_eq(flashes, 1, "one flash")
	check_eq(stars.size(), 1, "for one bite")
	check(await soon(func() -> bool: return !isShowing(), 60), "over")
	checkNothing("after a bite")

func test_bites_in_a_row_never_flash_more_than_three_times_a_second() -> void:
	await onOpenFloor()
	player.set("maxHealth", 100000)
	player.set("health", 100000)
	var flashes := 0
	var was := Color.WHITE
	for tick in 120:
		player.call("playerGetHit", 1, player.global_position + Vector2(10, 0))
		await physics_frames(1)
		check(!marks().is_empty() && camera().offset != Vector2.ZERO, "each one shows")
		flashes += int(sprite().modulate == Color.BLACK && was != Color.BLACK)
		was = sprite().modulate
	check_between(flashes, 4, 6, "flashes in two seconds")

func test_a_dash_tells_the_bar_at_once() -> void:
	await onOpenFloor()
	player.call("dashPowerUp")
	await physics_frames(2)
	var told: Array[float] = []
	var hear := func(health: float) -> void: told.append(health)
	Stats.healthChanged.connect(hear)
	key(RIGHT, true)
	await press(DASH)
	key(RIGHT, false)
	Stats.healthChanged.disconnect(hear)
	check_eq(told[0] if !told.is_empty() else -1.0, 75.0, "what it took, before any healing")
	check(!isShowing(), "a dash is no wound")

func test_it_stands_still_while_paused() -> void:
	player.set("maxHealth", 10000)
	player.set("health", 10000)
	await put(LEVERS[2])
	await physics_frames(20)
	player.call("playerGetHit", 1, player.global_position + Vector2(10, 0))
	await physics_frames(2)
	check(isShowing() && !marks().is_empty(), "burning and bitten")
	get_tree().paused = true
	await frames(2)
	var tick: int = fx.get("tick")
	var place: Vector2 = marks()[-1].place
	var jolt := camera().offset
	await frames(20)
	check_eq(fx.get("tick"), tick, "no tick")
	check_eq(marks()[-1].place, place, "no stroke moves")
	check_eq(camera().offset, jolt, "nor the camera")
	get_tree().paused = false
	await physics_frames(3)
	check_gt(fx.get("tick"), tick, "and goes on")

func test_a_death_leaves_nothing() -> void:
	await put(LEVERS[2])
	await physics_frames(20)
	check_gt(burning(), 0.0, "burning")
	player.set("health", 2.0)
	check(await soon(func() -> bool: return Stats.deaths > 0, 30), "dead")
	check_gt(marks().size(), 0, "strokes where it was")
	for mark: Variant in marks():
		check(mark.ofDeath, "only those of the death")
		check_near((mark.place as Vector2).x, LEVERS[2].x, 60.0, "there")
	check_eq(burning(), 0.0, "the fire is out")
	await physics_frames(30)
	checkNothing("half a second later")

func test_returning_to_the_checkpoint_leaves_nothing() -> void:
	player.set("maxHealth", 1000)
	player.set("health", 1000)
	await put(LEVERS[2])
	await physics_frames(20)
	player.call("playerGetHit", 600, player.global_position + Vector2(10, 0))
	await physics_frames(2)
	check(isShowing() && camera().offset != Vector2.ZERO, "burning, bitten and weak")
	player.set("health", 1000)
	world.call("returnToCheckpoint")
	checkNothing("at once")
	await physics_frames(5)
	checkNothing("and after")

func test_leaving_the_run_or_the_area_while_hurt() -> void:
	await put(LEVERS[2])
	player.call("playerGetHit", 10, player.global_position + Vector2(10, 0))
	await physics_frames(5)
	player.set("health", 100.0)
	await only([3])
	player.set_physics_process(true)
	player.set("gravity", 0.0)
	await physics_frames(60)
	checkNothing("in another area")
	player.call("playerGetHit", 10, player.global_position + Vector2(10, 0))
	await open(MENU)
	check(get_viewport().get_camera_2d() == null, "no camera left jolting")
