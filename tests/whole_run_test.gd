extends "res://tests/run_case.gd"
## The game from its menu to its ending and into New Game+, with the keys: every
## step a player takes but the platforming between two places.

const TIMER := "MainMenu/CenterContainer/VBoxContainer/CheckButton"

func before_each() -> void:
	savedIn = Stats.savePath
	Stats.savePath = temp_dir().path_join("progress.json")
	Stats.newGame = 0

func shown(label: String) -> String:
	return (get_tree().current_scene.get(label) as Label).text

func seconds(text: String) -> float:
	var parts := text.split(":")
	return parts[0].to_float() * 3600.0 + parts[1].to_float() * 60.0 + parts[2].to_float()

func startFromTheMenu() -> void:
	check_eq(focusedText(), "Start Game", "the menu starts on its first row")
	await tapKey(KEY_ENTER)
	check(await arrived(WORLD), "the game starts")
	await playing()

func test_from_the_menu_to_the_void_and_into_new_game_plus() -> void:
	await open(MENU)
	check(!(get_tree().current_scene.get_node(TIMER) as Control).visible, "no timer switch before the first ending")
	await startFromTheMenu()
	check_lt(Stats.time, 2.0, "the time starts with the run")
	await walkToTheVoid()
	check_eq(Stats.deaths, 1, "the way to the void is shut by the light")
	await collect(4, "res://Scenes/jump_power_up.tscn")
	await collect(2, "res://Scenes/dash_power_up.tscn")
	for number: int in LEVERS:
		await pull(number)
	# Back by the menu, with the start as the checkpoint.
	Stats.checkpoint.emit(Vector2(-704, 300), 1)
	await tapKey(KEY_ESCAPE)
	await tapKey(KEY_DOWN)
	check_eq(focusedText(), "Return to checkpoint", "the pause menu's second row")
	await tapKey(KEY_ENTER)
	await physics_frames(5)
	check_eq(Stats.collected, 6.0, "all there is was found")
	check_eq(await walkToTheVoid(), 100.0, "nothing burns on the way now")
	var time: float = Stats.time
	check(await arrived(ENDING), "the void ends the run")
	check_eq(shown("lbl_percent"), "100%", "what was found")
	check_eq(shown("lbl_deaths"), "1", "the deaths")
	check_near(seconds(shown("lbl_time")), time, 0.5, "the time")
	check(await wait_until(func() -> bool: return focusedText() == "Main Menu", 3.0), "the way out")
	await tapKey(KEY_ENTER)
	check(await arrived(MENU), "back to the menu")
	check((get_tree().current_scene.get_node(TIMER) as Control).visible, "which now has the timer switch")
	await startFromTheMenu()
	check_eq(Stats.deaths, 0, "a new run")
	await jumpsTwiceAndDashes()

## With nothing picked up.
func jumpsTwiceAndDashes() -> void:
	check_eq(Stats.collected, 0.0, "nothing found yet")
	await onOpenFloor()
	var top := player.global_position.y
	for time in 2:
		key(JUMP, true)
		await physics_frames(3)
		check_lt(player.velocity.y, -400.0, "New Game+: jump %d" % (time + 1))
		key(JUMP, false)
		await physics_frames(36)
	check_lt(player.global_position.y, top, "the second one in the air")
	check(await soon(player.is_on_floor, 180), "lands")
	key(RIGHT, true)
	key(DASH, true)
	await physics_frames(4)
	check_gt(player.velocity.x, 1000.0, "New Game+: a dash")

func test_an_ending_with_little_found() -> void:
	for times: int in [0, 1]:
		await start(times)
		await pull(6)
		await collect(4, "res://Scenes/jump_power_up.tscn")
		await only([1])
		await put(things(1, "res://Scenes/void.tscn")[0].global_position)
		check(await arrived(ENDING), "the void ends the run")
		check_eq(shown("lbl_percent"), "33%", "two of six")
		check_eq(shown("lbl_deaths"), "0", "no deaths")
		var again := get_tree().current_scene.get("h_box_container") as Control
		check_eq(again.visible, times > 0, "New Game+ is counted from its own ending on")
		if times > 0:
			check_eq(shown("new_game_count"), "1", "the first New Game+")
