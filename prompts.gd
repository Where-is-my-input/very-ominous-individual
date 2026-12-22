extends Node
## Autoload "Prompts": the device the player used last (keyboard or pad) and
## what its buttons are called. A screen that names a button asks here, and
## asks again on `changed`. The names come from the Input Map, so a prompt
## can't disagree with the bindings.

## The prompts on screen are out of date: another device is in use.
signal changed
## The pad in use was unplugged or ran out of battery.
signal padLost

## What the engine calls some of the keys, and wimi_input some of a pad's buttons: the
## names a language may have its own for.
const NAMED: Array[String] = ["Space", "Enter", "Escape", "Shift", "Ctrl", "Cross", "Circle", "Square"] # l10n
const MOVES: Array[StringName] = [&"up", &"left", &"down", &"right"]

var device := WimiInputDevice.new()
## The pad used last, or -1.
var padId := -1
## What this keyboard has where an English one has a letter.
var layout: Callable = onThisKeyboard

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		leaveOutCtrl()
	Input.joy_connection_changed.connect(_onJoyConnectionChanged)

## A browser closes the page on Ctrl and W: grabbing with one and looking up with the other
## would lose the run. Nothing can keep it from that, so there Ctrl is no key of the game.
static func leaveOutCtrl() -> void:
	for action in InputMap.get_actions():
		for event in InputMap.action_get_events(action):
			if event is InputEventKey && event.physical_keycode == KEY_CTRL:
				InputMap.action_erase_event(action, event)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		changed.emit()

func _input(event: InputEvent) -> void:
	var switched := device.note(event)
	if device.pad && event.device != padId && device.kind_of(event) == WimiInputDevice.Kind.PAD && device.window_focused():
		padId = event.device
		switched = true
	if switched:
		changed.emit()

## Whether prompts name the pad's buttons.
func onPad() -> bool:
	return device.pad

## The names of the buttons of `action` on the device in use: X, RB.
func list(action: StringName) -> PackedStringArray:
	var style := WimiInputEvents.pad_style(padId)
	# "A / Cross" for an unknown pad would read as two buttons in a list.
	if style == WimiInputEvents.PadStyle.BOTH:
		style = WimiInputEvents.PadStyle.XBOX
	return names(action, onPad(), style)

## What moves the player, as one name instead of four actions' worth.
func movement() -> PackedStringArray:
	return [tr("Left stick"), tr("D-pad")] if onPad() else [letters(), tr("Arrow Keys")]

## The four letters that move: ZQSD on a French keyboard. One that hasn't four letters there
## gets the English ones.
func letters() -> String:
	var here := ""
	var english := ""
	for action in MOVES:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey && isLetter(event.physical_keycode):
				english += OS.get_keycode_string(event.physical_keycode)
				here += letter(event)
	return here if here.length() == english.length() else english

## The letter `event` is on this keyboard, or "".
func letter(event: InputEvent) -> String:
	if !(event is InputEventKey) || !isLetter(event.physical_keycode):
		return ""
	var here: Key = layout.call(event.physical_keycode)
	return OS.get_keycode_string(here) if isLetter(here) else ""

static func isLetter(code: Key) -> bool:
	return code >= KEY_A && code <= KEY_Z

## Not what is printed there, which on a Russian or a Greek keyboard is in its own
## letters: there the English ones are on the keys too.
static func onThisKeyboard(code: Key) -> Key:
	if DisplayServer.get_name() == "headless" || OS.has_feature("web"):
		return code # there is none to ask
	return DisplayServer.keyboard_get_keycode_from_physical(code)

## The names of `action`'s buttons: a pad's in `style`, or the keyboard's.
func names(action: StringName, pad: bool, style: WimiInputEvents.PadStyle) -> PackedStringArray:
	var slot := WimiInputEvents.Slot.PAD if pad else WimiInputEvents.Slot.KEYBOARD
	var found := PackedStringArray()
	for event in InputMap.action_get_events(action):
		if WimiInputEvents.slot_of(event) != slot:
			continue
		var buttonName := WimiInputEvents.label(event, style)
		if letter(event) != "":
			buttonName = letter(event)
		elif buttonName.begins_with("Kp "):
			buttonName = tr("KeyPad %s") % buttonName.trim_prefix("Kp ")
		elif event is InputEventKey:
			buttonName = tr(buttonName)
		found.append(buttonName)
	return found

func _onJoyConnectionChanged(id: int, connected: bool) -> void:
	if id != padId:
		return
	var lost := !connected && onPad()
	if !connected:
		padId = -1
		device.use_pad(false)
	changed.emit()
	if lost:
		padLost.emit()
