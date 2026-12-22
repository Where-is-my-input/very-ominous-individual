extends Sprite2D
## A spider struck dead: it is thrown on its back, draws its legs in, and fades. In the
## way of nothing.

const DRAWINGS := 8
const EACH := 5 # ticks
const LIES := 45
const FADES := 30

var from := 0
var since := 0

func _ready() -> void:
	frame = from

func _physics_process(_delta: float) -> void:
	since += 1
	frame = from + mini(since / EACH, DRAWINGS - 1)
	modulate.a = 1.0 - clampf(float(since - DRAWINGS * EACH - LIES) / FADES, 0.0, 1.0)
	if modulate.a <= 0.0:
		queue_free()
