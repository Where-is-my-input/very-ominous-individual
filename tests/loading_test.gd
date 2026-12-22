extends "res://tests/pad_case.gd"
## Starting a run (N26): the menu gets ready what it needs, and behind the black it stands
## still, with no press reaching it and its time at 0, until it is seen.

## Every frame is one tick, so a start goes the same every time.
const ENGINE_ARGS := ["--fixed-fps", "60"]
const Music := preload("res://Scenes/music.gd")
const START := Vector2(-704, 324)

func ready() -> void:
	for i in 300:
		if Loading.waiting.is_empty():
			return
		await frames(1)

func covered() -> bool:
	return Loading.isCovering

## From the press on: gives what is seen of the run while it is covered.
func throughTheBlack(each: Callable) -> void:
	var seen := false
	for i in 120:
		if !covered():
			break
		var world := get_tree().current_scene
		if world != null && world.scene_file_path == Loading.WORLD:
			if !seen:
				check_eq(Loading.cover(), 1.0, "it comes in behind the black")
			seen = true
			check(get_tree().paused, "it stands still")
			check_eq(Stats.time, 0.0, "its time too")
			check_eq((world.get_node("Player") as Node2D).position, START, "the player waits")
		each.call(i)
		await frames(1)
	check(seen, "the run came")
	check(!covered(), "the black goes")
	check_eq(Loading.cover(), 0.0, "all of it")

func isWhole() -> void:
	var world := get_tree().current_scene
	check(!get_tree().paused, "it goes on")
	check_lt(Stats.time, 0.1, "its time starts now")
	check(!(world.get_node("pauseMenu") as CanvasLayer).visible, "no pause menu")
	for number in range(1, 9):
		check_eq(world.call("isLoaded", number), number == 1, "area %d" % number)
	check(is_same((world.get_node("background/AudioStreamPlayer") as AudioStreamPlayer).stream, Loading.kept[1]), "the music made ready is what plays")
	var player := world.get_node("Player")
	check_eq(player.get("jumpCD"), 35, "no press was a jump")
	check_eq(player.get("health"), 100, "nothing hurt")
	check(await wait_until(player.is_on_floor, 3.0), "the player stands")

func test_the_menu_gets_a_run_ready() -> void:
	await open(MENU)
	await ready()
	var needed: Array[String] = Loading.neededBy(Loading.WORLD)
	check_gt(needed.size(), 60, "what a run needs")
	check_eq(needed[-1], Loading.WORLD, "the world last")
	for path in needed:
		check(ResourceLoader.has_cached(path), "%s is loaded" % path)
	for number in range(1, 9):
		check_has(needed, "res://Scenes/world_%d.tscn" % number, "area %d" % number)
	check(is_same(Music.song(), Loading.kept[1]), "and the music")
	check_eq(Loading.find_children("*", "SubViewport", true, false).size(), 0, "nothing is left of the shaders' picture")

## One that isn't there would be made in play, when it is first seen: a freeze, in a browser.
func test_every_shader_is_made_with_the_menu() -> void:
	var made: Array[String] = Loading.neededBy(Loading.SHADERS)
	var shaders := 0
	for path: String in Loading.neededBy(Loading.WORLD):
		if path.get_extension() == "gdshader":
			shaders += 1
			check_has(made, path, "in %s" % Loading.SHADERS)
	check_gt(shaders, 2, "a run has shaders")

func test_what_is_needed_comes_first() -> void:
	var needed: Array[String] = Loading.neededBy(Loading.WORLD)
	for pair: Array in [["res://Scenes/drawn.gdshader", "res://Scenes/drawn.tres"], ["res://Scenes/tile_map.tscn", "res://Scenes/world_1.tscn"], ["res://Scenes/world_8.tscn", "res://Scenes/world.gd"]]:
		check_lt(needed.find(pair[0]), needed.find(pair[1]), "%s before %s" % pair)
	for path in needed:
		check_eq(needed.count(path), 1, "%s once" % path)

func test_a_start_with_the_keys() -> void:
	await open(MENU)
	await ready()
	await tapKey(KEY_ENTER)
	check(covered(), "the press starts it")
	await throughTheBlack(func(i: int) -> void:
		key(KEY_ENTER, i % 4 < 2)
		key(KEY_SPACE, i % 6 < 3)
		key(KEY_ESCAPE, i % 10 < 5)
		key(KEY_DOWN, i % 8 < 4)
		key(KEY_D, i > 30))
	await isWhole()
	check_gt(get_tree().current_scene.get_node("Player").get("position").x, START.x, "a key still held counts from here on")
	for code: Key in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_DOWN, KEY_D]:
		key(code, false)

func test_a_start_with_a_pad() -> void:
	await open(MENU)
	await tap(JOY_BUTTON_A)
	check(covered(), "the press starts it")
	await throughTheBlack(func(i: int) -> void:
		button(JOY_BUTTON_A, i % 4 < 2)
		button(JOY_BUTTON_START, i % 10 < 5)
		button(JOY_BUTTON_B, i % 6 < 3))
	for index: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_START, JOY_BUTTON_B]:
		button(index, false)
	await isWhole()
	check(Prompts.onPad(), "the prompts still heard which device it was")

func test_a_start_before_anything_is_ready() -> void:
	await open(MENU)
	Loading.waiting = Loading.neededBy(Loading.WORLD)
	Loading.start()
	check(!Loading.waiting.is_empty(), "there is still something to load")
	await throughTheBlack(func(_i: int) -> void: Loading.start())
	check(Loading.waiting.is_empty(), "all of it came")
	await isWhole()

func test_runs_one_after_another() -> void:
	for times: int in [0, 1]:
		Stats.newGame = times
		await open(MENU)
		await tapKey(KEY_ENTER)
		await throughTheBlack(func(_i: int) -> void: pass)
		check_eq(get_tree().current_scene.get_node("Player").get("maxJumps"), times + 1, "New Game+ %d" % times)
		await isWhole()

## The window is left behind the black: the pause menu is there when it goes.
func test_leaving_the_window_still_pauses() -> void:
	await open(MENU)
	Loading.start()
	await throughTheBlack(func(_i: int) -> void:
		var menu := get_tree().current_scene.get_node_or_null("pauseMenu")
		if menu != null:
			menu.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT))
	var menu := get_tree().current_scene.get_node("pauseMenu") as CanvasLayer
	check(menu.visible && get_tree().paused, "paused")
	check_eq(Stats.time, 0.0, "from the first moment")
	await tapKey(KEY_ESCAPE)
	check(!menu.visible && !get_tree().paused, "Esc goes on")

## As the area was drawn for: the trees of its own storey, from the first moment.
func test_where_a_run_looks_first() -> void:
	await open(Loading.WORLD)
	var stage := get_tree().current_scene.get_node("Stage")
	var first: float = stage.get("ground")
	check_eq(first, 640.0, "the trees the first area starts with")
	var camera := get_tree().current_scene.get_node("Camera2D") as Camera2D
	var place := camera.get_screen_center_position()
	await physics_frames(60)
	check_eq(stage.get("ground"), first, "and keeps")
	check_lt(camera.get_screen_center_position().distance_to(place), 2.0, "the camera doesn't glide there")
