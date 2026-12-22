extends Control
## Buttons that drive a WimiFader: fade out/in and flashes.

var _fader: WimiFader


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.16, 0.22, 0.3)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var box := VBoxContainer.new()
	box.position = Vector2(80, 120)
	add_child(box)
	_fader = WimiFader.new()
	add_child(_fader)
	_button(box, "Fade out and back in", func() -> void:
		await _fader.fade_out(0.4)
		await get_tree().create_timer(0.3).timeout
		_fader.fade_in(0.4))
	_button(box, "Red damage flash", func() -> void: _fader.flash(Color.RED, 0.6, 0.25))
	_button(box, "White flash", func() -> void: _fader.flash(Color.WHITE, 0.9, 0.4))


func _button(parent: Node, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	if parent.get_child_count() == 1:
		button.grab_focus.call_deferred()
