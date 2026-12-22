extends "res://tests/pad_case.gd"
## New Game+ and its timer switch are kept when the game closes (N15), until the player
## erases them in the settings (N24).

const STATS := "res://stats.gd"
const WORLD := "res://Scenes/world.tscn"
const TIMER := "%Timer"

var kept := ""

func before_each() -> void:
	kept = Stats.savePath
	Stats.savePath = temp_dir().path_join("progress.json")
	WimiStorage.delete(Stats.savePath)

func after_each() -> void:
	await super()
	Stats.savePath = kept
	Settings.reset_all()

## Another session's Stats: what it reads as the game starts.
func session() -> Node:
	var node: Node = (load(STATS) as GDScript).new()
	node.set("savePath", Stats.savePath)
	add_child(node)
	node.queue_free()
	return node

func test_a_first_run_has_nothing_kept() -> void:
	var stats := session()
	check_eq(stats.get("newGame"), 0, "no New Game+")
	check_eq(stats.get("showTimer"), false, "no timer")
	check(!FileAccess.file_exists(Stats.savePath), "and starting the game writes nothing")

func test_finishing_the_game_is_kept() -> void:
	for times: int in [1, 2]:
		get_tree().change_scene_to_file(WORLD)
		await frames(3)
		Stats.gameOver.emit()
		await frames(3)
		check_eq(session().get("newGame"), times, "finished %d times" % times)

func test_leaving_a_run_keeps_nothing() -> void:
	get_tree().change_scene_to_file(WORLD)
	await frames(3)
	get_tree().change_scene_to_file(MENU)
	await frames(3)
	check_eq(session().get("newGame"), 0, "only the ending counts")

func test_the_timer_switch_is_kept_and_shown() -> void:
	Stats.newGame = 1
	get_tree().change_scene_to_file(MENU)
	await frames(3)
	var switch: CheckButton = get_tree().current_scene.get_node(TIMER)
	check(!switch.button_pressed, "off at first")
	switch.button_pressed = true
	var stats := session()
	check_eq(stats.get("showTimer"), true, "kept")
	check_eq(stats.get("newGame"), 1, "along with New Game+")
	get_tree().change_scene_to_file(MENU)
	await frames(3)
	switch = get_tree().current_scene.get_node(TIMER)
	check(switch.button_pressed, "and the switch shows it")

func test_a_damaged_file_starts_afresh() -> void:
	for text: String in ["", "{", "[]", '{"newGame": "x", "showTimer": 3}', '{"newGame": -4}']:
		WimiStorage.delete(Stats.savePath)
		var file := FileAccess.open(Stats.savePath, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var stats := session()
		check_eq(stats.get("newGame"), 0, "New Game+ from %s" % text)
		check_eq(stats.get("showTimer"), false, "the timer from %s" % text)

func settingsRow(named: String) -> Control:
	return get_tree().current_scene.get_node("%SettingsRows").get_node(named) as Control

func question() -> WimiMenuConfirm:
	return get_tree().current_scene.get_node("%SettingsPage").get_node_or_null("WimiMenuConfirm") as WimiMenuConfirm

func click(what: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = what.get_global_rect().get_center()
		event.global_position = event.position
		get_viewport().push_input(event, true)
		await settle()

## As after two endings, with the timer on: the file, its backup and the settings.
func finishedTwice() -> void:
	for times: int in [1, 2]:
		Stats.newGame = times
		Stats.showTimer = true
		Stats.saveProgress()
	check(FileAccess.file_exists(Stats.savePath + ".bak"), "with a backup")
	Settings.set_volume("Music", 0.3)
	Settings.set_language("en")

func openSettings() -> void:
	await open(MENU)
	(get_tree().current_scene.get_node("%Settings") as Button).grab_focus()
	await tap(JOY_BUTTON_A)

func test_erase_progress_forgets_it_for_good() -> void:
	var ways: Dictionary[String, Array] = {
		"a pad": [tap.bind(JOY_BUTTON_DPAD_DOWN), tap.bind(JOY_BUTTON_A), tap.bind(JOY_BUTTON_DPAD_RIGHT), tap.bind(JOY_BUTTON_B)],
		"keys": [tapKey.bind(KEY_DOWN), tapKey.bind(KEY_ENTER), tapKey.bind(KEY_RIGHT), tapKey.bind(KEY_ESCAPE)],
	}
	for way in ways:
		var down: Callable = ways[way][0]
		var accept: Callable = ways[way][1]
		finishedTwice()
		await openSettings()
		for i in 5:
			await down.call()
		check_eq(focusedText(), "Erase progress", "%s: its row" % way)
		for no in 2:
			await accept.call()
			check(question() != null, "%s: it asks" % way)
			check_eq(focusedText(), "Cancel", "%s: and starts on not doing it" % way)
			# The second time, by going back.
			await (accept if no == 0 else ways[way][3] as Callable).call()
			check(question() == null, "%s: answered" % way)
			check_eq(focusedText(), "Erase progress", "%s: back on its row" % way)
			check_eq([Stats.newGame, session().get("newGame")], [2, 2], "%s: nothing is lost" % way)
		await accept.call()
		await (ways[way][2] as Callable).call()
		check_eq(focusedText(), "Erase", "%s: beside it" % way)
		await accept.call()
		check(question() == null, "%s: done" % way)
		check_eq(focusedText(), "Back", "%s: the way out is next" % way)
		check(!settingsRow("Erase").visible, "%s: nothing is left to erase" % way)
		await forgotten(way)
		await down.call()
		check_eq(focusedText(), "Back", "%s: nor is there a row under it" % way)
		await accept.call()
		await asAtFirst(way)

func test_the_stroke_of_chalk_comes_back_from_the_question() -> void:
	for act: bool in [false, true]:
		finishedTwice()
		await openSettings()
		var focus := get_tree().current_scene.get_node("%SettingsPage/Focus")
		settingsRow("Erase").grab_focus()
		(settingsRow("Erase") as Button).pressed.emit()
		await settle()
		# Gone at once, as one freed between two frames.
		var asked := question()
		asked.choose(act)
		asked.free()
		await settle()
		check_eq(focus.get("row"), settingsRow("Back" if act else "Erase"), "to the row in use")

func test_the_mouse_erases_progress_too() -> void:
	finishedTwice()
	await openSettings()
	await click(settingsRow("Erase"))
	await click(question().safe_button)
	check_eq(Stats.newGame, 2, "not yet")
	await click(settingsRow("Erase"))
	await click(settingsRow("Back"))
	check(question() != null, "what is under the question waits")
	await click(question().act_button)
	await forgotten("the mouse")
	await click(settingsRow("Back"))
	await asAtFirst("the mouse")

func forgotten(way: String) -> void:
	for again in 2:
		var stats := session()
		check_eq([stats.get("newGame"), stats.get("showTimer")], [0, false], "%s: gone, after a restart too" % way)
		# Nor from what a backup would give, were the file lost.
		if again == 0:
			check(!FileAccess.file_exists(Stats.savePath + ".bak"), "%s: no backup of it" % way)
			check(FileAccess.file_exists(Stats.savePath), "%s: written, as a browser forgets what is only deleted" % way)
			DirAccess.remove_absolute(Stats.savePath)

func asAtFirst(way: String) -> void:
	var menu := get_tree().current_scene
	check_eq(focusedText(), "Settings", "%s: the main menu" % way)
	check(!(menu.get_node(TIMER) as Control).visible, "%s: no timer" % way)
	check_eq(menu.get_node("MenuScene").get("isPictureShown"), false, "%s: nor the character" % way)
	check_near(Settings.get_volume("Music"), 0.3, 0.001, "%s: the settings stay" % way)
	check_eq(Settings.language, "en", "%s: and the language" % way)
	await tap(JOY_BUTTON_A)
	check(!settingsRow("Erase").visible, "%s: nothing to erase" % way)
	await tap(JOY_BUTTON_B)

func test_a_run_has_no_erase_progress() -> void:
	finishedTwice()
	await open(WORLD)
	await tap(JOY_BUTTON_START)
	var menu := get_tree().current_scene.get_node("pauseMenu")
	menu.call("_on_settings_pressed")
	await settle()
	var rows := menu.get_node("%SettingsRows")
	check(!(rows.get_node("Erase") as Control).visible, "it would go on as New Game+")
	for i in 9:
		await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focusedText(), "Back", "the last row")
