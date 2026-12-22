extends "res://tests/pad_case.gd"
## The pause menu: opened and closed on every device, everything stopped while
## it shows, nothing pressed in it reaching the game, and its three rows.

## Every frame is one tick, so what is counted here is the same every run.
const ENGINE_ARGS := ["--fixed-fps", "60"]
const WORLD := "res://Scenes/world.tscn"
## Far from every area.
const NOWHERE := Vector2(-20000, -20000)
const DASH_TICKS := 7

var world: Node2D
var player: CharacterBody2D
var menu: CanvasLayer

func _init() -> void:
	time_limit = 120.0

func before_each() -> void:
	await start(0)

func after_each() -> void:
	for code: Key in [KEY_C, KEY_D, KEY_A]:
		key(code, false)
	button(JOY_BUTTON_B, false)
	await super()

## A lit lamp `height` above `spot`, shining down on it.
func lampOver(spot: Vector2, height: float = 100.0) -> void:
	var lamp := (load("res://Scenes/light_1.tscn") as PackedScene).instantiate() as Node2D
	lamp.position = spot + Vector2(0, -height)
	world.add_child(lamp)
	lamp.get_node("LightBulb").call("setLightState", true)

## A run, with the player standing where it starts.
func start(newGame: int) -> void:
	Stats.newGame = newGame
	await open(WORLD)
	world = get_tree().current_scene
	player = world.get_node("Player")
	menu = world.get_node("pauseMenu")
	check(await wait_until(player.is_on_floor, 5.0), "stands on the floor")
	await physics_frames(5)

func paused() -> bool:
	return menu.visible && get_tree().paused

func going() -> bool:
	return !menu.visible && !get_tree().paused

## The rows on screen.
func rowNames() -> Array[String]:
	var found: Array[String] = []
	for row: Control in (menu.get("rows") as WimiMenuScreen).rows():
		found.append((row as Button).text)
	return found

func pause() -> void:
	await tap(JOY_BUTTON_START)
	check(paused(), "Start pauses")

func choose(text: String) -> void:
	for i in rowNames().find(text):
		await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focusedText(), text, "reaches the row")
	await tap(JOY_BUTTON_A)

func boxAt(place: Vector2) -> RigidBody2D:
	var box := (load("res://Scenes/rb_box.tscn") as PackedScene).instantiate() as RigidBody2D
	box.position = place
	world.add_child(box)
	return box

func test_every_device_opens_and_closes_it() -> void:
	var ways: Dictionary[String, Array] = {
		"Esc, Esc": [tapKey.bind(KEY_ESCAPE), tapKey.bind(KEY_ESCAPE)],
		"Start, Start": [tap.bind(JOY_BUTTON_START), tap.bind(JOY_BUTTON_START)],
		"Start, B": [tap.bind(JOY_BUTTON_START), tap.bind(JOY_BUTTON_B)],
		"Start, A": [tap.bind(JOY_BUTTON_START), tap.bind(JOY_BUTTON_A)],
		"Esc, Enter": [tapKey.bind(KEY_ESCAPE), tapKey.bind(KEY_ENTER)],
		"Esc, Space": [tapKey.bind(KEY_ESCAPE), tapKey.bind(KEY_SPACE)],
		"another pad's Start, then Esc": [tap.bind(JOY_BUTTON_START, 1), tapKey.bind(KEY_ESCAPE)],
		"Esc, a click": [tapKey.bind(KEY_ESCAPE), click.bind("Continue")],
	}
	for way: String in ways:
		check(going(), "%s: the run goes on" % way)
		await (ways[way][0] as Callable).call()
		check(paused(), "%s: paused" % way)
		check_eq(focusedText(), "Continue", "%s: starts on the first row" % way)
		await (ways[way][1] as Callable).call()
		check(going(), "%s: closed" % way)
		check_eq(focusedText(), "", "%s: nothing keeps the focus" % way)
	await tap(JOY_BUTTON_START)
	check(Prompts.onPad(), "opening it with a pad counts as using the pad")

func click(text: String) -> void:
	for row: Control in (menu.get("rows") as WimiMenuScreen).rows():
		if (row as Button).text != text:
			continue
		var at := row.get_global_transform_with_canvas() * (row.size / 2.0)
		at = get_viewport().get_screen_transform() * at
		for pressed: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			event.position = at
			event.global_position = at
			send(event)
			await settle()

func test_everything_stops_while_paused() -> void:
	var spider := (load("res://Scenes/spider.tscn") as PackedScene).instantiate() as CharacterBody2D
	spider.position = NOWHERE
	world.add_child(spider)
	# Burning, in the air, and with both cooldowns running.
	player.set("maxHealth", 1000.0)
	player.set("health", 1000.0)
	lampOver(player.global_position)
	await frames(3)
	button(JOY_BUTTON_A, true)
	await frames(4)
	button(JOY_BUTTON_A, false)
	player.set("dashCD", 10.0)
	world.call("returnToCheckpoint")
	(world.get_node("tmrCheckpoint") as Timer).start(15)
	await frames(1)
	check_lt(player.velocity.y, 0.0, "in the air")
	check(player.get("isLit"), "in the light")
	await pause()
	var before := state(spider)
	await frames(90)
	check_eq(state(spider), before, "nothing changed in 90 frames")
	var music := world.get_node("background/AudioStreamPlayer") as AudioStreamPlayer
	check(music.can_process(), "the music goes on")
	check(!(player.get_node("sfxBurning") as Node).can_process(), "the fire is silent")
	check(!(world.get_node("sfxBackground/AudioStreamPlayer2D") as Node).can_process(), "so are the caves")
	var health: float = player.get("health")
	var time := Stats.time
	key(KEY_ESCAPE, true)
	await frames(10)
	key(KEY_ESCAPE, false)
	check(going(), "the run goes on")
	check_between(health - float(player.get("health")), 1.0, 11.0, "burning again, by the tick")
	check_between(Stats.time - time, 0.01, 0.2, "the timer goes on from where it was")
	check_ne(state(spider), before, "everything moves again")

func state(spider: Node2D) -> Array:
	return [player.global_position, player.velocity, player.get("health"), player.get("dashCD"),
		player.get("jumpCD"), spider.global_position, Stats.time,
		(world.get_node("tmrCheckpoint") as Timer).time_left]

func test_a_dash_goes_on_after_it() -> void:
	player.call("dashPowerUp")
	# Where each tick of play found the player dashing.
	var places: Array[float] = []
	var note := func() -> void:
		if !get_tree().paused && player.get("isDashing"):
			places.append(player.global_position.x)
	get_tree().physics_frame.connect(note)
	var spans: Array[float] = []
	for pausing: bool in [false, true]:
		player.global_position = NOWHERE
		player.velocity = Vector2.ZERO
		player.set("dashCD", 100.0)
		player.set("dashes", 1)
		places.clear()
		key(KEY_D, true)
		button(JOY_BUTTON_X, true)
		await wait_until(func() -> bool: return player.get("isDashing"), 1.0)
		button(JOY_BUTTON_X, false)
		await physics_frames(2)
		# Out of the tick, where a real press arrives.
		await frames(1)
		if pausing:
			await pause()
			check(player.get("isDashing"), "paused in mid-dash")
			var there := player.global_position
			await frames(30)
			check_eq(player.global_position, there, "and stays there")
			await tap(JOY_BUTTON_START)
		await wait_until(func() -> bool: return !player.get("isDashing"), 1.0)
		key(KEY_D, false)
		await physics_frames(3)
		# The tick that starts it is not yet dashing when it is noted.
		check_eq(places.size(), DASH_TICKS - 1, "ticks of the dash, paused: %s" % pausing)
		spans.append(places.back() - places.front())
	get_tree().physics_frame.disconnect(note)
	check_near(spans[1], spans[0], 0.1, "as far as an uninterrupted one")

func test_closing_it_does_nothing_in_the_game() -> void:
	player.call("dashPowerUp")
	await physics_frames(2)
	var closing: Dictionary[String, Callable] = {
		"A": func(down: bool) -> void: button(JOY_BUTTON_A, down),
		"B": func(down: bool) -> void: button(JOY_BUTTON_B, down),
		"Enter": func(down: bool) -> void: key(KEY_ENTER, down),
		"Space": func(down: bool) -> void: key(KEY_SPACE, down),
	}
	var way := KEY_D
	for quick: bool in [false, true]:
		for with: String in closing:
			await pause()
			# Walking on, there and back, and with the dash pressed too.
			key(way, true)
			if !quick:
				button(JOY_BUTTON_X, true)
				await settle()
			closing[with].call(true)
			if !quick:
				await settle()
			else:
				# Down and up again before the next tick.
				button(JOY_BUTTON_X, true)
			closing[with].call(false)
			for i in 6:
				await physics_frames(1)
				check_ge(player.velocity.y, 0.0, "%s doesn't jump" % with)
			check(going(), "%s closes it" % with)
			check_eq(absf(player.velocity.x), 300.0, "%s: a key held walks, and doesn't dash" % with)
			check_eq(player.get("jumpCD"), 35.0, "%s spends no jump" % with)
			check_eq(player.get("dashCD"), 100.0, "%s: no dash either" % with)
			key(way, false)
			button(JOY_BUTTON_X, false)
			way = KEY_A if way == KEY_D else KEY_D
	button(JOY_BUTTON_A, true)
	await physics_frames(2)
	button(JOY_BUTTON_A, false)
	check_lt(player.velocity.y, 0.0, "the next press does jump")

func test_b_still_down_from_closing_it_grabs_nothing() -> void:
	var box := boxAt(player.position + Vector2(36, 0))
	await physics_frames(5)
	await pause()
	button(JOY_BUTTON_B, true)
	await physics_frames(10)
	check(going(), "closed as B goes down")
	check(!box.get("held"), "and B held grabs nothing")
	button(JOY_BUTTON_B, false)
	await settle()
	button(JOY_BUTTON_B, true)
	check(await wait_until(func() -> bool: return box.get("held"), 2.0), "a new press does")

func test_a_stick_down_from_choosing_drops_nobody() -> void:
	var platform := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var plank := RectangleShape2D.new()
	plank.size = Vector2(400, 20)
	shape.shape = plank
	shape.one_way_collision = true
	platform.add_child(shape)
	platform.position = NOWHERE
	world.add_child(platform)
	player.velocity = Vector2.ZERO
	player.global_position = NOWHERE - Vector2(0, 40)
	await physics_frames(3)
	check(await wait_until(player.is_on_floor, 3.0), "on the platform")
	for device: int in [0, 1]:
		await tap(JOY_BUTTON_START, device)
		push(JOY_AXIS_LEFT_Y, 1.0, device)
		await settle()
		button(JOY_BUTTON_B, true, device)
		button(JOY_BUTTON_B, false, device)
		push(JOY_AXIS_LEFT_Y, 0.95, device)
		await physics_frames(20)
		check(player.is_on_floor() && player.global_position.y < NOWHERE.y, "pad %d: still on it" % device)
		push(JOY_AXIS_LEFT_Y, 0.0, device)
		await physics_frames(3)
	push(JOY_AXIS_LEFT_Y, 1.0, 1)
	check(await wait_until(func() -> bool: return player.global_position.y > NOWHERE.y + 20.0, 1.0), "a new push drops")
	push(JOY_AXIS_LEFT_Y, 0.0, 1)

func test_a_box_in_hand() -> void:
	var box := boxAt(player.position + Vector2(36, 0))
	await physics_frames(5)
	var inReach := func() -> void:
		box.linear_velocity = Vector2.ZERO
		box.global_position = player.global_position + Vector2(36, 0)
		await physics_frames(5)
	var hold := func() -> void:
		await inReach.call()
		button(JOY_BUTTON_B, true)
		check(await wait_until(func() -> bool: return box.get("held"), 2.0), "picks the box up")
	await hold.call()
	await pause()
	await tap(JOY_BUTTON_START)
	await physics_frames(3)
	check(box.get("held"), "still held: still carried")
	await pause()
	button(JOY_BUTTON_B, false)
	await tap(JOY_BUTTON_START)
	await physics_frames(3)
	checkFree(box, "let go of while paused")
	await hold.call()
	await pause()
	button(JOY_BUTTON_B, false)
	await settle()
	button(JOY_BUTTON_B, true)
	await physics_frames(5)
	check(going(), "B closes it")
	checkFree(box, "let go of, then B to close")
	button(JOY_BUTTON_B, false)
	await settle()
	await inReach.call()
	key(KEY_C, true)
	check(await wait_until(func() -> bool: return box.get("held"), 2.0), "picked up with the key")
	await tapKey(KEY_ESCAPE)
	key(KEY_C, false)
	await tapKey(KEY_ESCAPE)
	await physics_frames(3)
	checkFree(box, "the key let go of while paused")

func checkFree(box: RigidBody2D, label: String) -> void:
	check(!box.get("held") && player.get("grabbedObject") == null, "%s: not in hand" % label)
	check(!box.freeze, "%s: falls again" % label)
	check((player.get("cs_grab") as CollisionShape2D).disabled, "%s: the hand is closed" % label)

func test_the_checkpoint_row_is_for_new_game_plus() -> void:
	await pause()
	check_eq(rowNames(), ["Continue", "Settings", "Main Menu"], "a first run")
	world.call("returnToCheckpoint")
	check_eq(world.get("checkpointCount"), 0, "and nothing else returns there")
	await tap(JOY_BUTTON_START)
	await start(1)
	await pause()
	check_eq(rowNames(), ["Continue", "Return to checkpoint", "Settings", "Main Menu"], "New Game+")

func test_returning_to_the_checkpoint_and_putting_the_boxes_back() -> void:
	await start(1)
	var spawn := player.position + Vector2(200, -20)
	for second: String in ["menu", "key", "late"]:
		var box := boxAt(spawn)
		await physics_frames(5)
		box.global_position = spawn + Vector2(60, 0)
		await physics_frames(2)
		player.global_position = world.get("checkPoint") + Vector2(60, -40)
		await pause()
		await choose("Return to checkpoint")
		check(going(), "%s: the run goes on" % second)
		check_near(player.global_position, world.get("checkPoint"), 12.0, "%s: back at the checkpoint" % second)
		check_near(box.global_position.x, spawn.x + 60.0, 5.0, "%s: once leaves the boxes" % second)
		var left := (world.get_node("tmrCheckpoint") as Timer).time_left
		if second == "late":
			await wait_until(func() -> bool: return world.get("checkpointCount") == 0, 20.0)
		await pause()
		if second != "late":
			var stopped := (world.get_node("tmrCheckpoint") as Timer).time_left
			check_between(stopped, left - 0.2, left, "the 15 s are running")
			await frames(60)
			check_eq((world.get_node("tmrCheckpoint") as Timer).time_left, stopped, "but not while paused")
		if second == "key":
			await tap(JOY_BUTTON_START)
			await tapKey(KEY_R)
		else:
			await choose("Return to checkpoint")
		var moved := 60.0 if second == "late" else 0.0
		check_near(box.global_position.x, spawn.x + moved, 5.0, "%s: where the box is after the second" % second)
		world.set("checkpointCount", 0)
		box.queue_free()
		await frames(2)

func test_no_burn_from_the_light_left_behind() -> void:
	await start(1)
	var checkpoint: Vector2 = world.get("checkPoint")
	var hurt: Array[float] = [0.0]
	player.set("health", 60.0)
	player.global_position = checkpoint + Vector2(300, -40)
	lampOver(player.global_position, 60.0)
	await wait_until(func() -> bool: return player.get("isLit"), 1.0)
	check(player.get("isLit"), "in the light")
	await pause()
	var last: Array[float] = [player.get("health")]
	var watch := func(value: float) -> void:
		hurt[0] = maxf(hurt[0], last[0] - value)
		last[0] = value
	Stats.healthChanged.connect(watch)
	await choose("Return to checkpoint")
	await frames(10)
	Stats.healthChanged.disconnect(watch)
	check_eq(hurt[0], 0.0, "no health lost on the way")
	check_gt(last[0], 40.0, "and it heals in the dark")
	check(!(player.get_node("sfxBurning") as AudioStreamPlayer2D).playing, "the fire is out")

func test_main_menu_leaves_a_run_that_starts_clean_again() -> void:
	for newGame: int in [0, 2]:
		await start(newGame)
		Stats.collected = 3
		Stats.deaths = 4
		Stats.light1 = false
		Stats.flJumpCollected = true
		player.call("jumpPowerUp")
		await pause()
		# Already in the void: another tick of play would end the run.
		var ending := world.get_node("World1/void/Area2D/CollisionShape2D") as Node2D
		player.global_position = ending.global_position
		await choose("Main Menu")
		check(await arrived(MENU), "the menu opens")
		await frames(5)
		check(await arrived(MENU), "and stays")
		check(!get_tree().paused, "nothing is paused")
		check_eq(Stats.newGame, newGame, "the run doesn't count as finished")
		check_eq(focusedText(), "Start Game", "the menu has its focus")
		await tap(JOY_BUTTON_A)
		check(await arrived(WORLD), "a new run")
		world = get_tree().current_scene
		player = world.get_node("Player")
		menu = world.get_node("pauseMenu")
		check(going(), "which isn't paused")
		check_lt(Stats.time, 1.0, "from zero")
		check_eq([Stats.collected, Stats.deaths, Stats.light1, Stats.flJumpCollected], [0.0, 0, true, false], "with nothing kept")
		check_eq(player.get("maxJumps"), newGame + 1, "nor the double jump")
		await wait_until(player.is_on_floor, 5.0)
		key(KEY_D, true)
		await physics_frames(3)
		check_eq(player.velocity.x, 300.0, "and it can be played")
		key(KEY_D, false)

func test_a_lost_window_or_pad_pauses() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(paused(), "the window lost its focus")
	await tapKey(KEY_ESCAPE)
	Input.joy_connection_changed.emit(PAD, false)
	check(going(), "a pad nobody plays on may leave")
	await tap(JOY_BUTTON_RIGHT_STICK)
	Input.joy_connection_changed.emit(1, false)
	check(going(), "so may another one")
	Input.joy_connection_changed.emit(PAD, false)
	check(paused(), "the one in use pauses")
	await tapKey(KEY_ESCAPE)
	check(going(), "and the keyboard goes on")
