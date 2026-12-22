extends Node2D
## Which lamps and platforms a floor button has just switched: a pen thread runs to each
## of them and is gone in half a second. A lamp put out draws its strokes in; a lamp lit
## throws them out. It delays nothing, and costs nothing until the next time.

const RUNS := 6 # ticks until it is there
const STAYS := 8
const GONE := 30
const STROKES := 9
const FROM := Vector2(0, -8)
const CHALK := 0.62
const POINTS := 24

var since := GONE
var targets: Array[Node2D] = []
var isOn: Array[bool] = []

func _ready() -> void:
	set_physics_process(false)

func show_(lamps: Array[Node], platforms: Array[Node]) -> void:
	targets.clear()
	isOn.clear()
	for lamp: Node in lamps:
		targets.append(lamp as Node2D)
		isOn.append((lamp.get_node("LightBulb/Light") as Light2D).enabled)
	for platform: Node in platforms:
		targets.append(platform.get_node("Path2D/AnimatableBody2D") as Node2D)
		isOn.append(platform.get("state"))
	since = 0
	set_physics_process(true)
	queue_redraw()

func _physics_process(_delta: float) -> void:
	since += 1
	set_physics_process(since < GONE)
	queue_redraw()

func _draw() -> void:
	if since >= GONE:
		return
	var there := minf(float(since) / RUNS, 1.0)
	var left := 1.0 - clampf(float(since - STAYS) / (GONE - STAYS), 0.0, 1.0)
	for i in targets.size():
		var to := to_local(targets[i].global_position)
		line(thread(to, i, there), 1.3, left * 0.8)
		if there >= 1.0:
			strokes(to, isOn[i], float(since - RUNS) / (GONE - RUNS), i)

## Slack, and never quite straight.
func thread(to: Vector2, pick: int, there: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var across := (to - FROM).normalized().orthogonal()
	var bend := 26.0 * (1.0 if pick % 2 == 0 else -1.0)
	for j in POINTS + 1:
		var t := there * j / POINTS
		var off := bend * sin(t * PI) + 5.0 * sin(t * 13.0 + pick * 2.0) * sin(t * PI)
		points.append(FROM.lerp(to, t) + across * off)
	return points

func strokes(at: Vector2, out: bool, gone: float, pick: int) -> void:
	for j in STROKES:
		var way := Vector2.from_angle((j + 0.3 * sin(j * 5.0 + pick)) * TAU / STROKES)
		var far := lerpf(16.0, 40.0, sqrt(gone) if out else 1.0 - gone)
		line([at + way * far, at + way * (far + 11.0 * (1.0 - gone))], 2.0, 1.0 - gone)

func line(points: PackedVector2Array, width: float, alpha: float) -> void:
	draw_polyline(points, Color(0, 0, 0, alpha), width + 2.4, true)
	draw_polyline(points, Color(CHALK, CHALK, CHALK, alpha), width, true)
