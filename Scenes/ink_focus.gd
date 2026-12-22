extends Control
## The broad stroke of chalk under the row in use, on which its name is written in
## black. Put it first in a menu, behind the rows: it follows the focus among all
## that is in the same parent, and a moving mouse takes the focus along, so there is
## only ever one row that stands out.

const SWASH := preload("res://Art/ui/swash.png")
const DRAWINGS := 3
const REDRAWN := 0.17 # seconds each one shows
const DENSITY := 2.0 # px of the picture to one on screen
const END := 120.0 # px of the picture at each end that are never stretched
const PAST := Vector2(16, 5) # px the stroke goes past the row

var row: Control
var shown := Rect2()
var drawing := 0
var clock := 0.0

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	var now := inUse()
	# A row may be gone: the answers of a question.
	if !is_instance_valid(row):
		row = null
	if now != row:
		light(row, false)
		row = now
		light(row, true)
	clock += delta
	var place := Rect2()
	if row != null:
		place = Rect2(row.global_position - global_position, row.size).grow_individual(PAST.x, PAST.y, PAST.x, PAST.y)
	var next := int(clock / REDRAWN) % DRAWINGS
	if place != shown || next != drawing:
		shown = place
		drawing = next
		queue_redraw()

## The row that has the focus here, or null.
func inUse() -> Control:
	var focused := get_viewport().gui_get_focus_owner()
	return focused if focused != null && focused.is_visible_in_tree() && get_parent().is_ancestor_of(focused) else null

## Black on the chalk; as the theme has it elsewhere.
func light(which: Control, on: bool) -> void:
	if which == null:
		return
	if which is Button:
		which.theme_type_variation = &"" if !on else &"LitCheckButton" if which is CheckButton else &"LitButton"
	which.queue_redraw()

func _input(event: InputEvent) -> void:
	# Not while it drags a slider, nor for a menu that opens under a mouse at rest.
	if event is InputEventMouseMotion && event.relative != Vector2.ZERO && event.button_mask == 0 && is_visible_in_tree():
		followMouse.call_deferred()

func followMouse() -> void:
	if !is_inside_tree():
		return
	var over := get_viewport().gui_get_hovered_control()
	if over != null && over.focus_mode == FOCUS_ALL && !over.has_focus() && get_parent().is_ancestor_of(over):
		over.grab_focus()

func _draw() -> void:
	if !shown.has_area():
		return
	var size_ := SWASH.get_size() / Vector2(1, DRAWINGS)
	var end := minf(END / DENSITY, shown.size.x / 2.0)
	var from: Array[float] = [0.0, END, size_.x - END, size_.x]
	var to: Array[float] = [shown.position.x, shown.position.x + end, shown.end.x - end, shown.end.x]
	for i in 3:
		draw_texture_rect_region(SWASH, Rect2(to[i], shown.position.y, to[i + 1] - to[i], shown.size.y),
				Rect2(from[i], drawing * size_.y, from[i + 1] - from[i], size_.y))
