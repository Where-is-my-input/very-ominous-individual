extends Node
## Autoload "Prompts": the device the player used last (keyboard or pad) and
## what its buttons are called. A screen that names a button asks here, and
## asks again on `changed`. The names come from the Input Map, so a prompt
## can't disagree with the bindings.

## The prompts on screen are out of date: another device is in use.
signal changed
## The pad in use was unplugged or ran out of battery.
signal padLost

var device := WimiInputDevice.new()
## The pad used last, or -1.
var padId := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_onJoyConnectionChanged)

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

## The buttons of `action` on the device in use, for a list: "X / RB".
func label(action: StringName) -> String:
	return " / ".join(_namesInUse(action))

## The same inside a sentence: "X or RB".
func spoken(action: StringName) -> String:
	var text := ""
	for buttonName in _namesInUse(action):
		text = buttonName if text.is_empty() else tr("%s or %s") % [text, buttonName]
	return text

## What moves the player, as one name instead of four actions' worth.
func movement() -> String:
	return tr("Left stick / D-pad") if onPad() else tr("WASD / Arrow Keys")

## The names of `action`'s buttons: a pad's in `style`, or the keyboard's.
func names(action: StringName, pad: bool, style: WimiInputEvents.PadStyle) -> PackedStringArray:
	var slot := WimiInputEvents.Slot.PAD if pad else WimiInputEvents.Slot.KEYBOARD
	var found := PackedStringArray()
	for event in InputMap.action_get_events(action):
		if WimiInputEvents.slot_of(event) != slot:
			continue
		var buttonName := WimiInputEvents.label(event, style)
		if buttonName.begins_with("Kp "):
			buttonName = tr("KeyPad %s") % buttonName.trim_prefix("Kp ")
		found.append(buttonName)
	return found

func _namesInUse(action: StringName) -> PackedStringArray:
	var style := WimiInputEvents.pad_style(padId)
	# "A / Cross" for an unknown pad would read as two buttons in a list.
	if style == WimiInputEvents.PadStyle.BOTH:
		style = WimiInputEvents.PadStyle.XBOX
	return names(action, onPad(), style)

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
