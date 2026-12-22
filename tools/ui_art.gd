extends "res://tools/ink_art.gd"
## Draws the pictures of the menus and of what shows in play (N13) into Art/ui/,
## with the pen of ink_art.gd. Run it after a change; it gives the same pictures
## every time:
##   godot --headless --path . --log-file build/ui_art.log --script res://tools/ui_art.gd
## All are white, or white on black, and twice the size they are shown at: what
## draws them (Default.tres, Scenes/ink_*.gd) gives them their tone.

const UI := "res://Art/ui/"

func _initialize() -> void:
	random.seed = SEED
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(UI))
	swash()
	frame("panel", Vector2i(256, 256), 14.0, 4.2, 0.92)
	frame("key", Vector2i(96, 96), 9.0, 3.6, 1.0)
	line_()
	bar()
	gauge()
	switch()
	symbols()
	quit()

func save(image: Image, named: String) -> void:
	var problem := image.save_png(UI + named + ".png")
	print("ui/%s.png %s: %s" % [named, image.get_size(), error_string(problem)])

## White where `chalk` has ink, black where only `black` does, clear elsewhere.
func onto(sheet: Image, at: Vector2i, chalk: Page, black: Page = null) -> void:
	for y in chalk.height:
		for x in chalk.width:
			var i := y * chalk.width + x
			var white := chalk.ink[i]
			var solid := maxf(white, black.ink[i]) if black != null else white
			if solid > 0.0:
				var tone := white / solid if black != null else 1.0
				sheet.set_pixel(at.x + x, at.y + y, Color(tone, tone, tone, solid))

func empty(size: Vector2i) -> Image:
	return Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)

# --- What lies under the row in use ------------------------------------------

const SWASH := Vector2i(640, 112)

## One broad stroke of chalk, three times: shown in turn, it shivers.
func swash() -> void:
	var sheet := empty(Vector2i(SWASH.x, SWASH.y * 3))
	for i in 3:
		var page := Page.new(SWASH.x, SWASH.y)
		# Laid down in rows, there and back, and past the ends as the hand turns.
		var rows := 8
		for row in rows:
			var y := lerpf(20.0, SWASH.y - 20.0, float(row) / (rows - 1))
			var bulge := 1.0 - pow(absf(row / (rows - 1.0) * 2.0 - 1.0), 2.0) * 0.5
			var from := Vector2(44.0 - 30.0 * bulge + near(9.0), y + near(1.0) + 3.0)
			var to := Vector2(SWASH.x - 44.0 + 30.0 * bulge + near(9.0), y + near(1.0) - 3.0)
			page.line(hand(from, to, 1.0), 17.0, 13.5)
		# No gap between two rows where the name is written.
		for y in range(24, SWASH.y - 24, 6):
			page.line(PackedVector2Array([Vector2(60.0, y), Vector2(SWASH.x - 52.0, y)]), 8.0, 8.0)
		# Hairs of the brush that go astray.
		for hair in 5:
			var y := random.randf_range(8.0, 18.0) if hair % 2 == 0 else SWASH.y - random.randf_range(8.0, 18.0)
			var x := random.randf_range(20.0, SWASH.x * 0.55)
			page.line(hand(Vector2(x, y + 2.0), Vector2(x + random.randf_range(120.0, 260.0), y - 2.0), 1.2), 3.0, 1.0, 0.9)
		onto(sheet, Vector2i(0, i * SWASH.y), page)
	save(sheet, "swash")

# --- Frames ------------------------------------------------------------------

## A box in four pen lines that miss each other at the corners, on black.
func frame(named: String, size: Vector2i, inset: float, pen: float, dark: float) -> void:
	var chalk := Page.new(size.x, size.y)
	var black := Page.new(size.x, size.y)
	var box := Rect2(Vector2.ONE * inset, Vector2(size) - Vector2.ONE * inset * 2.0)
	for y in range(int(box.position.y), int(box.end.y)):
		black.segment(Vector2(box.position.x, y), Vector2(box.end.x, y), 1.0, dark)
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var past := (to - from).normalized() * inset * 0.45
		var side := hand(from - past, to + past, 1.0)
		black.line(side, pen * 2.4, pen * 2.4)
		chalk.line(side, pen, pen * 0.7)
		# Gone over again, not quite on the first.
		var aside := past.orthogonal().normalized() * near(1.6)
		chalk.line(hand(from + past * 2.0 + aside, from.lerp(to, 0.7) + aside, 1.2), pen * 0.5, pen * 0.3, 0.7)
	var sheet := empty(size)
	onto(sheet, Vector2i.ZERO, chalk, black)
	save(sheet, named)

# --- Lines -------------------------------------------------------------------

## Under a heading, and the way a slider runs.
func line_() -> void:
	var page := Page.new(1024, 32)
	page.line(hand(Vector2(6, 16), Vector2(1016, 15), 1.6), 5.0, 3.0)
	page.line(hand(Vector2(40, 21), Vector2(700, 18), 1.4), 2.4, 1.0, 0.75)
	var sheet := empty(Vector2i(1024, 32))
	onto(sheet, Vector2i.ZERO, page)
	save(sheet, "line")

## The handle of a scroll bar.
func bar() -> void:
	var page := Page.new(24, 128)
	page.line(scribble(Vector2(12, 64), Vector2(4, 58), 0.0, 5.0), 4.0, 4.0)
	page.line(hand(Vector2(12, 8), Vector2(12, 120), 1.0), 7.0, 6.0)
	var sheet := empty(Vector2i(24, 128))
	onto(sheet, Vector2i.ZERO, page)
	save(sheet, "bar")

# --- In play -----------------------------------------------------------------

const GAUGE := Vector2i(512, 64)

## Three rows: the black it lies on, what fills it, its outline.
func gauge() -> void:
	var sheet := empty(Vector2i(GAUGE.x, GAUGE.y * 3))
	var ends := PackedVector2Array([Vector2(12, 14), Vector2(500, 12), Vector2(496, 50), Vector2(14, 52)])
	var black := Page.new(GAUGE.x, GAUGE.y)
	for y in range(13, 52):
		black.segment(Vector2(12, y), Vector2(498, y), 4.0, 0.8)
	var filled := Page.new(GAUGE.x, GAUGE.y)
	# Slanted strokes so close that hardly any black shows between them.
	for x in range(4, 512, 9):
		filled.line(hand(Vector2(x + 7.0 + near(1.5), 17.0 + near(1.0)), Vector2(x - 5.0 + near(1.5), 47.0 + near(1.0)), 0.7), 8.6, 7.6, random.randf_range(0.86, 1.0))
	var outline := Page.new(GAUGE.x, GAUGE.y)
	for i in 4:
		var from := ends[i]
		var to := ends[(i + 1) % 4]
		var past := (to - from).normalized() * 6.0
		outline.line(hand(from - past, to + past, 1.1), 4.4, 3.2)
	outline.line(hand(Vector2(30, 56), Vector2(380, 55), 1.2), 2.2, 1.0, 0.7)
	var pages: Array[Page] = [black, filled, outline]
	for i in 3:
		onto(sheet, Vector2i(0, i * GAUGE.y), Page.new(GAUGE.x, GAUGE.y) if i == 0 else pages[i], black if i == 0 else null)
	save(sheet, "gauge")

## Off and on: an empty ring with a dot at one end, or scribbled full, the dot at
## the other.
func switch() -> void:
	var size := Vector2i(128, 64)
	var sheet := empty(Vector2i(size.x, size.y * 2))
	for on in 2:
		var page := Page.new(size.x, size.y)
		var ring := PackedVector2Array()
		for i in 49:
			var turn := i * TAU / 46.0 - PI / 2.0
			var spot := Vector2.from_angle(turn) * 23.0 * random.randf_range(0.97, 1.03)
			ring.append(Vector2(64, 32) + spot + Vector2(34.0 * signf(roundf(cos(turn) * 100.0)), 0.0))
		page.line(ring, 4.4, 3.4)
		var dot := Vector2(98 if on == 1 else 30, 32)
		if on == 1:
			page.line(scribble(Vector2(56, 32), Vector2(38, 15), -0.12, 7.0), 4.6, 4.0, 0.8)
			page.segment(dot, dot, 17.0, 1.0)
		else:
			var hole := PackedVector2Array()
			for i in 26:
				hole.append(dot + Vector2.from_angle(i * TAU / 23.0) * 13.0 * random.randf_range(0.95, 1.05))
			page.line(hole, 4.0, 3.2)
		onto(sheet, Vector2i(0, on * size.y), page)
	save(sheet, "switch")

const CELL := 96

## Two rows: each symbol's outline on black, and what fills it. In Scenes/ink_symbol.gd
## they have names, in this order.
func symbols() -> void:
	var both := PackedVector2Array([Vector2(8, 48), Vector2(30, 26), Vector2(30, 40), Vector2(66, 40), Vector2(66, 26), Vector2(88, 48), Vector2(66, 70), Vector2(66, 56), Vector2(30, 56), Vector2(30, 70)])
	var crate := PackedVector2Array([Vector2(28, 28), Vector2(68, 28), Vector2(68, 68), Vector2(28, 68)])
	# The two power-ups of tools/objects_art.gd, in as few strokes as they are told by
	# when small: an eye with wings, and a comet.
	var wings: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		wings.append(feather(Vector2(48 + side * 10, 57), Vector2(48 + side * 45, 50), 9.0))
		wings.append(feather(Vector2(48 + side * 10, 50), Vector2(48 + side * 42, 16), 11.0))
	var comet := PackedVector2Array()
	for point: Vector2 in [Vector2(91, 48), Vector2(86, 36), Vector2(74, 28), Vector2(60, 29), Vector2(50, 36), Vector2(47, 48), Vector2(50, 60), Vector2(60, 67), Vector2(74, 68), Vector2(86, 60)]:
		comet.append(point)
	var drawn: Array[Dictionary] = [
		{"shapes": [heart()]},
		{"shapes": [heart()], "crack": PackedVector2Array([Vector2(52, 24), Vector2(42, 40), Vector2(55, 50), Vector2(44, 64), Vector2(50, 82)])},
		{"shapes": wings + [oval(Vector2(48, 53), Vector2(21, 21))] as Array[PackedVector2Array], "eye": Vector2(48, 52), "locks": [[Vector2(40, 70), Vector2(37, 86)], [Vector2(49, 70), Vector2(49, 92)], [Vector2(57, 70), Vector2(60, 86)]]},
		{"shapes": [comet], "eye": Vector2(71, 46), "locks": [[Vector2(58, 33), Vector2(16, 26)], [Vector2(52, 43), Vector2(4, 40)], [Vector2(52, 53), Vector2(8, 56)], [Vector2(58, 63), Vector2(18, 70)]]},
		{"shapes": [both]},
		{"shapes": [crate], "lines": [[Vector2(24, 14), Vector2(12, 14)], [Vector2(12, 14), Vector2(12, 82)], [Vector2(12, 82), Vector2(24, 82)], [Vector2(72, 14), Vector2(84, 14)], [Vector2(84, 14), Vector2(84, 82)], [Vector2(84, 82), Vector2(72, 82)]]},
		{"shapes": [pill(32.0), pill(64.0)]},
		{"shapes": [oval(Vector2(48, 48), Vector2(24, 24))]},
	]
	var sheet := empty(Vector2i(CELL * drawn.size(), CELL * 2))
	for i in drawn.size():
		var chalk := Page.new(CELL, CELL)
		var black := Page.new(CELL, CELL)
		var filled := Page.new(CELL, CELL)
		for ends: Array in drawn[i].get("lines", []):
			var stroke := hand(ends[0] as Vector2, ends[1] as Vector2, 0.8)
			black.line(stroke, 13.0, 13.0)
			chalk.line(stroke, 5.4, 4.2)
			filled.line(stroke, 5.4, 4.2)
		for ends: Array in drawn[i].get("locks", []):
			var lock := hand(ends[0] as Vector2, ends[1] as Vector2, 1.6)
			black.line(lock, 17.0, 11.0)
			chalk.line(lock, 5.0, 3.0)
			filled.line(lock, 9.0, 3.5)
		for shape: PackedVector2Array in drawn[i]["shapes"]:
			# It covers what is behind it, and keeps a little apart from it.
			var cover := Page.new(CELL, CELL)
			fill(cover, shape, 1.0)
			wipe(chalk, cover)
			for k in shape.size():
				cover.segment(shape[k], shape[(k + 1) % shape.size()], 5.5, 1.0)
			wipe(filled, cover)
			fill(black, shape, 1.0)
			fill(filled, shape, 1.0)
			for k in shape.size():
				var side := hand(shape[k], shape[(k + 1) % shape.size()], 0.5)
				black.line(side, 13.0, 13.0)
				chalk.line(side, 5.0, 4.2)
				filled.line(side, 5.0, 4.2)
		if drawn[i].has("eye"):
			var at: Vector2 = drawn[i]["eye"]
			var hole := Page.new(CELL, CELL)
			fill(hole, oval(at, Vector2(12, 12)), 1.0)
			wipe(filled, hole)
			fill(filled, oval(at + Vector2(1, -2), Vector2(6, 6)), 1.0)
			fill(chalk, oval(at, Vector2(7, 7)), 1.0)
		if drawn[i].has("crack"):
			var crack := Page.new(CELL, CELL)
			crack.line(drawn[i]["crack"] as PackedVector2Array, 8.0, 5.0)
			wipe(filled, crack)
			wipe(chalk, crack)
		onto(sheet, Vector2i(i * CELL, 0), chalk, black)
		onto(sheet, Vector2i(i * CELL, CELL), filled)
	save(sheet, "symbols")

## Takes away what is under `cover`.
func wipe(page: Page, cover: Page) -> void:
	for at in page.ink.size():
		page.ink[at] *= 1.0 - cover.ink[at]

func oval(middle: Vector2, size: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 20:
		points.append(middle + Vector2.from_angle(i * TAU / 20.0) * size)
	return points

## Broad in its middle, `wide` px to each side, and pointed.
func feather(root: Vector2, tip: Vector2, wide: float) -> PackedVector2Array:
	var across := (tip - root).normalized().orthogonal() * wide
	return PackedVector2Array([root - across * 0.5, root.lerp(tip, 0.5) - across, root.lerp(tip, 0.85) - across * 0.7, tip,
		root.lerp(tip, 0.85) + across * 0.7, root.lerp(tip, 0.5) + across, root + across * 0.5])

func heart() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 28:
		var t := i * TAU / 28.0
		var across := 16.0 * pow(sin(t), 3.0)
		var down := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		points.append(Vector2(48, 45) + Vector2(across, down) * 2.3)
	return points

func pill(x: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - 8, 18), Vector2(x + 8, 18), Vector2(x + 8, 78), Vector2(x - 8, 78)])

func fill(page: Page, shape: PackedVector2Array, tone: float) -> void:
	for y in page.height:
		for x in page.width:
			if Geometry2D.is_point_in_polygon(Vector2(x, y), shape):
				page.ink[y * page.width + x] = tone
