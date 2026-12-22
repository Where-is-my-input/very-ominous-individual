extends "res://tests/pad_case.gd"
## The cooldowns, the dash and the light take the same seconds at any frame
## rate. Each suite on this (rate_*_test.gd) runs in a Godot whose frames last
## exactly 1/fps s of play, however fast this PC draws them, so time here is
## frames counted, not a clock.
## The runner only runs what a suite itself declares, so each names its tests.

## What a 60 Hz player has always had.
const JUMP_SECONDS := 35.0 / 60.0
const DASH_SECONDS := 100.0 / 60.0
const FULL_HEALTH := 100.0
const HEALTH_PER_SECOND := 60.0
const TICK := 1.0 / 60.0
const DASH_TICKS := 7

var fps := 0.0
var player: CharacterBody2D
var deaths := 0

func before_each() -> void:
	var floorBody := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(8000, 20)
	shape.shape = box
	floorBody.add_child(shape)
	add_child(floorBody)
	player = load("res://Scenes/player.tscn").instantiate()
	player.set_script(load("res://tests/lit_player.gd"))
	player.position = Vector2(0, -31)
	add_child(player)
	Stats.death.connect(died)
	check(await wait_until(player.is_on_floor, 3.0), "stands on the floor")
	var steady := func() -> bool: return absf(get_process_delta_time() - 1.0 / fps) < 1e-6
	check(await wait_until(steady, 3.0), "a frame lasts 1/%d s" % int(fps))

func after_each() -> void:
	Stats.death.disconnect(died)
	button(JOY_BUTTON_A, false)
	button(JOY_BUTTON_X, false)
	await super()

func died() -> void:
	deaths += 1

## Nothing is seen between two frames, nor done between two ticks: one of each
## is as near as a time can be told.
func tolerance() -> float:
	return 1.0 / fps + TICK + 1e-4

## The seconds of play until `done`, or -1 after `most`. `each` runs every frame.
func seconds(done: Callable, most: float, each: Callable = Callable()) -> float:
	var drawn := 0
	while drawn < most * fps:
		if each.is_valid():
			each.call()
		await get_tree().process_frame
		drawn += 1
		if done.call():
			return drawn / fps
	return -1.0

func checkSeconds(took: float, expected: float, what: String) -> void:
	print("  %3d fps: %s %.3f s (%.3f)" % [int(fps), what, took, expected])
	check_near(took, expected, tolerance(), what)

## The seconds between two uses of a button pressed anew every frame.
func between(mashed: JoyButton, signalled: Signal, ready: float) -> float:
	var uses: Array[int] = [0]
	var last: Array[float] = [ready]
	var heard := func(value: float) -> void:
		if value < last[0]:
			uses[0] += 1
		last[0] = value
	signalled.connect(heard)
	var mash := func() -> void:
		player.position.x = 0.0
		button(mashed, false)
		button(mashed, true)
	check_ge(await seconds(func() -> bool: return uses[0] == 1, 1.0, mash), 0.0, "used once")
	var took := await seconds(func() -> bool: return uses[0] == 2, 5.0, mash)
	signalled.disconnect(heard)
	return took

func jumpCooldown() -> void:
	player.maxJumps = 99
	player.jumps = 99
	checkSeconds(await between(JOY_BUTTON_A, Stats.jumpCd, 35.0), JUMP_SECONDS, "between two jumps")

func dashCooldown() -> void:
	player.maxDashes = 99
	player.dashes = 99
	stick(1.0, 0.0)
	checkSeconds(await between(JOY_BUTTON_X, Stats.dashCd, 100.0), DASH_SECONDS, "between two dashes")

## The bars fill up to their ends, which are 35 and 100 (ctrl_ui.tscn).
func barsFill() -> void:
	player.jumpCD = 0
	player.dashCD = 0
	var bars: Control = player.get_node("CanvasLayer/ctrlUI")
	var jumpBar: Range = bars.get_node("pbJumpCD")
	var dashBar: Range = bars.get_node("pbDashCD")
	await seconds(func() -> bool: return jumpBar.value < jumpBar.max_value && dashBar.value < dashBar.max_value, 1.0)
	checkSeconds(await seconds(func() -> bool: return jumpBar.value == jumpBar.max_value, 5.0), JUMP_SECONDS, "the jump bar fills in")
	checkSeconds(await seconds(func() -> bool: return dashBar.value == dashBar.max_value, 5.0), DASH_SECONDS - JUMP_SECONDS, "the dash bar, after it")

## A dash lasts the same ticks whenever in a frame it starts, so it always
## reaches as far.
func dashReach() -> void:
	player.dashPowerUp()
	stick(1.0, 0.0)
	var reached: Array[int] = []
	for i in 6:
		player.position.x = 0.0
		player.dashCD = 100
		player.dashes = 1
		# A frame more each time, to start at another point between two ticks.
		await frames(3 + i)
		button(JOY_BUTTON_X, true)
		var ticks := 0
		for tick in 20:
			await get_tree().physics_frame
			if player.velocity.x > 1000.0:
				ticks += 1
		button(JOY_BUTTON_X, false)
		reached.append(ticks)
	print("  %3d fps: ticks of each dash %s" % [int(fps), reached])
	for ticks: int in reached:
		check_eq(ticks, DASH_TICKS, "a dash's ticks")

func lightKills() -> void:
	for brightness: float in [1.0, 0.8, 0.55]:
		player.health = FULL_HEALTH
		deaths = 0
		player.brightness = brightness
		var took := await seconds(func() -> bool: return deaths > 0, 8.0)
		checkSeconds(took, FULL_HEALTH / (HEALTH_PER_SECOND * brightness), "dies at %.2f in" % brightness)
		player.brightness = 0.0
		await frames(2)

## Half lit is still dark.
func darkHeals() -> void:
	for brightness: float in [0.0, 0.5]:
		player.brightness = brightness
		await frames(2)
		player.health = 1.0
		var took := await seconds(func() -> bool: return player.health >= FULL_HEALTH, 6.0)
		checkSeconds(took, (FULL_HEALTH - 1.0) / HEALTH_PER_SECOND, "heals at %.2f in" % brightness)
		check_eq(player.health, FULL_HEALTH, "and no more than full")

## Dying where the light stops at once: nothing else would tell the bar or stop
## the fire.
func deathResets() -> void:
	var bar: Range = player.get_node("CanvasLayer/ctrlUI/pbHealth")
	var fire: AudioStreamPlayer2D = player.get_node("sfxBurning")
	var dark := func() -> void: player.brightness = 0.0
	Stats.death.connect(dark)
	player.brightness = 1.0
	await seconds(func() -> bool: return deaths > 0, 8.0)
	await seconds(func() -> bool: return false, 0.2)
	Stats.death.disconnect(dark)
	check_eq(deaths, 1, "died once")
	check_eq(bar.value, bar.max_value, "the bar is full")
	check(!fire.playing, "the fire is out")

## A press is seen once, wherever it falls between two ticks and however many
## ticks its frame has.
func pressesCount() -> void:
	player.maxJumps = 99
	for i in 12:
		await frames(1 + i % 4)
		player.jumps = 99
		player.jumpCD = 35
		button(JOY_BUTTON_A, true)
		await frames(1)
		button(JOY_BUTTON_A, false)
		await physics_frames(3)
		check_eq(player.jumps, 98, "press %d jumps once" % i)
