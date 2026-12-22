extends "res://tests/pad_case.gd"
## New Game+ and its timer switch are kept when the game closes (N15).

const STATS := "res://stats.gd"
const WORLD := "res://Scenes/world.tscn"
const TIMER := "CenterContainer/VBoxContainer/CheckButton"

var kept := ""

func before_each() -> void:
	kept = Stats.savePath
	Stats.savePath = temp_dir().path_join("progress.json")
	WimiStorage.delete(Stats.savePath)

func after_each() -> void:
	await super()
	Stats.savePath = kept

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
	var switch: CheckButton = get_tree().current_scene.get_node("MainMenu/" + TIMER)
	check(!switch.button_pressed, "off at first")
	switch.button_pressed = true
	var stats := session()
	check_eq(stats.get("showTimer"), true, "kept")
	check_eq(stats.get("newGame"), 1, "along with New Game+")
	get_tree().change_scene_to_file(MENU)
	await frames(3)
	switch = get_tree().current_scene.get_node("MainMenu/" + TIMER)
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
