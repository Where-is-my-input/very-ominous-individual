extends SceneTree
## Draws the hand-drawn art of the new look (N18) into Art/ink/, in the pen
## strokes of Art/Player.png and of the first drawing, player.png. Run it after
## a change; it gives the same pictures every time:
##   godot --headless --path . --log-file build/ink.log --script res://tools/ink_art.gd
## Scenes/stage.gd and look.gd put them in the game.

const OUT := "res://Art/ink/"
const SEED := 69

## A page to draw on: how much ink (or chalk) each pixel has, 0 to 1.
class Page:
	var width: int
	var height: int
	var ink := PackedFloat32Array()
	# What leaves by one side comes back by the other, for pictures that repeat.
	var wrapsX := false
	var wrapsY := false

	func _init(w: int, h: int, x := false, y := false) -> void:
		width = w
		height = h
		wrapsX = x
		wrapsY = y
		ink.resize(w * h)

	## A pen line through `points`, `from` px thick at its start and `to` at its end.
	func line(points: PackedVector2Array, from: float, to: float, tone := 1.0) -> void:
		for i in points.size() - 1:
			var thick := lerpf(from, to, float(i) / (points.size() - 1)) / 2.0
			segment(points[i], points[i + 1], thick, tone)

	func segment(a: Vector2, b: Vector2, radius: float, tone: float) -> void:
		var way := b - a
		var length := maxf(way.length_squared(), 0.0001)
		for y in range(floori(minf(a.y, b.y) - radius - 1.0), ceili(maxf(a.y, b.y) + radius + 2.0)):
			if !wrapsY && (y < 0 || y >= height):
				continue
			for x in range(floori(minf(a.x, b.x) - radius - 1.0), ceili(maxf(a.x, b.x) + radius + 2.0)):
				if !wrapsX && (x < 0 || x >= width):
					continue
				var spot := Vector2(x, y)
				var along := clampf((spot - a).dot(way) / length, 0.0, 1.0)
				var covers := clampf(radius + 0.5 - spot.distance_to(a + way * along), 0.0, 1.0) * tone
				var at := posmod(y, height) * width + posmod(x, width)
				if covers > ink[at]:
					ink[at] = covers

var random := RandomNumberGenerator.new()

func _initialize() -> void:
	random.seed = SEED
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	edges()
	hatch()
	shapes()
	mist()
	lamp()
	standingWatcher() # after the others: they stay as they are
	tiles()
	quit()

func save(image: Image, named: String) -> void:
	var problem := image.save_png(OUT + named + ".png")
	print("%s.png %s: %s" % [named, image.get_size(), error_string(problem)])

## A line from one point to another as a hand draws it: it wavers, and is back
## on its way at both ends.
func hand(from: Vector2, to: Vector2, waver: float, bend := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var count := maxi(ceili(from.distance_to(to) / 4.0), 3)
	var across := (to - from).normalized().orthogonal()
	var phases := [random.randf() * TAU, random.randf() * TAU]
	for i in count + 1:
		var t := float(i) / count
		var off: float = (sin(t * 7.0 + phases[0]) + 0.6 * sin(t * 17.0 + phases[1])) * waver
		points.append(from.lerp(to, t) + across * (off + bend) * sin(t * PI))
	return points

func near(most: float) -> float:
	return random.randf_range(-most, most)

# --- The edges of the walls --------------------------------------------------

const EDGE := 69 # units: a tile's side
const PEN := 2.0 # px a unit
const VARIANTS := 6
# A strip in the picture, in units: the edge runs in its middle, past both ends.
const STRIP := Vector2i(85, 40)

## Three rows of six: the top of a wall, its side (the wall is under it: turned
## when drawn), its underside. White is chalk; the black round it is what cuts it
## out from the fog.
func edges() -> void:
	var size := Vector2i(STRIP * int(PEN))
	var sheet := Image.create_empty(size.x * VARIANTS, size.y * 3, false, Image.FORMAT_RGBA8)
	for row in 3:
		for i in VARIANTS:
			var chalk := Page.new(size.x, size.y)
			var black := Page.new(size.x, size.y)
			edge(chalk, black, row)
			for y in size.y:
				for x in size.x:
					var at := y * size.x + x
					var white := chalk.ink[at]
					sheet.set_pixel(i * size.x + x, row * size.y + y, Color(white, white, white, maxf(white, black.ink[at])))
	save(sheet, "edges")

func edge(chalk: Page, black: Page, row: int) -> void:
	var middle := STRIP.y / 2.0
	var start := Vector2(8.0 - random.randf_range(1.0, 5.0), middle)
	var end := Vector2(8.0 + EDGE + random.randf_range(1.0, 5.0), middle)
	var main := hand(start * PEN, end * PEN, 1.3)
	# Under the chalk line, so no fog shows between the two; short of the ends, not
	# to cut the next stroke.
	black.line(main.slice(3, -3), 9.0, 9.0)
	chalk.line(main, 3.4, 2.6)
	# Gone over a second time, not quite on the first.
	var from := random.randf_range(8.0, 40.0)
	var again := hand(Vector2(from, middle + near(1.2) + 1.0) * PEN, Vector2(from + random.randf_range(18.0, 34.0), middle + 1.2) * PEN, 1.6)
	chalk.line(again, 2.0, 1.0, 0.8)
	match row:
		0: # Blades standing up, like loose hair, in one or two tufts.
			for tuft in random.randi_range(1, 2):
				var foot := random.randf_range(14.0, 70.0)
				for i in random.randi_range(2, 5):
					var at := Vector2(foot + i * 2.2 + near(1.0), middle)
					var blade := hand(at * PEN, (at + Vector2(near(4.0) - 1.0, -random.randf_range(3.5, 9.0))) * PEN, 0.4, near(4.0))
					black.line(blade, 5.0, 3.0)
					chalk.line(blade, 2.4, 0.8)
			shade(chalk, middle, 7, 15.0, 0.42)
		1:
			shade(chalk, middle, 6, 11.0, 0.34)
		2: # Threads hanging down.
			for i in random.randi_range(1, 3):
				var at := Vector2(random.randf_range(12.0, 72.0), middle)
				var thread := hand(at * PEN, (at + Vector2(near(3.0), -random.randf_range(5.0, 16.0))) * PEN, 1.0, near(5.0))
				black.line(thread, 5.0, 3.0)
				chalk.line(thread, 2.2, 0.8, 0.85)
			shade(chalk, middle, 5, 9.0, 0.3)

## Short slanted strokes on the wall's side of the line.
func shade(chalk: Page, middle: float, count: int, reach: float, tone: float) -> void:
	for i in count:
		var at := Vector2(10.0 + (i + random.randf()) * 66.0 / count, middle + 2.5)
		var to := at + Vector2(-random.randf_range(2.0, 6.0), random.randf_range(0.4, 1.0) * reach)
		chalk.line(hand(at * PEN, to * PEN, 0.6), 2.0, 1.0, tone * random.randf_range(0.6, 1.0))

# --- What walls are filled with ----------------------------------------------

## Scribbled back and forth, as the head of the first drawing. It repeats.
func hatch() -> void:
	var page := Page.new(512, 512, true, true)
	for patch in 46:
		var middle := Vector2(random.randf(), random.randf()) * 512.0
		var turn := random.randf_range(-0.55, -0.15)
		var size := Vector2(random.randf_range(40.0, 95.0), random.randf_range(20.0, 48.0))
		page.line(scribble(middle, size, turn, 7.0), 2.0, 1.6, random.randf_range(0.35, 1.0))
	save(grey([page]), "hatch")

## One line that goes to and fro inside an oval, its rows `gap` apart.
func scribble(middle: Vector2, size: Vector2, turn: float, gap: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var rows := maxi(int(size.y * 2.0 / gap), 2)
	var last := Vector2.INF
	for i in rows:
		var y := lerpf(-1.0, 1.0, (i + 0.5) / rows)
		var reach := sqrt(1.0 - y * y) * size.x * random.randf_range(0.8, 1.15)
		var side := 1.0 if i % 2 == 0 else -1.0
		for x: float in [-reach * side, reach * side]:
			var next := middle + Vector2(x, y * size.y + near(gap * 0.4)).rotated(turn)
			if last != Vector2.INF:
				points.append_array(hand(last, next, 1.0, near(4.0)))
			last = next
	return points

# --- What stands in the fog --------------------------------------------------

const SHAPES := Vector2i(2048, 768)

## Two rows deep, one in each colour channel: red, far trees; green, nearer
## trees and the ones who watch, who are the first drawing of the character.
func shapes() -> void:
	var far := Page.new(SHAPES.x, SHAPES.y, true)
	var closer := Page.new(SHAPES.x, SHAPES.y, true)
	for i in 9:
		tree(far, Vector2((i + random.randf_range(0.2, 0.8)) * SHAPES.x / 9.0, SHAPES.y), random.randf_range(300.0, 560.0), random.randf_range(18.0, 34.0))
	for x: float in [170.0, 820.0, 1130.0, 1700.0]:
		tree(closer, Vector2(x + near(60.0), SHAPES.y), random.randf_range(460.0, 640.0), random.randf_range(30.0, 46.0))
	for x: float in [470.0, 560.0, 1410.0, 1930.0]:
		watcher(closer, Vector2(x + near(30.0), SHAPES.y), random.randf_range(210.0, 400.0))
	save(grey([far, closer]), "shapes")

## Bare, drawn with a few lines side by side: gaps are left between them.
func tree(page: Page, foot: Vector2, tall: float, thick: float) -> void:
	branch(page, foot + Vector2(0.0, 20.0), -PI / 2.0 + near(0.12), tall * 0.45, thick, 0)

func branch(page: Page, from: Vector2, turn: float, length: float, thick: float, depth: int) -> void:
	var to := from + Vector2.from_angle(turn) * length
	var thin := thick * 0.6
	var way := hand(from, to, 1.0 + thick * 0.12, near(length * 0.16))
	page.line(way, thick * 0.8, thin * 0.8, 0.8)
	var across := Vector2.from_angle(turn).orthogonal()
	for side: float in [-0.5, 0.5]:
		var beside := PackedVector2Array()
		for i in way.size():
			beside.append(way[i] + across * side * lerpf(thick, thin, float(i) / way.size()) * (1.0 + 0.35 * sin(i * 0.31 + from.x)))
		page.line(beside, 3.0, 1.8)
	if depth >= 5 || thin < 1.4:
		# It ends in a curl.
		var curl := PackedVector2Array()
		var bend := 1.0 if random.randf() < 0.5 else -1.0
		for i in 12:
			curl.append(to)
			to += Vector2.from_angle(turn + bend * i * 0.28) * (6.0 - i * 0.35)
		page.line(curl, 2.2, 1.0)
		return
	for i in 2 if random.randf() < 0.75 else 3:
		var away := random.randf_range(0.25, 0.75) * (1.0 if i % 2 == 0 else -1.0)
		# Up, or drooping: never straight to the ground.
		branch(page, to, clampf(turn + away, -PI * 0.98, -PI * 0.02), length * random.randf_range(0.55, 0.85), thin, depth + 1)

## A scribbled oval on a stick body, too tall, its arms down to its knees.
func watcher(page: Page, foot: Vector2, tall: float) -> void:
	var head := foot - Vector2(near(10.0), tall)
	var size := tall * 0.13
	var oval := PackedVector2Array()
	for i in 34:
		oval.append(head + Vector2.from_angle(i * TAU / 30.0) * Vector2(size * 1.25, size * 0.85) * random.randf_range(0.95, 1.06))
	page.line(oval, 4.0, 3.0)
	for turn: float in [-0.12, 0.2]:
		page.line(scribble(head, Vector2(size * 1.2, size * 0.8), turn, 7.0), 5.5, 4.0)
	var neck := head + Vector2(0.0, size * 0.8)
	var hips := foot - Vector2(near(6.0), tall * 0.42)
	page.line(hand(neck, hips, 1.5), 6.0, 5.0)
	for side: float in [-1.0, 1.0]:
		page.line(hand(hips, foot + Vector2(side * tall * 0.07, 10.0), 1.5, -side * 5.0), 5.0, 4.0)
		var shoulder := neck.lerp(hips, 0.12)
		var hand_ := hips + Vector2(side * tall * 0.10, tall * 0.13)
		page.line(hand(shoulder, hand_, 1.5, side * -tall * 0.05), 4.5, 3.0)
		for finger in 3:
			page.line(hand(hand_, hand_ + Vector2(near(7.0) + side * 2.0, tall * 0.05), 0.5), 2.4, 1.0)

# --- The fog -----------------------------------------------------------------

const MIST := Vector2i(1024, 512)

## Red: how thick the fog is, in soft clouds. Green: locks of strands that run
## along it and curl at their ends, as the character's hair. Both repeat.
func mist() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.005
	noise.fractal_octaves = 2
	noise.fractal_gain = 0.3
	var clouds := noise.get_seamless_image(MIST.x, MIST.y)
	# The outline of the liquid fog follows these clouds, and 256 tones make it ragged:
	# small and soft, with tones in between.
	var soft := clouds.duplicate() as Image
	soft.convert(Image.FORMAT_RF)
	soft.resize(MIST.x / 4, MIST.y / 4, Image.INTERPOLATE_TRILINEAR)
	soft.clear_mipmaps()
	soft.convert(Image.FORMAT_RH)
	print("clouds.exr %s: %s" % [soft.get_size(), error_string(soft.save_exr(OUT + "clouds.exr", true))])
	clouds.convert(Image.FORMAT_RGB8)
	var strands := Page.new(MIST.x, MIST.y, true, true)
	for i in 26:
		lock(strands, Vector2(random.randf(), random.randf()) * Vector2(MIST))
	for y in MIST.y:
		for x in MIST.x:
			clouds.set_pixel(x, y, Color(clouds.get_pixel(x, y).r, strands.ink[y * MIST.x + x], 0.0))
	save(clouds, "mist")

func lock(page: Page, from: Vector2) -> void:
	var length := random.randf_range(170.0, 420.0)
	var phase := random.randf() * TAU
	var wide := random.randf_range(10.0, 26.0)
	var bend := 1.0 if random.randf() < 0.5 else -1.0
	var hairs := random.randi_range(3, 6)
	for i in hairs:
		var side := (float(i) / (hairs - 1) - 0.5) * 2.0
		var points := PackedVector2Array()
		for step in 48:
			var t := step / 47.0
			# Apart in the middle, together at both ends.
			var apart := side * wide * sin(t * PI) * 0.6
			points.append(from + Vector2(t * length, sin(phase + t * 5.0) * 14.0 + apart))
		var at := points[-1]
		var turn := (points[-1] - points[-2]).angle()
		var curl := random.randf_range(0.16, 0.24) * bend
		for step in 16:
			at += Vector2.from_angle(turn + curl * step) * (7.0 - step * 0.3)
			points.append(at)
		page.line(points, 1.2, 3.0, random.randf_range(0.45, 1.0))

# --- The lamp ----------------------------------------------------------------

## 64 x 48 units, twice: on, off. Its mouth looks down, at the middle of the
## picture's bottom half; the light comes out of it.
func lamp() -> void:
	var size := Vector2i(128, 96)
	var sheet := Image.create_empty(size.x * 2, size.y, false, Image.FORMAT_RGBA8)
	var chalk := Page.new(size.x, size.y)
	var black := Page.new(size.x, size.y)
	var hood := PackedVector2Array([Vector2(52, 22), Vector2(76, 22), Vector2(80, 34), Vector2(110, 56), Vector2(18, 56), Vector2(48, 34), Vector2(52, 22)])
	for y in range(22, 57):
		var wide := remap(y, 22, 34, 12, 16) if y < 34 else remap(y, 34, 56, 16, 46)
		black.segment(Vector2(64.0 - wide, y), Vector2(64.0 + wide, y), 2.0, 1.0)
	for i in hood.size() - 1:
		var over := (hood[i + 1] - hood[i]).normalized() * 2.5
		var side := hand(hood[i] - over, hood[i + 1] + over, 0.9)
		black.line(side, 9.0, 9.0)
		chalk.line(side, 3.4, 2.8)
	chalk.line(scribble(Vector2(72, 45), Vector2(22, 7), -0.2, 5.0), 1.6, 1.2, 0.45)
	var wire := hand(Vector2(64, 0), Vector2(64, 22), 0.8)
	black.line(wire, 7.0, 7.0)
	chalk.line(wire, 2.6, 2.6)
	for on in 2:
		var bulb := Page.new(size.x, size.y)
		var ring := PackedVector2Array()
		for i in 20:
			ring.append(Vector2(64, 60) + Vector2.from_angle(i * TAU / 18.0) * 11.0 * random.randf_range(0.95, 1.05))
		if on == 0:
			bulb.segment(Vector2(64, 60), Vector2(64, 60), 11.0, 1.0)
		bulb.line(ring, 3.0, 2.4)
		for y in size.y:
			for x in size.x:
				var at := y * size.x + x
				var white := maxf(chalk.ink[at], bulb.ink[at])
				var solid := maxf(black.ink[at], clampf(13.0 - Vector2(x, y).distance_to(Vector2(64, 60)), 0.0, 1.0))
				sheet.set_pixel(on * size.x + x, y, Color(white, white, white, maxf(white, solid)))
	save(sheet, "lamp")

# --- One more who watches ----------------------------------------------------

## The first drawing again, by itself, on the ground of the level.
func standingWatcher() -> void:
	var page := Page.new(192, 320)
	watcher(page, Vector2(96, 320), 232.0)
	save(grey([page]), "watcher")

## One page a colour channel.
func grey(pages: Array[Page]) -> Image:
	var first := pages[0]
	var image := Image.create_empty(first.width, first.height, false, Image.FORMAT_L8 if pages.size() == 1 else Image.FORMAT_RGB8)
	for y in first.height:
		for x in first.width:
			var at := y * first.width + x
			var tone := first.ink[at]
			image.set_pixel(x, y, Color(tone, tone, tone) if pages.size() == 1 else Color(tone, pages[1].ink[at], 0.0))
	return image

# --- The tiles ---------------------------------------------------------------

const Land := preload("res://Scenes/land.gd")
const TILES := Vector2i(12, 13)
const APART := 3 # px between two tiles

## What tile_map.tscn lays the levels out with, for the editor only: the game doesn't show
## it (ink_walls.gd draws the walls). A plain box as large as each kind of tile is: a wall,
## a slab one can jump through, and, hollow, one that isn't solid.
func tiles() -> void:
	var side := int(Land.TILE)
	var sheet := Image.create_empty(914, 936, false, Image.FORMAT_LA8)
	for y in TILES.y:
		for x in TILES.x:
			var tile := Vector2i(x, y)
			var box := Rect2i(tile * (side + APART), Vector2i(side, 40 if tile in Land.SLABS else side))
			sheet.fill_rect(box, Color.WHITE)
			var inside := box.grow(-2)
			sheet.fill_rect(inside, Color(0, 0, 0, 0) if tile in Land.HOLLOWS else Color(0.16, 0.16, 0.16))
	save(sheet, "tiles")
