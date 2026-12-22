extends "res://tests/pad_case.gd"
## Prompts and the Controls screen name the buttons of the device used last,
## and change while they are on screen.

const KeyLine := preload("res://Scenes/key_line.gd")

func usePad() -> void:
	button(JOY_BUTTON_RIGHT_STICK, true)
	button(JOY_BUTTON_RIGHT_STICK, false)

func useKeys() -> void:
	key(KEY_F, true)
	key(KEY_F, false)

func test_the_controls_screen_follows_the_device() -> void:
	await open("res://Scenes/controls.tscn")
	checkList(["WASD / Arrow Keys", "Space / Enter / Z", "X / KeyPad 4 / Shift", "C / KeyPad 1 / Ctrl", "Escape"])
	usePad()
	checkList(["Left stick / D-pad", "A", "X / RB", "B / RT", "Start"])
	useKeys()
	checkList(["WASD / Arrow Keys", "Space / Enter / Z", "X / KeyPad 4 / Shift", "C / KeyPad 1 / Ctrl", "Escape"])

func checkList(expected: Array[String]) -> void:
	var rows: Array[String] = ["%Move", "%Jump", "%Dash", "%Grab", "%Pause"]
	for i in rows.size():
		var line := get_tree().current_scene.get_node(rows[i]) as KeyLine
		check_eq(line.spoken(), expected[i], rows[i])

func test_a_notice_follows_the_device_while_it_shows() -> void:
	var hud := load("res://Scenes/hud.tscn").instantiate() as CanvasLayer
	add_child(hud)
	var notice := hud.get_node("%Line") as KeyLine
	Stats.grabTutorial.emit()
	check(hud.get_node("notice").visible, "the notice shows")
	check_eq(notice.spoken(), "Press / C / KeyPad 1 / Ctrl / to grab boxes or interact with levers", "keys")
	usePad()
	check_eq(notice.spoken(), "Press / B / RT / to grab boxes or interact with levers", "pad")
	Stats.jumpCollected.emit()
	check_eq(notice.spoken(), "You got double jump", "what was found")
	useKeys()
	check_eq(notice.spoken(), "You got double jump", "a new device keeps it")
	hud._on_tmr_notice_timeout()
	check_eq(notice.spoken(), "Press / Space / Enter / Z / to jump or double jump", "then how, on keys")
	usePad()
	check_eq(notice.spoken(), "Press / A / to jump or double jump", "and on a pad")
	Stats.dashCollected.emit()
	hud._on_tmr_notice_timeout()
	check_eq(notice.spoken(), "Press / X / RB / to dash", "the dash")
	hud._on_tmr_notice_timeout()
	check(!hud.get_node("notice").visible, "and it goes away")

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

func test_a_browser_has_no_ctrl_to_close_the_page_with() -> void:
	await open("res://Scenes/controls.tscn")
	Prompts.leaveOutCtrl()
	useKeys()
	usePad()
	useKeys()
	checkList(["WASD / Arrow Keys", "Space / Enter / Z", "X / KeyPad 4 / Shift", "C / KeyPad 1", "Escape"])
	key(KEY_CTRL, true)
	check(!Input.is_action_pressed("grab"), "it grabs nothing")
	key(KEY_CTRL, false)
	InputMap.load_from_project_settings()
