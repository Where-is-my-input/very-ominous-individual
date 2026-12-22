extends SceneTree
## Draws the objects of the levels (N18) into Art/objects/, in the pen strokes of the
## rest: what can be used is white paper with a black outline, so it stands out from
## the walls, which are black with white lines. Run it after a change; it gives the
## same pictures every time:
##   godot --headless --path . --log-file build/objects.log --script res://tools/objects_art.gd
## Then `--import`. `-- --only=spider` draws one. Scenes/drawn.gd shows them: a row is
## something the object does, a column one drawing of it. Scenes/drawn.gdshader says how
## bright they are in the dark and in the light.

const OUT := "res://Art/objects/"
const SEED := 69
const PX := 3.0 # px of a picture to a px of the game

const PEN := 1.25 # px of the game
const FINE := 0.8
const EDGE := 1.6 # the black all around, which cuts it out of the fog and the light
const WAVER := 0.28
const REDRAWINGS := 3

# Tones. From SHINES on, a tone is bright in the dark too (drawn.gdshader): eyes.
const INK := 0.0
const PAPER := 0.9
const SHADE := 0.62
const EYE := 1.0

var random := RandomNumberGenerator.new()
var page: Page

## A page to paint on, one coat over the other. Its middle is the object's origin.
class Page:
	var width: int
	var height: int
	var origin: Vector2
	var painted := PackedFloat32Array() # tone times cover
	var cover := PackedFloat32Array()
	var under := PackedFloat32Array() # the black behind it all
	var wet := PackedFloat32Array() # the coat being laid
	var mask := PackedFloat32Array() # empty, or where paint takes
	var at := Transform2D.IDENTITY

	func _init(cell: Rect2) -> void:
		width = int(cell.size.x * PX)
		height = int(cell.size.y * PX)
		origin = -cell.position * PX
		for each: PackedFloat32Array in [painted, cover, under, wet]:
			each.resize(width * height)

	func placed(points: PackedVector2Array) -> PackedVector2Array:
		var there := PackedVector2Array()
		for point in points:
			there.append((at * point) * PX + origin)
		return there

	## A line, `from` px thick at its start and `to` at its end, thickest in between by `swell`.
	func line(points: PackedVector2Array, from: float, to: float, tone: float, swell := 1.0) -> void:
		dry(lay(placed(points), from, to, swell), tone)

	## The black round a line or an edge.
	func edge(points: PackedVector2Array, from: float, to: float, swell := 1.0) -> void:
		var box := lay(placed(points), from + 2.0 * EDGE, to + 2.0 * EDGE, swell)
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var spot := y * width + x
				under[spot] = maxf(under[spot], wet[spot])
				wet[spot] = 0.0

	func lay(points: PackedVector2Array, from: float, to: float, swell: float) -> Rect2i:
		var box := Rect2(points[0], Vector2.ZERO)
		var last := points.size() - 1
		for i in maxi(last, 1):
			var t := (i + 0.5) / maxi(last, 1)
			var radius := lerpf(from, to, t) * lerpf(1.0, swell, sin(t * PI)) * PX / 2.0
			var a := points[i]
			var b := points[mini(i + 1, last)]
			box = box.merge(Rect2(a, Vector2.ZERO).expand(b).grow(radius + 2.0))
			var way := b - a
			var length := maxf(way.length_squared(), 0.0001)
			for y in range(maxi(floori(minf(a.y, b.y) - radius - 1.0), 0), mini(ceili(maxf(a.y, b.y) + radius + 2.0), height)):
				for x in range(maxi(floori(minf(a.x, b.x) - radius - 1.0), 0), mini(ceili(maxf(a.x, b.x) + radius + 2.0), width)):
					var spot := Vector2(x, y)
					var along := clampf((spot - a).dot(way) / length, 0.0, 1.0)
					var covers := clampf(radius + 0.5 - spot.distance_to(a + way * along), 0.0, 1.0)
					if covers > wet[y * width + x]:
						wet[y * width + x] = covers
		return Rect2i(box.abs()).grow(1).intersection(Rect2i(0, 0, width, height))

	func fill(shape: PackedVector2Array, tone: float) -> void:
		dry(flood(placed(shape)), tone)

	## Paint takes only inside `shape` from now on; nowhere else until an empty one.
	func keepTo(shape: PackedVector2Array) -> void:
		mask.clear()
		if shape.is_empty():
			return
		flood(placed(shape))
		mask = wet.duplicate()
		wet.fill(0.0)

	const PARTS := 4 # of a row
	func flood(shape: PackedVector2Array) -> Rect2i:
		var box := Rect2(shape[0], Vector2.ZERO)
		for point in shape:
			box = box.expand(point)
		var inside := Rect2i(box).grow(2).intersection(Rect2i(0, 0, width, height))
		for y in range(inside.position.y, inside.end.y):
			for part in PARTS:
				var level := y - 0.5 + (part + 0.5) / PARTS
				var cuts := PackedFloat32Array()
				for i in shape.size():
					var a := shape[i - 1]
					var b := shape[i]
					if (a.y <= level) != (b.y <= level):
						cuts.append(a.x + (level - a.y) / (b.y - a.y) * (b.x - a.x))
				cuts.sort()
				for i in range(0, cuts.size() - 1, 2):
					for x in range(maxi(floori(cuts[i]), 0), mini(ceili(cuts[i + 1]) + 1, width)):
						var covers := minf(x + 0.5, cuts[i + 1]) - maxf(x - 0.5, cuts[i])
						wet[y * width + x] += clampf(covers, 0.0, 1.0) / PARTS
		return inside

	func dry(box: Rect2i, tone: float) -> void:
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var spot := y * width + x
				var covers := minf(wet[spot], 1.0)
				if covers <= 0.0:
					continue
				wet[spot] = 0.0
				if !mask.is_empty():
					covers *= mask[spot]
				painted[spot] = tone * covers + painted[spot] * (1.0 - covers)
				cover[spot] = covers + cover[spot] * (1.0 - covers)

	func onto(sheet: Image, corner: Vector2i) -> void:
		for y in height:
			for x in width:
				var spot := y * width + x
				var all := cover[spot] + under[spot] * (1.0 - cover[spot])
				if all > 0.0:
					var tone := painted[spot] / all
					sheet.set_pixel(corner.x + x, corner.y + y, Color(tone, tone, tone, all))

# --- The pen -----------------------------------------------------------------

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	var all: Dictionary[String, Callable] = {
		"box": box, "button": button, "lever": lever, "platform": platform.bind("platform", 160.0),
		"platform_short": platform.bind("platform_short", 70.0), "jump": jump, "dash": dash, "spider": spider,
		"void_hair": voidHair,
	}
	for named in all:
		if only == "" || only == named:
			random.seed = SEED # each by itself: a change to one leaves the others
			all[named].call()
	quit()

## A sheet of `rows` rows of cells, `cell` px of the game around the object's origin.
## `draw` gets the row and the column.
func sheet(named: String, cell: Rect2, columns: int, rows: int, draw: Callable) -> void:
	var size := Vector2i(cell.size * PX)
	var image := Image.create_empty(size.x * columns, size.y * rows, false, Image.FORMAT_LA8)
	for row in rows:
		for column in columns:
			page = Page.new(cell)
			draw.call(row, column)
			page.onto(image, Vector2i(column, row) * size)
	print("%s.png %s: %s" % [named, image.get_size(), error_string(image.save_png(OUT + named + ".png"))])

func near(most: float) -> float:
	return random.randf_range(-most, most)

## Through the same points, rounded, each a little off: never drawn twice the same.
func drawn(points: PackedVector2Array, isClosed := false, waver := WAVER) -> PackedVector2Array:
	var off := PackedVector2Array()
	for point in points:
		off.append(point + Vector2(near(waver), near(waver)))
	var count := off.size()
	var line := PackedVector2Array()
	for i in count if isClosed else count - 1:
		var a := off[i - 1] if isClosed || i > 0 else off[0]
		var b := off[i]
		var c := off[(i + 1) % count]
		var d := off[(i + 2) % count] if isClosed || i + 2 < count else off[count - 1]
		var parts := clampi(ceili(b.distance_to(c) / 1.5), 1, 12)
		for part in parts:
			line.append(b.cubic_interpolate(c, a, d, float(part) / parts))
	if !isClosed:
		line.append(off[count - 1])
	return line

## A straight stroke, as a hand draws it.
func straight(from: Vector2, to: Vector2, waver := WAVER) -> PackedVector2Array:
	var count := maxi(ceili(from.distance_to(to) / 7.0), 2)
	var points := PackedVector2Array()
	for i in count + 1:
		points.append(from.lerp(to, float(i) / count))
	return drawn(points, false, waver)

func closed(shape: PackedVector2Array) -> PackedVector2Array:
	var all := shape.duplicate()
	all.append(shape[0])
	return all

## A shape painted `tone` with a black outline, cut out of what is behind it.
func piece(shape: PackedVector2Array, tone := PAPER, pen := PEN) -> void:
	var around := closed(shape)
	page.edge(around, pen, pen)
	page.fill(shape, tone)
	page.line(around, pen, pen, INK)

## A stroke of paper with a black outline: a leg, a rod.
func limb(points: PackedVector2Array, from: float, to: float, tone := PAPER, pen := PEN) -> void:
	page.edge(points, from + 2.0 * pen, to + 2.0 * pen)
	page.line(points, from + 2.0 * pen, to + 2.0 * pen, INK)
	page.line(points, from, to, tone)

func oval(middle: Vector2, size: Vector2, count := 12, from := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		points.append(middle + Vector2.from_angle(from + i * TAU / count) * size)
	return points

## Slanted strokes from `from` on, along `way`.
func hatching(from: Vector2, way: Vector2, stroke: Vector2, count: int, tone: float, pen := FINE) -> void:
	for i in count:
		var start := from + way * ((i + 0.5 + near(0.2)) / count)
		page.line(straight(start, start + stroke * random.randf_range(0.7, 1.1)), pen, pen * 0.5, tone)

## An eye as the main character's: a dark socket, a white that shines. `open` 0 is shut;
## `glance`, -1 to 1 each way.
func eye(middle: Vector2, size: float, open: float, glance := Vector2.ZERO) -> void:
	if open <= 0.15:
		var lid: PackedVector2Array = [middle + Vector2(-size, -size * 0.1), middle + Vector2(-size * 0.4, size * 0.45), middle + Vector2(size * 0.4, size * 0.45), middle + Vector2(size, -size * 0.1)]
		page.line(drawn(lid), PEN * 1.1, PEN * 0.8, INK)
		for i in 3: # lashes: or it would smile
			var lash := middle + Vector2((i - 1) * size * 0.75, size * (0.45 if i == 1 else 0.2))
			page.line(straight(lash, lash + Vector2((i - 1) * size * 0.4, size * 0.62), 0.1), PEN, PEN * 0.6, INK)
		return
	page.fill(drawn(oval(middle, Vector2(size, size * open)), true, 0.12), INK)
	page.fill(drawn(oval(middle + glance * size * 0.35, Vector2(size, size * minf(open * 1.2, 1.0)) * 0.5, 10), true, 0.08), EYE)

# --- The box -----------------------------------------------------------------

const BOX := Rect2(-24, -24, 48, 48)

## A crate, 32 x 32 px: four planks round a slanted one.
func box() -> void:
	sheet("box", BOX, REDRAWINGS, 1, func(_row: int, _column: int) -> void:
		var half := 15.2
		var plank := 5.6
		var outside: PackedVector2Array = []
		for turn in 4:
			for along: float in [-0.92, 0.0, 0.92]:
				outside.append(Vector2(along * half, -half).rotated(turn * PI / 2.0))
		var inside: PackedVector2Array = []
		for corner in square(half - plank):
			inside.append(corner + Vector2(near(WAVER), near(WAVER)))
		piece(drawn(outside, true, 0.2), PAPER, PEN * 1.25)
		page.fill(inside, 0.12)
		hatching(Vector2(-half + plank, -4), Vector2(18, 0), Vector2(5, -5), 5, 0.34)
		hatching(Vector2(-half + plank, 9), Vector2(16, 0), Vector2(5, -5), 5, 0.34)
		page.keepTo(inside)
		var slant := straight(Vector2(-half + plank - 3, -half + plank - 3), Vector2(half - plank + 3, half - plank + 3))
		page.line(slant, 6.6, 6.6, INK)
		page.line(slant, 4.6, 4.6, PAPER)
		page.keepTo([])
		page.line(closed(inside), FINE, FINE, INK)
		# Where the planks meet, and a nail in each corner.
		for turn in 4:
			var side := turn * PI / 2.0
			page.line(straight(Vector2(-half + plank, -half + 0.5).rotated(side), Vector2(-half + plank, -half + plank).rotated(side)), FINE, FINE, INK)
			var nail := Vector2(-half + plank * 0.5, -half + plank * 0.5).rotated(side)
			page.line([nail, nail + Vector2(0.1, 0)], 1.5, 1.5, INK)
		# The grain, and the side away from the light.
		page.line(straight(Vector2(-6, -half + 2.4), Vector2(7, -half + 2.9)), FINE * 0.8, 0.3, SHADE * 0.7)
		page.line(straight(Vector2(-7, half - 2.6), Vector2(4, half - 2.2)), FINE * 0.8, 0.3, SHADE * 0.7)
		hatching(Vector2(half - plank + 1.2, -8), Vector2(0, 17), Vector2(3.0, -2.0), 6, SHADE * 0.7, FINE * 0.8))

func square(half: float) -> PackedVector2Array:
	return [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]

# --- The floor button --------------------------------------------------------

const BUTTON := Rect2(-24, -24, 48, 32)
enum { UP, DOWN }

## Its foot on the ground, y 0. Rows: up, pressed.
func button() -> void:
	sheet("button", BUTTON, REDRAWINGS, 2, func(row: int, _column: int) -> void:
		var tall := 8.6 if row == UP else 3.0
		var wide := 11.2 if row == UP else 12.2
		var foot := -3.6
		# The cap: a dome.
		var dome: PackedVector2Array = []
		for i in 9:
			var turn := PI + i * PI / 8.0
			dome.append(Vector2(cos(turn) * wide, foot + sin(turn) * tall))
		dome.append(Vector2(wide * 0.6, foot + 1.6))
		dome.append(Vector2(-wide * 0.6, foot + 1.6))
		piece(drawn(dome, true, 0.18), PAPER, PEN * 1.2)
		if row == UP:
			page.line(drawn([Vector2(3.5, foot - 6.4), Vector2(7.0, foot - 4.8), Vector2(8.6, foot - 1.8)]), FINE, 0.4, SHADE * 0.6)
			page.line(drawn([Vector2(1.8, foot - 5.2), Vector2(4.6, foot - 3.9), Vector2(5.8, foot - 1.6)]), FINE * 0.8, 0.3, SHADE * 0.6)
		# The plate it sinks into: black, outlined in white, as the walls are.
		var plate := drawn([Vector2(-13.5, foot), Vector2(0, foot + 0.3), Vector2(13.5, foot), Vector2(14.6, 0.6), Vector2(0, 0.9), Vector2(-14.6, 0.6)], true, 0.15)
		page.edge(closed(plate), 1.6, 1.6)
		page.fill(plate, INK)
		page.line(closed(plate), 1.6, 1.6, PAPER)
		if row == DOWN:
			for side: float in [-1.0, 1.0]: # it has just given way
				page.line(straight(Vector2(side * 15.5, -7.0), Vector2(side * 18.5, -9.0)), 1.0, 0.5, PAPER))

# --- The lever ---------------------------------------------------------------

const LEVER := Rect2(-44, -40, 88, 80)
const LEVER_TURNS: Array[float] = [-0.72, -0.30, 0.38, 1.05, 0.72]

## On the ground at y 35. Rows: up, being pulled (three drawings), pulled. Its knob is an
## eye, which shuts with the light it puts out.
func lever() -> void:
	sheet("lever", LEVER, REDRAWINGS, 3, func(row: int, column: int) -> void:
		var turn: float = LEVER_TURNS[0] if row == 0 else LEVER_TURNS[4] if row == 2 else LEVER_TURNS[column + 1]
		var open := 1.0 if row == 0 else 0.0 if row == 2 else [0.8, 0.5, 0.0][column] as float
		var hinge := Vector2(0, 17)
		var knob := hinge + Vector2(0, -36).rotated(turn)
		page.edge(straight(hinge, knob), 7.0, 7.0)
		limb(straight(hinge, knob, 0.2), 3.4, 3.0, PAPER)
		# A half wheel and its stand.
		var wheel: PackedVector2Array = []
		for i in 9:
			wheel.append(hinge + Vector2(0, 3) + Vector2.from_angle(PI + i * PI / 8.0) * Vector2(14.5, 14.0))
		piece(drawn(wheel, true, 0.2), PAPER)
		page.keepTo(wheel)
		page.fill(drawn(oval(hinge + Vector2(0, 3), Vector2(8.6, 8.2)), true), 0.1)
		page.line(straight(hinge + Vector2(0, 3), hinge + Vector2(0, -10).rotated(turn), 0.2), 3.2, 2.4, PAPER)
		page.keepTo([])
		hatching(hinge + Vector2(9.2, -3), Vector2(2, 5), Vector2(3, -2), 3, SHADE * 0.6)
		var stand := drawn([Vector2(-19, 20), Vector2(0, 19.6), Vector2(19, 20), Vector2(21, 27), Vector2(24, 35.4), Vector2(0, 35.8), Vector2(-24, 35.4), Vector2(-21, 27)], true, 0.2)
		page.edge(closed(stand), 1.6, 1.6)
		page.fill(stand, INK)
		page.keepTo(stand)
		hatching(Vector2(-22, 34), Vector2(42, 0), Vector2(8, -9), 9, 0.3)
		page.keepTo([])
		page.line(closed(stand), 1.6, 1.6, PAPER)
		piece(drawn(oval(knob, Vector2(8.2, 8.0)), true, 0.2), PAPER)
		eye(knob, 5.0, open, Vector2(0.2, 0.2)))

# --- The moving platform -----------------------------------------------------

## Its top is at y -10, where one stands. Rows: still, its eye shut; moving, its eye open.
## Threads hang from it, as from the walls.
func platform(named: String, wide: float) -> void:
	var half := wide / 2.0
	sheet(named, Rect2(-half - 8.0, -18, wide + 16.0, 48), REDRAWINGS, 2, func(row: int, column: int) -> void:
		var count := roundi(wide / 13.0)
		for i in count:
			var from := Vector2(lerpf(-half + 7.0, half - 7.0, (i + sin(i * 5.1) * 0.35 + 0.35) / count), 6)
			var long := 7.0 + 13.0 * pow(sin(i * 2.3 + 1.0), 2.0)
			var sway := sin(i * 1.7) * 2.0 + (0.0 if row == 0 else sin(i * 0.9 + column * TAU / REDRAWINGS) * 3.0)
			for hair in 1 + i % 3: # in locks, curling at their ends
				var root := from + Vector2(hair * 1.7, 0)
				var end := Vector2(sway + hair * 0.8, long * (1.0 - hair * 0.25))
				var thread := drawn([root, root + end * Vector2(0.2, 0.45), root + end * Vector2(0.7, 0.8), root + end, root + end + Vector2(signf(sway) * 1.6, -0.6)], false, 0.15)
				page.edge(thread, -0.8, -1.8)
				page.line(thread, 1.3, 0.5, PAPER * 0.85)
		var plank := PackedVector2Array()
		var steps := ceili(wide / 16.0)
		for i in steps + 1:
			plank.append(Vector2(lerpf(-half + 0.8, half - 0.8, float(i) / steps), -9.2))
		plank.append(Vector2(half - 0.8, 3.0))
		for i in steps + 1:
			plank.append(Vector2(lerpf(half - 3.0, -half + 3.0, float(i) / steps), 7.2 + 0.7 * sin(i * 2.0)))
		plank.append(Vector2(-half + 0.8, 3.0))
		var shape := drawn(plank, true, 0.2)
		piece(shape, PAPER, PEN * 1.2)
		page.keepTo(shape)
		# The grain runs round the eye, as round a knot.
		for level: float in [-5.4, -1.6, 2.4, 5.0]:
			for side: float in [-1.0, 1.0]:
				var out := random.randf_range(0.55, 0.95) * half
				var points: PackedVector2Array = []
				for i in 5:
					var x := lerpf(12.5, out, i / 4.0)
					points.append(Vector2(side * x, level + (level + 1.0) * 0.35 * exp(-(x - 12.5) / 7.0)))
				page.line(drawn(points, false, 0.2), FINE, 0.35, SHADE * 0.62)
		hatching(Vector2(-half + 4.0, 7.0), Vector2(wide - 10.0, 0), Vector2(3.5, -4.0), roundi(wide / 8.0), SHADE * 0.75, FINE * 0.8)
		page.keepTo([])
		page.fill(drawn(oval(Vector2(0, -1), Vector2(11, 6.6)), true, 0.2), PAPER)
		if row == 0:
			page.line(drawn([Vector2(-9, -3.0), Vector2(-3.4, -0.6), Vector2(3.4, -0.6), Vector2(9, -3.0)]), PEN * 1.3, PEN, INK)
			for i in 5: # lashes: or it would smile
				var lash := Vector2((i - 2) * 3.7, -2.0 + 1.5 * cos((i - 2) * 0.62))
				page.line(straight(lash, lash + Vector2((i - 2) * 1.3, 4.0), 0.1), PEN, PEN * 0.6, INK)
		else:
			var lids := drawn([Vector2(-9, -0.8), Vector2(-4, -5.2), Vector2(4, -5.2), Vector2(9, -0.8), Vector2(4, 3.0), Vector2(-4, 3.0)], true, 0.15)
			page.fill(lids, EYE)
			page.keepTo(lids)
			page.fill(drawn(oval(Vector2(0, -1.2), Vector2(4.0, 4.0)), true, 0.1), INK)
			page.keepTo([])
			page.line(closed(lids), PEN, PEN, INK)
			page.fill(oval(Vector2(1.2, -2.4), Vector2(1.2, 1.2), 8), EYE))

# --- The power-ups -----------------------------------------------------------

const POWER := Rect2(-40, -36, 80, 72)
const BEATS := 6

## A drop with two wings that beat.
func jump() -> void:
	sheet("jump", POWER, BEATS, 1, func(_row: int, column: int) -> void:
		var beat := sin(column * TAU / BEATS)
		rays(column, false)
		for side: float in [-1.0, 1.0]:
			wing(side, beat)
		var lift := -beat * 1.4
		# Locks that hang from it, and curl.
		for i in 3:
			var sway := sin(column * TAU / BEATS - 1.0 + i) * 1.6
			var from := Vector2((i - 1) * 5.0, 6 + lift)
			var long := 17.0 if i == 1 else 11.0
			limb(drawn([from, from + Vector2(sway * 0.4 - 0.8, long * 0.4), from + Vector2(sway + 0.8, long * 0.75), from + Vector2(sway - 1.0, long), from + Vector2(sway - 3.6, long - 0.6)], false, 0.15), 4.2, 0.6, PAPER)
		piece(drawn(oval(Vector2(0, -2.6 + lift), Vector2(11.4, 11.6)), true, 0.2), PAPER, PEN * 1.2)
		page.line(drawn([Vector2(8.6, -5 + lift), Vector2(8.6, 0.5 + lift), Vector2(4.6, 5.6 + lift)]), FINE, 0.4, SHADE * 0.6)
		eye(Vector2(0, -3.4 + lift), 5.8, 1.0, Vector2(0.0, -0.8)))

func wing(side: float, beat: float) -> void:
	var root := Vector2(side * 9.0, -1)
	for i in 4: # the longest feather last, over the others
		var turn := lerpf(0.85, -0.6, i / 3.0) - beat * 0.45 * (0.5 + i * 0.2)
		var long := 10.0 + i * 4.6
		var way := Vector2(cos(turn) * side, sin(turn))
		var across := way.orthogonal() * side
		var feather: PackedVector2Array = [root, root + way * long * 0.5 - across * 3.4, root + way * long * 0.92 - across * 1.6, root + way * long, root + way * long * 0.8 + across * 2.2, root + way * long * 0.3 + across * 2.0]
		piece(drawn(feather, true, 0.2), PAPER)
		page.line(straight(root + way * 3.0, root + way * long * 0.75), FINE * 0.8, 0.3, SHADE * 0.6)

## A drop lying on its side, thrown to the right, its locks streaming behind it.
func dash() -> void:
	sheet("dash", POWER, BEATS, 1, func(_row: int, column: int) -> void:
		rays(column, true)
		for i in 5:
			var level := (i - 2) * 5.2
			var long := [22.0, 31.0, 27.0, 33.0, 20.0][i] as float
			var points: PackedVector2Array = []
			for step in 6:
				var t := step / 5.0
				points.append(Vector2(2.0 - t * long, level * (1.0 - 0.1 * t) + sin(t * 5.0 - column * TAU / BEATS + i * 0.5) * 2.2 * t))
			limb(drawn(points, false, 0.15), 4.6, 0.3, PAPER)
		var drop: PackedVector2Array = [Vector2(20.5, 0), Vector2(17.5, -6.5), Vector2(10, -10.5), Vector2(2, -10.0), Vector2(-3, -6), Vector2(-4.5, 0),
			Vector2(-3, 6), Vector2(2, 10.0), Vector2(10, 10.5), Vector2(17.5, 6.5)]
		piece(drawn(drop, true, 0.2), PAPER, PEN * 1.2)
		page.line(drawn([Vector2(1, 6.6), Vector2(7, 8.0), Vector2(13, 6.4)]), FINE, 0.4, SHADE * 0.6)
		eye(Vector2(10.5, -1.2), 5.6, 0.75, Vector2(0.7, 0.0))
		page.line(drawn([Vector2(4.5, -7.6), Vector2(10, -6.6), Vector2(15.5, -4.4)]), PEN, FINE, INK))

## Short strokes around it, that come and go: here is something.
func rays(column: int, isFlat: bool) -> void:
	for i in 10:
		var turn := (i + 0.5) * TAU / 10.0
		var way := Vector2.from_angle(turn)
		var from := 27.0 + 2.5 * sin(column * TAU / BEATS + i * 2.4)
		var size := Vector2(1.0, 0.8) if isFlat else Vector2(1.0, 0.95)
		var stroke := straight(way * from * size, way * (from + 5.5) * size)
		page.edge(stroke, -1.0, -1.6)
		page.line(stroke, 1.3, 0.4, PAPER * 0.8)

# --- The spider --------------------------------------------------------------

const SPIDER := Rect2(-46, -46, 92, 72)
const STEPS := 8
const FLOOR := 21.4 # px under its middle
enum { WALK, CHASE, REST, DIE }

## How a spider holds itself. It looks left, as spider.tscn does.
class Pose:
	var phase := 0.0 # of its steps, 0 to 1
	var stride := 0.0 # px a foot goes to and fro
	var lift := 0.0 # px its body is up
	var lean := 0.0 # radians, nose down below 0
	var reach := 0.0 # px its body is out in front
	var jaw := 0.0 # 0 hidden to 1 wide
	var open := 1.0 # its eye
	var glance := Vector2(-0.6, 0.1)
	var sway := 0.0 # its hair, to and fro, -1 to 1
	var stream := 0.0 # its hair blown back, 0 to 1
	var bristle := 0.0 # its hair on end
	var pool := 0.0 # its hair spread on the ground, when that is over its head
	var curl := 0.0 # its legs drawn in, 0 to 1
	var splay := 0.0 # or thrown out
	var front := 0.0 # px its front legs are raised
	var squash := 0.0
	var isStruck := false

## A head of long hair on eight legs like pen lines, with one pale eye in it.
## Rows: walking, running at someone, then on one row standing (3), biting (4) and
## struck (1), then dying.
func spider() -> void:
	sheet("spider", SPIDER, STEPS, 4, func(row: int, column: int) -> void:
		var pose := Pose.new()
		pose.phase = float(column) / STEPS
		pose.sway = sin(pose.phase * TAU)
		match row:
			WALK:
				pose.stride = 7.5
				pose.lift = 1.0 * sin(pose.phase * TAU * 2.0)
				pose.lean = 0.03 * sin(pose.phase * TAU)
				pose.open = 0.0 if column == 5 else 0.85
			CHASE:
				pose.stride = 10.0
				pose.lift = -1.0 + 1.3 * sin(pose.phase * TAU * 2.0)
				pose.lean = -0.14
				pose.reach = 3.0
				pose.jaw = 0.65 + 0.2 * sin(pose.phase * TAU * 2.0)
				pose.open = 1.1
				pose.stream = 1.0
				pose.front = 4.0
			REST:
				rest(pose, column)
			DIE:
				die(pose, column)
		drawSpider(pose))

func rest(pose: Pose, column: int) -> void:
	pose.phase = 0.0
	if column < 3:
		pose.sway = [-0.3, 0.1, 0.4][column]
		pose.lift = [0.0, 0.6, 0.3][column]
	elif column < 7:
		var beat := column - 3
		pose.bristle = [1.0, 0.3, 0.2, 0.1][beat]
		pose.stream = [0.0, 1.0, 0.8, 0.4][beat]
		pose.jaw = [1.0, 0.45, 0.35, 0.5][beat]
		pose.reach = [-3.0, 9.0, 7.0, 3.0][beat]
		pose.lean = [0.22, -0.22, -0.16, -0.06][beat]
		pose.lift = [3.0, -2.0, -2.0, 0.0][beat]
		pose.front = [14.0, 3.0, 1.0, 0.0][beat]
		pose.open = [1.2, 0.5, 0.7, 1.0][beat]
	else:
		struck(pose)

func struck(pose: Pose) -> void:
	pose.isStruck = true
	pose.squash = 0.22
	pose.splay = 1.0
	pose.bristle = 1.0
	pose.lift = -5.0
	pose.sway = 0.0

## Thrown on its back, it draws its legs in, and its hair settles round it.
func die(pose: Pose, column: int) -> void:
	struck(pose)
	if column == 0:
		return
	pose.squash = [0.0, 0.0, 0.0, 0.14, 0.04, 0.0, 0.0, 0.0][column]
	pose.lift = 0.0
	pose.bristle = [1.0, 0.8, 0.5, 0.2, 0.0, 0.0, 0.0, 0.0][column]
	pose.pool = [0.0, 0.0, 0.3, 0.7, 0.9, 1.0, 1.0, 1.0][column]
	pose.splay = [1.0, 0.9, 0.7, 0.3, 0.0, 0.0, 0.0, 0.0][column]
	pose.curl = [0.0, 0.0, 0.1, 0.2, 0.45, 0.75, 0.95, 1.0][column]
	var turn: float = [0.0, 0.9, 2.0, 3.0, 3.24, 3.10, 3.16, 3.14][column]
	var up: float = [0.0, -7.0, -8.0, -1.0, 0.6, 0.0, 0.0, 0.0][column]
	page.at = Transform2D(turn, Vector2(3.0 + column * 0.5, up)) # round the middle of its body
	page.at = page.at.translated_local(Vector2(0.0, 0.5))

const CROWN := Vector2(1.5, -14.0)
const FACE := Vector2(-7.4, -1.6)

func drawSpider(pose: Pose) -> void:
	var lean := Transform2D(pose.lean, Vector2(-pose.reach, -4.0 - pose.lift))
	var body := func(spot: Vector2) -> Vector2:
		return lean * (spot * Vector2(1.0 + pose.squash, 1.0 - pose.squash))
	# The legs of the far side, greyer. All come from under the hair.
	for i in 4:
		leg(pose, i, true, body)
	for tip: Vector2 in [Vector2(11.0, 16.5), Vector2(-5.0, 15.5), Vector2(19.0, 12.0)]:
		lock(pose, body, tip, 7.0, SHADE * 0.7)
	for i in 4:
		leg(pose, i, false, body)
	# What the hair hides: small and black, as the walls are.
	var head: PackedVector2Array = []
	for spot in oval(Vector2(-0.5, -1.0), Vector2(13.6, 11.8), 14):
		head.append(body.call(spot))
	head = drawn(head, true, 0.3)
	page.edge(closed(head), 1.2, 1.2)
	page.fill(head, INK)
	page.line(closed(head), 1.0, 1.0, PAPER)
	face(pose, body)
	# Over it: down its back, before its face, and one astray across the eye's edge.
	for tip: Vector2 in [Vector2(22.0, 8.5), Vector2(16.5, 15.0), Vector2(8.5, 17.0), Vector2(-19.0, 11.5), Vector2(1.5, 14.5)]:
		lock(pose, body, tip, 7.6)
	lock(pose, body, Vector2(-14.5, -3.5), 5.4)
	# It never lies down whole.
	for tuft: Vector2 in [Vector2(9.0, -8.0), Vector2(-4.5, -7.5)]:
		var from := CROWN + Vector2(signf(tuft.x) * 1.5, 0.6)
		var end := from + tuft * (0.55 + 0.6 * maxf(pose.bristle, pose.stream * 0.4)) + Vector2(pose.sway * 1.2, 0)
		limb(drawn([body.call(from), body.call(from.lerp(end, 0.55) + Vector2(-tuft.x * 0.18, -1.2)), body.call(end)], false, 0.15), 2.4, 0.3, PAPER, 0.9)

## A lock of hair from the crown, `wide` px at its widest, waving, to a point at `tip`.
func lock(pose: Pose, body: Callable, tip: Vector2, wide: float, tone := PAPER) -> void:
	var side := clampf(tip.x / 14.0, -1.0, 1.0)
	var end := tip + Vector2(pose.sway * 2.0 + near(0.4), near(0.4))
	end += Vector2(13.0, -4.0 - 0.45 * maxf(tip.y, 0.0)) * pose.stream * lerpf(0.4, 1.0, clampf((tip.x + 6.0) / 24.0, 0.0, 1.0))
	var onEnd := CROWN + Vector2(0, 8) + Vector2.from_angle(-PI / 2.0 + side * 1.35 + near(0.1)) * 27.0
	end = end.lerp(onEnd, pose.bristle * 0.75)
	end = end.lerp(Vector2(tip.x * 1.35 + signf(tip.x) * 6.0, -16.0 + absf(sin(tip.x * 3.0)) * 6.0), pose.pool)
	var root := CROWN + Vector2(side * 3.0, 0.5 * absf(side))
	var over := root + Vector2(side * 15.0, 1.5 + 5.0 * (1.0 - absf(side)))
	over = over.lerp(root.lerp(end, 0.5) + Vector2(0, -3.0), maxf(pose.bristle * 0.8, pose.pool))
	var wave := 1.5 * (1.0 if sin(tip.x * 7.0) > 0.0 else -1.0) + pose.sway * 0.9
	const PARTS := 6
	var spine: PackedVector2Array = []
	for i in PARTS + 1:
		var t := float(i) / PARTS
		var spot := root.lerp(over, t).lerp(over.lerp(end, t), t)
		spine.append(spot + (end - root).normalized().orthogonal() * sin(t * TAU * 0.9) * wave * t)
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for i in PARTS:
		var t := float(i) / PARTS
		var half := wide * 0.5 * [0.45, 0.85, 1.0, 0.95, 0.75, 0.42][i] as float
		var across := (spine[i + 1] - spine[i]).normalized().orthogonal() * half * (1.0 - 0.25 * pose.pool * t)
		left.append(body.call(spine[i] - across))
		right.append(body.call(spine[i] + across))
	left.append(body.call(end))
	right.reverse()
	left.append_array(right)
	piece(drawn(left, true, 0.15), tone, PEN)
	if tone == PAPER: # a strand in it, grey
		var strand: PackedVector2Array = []
		for i in range(1, PARTS):
			strand.append(body.call(spine[i] + Vector2(0.5, 0.0)))
		page.line(drawn(strand, false, 0.12), FINE, 0.35, SHADE * 0.75)

## The dark between its hair, with an eye in it, and what is under the eye.
func face(pose: Pose, body: Callable) -> void:
	var middle: Vector2 = body.call(FACE)
	var hollow: PackedVector2Array = []
	for spot in oval(FACE + Vector2(0, 0.6), Vector2(8.6, 9.6), 12):
		hollow.append(body.call(spot))
	page.fill(drawn(hollow, true, 0.2), INK)
	if pose.jaw > 0.2:
		mouth(pose, body)
	if pose.isStruck:
		for side: float in [-1.0, 1.0]:
			page.line(straight(middle + Vector2(-3.2 * side, -3.6), middle + Vector2(3.2 * side, 2.8), 0.1), PEN * 1.5, PEN * 1.2, PAPER)
		return
	if pose.open <= 0.15:
		page.line(drawn([middle + Vector2(-5.2, -1.0), middle + Vector2(-2.0, 1.4), middle + Vector2(2.0, 1.4), middle + Vector2(5.2, -1.0)], false, 0.1), PEN * 1.2, PEN * 0.8, PAPER)
		return
	var size := Vector2(5.9, 5.9 * minf(pose.open, 1.12))
	page.fill(drawn(oval(middle, size, 12), true, 0.12), SHADE * 0.85)
	page.fill(drawn(oval(middle + pose.glance * 2.0, Vector2(4.1, 4.1 * minf(pose.open * 1.15, 1.1)), 12), true, 0.1), EYE)
	page.line(closed(drawn(oval(middle, size, 12), true, 0.1)), FINE, FINE, INK)

## Wide, with teeth like needles. Shut, there is nothing to see of it.
func mouth(pose: Pose, body: Callable) -> void:
	var gape := pose.jaw * 7.0
	var middle := FACE + Vector2(-0.6, 9.0)
	var maw: PackedVector2Array = []
	for spot: Vector2 in [Vector2(-7.4, -2.6), Vector2(0, -4.0), Vector2(7.0, -2.2), Vector2(5.4, gape * 0.7), Vector2(-0.4, gape), Vector2(-6.2, gape * 0.6)]:
		maw.append(body.call(middle + spot))
	piece(drawn(maw, true, 0.15), INK, PEN)
	for i in 5:
		var x := -5.2 + i * 2.5
		page.line([body.call(middle + Vector2(x, -2.4)), body.call(middle + Vector2(x + near(0.4), -0.6 + gape * 0.42))], 1.5, 0.3, PAPER)
		if i < 4:
			page.line([body.call(middle + Vector2(x + 1.3, gape * 0.86 - 0.4)), body.call(middle + Vector2(x + 1.2, gape * 0.3))], 1.2, 0.3, PAPER)

const FEET: Array[float] = [-33.0, -17.0, 15.0, 32.0]
const KNEES: Array[Vector2] = [Vector2(-23.0, -17.0), Vector2(-14.5, -23.5), Vector2(14.5, -24.0), Vector2(24.0, -18.0)]

## A leg: far up to a knee, over its head, and down to a point.
func leg(pose: Pose, i: int, isFar: bool, body: Callable) -> void:
	var outward := -1.0 if i < 2 else 1.0
	var hip: Vector2 = body.call(Vector2(outward * (5.0 if i in [1, 2] else 8.0), 3.0))
	var beat := fposmod(pose.phase + (0.5 if (i % 2 == 0) != isFar else 0.0) + i * 0.06, 1.0)
	var foot := Vector2(FEET[i] * (0.72 if isFar else 1.0), FLOOR)
	var start := foot.x
	# On the ground it goes back as the body goes on; then up and ahead.
	const DOWN_FOR := 0.6
	var raised := 0.0
	if beat < DOWN_FOR:
		foot.x += lerpf(-1.0, 1.0, beat / DOWN_FOR) * pose.stride
	else:
		var over := (beat - DOWN_FOR) / (1.0 - DOWN_FOR)
		foot.x += lerpf(1.0, -1.0, over) * pose.stride
		raised = sin(over * PI) * pose.stride * 0.6
		foot.y -= raised
	if i == 0:
		foot += Vector2(-pose.front * 0.5, -pose.front)
	foot += Vector2(outward * 5.0, -8.0 - 2.0 * i) * pose.splay
	var knee := KNEES[i] * Vector2(0.72 if isFar else 1.0, 1.0)
	knee += Vector2((foot.x - start) * 0.35 - pose.reach * 0.6, -pose.lift - raised * 0.5 + 9.0 * pose.splay - (pose.front * 0.5 if i == 0 else 0.0))
	if pose.curl > 0.0: # in, over its belly
		foot = foot.lerp(Vector2(outward * (2.0 if i in [1, 2] else 5.0) + (1.5 if isFar else 0.0), 25.0), pose.curl)
		knee = knee.lerp(Vector2(outward * (13.0 if i in [1, 2] else 19.0), 17.0), pose.curl)
	var shin := knee.lerp(foot, 0.55) + Vector2(outward * 2.4, 0)
	var points := drawn([hip, hip.lerp(knee, 0.55) + Vector2(outward * 0.8, -1.2), knee, shin, foot], false, 0.2)
	limb(points, 1.9 if isFar else 2.5, 0.8, SHADE * 0.6 if isFar else PAPER, PEN * 0.8)

# --- The void ----------------------------------------------------------------

## The hair that runs into the void, unrolled: across is once around it, down is
## outwards from its middle (void.gdshader). It repeats both ways.
func voidHair() -> void:
	const SIZE := Vector2i(1024, 512)
	var hair := PackedFloat32Array()
	hair.resize(SIZE.x * SIZE.y)
	for lock in 86:
		var from := Vector2(random.randf(), random.randf()) * Vector2(SIZE)
		var long := random.randf_range(150.0, 520.0)
		var fall := random.randf_range(0.10, 0.34)
		var phase := random.randf() * TAU
		var wide := random.randf_range(4.0, 15.0)
		var tone := random.randf_range(0.4, 1.0)
		var hairs := random.randi_range(2, 5)
		for i in hairs:
			var side := (i - (hairs - 1) / 2.0) / hairs * 2.0
			var last := Vector2.INF
			for step in 80:
				var t := step / 79.0
				var spot := from + Vector2(t * long, t * long * fall + sin(phase + t * 4.0) * 9.0 + side * wide * sin(t * PI))
				if last != Vector2.INF:
					stroke(hair, SIZE, last, spot, lerpf(0.5, 1.5, sin(t * PI)), tone)
				last = spot
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_L8)
	for y in SIZE.y:
		for x in SIZE.x:
			var tone := hair[y * SIZE.x + x]
			image.set_pixel(x, y, Color(tone, tone, tone))
	print("void_hair.png %s: %s" % [SIZE, error_string(image.save_png(OUT + "void_hair.png"))])

func stroke(ink: PackedFloat32Array, size: Vector2i, a: Vector2, b: Vector2, radius: float, tone: float) -> void:
	var way := b - a
	var length := maxf(way.length_squared(), 0.0001)
	for y in range(floori(minf(a.y, b.y) - radius - 1.0), ceili(maxf(a.y, b.y) + radius + 2.0)):
		for x in range(floori(minf(a.x, b.x) - radius - 1.0), ceili(maxf(a.x, b.x) + radius + 2.0)):
			var spot := Vector2(x, y)
			var along := clampf((spot - a).dot(way) / length, 0.0, 1.0)
			var at := posmod(y, size.y) * size.x + posmod(x, size.x)
			ink[at] = maxf(ink[at], clampf(radius + 0.5 - spot.distance_to(a + way * along), 0.0, 1.0) * tone)
