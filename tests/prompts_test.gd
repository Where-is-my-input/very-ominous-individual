extends "res://tests/pad_case.gd"
## Prompts and the Controls screen name the buttons of the device used last,
## and change while they are on screen.

const LIST := "MarginContainer/CenterContainer/VBoxContainer/HBoxContainer/VBoxContainer2/"

func usePad() -> void:
	button(JOY_BUTTON_RIGHT_STICK, true)
	button(JOY_BUTTON_RIGHT_STICK, false)

func useKeys() -> void:
	key(KEY_F, true)
	key(KEY_F, false)

func test_the_controls_screen_follows_the_device() -> void:
	await open("res://Scenes/controls.tscn")
	checkList(["WASD / Arrow Keys", "Space / Enter / Z", "X / KeyPad 4 / Shift", "C / KeyPad 1 / Ctrl"])
	usePad()
	checkList(["Left stick / D-pad", "A", "X / RB", "B / RT"])
	useKeys()
	checkList(["WASD / Arrow Keys", "Space / Enter / Z", "X / KeyPad 4 / Shift", "C / KeyPad 1 / Ctrl"])

func checkList(expected: Array[String]) -> void:
	for i in expected.size():
		var label := get_tree().current_scene.get_node(LIST + ("Label" if i == 0 else "Label%d" % (i + 1))) as Label
		check_eq(label.text, expected[i], "row %d" % (i + 1))

func test_the_checkpoint_key_is_named_in_new_game_plus() -> void:
	for newGame: int in [0, 1]:
		Stats.newGame = newGame
		await open("res://Scenes/controls.tscn")
		var label := get_tree().current_scene.get_node(LIST + "Label5") as Label
		var pauseLabel := get_tree().current_scene.get_node(LIST + "Label6") as Label
		useKeys()
		check_eq(label.visible, newGame > 0, "shown only when it works")
		check_eq(label.text, "R", "its key")
		check_eq(pauseLabel.text, "Escape", "the pause key")
		usePad()
		check(!label.visible, "a pad has no button for it")
		check_eq(pauseLabel.text, "Start", "but one to pause")

func test_a_notice_follows_the_device_while_it_shows() -> void:
	var hud := load("res://Scenes/hud.tscn").instantiate() as CanvasLayer
	add_child(hud)
	var notice := hud.get_node("notices/ColorRect/lblNotice") as Label
	Stats.grabTutorial.emit()
	check(hud.get_node("notices").visible, "the notice shows")
	check_eq(notice.text, "Press C or KeyPad 1 or Ctrl to grab boxes or interact with levers", "keys")
	usePad()
	check_eq(notice.text, "Press B or RT to grab boxes or interact with levers", "pad")
	Stats.jumpCollected.emit()
	check_eq(notice.text, "You got double jump", "what was found")
	useKeys()
	check_eq(notice.text, "You got double jump", "a new device keeps it")
	hud._on_tmr_notice_timeout()
	check_eq(notice.text, "Press Space or Enter or Z to jump or double jump", "then how, on keys")
	usePad()
	check_eq(notice.text, "Press A to jump or double jump", "and on a pad")
	Stats.dashCollected.emit()
	hud._on_tmr_notice_timeout()
	check_eq(notice.text, "Press X or RB to dash", "the dash")
	hud._on_tmr_notice_timeout()
	check(!hud.get_node("notices").visible, "and it goes away")

func test_noise_and_releases_change_nothing() -> void:
	watch_signals(Prompts)
	stick(0.2, -0.1)
	button(JOY_BUTTON_A, false)
	check(!Prompts.onPad(), "a drifting stick isn't the pad in use")
	stick(0.0, 0.8)
	check(Prompts.onPad(), "a push is")
	stick(0.0, 0.9)
	check_signal_count(Prompts, "changed", 1)
	push(JOY_AXIS_LEFT_X, 1.0, 1)
	check_signal_count(Prompts, "changed", 2)

func test_a_pad_unplugged_gives_the_keys_back() -> void:
	usePad()
	Input.joy_connection_changed.emit(1, false)
	check(Prompts.onPad(), "another pad leaving changes nothing")
	Input.joy_connection_changed.emit(PAD, false)
	check(!Prompts.onPad(), "the one in use does")

func test_a_playstation_pad_has_its_own_names() -> void:
	var style := WimiInputEvents.PadStyle.PLAYSTATION
	check_eq(" ".join(Prompts.names("jump", true, style)), "Cross")
	check_eq(" ".join(Prompts.names("dash", true, style)), "Square R1")
	check_eq(" ".join(Prompts.names("grab", true, style)), "Circle R2")
