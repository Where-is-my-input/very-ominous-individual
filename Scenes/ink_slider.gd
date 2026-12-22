extends Range
## A row with a value on a line: its name, the line with a handle, and the value.
## Left and right step it, on any device; the mouse sets it on the line.

const LINE := preload("res://Art/ui/line.png")
const InkSymbol := preload("res://Scenes/ink_symbol.gd")

@export var title := ""

const NAME_PART := 0.44 # of the row, for its name
const VALUE_ROOM := 86.0 # "100 %" in French
const HANDLE := 30.0
const SMALLEST := 14

var isDragged := false

func _ready() -> void:
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	# Set from outside too, without a signal.
	value_changed.connect(queue_redraw.unbind(1))

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED || what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()

func margin(side: Side) -> float:
	return get_theme_stylebox(&"normal", &"Button").get_margin(side)

## Where the handle's middle goes, from the least to the most.
func way() -> Rect2:
	var from := size.x * NAME_PART + HANDLE / 2.0
	return Rect2(from, size.y / 2.0, size.x - margin(SIDE_RIGHT) - VALUE_ROOM - HANDLE / 2.0 - from, 0.0)

func _gui_input(event: InputEvent) -> void:
	var direction := WimiFocus.horizontal_step(event)
	if direction != 0:
		value += step * direction
	elif event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT:
		isDragged = event.pressed && event.position.x > way().position.x - HANDLE
		if isDragged:
			setAt(event.position.x)
	elif event is InputEventMouseMotion && isDragged:
		setAt(event.position.x)
	elif !event.is_action(&"ui_left") && !event.is_action(&"ui_right"):
		return
	accept_event()

func setAt(x: float) -> void:
	value = lerpf(min_value, max_value, clampf((x - way().position.x) / way().size.x, 0.0, 1.0))

func _draw() -> void:
	var font := get_theme_font(&"font", &"Button")
	var biggest := get_theme_font_size(&"font_size", &"Button")
	var tone := get_theme_color(&"font_color", &"LitButton" if has_focus() else &"Button")
	var room := size.x * NAME_PART - margin(SIDE_LEFT)
	var fits := WimiFontFit.largest_size(font, tr(title), room, biggest, SMALLEST)
	draw_string(font, Vector2(margin(SIDE_LEFT), baseline(font, fits)), tr(title), HORIZONTAL_ALIGNMENT_LEFT, room, fits, tone)
	var line := way()
	var middle := line.position.x + line.size.x * ratio
	draw_texture_rect(LINE, Rect2(line.position.x, line.position.y - 5.0, line.size.x, 10.0), false, Color(tone, 0.55))
	# Gone over up to the handle, so how full it is shows from afar.
	if ratio > 0.0:
		draw_texture_rect(LINE, Rect2(line.position.x, line.position.y - 13.0, middle - line.position.x, 26.0), false, tone)
	InkSymbol.put(self, InkSymbol.Symbol.DOT, Rect2(middle - HANDLE / 2.0, line.position.y - HANDLE / 2.0, HANDLE, HANDLE), 1.0, tone, Color.TRANSPARENT)
	draw_string(font, Vector2(size.x - margin(SIDE_RIGHT) - VALUE_ROOM, baseline(font, biggest)), tr("%s%%") % int(value), HORIZONTAL_ALIGNMENT_RIGHT, VALUE_ROOM, biggest, tone)

func baseline(font: Font, fontSize: int) -> float:
	return (size.y + font.get_ascent(fontSize) - font.get_descent(fontSize)) / 2.0
