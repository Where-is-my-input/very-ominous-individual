extends "res://tests/pad_case.gd"
## From the menu to the ending and back with a pad only: every screen has a
## button focused and a way out.

const CONTROLS := "res://Scenes/controls.tscn"
const CREDITS := "res://Scenes/credits.tscn"
const WORLD := "res://Scenes/world.tscn"
const ENDING := "res://Scenes/game_over.tscn"

func test_the_menu_opens_each_screen() -> void:
	var downs := 1
	for scene: String in [CONTROLS, CREDITS]:
		await open(MENU)
		check_eq(focusedText(), "Start Game", "the menu starts on Start Game")
		for i in downs:
			await tap(JOY_BUTTON_DPAD_DOWN)
		await tap(JOY_BUTTON_A)
		check(await arrived(scene), "A opens %s" % scene)
		downs = 3

func test_the_stick_and_a_second_pad_move_in_the_menu() -> void:
	await open(MENU)
	stick(0.0, 1.0)
	await settle()
	stick(0.0, 0.0)
	check_eq(focusedText(), "Controls", "the stick moves the focus")
	await tap(JOY_BUTTON_DPAD_DOWN, 1)
	check_eq(focusedText(), "Settings", "so does another pad")

func test_controls_and_credits_are_left_with_a_b_or_esc() -> void:
	for scene: String in [CONTROLS, CREDITS]:
		await open(scene)
		check_eq(focusedText(), "Main Menu", "%s focuses its button" % scene)
		await tap(JOY_BUTTON_A)
		check(await arrived(MENU), "A leaves %s" % scene)
		check_eq(focusedText(), "Start Game", "and the menu has its focus")
		await open(scene)
		await tap(JOY_BUTTON_B)
		check(await arrived(MENU), "B leaves %s" % scene)
		await open(scene)
		await tapKey(KEY_ESCAPE)
		check(await arrived(MENU), "Esc leaves %s" % scene)

func test_from_the_menu_to_the_ending_and_back() -> void:
	await open(MENU)
	button(JOY_BUTTON_A, true)
	await settle()
	button(JOY_BUTTON_A, false)
	check(await arrived(WORLD), "A starts the game")
	var player := get_tree().current_scene.get_node("Player")
	await physics_frames(5)
	check_eq(player.jumpCD, 35, "the press that started it is not a jump")
	Stats.gameOver.emit()
	check(await arrived(ENDING), "the void ends it")
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	check(await arrived(ENDING), "a jump still being mashed doesn't skip the ending")
	check(await wait_until(func() -> bool: return focusedText() == "Main Menu", 3.0), "the ending focuses its button")
	await tap(JOY_BUTTON_A)
	check(await arrived(MENU), "A goes back to the menu")
	for i in 3:
		await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	check(Stats.showTimer, "the New Game+ timer switch is reached and flipped")

func test_back_leaves_the_ending_once_it_was_read() -> void:
	await open(ENDING)
	await tap(JOY_BUTTON_B)
	check(await arrived(ENDING), "not at once")
	check(await wait_until(func() -> bool: return focusedText() == "Main Menu", 3.0), "the button is ready")
	await tap(JOY_BUTTON_B)
	check(await arrived(MENU), "B leaves")

func test_y_back_and_r_leave_the_player_alone() -> void:
	Stats.newGame = 1
	await open(WORLD)
	var world := get_tree().current_scene
	var player := world.get_node("Player") as Node2D
	player.set_physics_process(false)
	# The run starts inside a checkpoint: let it notice before moving away.
	await physics_frames(5)
	var away: Vector2 = world.checkPoint + Vector2(60, -40)
	player.global_position = away
	for index: JoyButton in [JOY_BUTTON_Y, JOY_BUTTON_BACK]:
		await tap(index)
		check_eq(player.global_position, away, "button %d" % index)
	await tapKey(KEY_R)
	check_eq(player.global_position, away, "R: only the pause menu goes back")
