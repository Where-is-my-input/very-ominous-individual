extends Range
## A drawn symbol that fills up from below with its value, and flares as it is full:
## a jump or a dash that is ready again. Beside it a dot for each one that can be made
## before landing, if there is more than one. With nothing to count it is a picture.

const SHEET := preload("res://Art/ui/symbols.png")
## As they are drawn in tools/ui_art.gd.
enum Symbol { HEALTH, HEALTH_LOW, JUMP, DASH, MOVE, GRAB, PAUSE, DOT }

@export var symbol := Symbol.JUMP

const HOLLOW := Color(0.5, 0.5, 0.5) # its outline while it is not ready
const FILLING := Color(0.72, 0.72, 0.72)
const SPENT := Color(0.3, 0.3, 0.3) # none left before landing
const FLARE := 0.28 # seconds
const FLARE_SIZE := 1.35
const DOT := 13.0 # px
const MOST_DOTS := 6

## How many are left, of how many.
var left := 1
var most := 1
var flare := 0.0
var wasReady := true

func _ready() -> void:
	# A Range takes the mouse by itself.
	mouse_filter = MOUSE_FILTER_IGNORE
	value_changed.connect(_onValueChanged)

func _onValueChanged(now: float) -> void:
	if now >= max_value && !wasReady:
		flare = 1.0
	wasReady = now >= max_value
	queue_redraw()

func count(leftNow: int, mostNow: int) -> void:
	if leftNow != left || mostNow != most:
		left = leftNow
		most = mostNow
		queue_redraw()

func isReady() -> bool:
	return value >= max_value && left > 0

func _process(delta: float) -> void:
	if flare > 0.0:
		flare = maxf(flare - delta / FLARE, 0.0)
		queue_redraw()

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, Vector2.ONE * size.y)
	if flare > 0.0 && left > 0:
		var grown := box.size * (lerpf(FLARE_SIZE, 1.0, flare) - 1.0) / 2.0
		put(self, symbol, box.grow_individual(grown.x, grown.y, grown.x, grown.y), 1.0, Color(1, 1, 1, flare * 0.6), Color.TRANSPARENT)
	put(self, symbol, box, ratio, Color.WHITE if isReady() else FILLING if left > 0 else SPENT, Color.WHITE if isReady() else HOLLOW)
	if most < 2:
		return
	for i in mini(most, MOST_DOTS):
		var dot := Rect2(size.y + 4.0 + (i % 3) * DOT, (size.y - DOT * ceili(minf(most, MOST_DOTS) / 3.0)) / 2.0 + (i / 3) * DOT, DOT, DOT)
		put(self, Symbol.DOT, dot, 1.0 if i < left else 0.0, Color.WHITE, Color.WHITE if i < left else HOLLOW)

## Draws one, `full` of the way up from below in `tone`, its outline in `outline`.
static func put(item: CanvasItem, which: Symbol, box: Rect2, full: float, tone: Color, outline: Color) -> void:
	var cell := SHEET.get_height() / 2.0
	if outline.a > 0.0:
		item.draw_texture_rect_region(SHEET, box, Rect2(which * cell, 0.0, cell, cell), outline)
	# The drawings keep clear of the cell's edge.
	var top := lerpf(0.88, 0.1, clampf(full, 0.0, 1.0)) if full < 1.0 else 0.0
	if full > 0.0:
		item.draw_texture_rect_region(SHEET, Rect2(box.position.x, box.position.y + box.size.y * top, box.size.x, box.size.y * (1.0 - top)),
				Rect2(which * cell, cell * (1.0 + top), cell, cell * (1.0 - top)), tone)
