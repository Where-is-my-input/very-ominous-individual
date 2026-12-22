extends "res://tests/pad_case.gd"
## Every action can be done on a pad, any pad, and the keyboard's keys are the
## ones they were.

const KEYS := {
	"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D],
	"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE, KEY_ENTER, KEY_Z], "dash": [KEY_X, KEY_KP_4, KEY_SHIFT],
	"grab": [KEY_C, KEY_KP_1, KEY_CTRL], "respawn": [KEY_R], "pause": [KEY_ESCAPE],
}
## A pad returns to the checkpoint from the pause menu.
const NOT_ON_A_PAD: Array[String] = ["respawn"]
const MENU_KEYS := {
	"ui_accept": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], "ui_cancel": [KEY_ESCAPE],
	"ui_up": [KEY_UP, KEY_W], "ui_down": [KEY_DOWN, KEY_S],
	"ui_left": [KEY_LEFT], "ui_right": [KEY_RIGHT],
}

func test_every_action_on_a_pad_listens_to_any_pad() -> void:
	for action: String in KEYS.keys() + MENU_KEYS.keys():
		var pads := 0
		for event in InputMap.action_get_events(action):
			check(event != null, "%s has no empty event" % action)
			if WimiInputEvents.slot_of(event) == WimiInputEvents.Slot.PAD:
				pads += 1
				check_eq(event.device, -1, "%s listens to every pad" % action)
		check_eq(pads > 0, !(action in NOT_ON_A_PAD), "%s: whether it has a pad event" % action)

func test_no_new_action_is_left_off_the_pad() -> void:
	for action in InputMap.get_actions():
		if ProjectSettings.has_setting("input/" + action) && !String(action).begins_with("ui_"):
			check(KEYS.has(String(action)), "%s is checked here" % action)

func test_a_pad_button_does_one_thing_and_start_pauses() -> void:
	var taken := {}
	for action: String in KEYS:
		for event in InputMap.action_get_events(action):
			var pressed := event as InputEventJoypadButton
			if pressed == null:
				continue
			check(!taken.has(pressed.button_index), "%s shares no button" % action)
			taken[pressed.button_index] = action
	check_eq(taken.get(JOY_BUTTON_START), "pause", "Start pauses")
	for free: JoyButton in [JOY_BUTTON_Y, JOY_BUTTON_BACK]:
		check(!taken.has(free), "button %d does nothing" % free)

func test_the_keys_still_work() -> void:
	var all: Dictionary = KEYS.merged(MENU_KEYS)
	for action: String in all:
		for code: Key in all[action]:
			key(code, true)
			check(Input.is_action_pressed(action), "%s on %s" % [action, OS.get_keycode_string(code)])
			key(code, false)
			check(!Input.is_action_pressed(action), "%s let go" % action)
