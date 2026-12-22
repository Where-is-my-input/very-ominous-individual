extends WimiNodeTestCase
## What the controller suites share: a made-up pad and keyboard that send
## events the way real ones do, and a clean slate after each test.

const PAD := 0
const MENU := "res://Scenes/main_menu.tscn"

# In English whatever this PC speaks, also after Settings.reset_all().
func _init() -> void:
	Settings.systemLocale = "en"
	Settings._set_locale("")

func after_each() -> void:
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_TRIGGER_RIGHT]:
		push(axis, 0.0)
	while Loading.isCovering: # a run still coming in
		await frames(1)
	get_tree().paused = false
	if get_tree().current_scene != null:
		get_tree().unload_current_scene()
	await frames(2)
	Stats.newGame = 0
	Stats.showTimer = false
	Stats.light1 = true
	Prompts.device.reset()
	Prompts.padId = -1

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func button(index: JoyButton, pressed: bool, device: int = PAD) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	send(event)

## Pressed and let go of, with frames between as a thumb needs.
func tap(index: JoyButton, device: int = PAD) -> void:
	button(index, true, device)
	await settle()
	button(index, false, device)
	await settle()

func push(axis: JoyAxis, value: float, device: int = PAD) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	send(event)

## The left stick: one event per axis, as a pad sends them.
func stick(x: float, y: float) -> void:
	push(JOY_AXIS_LEFT_X, x)
	push(JOY_AXIS_LEFT_Y, y)

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	send(event)

func tapKey(code: Key) -> void:
	key(code, true)
	await settle()
	key(code, false)
	await settle()

func open(scene: String) -> void:
	get_tree().change_scene_to_file(scene)
	check(await arrived(scene), "%s opens" % scene)

## Waits for `scene` to be the one on screen, with no black over it.
func arrived(scene: String) -> bool:
	var there := await wait_until(func() -> bool:
		var current := get_tree().current_scene
		return current != null && current.scene_file_path == scene && !Loading.isCovering, 5.0)
	await settle()
	return there

func focusedText() -> String:
	var focused := get_viewport().gui_get_focus_owner() as Button
	return focused.text if focused != null else ""
