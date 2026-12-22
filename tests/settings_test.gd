extends "res://tests/pad_case.gd"
## The settings (N14): kept between sessions, each volume on its own bus, the
## window's fullscreen followed, and the screen used from both menus.

const SETTINGS := "res://settings.gd"
const WORLD := "res://Scenes/world.tscn"
const KINDS: Array[String] = ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]
## Each volume at 100%: 15 dB over the jam game (N24).
const FULL := 0.0

var file := ""

func before_each() -> void:
	file = temp_dir().path_join("settings.cfg")
	WimiStorage.delete(file)

func after_each() -> void:
	await super()
	Settings.reset_all()

func levels() -> Array[float]:
	var found: Array[float] = []
	for bus: String in ["Master", "Music", "Sfx", "Ambience"]:
		found.append(roundf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)) * 100.0) / 100.0)
	return found

## Another session's Settings, on the test's own file.
func session() -> Node:
	var node: Node = (load(SETTINGS) as GDScript).new()
	node.set("isolate_script_runs", false)
	node.set("use_profile_arg", false)
	node.set("file_path", file)
	add_child(node)
	return node

func focused() -> Control:
	return get_viewport().gui_get_focus_owner()

func test_the_players_file_is_left_alone() -> void:
	check(Settings.file_path.contains("_script_run_"), "a run of the tests has a file of its own")
	Settings.set_volume("Music", 0.5)
	check(FileAccess.file_exists(Settings.file_path), "and writes there")
	check(!FileAccess.file_exists("user://settings.cfg"), "not to the player's")

func test_the_settings_survive_a_restart() -> void:
	var first := session()
	first.call("set_volume", "Music", 0.3)
	first.call("set_volume", "Sfx", 0.0)
	first.call("set_volume", "Ambience", 0.7)
	first.call("setFullscreen", true)
	check(FileAccess.file_exists(file), "saved at once, not on leaving")
	# As a crash or a closed browser tab leaves it: nothing more is written.
	first.set("save_on_quit", false)
	first.free()
	Settings.apply_all()
	check_eq(levels(), [0.0, FULL, FULL, FULL], "full volume again")
	var second := session()
	check_near(second.call("get_volume", "Music"), 0.3, 0.001, "the music")
	check_eq(second.call("get_volume", "Sfx"), 0.0, "the effects")
	check_near(second.call("get_volume", "Ambience"), 0.7, 0.001, "the ambience")
	check(second.call("isFullscreen"), "fullscreen")
	check_near(levels()[1], FULL + linear_to_db(0.3), 0.02, "and applied as it starts")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Sfx")), "0% is silent")

func test_an_older_file_gives_the_ambience_the_effects_volume() -> void:
	for effects: float in [0.4, 0.0]:
		var first := session()
		first.call("set_volume", "Sfx", effects)
		first.call("set_volume", "Music", 0.6)
		first.free()
		var kept := ConfigFile.new()
		kept.load(file)
		kept.erase_section_key("audio", "Ambience")
		kept.save(file)
		var second := session()
		check_near(second.call("get_volume", "Ambience"), effects, 0.001, "what moved the winds until then")
		check_near(second.call("get_volume", "Music"), 0.6, 0.001, "the rest as it was")
		second.call("set_volume", "Ambience", 0.9)
		second.free()
		var third := session()
		check_near(third.call("get_volume", "Ambience"), 0.9, 0.001, "its own from then on")
		check_near(third.call("get_volume", "Sfx"), effects, 0.001, "and the effects theirs")
		third.free()
		WimiStorage.delete(file)

func test_each_volume_moves_only_its_bus() -> void:
	check_eq(levels(), [0.0, FULL, FULL, FULL], "at 100%")
	Settings.set_volume("Music", 0.5)
	check_near(levels(), [0.0, FULL - 6.02, FULL, FULL], 0.02, "music")
	Settings.set_volume("Music", 1.0)
	Settings.set_volume("Sfx", 0.5)
	check_near(levels(), [0.0, FULL, FULL - 6.02, FULL], 0.02, "effects")
	Settings.set_volume("Sfx", 1.0)
	Settings.set_volume("Ambience", 0.5)
	check_near(levels(), [0.0, FULL, FULL, FULL - 6.02], 0.02, "ambience")

func test_every_sound_is_on_a_bus_with_a_setting() -> void:
	var players := 0
	for scene in DirAccess.get_files_at("res://Scenes"):
		if scene.get_extension() != "tscn":
			continue
		var root := (load("res://Scenes".path_join(scene)) as PackedScene).instantiate()
		for kind in KINDS:
			var found := root.find_children("*", kind, true, false)
			if root.is_class(kind):
				found.append(root)
			for player in found:
				players += 1
				var bus: StringName = player.get("bus")
				var wanted: StringName = {"background/AudioStreamPlayer": &"Music", "sfxBackground/Winds": &"Ambience", "Winds": &"Ambience"}.get(String(root.get_path_to(player)), &"Sfx")
				check_eq(bus, wanted, "%s in %s" % [root.get_path_to(player), scene])
		root.free()
	check_gt(players, 8, "found the players")
	# None is made in code: one that is has to name its bus, and be checked here.
	# (Handing a browser a sound before it plays, as loading.gd does, is neither.)
	for folder: String in ["res://", "res://Scenes"]:
		for script in DirAccess.get_files_at(folder):
			if script.get_extension() == "gd":
				var source := FileAccess.get_file_as_string(folder.path_join(script))
				check(!RegEx.create_from_string("AudioStreamPlayer\\w*\\.new|AudioServer\\.(?!register_stream_as_sample\\()").search(source), "%s makes no player and moves no bus" % script)

func test_the_song_looping_changes_no_volume() -> void:
	Settings.set_volume("Music", 0.5)
	Settings.set_volume("Sfx", 0.2)
	var before := levels()
	await open(WORLD)
	check_eq(levels(), before, "nor does a run starting")
	var music := get_tree().current_scene.get_node("background/AudioStreamPlayer") as AudioStreamPlayer
	check_eq(music.volume_db, -15.0, "the song's own level")
	music.seek(music.stream.get_length() - 0.05)
	check(await wait_until(func() -> bool: return music.get_playback_position() < 1.0), "it starts over")
	check(music.playing, "by itself, and plays on")
	check_eq(levels(), before, "as loud as before")
	check_eq(music.volume_db, -15.0, "the song too")

func test_fullscreen_follows_the_window() -> void:
	var node := session()
	node.call("setFullscreen", true)
	node.call("followWindow", Window.MODE_WINDOWED)
	check(node.call("isFullscreen"), "a window that takes a moment to change is no change")
	node.call("followWindow", Window.MODE_FULLSCREEN)
	node.call("followWindow", Window.MODE_MINIMIZED)
	check(node.call("isFullscreen"), "minimized is still fullscreen")
	node.call("followWindow", Window.MODE_WINDOWED)
	check(!node.call("isFullscreen"), "left from outside: off")
	node.call("followWindow", Window.MODE_EXCLUSIVE_FULLSCREEN)
	check(node.call("isFullscreen"), "entered from outside: on")
	node.free()
	check(session().call("isFullscreen"), "and kept")

func test_a_browser_waits_for_a_press() -> void:
	var node := session()
	node.set("onWeb", true)
	check(!node.call("needsPress"), "nothing to ask for")
	node.call("setFullscreen", true)
	check(node.call("needsPress"), "on: waits")
	check(!node.call("showsHint"), "the hint waits a little")
	await wait_until(func() -> bool: return node.call("showsHint"), 2.0)
	check(node.call("showsHint"), "then shows")
	node.call("followWindow", Window.MODE_FULLSCREEN)
	check(!node.call("needsPress") && !node.call("showsHint"), "fullscreen: done")
	node.call("followWindow", Window.MODE_WINDOWED)
	check(!node.call("isFullscreen") && !node.call("needsPress"), "the browser's Esc: off, and it doesn't come back")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	check(node.call("allowsFullscreen", enter), "a key let go of asks")
	check(node.call("allowsFullscreen", InputEventMouseButton.new()), "so does a click")
	check(!node.call("allowsFullscreen", escape), "Esc doesn't")
	check(!node.call("allowsFullscreen", InputEventJoypadButton.new()), "nor a pad")

## On the Settings screen, its first row focused: every row, with a pad.
func useTheRows() -> void:
	check_eq(focused().name, &"Music", "starts on the first row")
	await tap(JOY_BUTTON_DPAD_LEFT)
	await tap(JOY_BUTTON_DPAD_LEFT)
	check_near(Settings.get_volume("Music"), 0.8, 0.001, "left lowers the music")
	check_eq(Settings.get_volume("Sfx"), 1.0, "and only the music")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check_near(Settings.get_volume("Music"), 0.9, 0.001, "right raises it")
	await tap(JOY_BUTTON_DPAD_DOWN)
	stick(-1.0, 0.0)
	await settle()
	stick(0.0, 0.0)
	await settle()
	check_near(Settings.get_volume("Sfx"), 0.9, 0.001, "the stick lowers the effects")
	check_eq(Settings.get_volume("Ambience"), 1.0, "and not the ambience")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focused().name, &"Ambience", "which is the next row")
	await tap(JOY_BUTTON_DPAD_LEFT)
	await tapKey(KEY_LEFT)
	check_near(Settings.get_volume("Ambience"), 0.8, 0.001, "a pad and keys lower it")
	check_near(Settings.get_volume("Sfx"), 0.9, 0.001, "alone")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focusedText(), "Fullscreen", "the switch")
	await tap(JOY_BUTTON_A)
	check(Settings.isFullscreen(), "A switches it on")
	Settings.followWindow(Window.MODE_FULLSCREEN)
	Settings.followWindow(Window.MODE_WINDOWED)
	check(!(focused() as Button).button_pressed, "left from outside, the switch goes off")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focusedText(), "Language", "the language, in languages_test.gd")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(focusedText(), "Back", "the way out")

func test_from_the_main_menu() -> void:
	await open(MENU)
	for by: Callable in [tap.bind(JOY_BUTTON_A), tap.bind(JOY_BUTTON_B), tapKey.bind(KEY_ESCAPE)]:
		Settings.reset_all()
		while focusedText() != "Settings":
			await tap(JOY_BUTTON_DPAD_DOWN)
		await tap(JOY_BUTTON_A)
		await useTheRows()
		await by.call()
		check_eq(focusedText(), "Settings", "back on the row it came from")
		check(await arrived(MENU), "in the main menu")

func test_from_the_pause_menu() -> void:
	await open(WORLD)
	var world := get_tree().current_scene
	var player: CharacterBody2D = world.get_node("Player")
	var menu: CanvasLayer = world.get_node("pauseMenu")
	var title: Label = menu.get_node("%Label")
	check(await wait_until(player.is_on_floor, 5.0), "stands on the floor")
	for by: Callable in [tap.bind(JOY_BUTTON_A), tap.bind(JOY_BUTTON_B), tapKey.bind(KEY_ESCAPE)]:
		Settings.reset_all()
		await tap(JOY_BUTTON_START)
		check_eq(title.text, "Paused", "the pause menu")
		await tap(JOY_BUTTON_DPAD_DOWN)
		await tap(JOY_BUTTON_DPAD_DOWN)
		check_eq(focusedText(), "Settings", "its row")
		await tap(JOY_BUTTON_A)
		check_eq(title.text, "Settings", "the settings")
		await useTheRows()
		check(get_tree().paused, "still paused")
		await by.call()
		check_eq(focusedText(), "Settings", "back on the row it came from")
		check_eq(title.text, "Paused", "the pause menu again")
		check(menu.visible && get_tree().paused, "still paused")
		await tap(JOY_BUTTON_START)
	await tap(JOY_BUTTON_START)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_START)
	check(!menu.visible && !get_tree().paused, "Start closes it from there too")
	for i in 6:
		await physics_frames(1)
		check_ge(player.velocity.y, 0.0, "nothing pressed in it jumps")
	await tap(JOY_BUTTON_START)
	check_eq(focusedText(), "Continue", "and it opens on its own rows again")
