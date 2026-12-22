extends Node2D
## Which lamps and platforms a floor button has just switched: a pen thread runs to each
## of them and is gone in half a second. A lamp put out draws its strokes in; a lamp lit
## throws them out. It delays nothing, and costs nothing until the next time.
## All the threads are one drawing, and all the strokes another (pen_strokes.gd): line by
## line they held up a browser for 60 ms each time a spider crossed its button (N28).

const Pen := preload("res://Scenes/pen_strokes.gd")

const RUNS := 6 # ticks until it is there
const STAYS := 8
const GONE := 30
const STROKES := 9
const FROM := Vector2(0, -8)
const CHALK := 0.62
const POINTS := 24
const SOFT := 0.625 # px each way of a line's edge, as Godot's own smooth lines
# How wide each line is, px, and how much wider the black under it.
const THREAD := 1.3
const STROKE := 2.0
const EDGE := 2.4
enum { BLACK, WHITE } # inks

var since := GONE
var targets: Array[Node2D] = []
var isOn: Array[bool] = []
# Where the threads went when they were last drawn, whole.
var drawnTo := PackedVector2Array()
var pen := Pen.new()

@onready var strokes: Node2D = $Strokes

func _ready() -> void:
	set_physics_process(false)
	strokes.draw.connect(drawStrokes)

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
	drawnTo.clear()
	set_physics_process(true)
	look()

func _physics_process(_delta: float) -> void:
	since += 1
	set_physics_process(since < GONE)
	look()

## They fade without being drawn again; only what moves is.
func look() -> void:
	self_modulate.a = 0.8 * (1.0 - clampf(float(since - STAYS) / (GONE - STAYS), 0.0, 1.0))
	strokes.self_modulate.a = 1.0 - gone()
	if since >= GONE || drawnTo.is_empty() || ends() != drawnTo:
		queue_redraw()
	strokes.queue_redraw()

## How much of the strokes' time is over.
func gone() -> float:
	return float(since - RUNS) / (GONE - RUNS)

func ends() -> PackedVector2Array:
	var all := PackedVector2Array()
	for target in targets:
		all.append(to_local(target.global_position))
	return all

func _draw() -> void:
	if since >= GONE || targets.is_empty():
		return
	var there := minf(float(since) / RUNS, 1.0)
	var to := ends()
	pen.begin(targets.size())
	for i in to.size():
		line(thread(to[i], i, there))
	put(self)
	if there >= 1.0:
		drawnTo = to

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

func line(along: PackedVector2Array) -> void:
	if pen.isNew:
		rungs(along.size())
	var ways := Pen.across(along)
	var offs := across(THREAD)
	for i in along.size():
		for off in offs:
			pen.points.append(along[i] + ways[i] * off)

func drawStrokes() -> void:
	if since < RUNS || since >= GONE || targets.is_empty():
		return
	var past := gone()
	var offs := across(STROKE)
	# One of them, 1 px long, along x.
	var one := PackedVector2Array()
	for end: float in [0.0, 1.0]:
		for off in offs:
			one.append(Vector2(end, off))
	var to := ends()
	pen.begin(-targets.size())
	for i in to.size():
		var far := lerpf(16.0, 40.0, sqrt(past) if isOn[i] else 1.0 - past)
		for j in STROKES:
			var way := Vector2.from_angle((j + 0.3 * sin(j * 5.0 + i)) * TAU / STROKES)
			if pen.isNew:
				rungs(2)
			pen.points.append_array(Transform2D(way * 11.0 * (1.0 - past), way.orthogonal(), to[i] + way * far) * one)
	put(strokes)

## The chalk over the black.
func rungs(many: int) -> void:
	pen.join(Pen.Piece.rungInks([BLACK + Pen.NONE, BLACK, BLACK, BLACK + Pen.NONE, WHITE + Pen.NONE, WHITE, WHITE, WHITE + Pen.NONE], many), pairs(many))

static func pairs(many: int) -> PackedInt32Array:
	var triangles := PackedInt32Array()
	for first: int in [0, 4]:
		for i in many - 1:
			for j in 3:
				var at := i * 8 + first + j
				triangles.append_array([at, at + 1, at + 8, at + 1, at + 9, at + 8])
	return triangles

## How far off its middle each point across a line is.
static func across(width: float) -> PackedFloat32Array:
	var chalk := width / 2.0
	var black := (width + EDGE) / 2.0
	return [black + SOFT, black - SOFT, SOFT - black, -black - SOFT, chalk + SOFT, chalk - SOFT, SOFT - chalk, -chalk - SOFT]

func put(on: Node2D) -> void:
	pen.drawOn(on, [Color.BLACK, Color(CHALK, CHALK, CHALK)])
