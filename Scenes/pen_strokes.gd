extends RefCounted
## Pen strokes and painted shapes gathered into one list of triangles, drawn all at once:
## a drawing of a hundred strokes costs one draw call. Lines are smooth at the edges.
##
## A shape that never changes is a Piece, made once and put down wherever it goes; a
## ribbon is worked out anew each time. What is put down in the same order as before
## (begin()) keeps its triangles and colours, and only its points are told again.

## Added to an ink: none of it, where a line fades out into what is behind it.
const NONE := 32

class Piece:
	var points := PackedVector2Array()
	var inks := PackedByteArray() # which ink each point has
	var triangles := PackedInt32Array()

	func add(more: PackedVector2Array, ofInk: PackedByteArray, joined: PackedInt32Array) -> void:
		var first := points.size()
		points.append_array(more)
		inks.append_array(ofInk)
		for i in joined:
			triangles.append(first + i)

	func area(edge: PackedVector2Array, joined: PackedInt32Array, ink: int) -> void:
		var all := PackedByteArray()
		all.resize(edge.size())
		all.fill(ink)
		add(edge, all, joined)

	func line(along: PackedVector2Array, width: float, soft: float, ink: int, isClosed := false) -> void:
		var last := along.size() - 1
		var across := PackedVector2Array()
		for i in last + 1:
			var from := along[last if isClosed && i == 0 else maxi(i - 1, 0)]
			var to := along[0 if isClosed && i == last else mini(i + 1, last)]
			across.append((to - from).normalized().orthogonal())
		var more := PackedVector2Array()
		for i in last + (2 if isClosed else 1):
			var spot := along[i % (last + 1)]
			var way := across[i % (last + 1)]
			for off: float in [width / 2.0 + soft, maxf(width / 2.0 - soft, 0.0), -maxf(width / 2.0 - soft, 0.0), -width / 2.0 - soft]:
				more.append(spot + way * off)
		var rungs := more.size() / 4
		add(more, rungInks([ink + NONE, ink, ink, ink + NONE], rungs), ladder(4, rungs))

	static func rungInks(across: Array[int], rungs: int) -> PackedByteArray:
		var inks := PackedByteArray()
		for i in rungs:
			inks.append_array(PackedByteArray(across))
		return inks

	## Between every two rungs of `wide` points.
	static func ladder(wide: int, rungs: int) -> PackedInt32Array:
		var triangles := PackedInt32Array()
		for i in rungs - 1:
			for j in wide - 1:
				var at := i * wide + j
				triangles.append_array([at, at + 1, at + wide, at + 1, at + wide + 1, at + wide])
		return triangles

## What a drawing is made of but for its points.
class Plan:
	var inks := PackedByteArray()
	var triangles := PackedInt32Array()
	var colors := PackedColorArray()
	var palette := PackedColorArray()

var points := PackedVector2Array()
var plans: Dictionary[int, Plan] = {}
var plan: Plan
var isNew := false

## Through the same points, rounded.
static func smooth(along: PackedVector2Array, parts: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	var last := along.size() - 1
	for i in last:
		var a := along[maxi(i - 1, 0)]
		var b := along[mini(i + 2, last)]
		for j in parts:
			line.append(along[i].cubic_interpolate(along[i + 1], a, b, float(j) / parts))
	line.append(along[last])
	return line

## A new drawing. `order`: a number for the pieces that follow and their order.
func begin(order: int) -> void:
	points.clear()
	isNew = !plans.has(order)
	if isNew:
		plans[order] = Plan.new()
	plan = plans[order]

func put(piece: Piece, at: Transform2D) -> void:
	if isNew:
		join(piece.inks, piece.triangles)
	points.append_array(at * piece.points)

func join(inks: PackedByteArray, triangles: PackedInt32Array) -> void:
	var first := points.size()
	plan.inks.append_array(inks)
	for i in triangles:
		plan.triangles.append(first + i)

## Which way is across `along`, at each of its points.
static func across(along: PackedVector2Array) -> PackedVector2Array:
	var last := along.size() - 1
	var ways := PackedVector2Array()
	for i in last + 1:
		ways.append((along[mini(i + 1, last)] - along[maxi(i - 1, 0)]).normalized().orthogonal())
	return ways

## A strip along `along`, `halves` to each side of it (`ways`: across() of it), painted
## with `ink` and outlined in `edge` by a pen `width` wide. Never thinner than `least`,
## but for its tip.
func ribbon(along: PackedVector2Array, ways: PackedVector2Array, halves: PackedFloat32Array, ink: int, edge: int, width: float, soft: float, least := 0.0) -> void:
	var last := along.size() - 1
	if isNew:
		join(Piece.rungInks([edge + NONE, edge, edge, ink, ink, edge, edge, edge + NONE], last + 1), Piece.ladder(8, last + 1))
	var outer := width / 2.0 + soft
	var inner := width / 2.0 - soft
	for i in last + 1:
		var way := ways[i]
		var spot := along[i]
		var half := halves[i]
		if i < last:
			half = maxf(half, least + width / 2.0)
		var a := way * (half + outer)
		var b := way * (half + inner)
		var c := way * maxf(half - inner, 0.0)
		var d := way * maxf(half - outer, 0.0)
		points.append(spot + a)
		points.append(spot + b)
		points.append(spot + c)
		points.append(spot + d)
		points.append(spot - d)
		points.append(spot - c)
		points.append(spot - b)
		points.append(spot - a)

## The same strip in one ink, `more` wider on each side, and past its end.
func shadow(along: PackedVector2Array, ways: PackedVector2Array, halves: PackedFloat32Array, ink: int, more: float, soft: float) -> void:
	var last := along.size() - 1
	if isNew:
		join(Piece.rungInks([ink + NONE, ink, ink, ink + NONE], last + 1), Piece.ladder(4, last + 1))
	for i in last + 1:
		var spot := along[i]
		var wide := halves[i] + more
		if i == last:
			spot -= ways[i].orthogonal() * more
			wide = more / 2.0
		var out := ways[i] * (wide + soft)
		var full := ways[i] * (wide - soft)
		points.append(spot + out)
		points.append(spot + full)
		points.append(spot - full)
		points.append(spot - out)

## All of it on `item`. `palette`: the colour of each ink.
func drawOn(item: CanvasItem, palette: PackedColorArray, at := Transform2D.IDENTITY) -> void:
	if plan.palette != palette:
		plan.palette = palette
		var both := palette.duplicate()
		both.resize(2 * NONE)
		for i in palette.size():
			both[i + NONE] = Color(palette[i], 0.0)
		plan.colors.resize(plan.inks.size())
		for i in plan.inks.size():
			plan.colors[i] = both[plan.inks[i]]
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), plan.triangles, at * points, plan.colors)
