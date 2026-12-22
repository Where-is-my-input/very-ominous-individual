extends Range
## The health: a heart and a bar of chalk strokes. What was just lost stays grey for a
## moment, and when little is left the heart is broken and beats, and the bar shakes.

const PICTURE := preload("res://Art/ui/gauge.png")
const InkSymbol := preload("res://Scenes/ink_symbol.gd")

const LOW := 0.35 # of the whole
const DRAINS := 0.7 # of the whole, a second
const LOST := Color(0.4, 0.4, 0.4)
const BEATS := 2.2 # a second
const SHAKE := 1.6 # px
const REDRAWN := 0.07 # seconds between two places while it shakes
# In the picture: where the bar is empty, and where it is full.
const FROM := 12.0
const TO := 502.0

var lost := 1.0
var clock := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	value_changed.connect(queue_redraw.unbind(1))

func isLow() -> bool:
	return ratio < LOW

func _process(delta: float) -> void:
	clock += delta
	if lost != ratio || isLow():
		lost = maxf(lost - DRAINS * delta, ratio)
		queue_redraw()

func _draw() -> void:
	var beat := absf(sin(clock * PI * BEATS)) if isLow() else 0.0
	var heart := Rect2(Vector2.ZERO, Vector2.ONE * size.y).grow(beat * 3.0)
	InkSymbol.put(self, InkSymbol.Symbol.HEALTH_LOW if isLow() else InkSymbol.Symbol.HEALTH, heart, 1.0, Color.WHITE, Color.WHITE)
	var rows := PICTURE.get_size() / Vector2(1, 3)
	var tall := (size.x - size.y - 4.0) * rows.y / rows.x
	var place := Vector2(size.y + 4.0, (size.y - tall) / 2.0)
	if isLow():
		var turn := hash(int(clock / REDRAWN)) % 360
		place += Vector2.from_angle(deg_to_rad(turn)) * SHAKE * (1.0 - ratio / LOW)
	var scale_ := tall / rows.y
	draw_texture_rect_region(PICTURE, Rect2(place, rows * scale_), Rect2(Vector2.ZERO, rows))
	for part: Array in [[lost, LOST], [ratio, Color.WHITE]]:
		var share: float = part[0]
		if share > 0.0:
			var to := lerpf(FROM, TO, share)
			draw_texture_rect_region(PICTURE, Rect2(place, Vector2(to, rows.y) * scale_), Rect2(0.0, rows.y, to, rows.y), part[1] as Color)
	draw_texture_rect_region(PICTURE, Rect2(place, rows * scale_), Rect2(0.0, rows.y * 2.0, rows.x, rows.y))
