extends Node2D
## The walls of the whole world in pen strokes, drawn once, over tiles that are
## invisible. They stay when an area is freed, so none ever appears or goes.

const Land := preload("res://Scenes/land.gd")

## How bright the pen lines are, and the scribbles inside the walls.
@export var chalk := 0.85
@export var scribbles := 0.28
@export_group("Pictures")
@export var edges: Texture2D
@export var hatch: Texture2D
@export var unlit: Material # no lamp shines inside a wall

const TILE := Land.TILE
const SLAB_HEIGHT := 39.5
const BLOCK := Vector2i(6, 9) # cells drawn together
const AT_ONCE := 1500.0 # px from the player
const AMBIENT := 0.25 # as in light_meter.gd: what the dark leaves of a tone
# In Art/ink/edges.png.
const STRIP := Vector2(85, 40)
const STRIPS := Vector2(6, 3)

var land: Land
# How scribbled the walls are at each corner of the grid.
var corners := PackedFloat32Array()
# The blocks still to be drawn, the nearest first.
var undrawn: Array[Rect2i] = []

@onready var fills: Node2D = $Fills
@onready var lines: Node2D = $Lines

## What is near `spot` at once, the rest a block a frame.
func drawAll(world: Land, spot: Vector2) -> void:
	land = world
	corners.resize((land.cells.size.x + 1) * (land.cells.size.y + 1))
	for y in range(land.cells.position.y, land.cells.end.y, BLOCK.y):
		for x in range(land.cells.position.x, land.cells.end.x, BLOCK.x):
			undrawn.append(Rect2i(Vector2i(x, y), BLOCK).intersection(land.cells))
	var away := func(block: Rect2i) -> float:
		return (land.corner + Vector2(block.get_center()) * TILE).distance_to(spot)
	undrawn.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return away.call(a) < away.call(b))
	while !undrawn.is_empty() && away.call(undrawn[0]) < AT_ONCE:
		drawBlock(undrawn.pop_front())

func _process(_delta: float) -> void:
	if !undrawn.is_empty():
		drawBlock(undrawn.pop_front())

## Triangles for one canvas item, all with the same picture.
class Sheet:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	## Corners go round: top left, top right, bottom right, bottom left.
	func quad(around: Array[Vector2], on: Rect2, tones: Array[float]) -> void:
		var first := points.size()
		points.append_array(PackedVector2Array(around))
		uvs.append_array(PackedVector2Array([on.position, Vector2(on.end.x, on.position.y), on.end, Vector2(on.position.x, on.end.y)]))
		for tone in tones:
			colors.append(Color(tone, tone, tone))
		indices.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))

	func drawOn(item: Node2D, picture: Texture2D) -> void:
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), picture.get_rid())

func drawBlock(block: Rect2i) -> void:
	shadeCorners(block)
	var fill := Sheet.new()
	var strokes := Sheet.new()
	for y in range(block.position.y, block.end.y):
		for x in range(block.position.x, block.end.x):
			var what := land.kind(x, y)
			if what == Land.WALL || what == Land.SLAB:
				drawCell(fill, strokes, x, y, what == Land.SLAB)
	putUp(fills, fill, hatch, unlit)
	putUp(lines, strokes, edges, null)

func putUp(on: Node2D, sheet: Sheet, picture: Texture2D, how: Material) -> void:
	if sheet.indices.is_empty():
		return
	var item := Node2D.new()
	item.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	item.material = how
	item.position = land.corner
	# Not the method itself: the sheet would be gone by then.
	item.draw.connect(func() -> void: sheet.drawOn(item, picture))
	on.add_child(item)

func drawCell(fill: Sheet, strokes: Sheet, x: int, y: int, isSlab: bool) -> void:
	var grid := Vector2(x, y) * TILE
	var box := Rect2(grid + land.shift(x, y), Vector2(TILE, SLAB_HEIGHT if isSlab else TILE))
	var ends: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var tones: Array[float] = []
	for i in 4:
		tones.append(scribbles * AMBIENT * (1.0 if isSlab else corners[cornerAt(x + int(i in [1, 2]), y + int(i > 1))]))
	var filled: Array[Vector2] = ends
	var size := box.size
	if !isSlab:
		# The next area is some px off: no gap between the two.
		var gap := Vector2(5.0 if land.isShut(x + 1, y) else 0.0, 5.0 if land.isShut(x, y + 1) else 0.0)
		filled = [ends[0], ends[1] + Vector2(gap.x, 0.0), ends[2] + gap, ends[3] + Vector2(0.0, gap.y)]
		size += gap
	fill.quad(filled, Rect2(grid / hatch.get_size(), size / hatch.get_size()), tones)
	var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in 4:
		var next := Vector2i(x, y) + sides[i]
		if land.isShut(next.x, next.y) || (isSlab && land.kind(next.x, next.y) == Land.SLAB):
			continue
		var middle := (ends[i] + ends[(i + 1) % 4]) / 2.0
		drawEdge(strokes, middle, i, ends[i].distance_to(ends[(i + 1) % 4]) / TILE, hash(Vector3i(x, y, i)))

func cornerAt(x: int, y: int) -> int:
	return (y - land.cells.position.y) * (land.cells.size.x + 1) + x - land.cells.position.x

## Scribbled at the surface, black further in: for each corner of the grid, 1 if
## it touches air, less one tile in, 0 deeper. Of the corners of `block`.
func shadeCorners(block: Rect2i) -> void:
	var near := block.grow(2).intersection(land.cells)
	for y in range(near.position.y, near.end.y):
		for x in range(near.position.x, near.end.x):
			if land.isShut(x, y):
				continue
			for down in range(maxi(y - 1, land.cells.position.y), mini(y + 2, land.cells.end.y) + 1):
				for along in range(maxi(x - 1, land.cells.position.x), mini(x + 2, land.cells.end.x) + 1):
					var at := cornerAt(along, down)
					var touches := (down == y || down == y + 1) && (along == x || along == x + 1)
					corners[at] = maxf(corners[at], 1.0 if touches else 0.3)

## One stroke, `side` quarter turns from the top, the wall under it.
func drawEdge(strokes: Sheet, middle: Vector2, side: int, long: float, pick: int) -> void:
	var half := STRIP / 2.0 * Vector2(long, 1.0)
	var turn := side * PI / 2.0
	var ends: Array[Vector2] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		ends.append(middle + (corner * half).rotated(turn))
	var row := 0 if side == 0 else 2 if side == 2 else 1
	var on := Rect2(Vector2(pick % int(STRIPS.x), row) / STRIPS, Vector2.ONE / STRIPS)
	if (pick >> 8) % 2 == 0: # mirrored
		on = Rect2(Vector2(on.end.x, on.position.y), Vector2(-on.size.x, on.size.y))
	strokes.quad(ends, on, [chalk, chalk, chalk, chalk])
