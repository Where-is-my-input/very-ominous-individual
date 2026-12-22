extends RefCounted
## The memory of the liquid fog: how far it has been pushed away, place by place.
## 0 where it lies still, 1 where there is none left, below 0 where it is piled
## up. It is a sheet on springs: what is pushed comes back from the sides, a
## little too far, and settles. It covers a window of the world, which goes along
## with the camera: beyond it the fog lies still. Nothing here is drawn; stage.gd
## shows it.

## How hard it pulls back to rest, and how soon it stops swaying.
const SPRING := 3.4
const DAMPING := 2.3
## How much each place pulls the next with it: how fast a wave runs.
const TENSION := 31.0
## How quickly a place opens when something stands in it, a second.
const OPENING := 14.0
## How hard the fog piles up round a thing at full speed.
const PILE := 50.0
## What is too little to be worth working out.
const STILL := 0.03

var size: Vector2i
var cell: float # px of a place's side
var from := Vector2i.ZERO # the first place of the window, among all the world's
var pushed := PackedFloat32Array()
var speed := PackedFloat32Array()
# The only places that aren't still, so the only ones worked out.
var stirred := Rect2i()

func _init(places: Vector2i, side: float) -> void:
	size = places
	cell = side
	pushed.resize(size.x * size.y)
	speed.resize(size.x * size.y)

## 0 outside, as for fog that lies still.
func at(spot: Vector2) -> float:
	var place := Vector2i((spot / cell).floor()) - from
	return pushed[place.y * size.x + place.x] if Rect2i(Vector2i.ZERO, size).has_point(place) else 0.0

## The window's first place is `place` from now on. What stays inside stays as it is.
func moveTo(place: Vector2i) -> void:
	var by := place - from
	if by == Vector2i.ZERO:
		return
	from = place
	pushed = moved(pushed, by)
	speed = moved(speed, by)
	stirred = Rect2i(stirred.position - by, stirred.size).intersection(Rect2i(Vector2i.ONE, size - Vector2i(2, 2)))
	# Its rim lies still, always.
	for x in size.x:
		still(x)
		still(x + (size.y - 1) * size.x)
	for y in size.y:
		still(y * size.x)
		still((y + 1) * size.x - 1)

func still(i: int) -> void:
	pushed[i] = 0.0
	speed[i] = 0.0

func moved(all: PackedFloat32Array, by: Vector2i) -> PackedFloat32Array:
	var there := PackedFloat32Array()
	var nothing := PackedFloat32Array()
	nothing.resize(size.x)
	var kept := maxi(size.x - absi(by.x), 0)
	for y in size.y:
		if kept == 0 || y + by.y < 0 || y + by.y >= size.y:
			there.append_array(nothing)
			continue
		var row := (y + by.y) * size.x
		if by.x < 0:
			there.append_array(nothing.slice(0, -by.x))
		there.append_array(all.slice(row + maxi(by.x, 0), row + maxi(by.x, 0) + kept))
		if by.x > 0:
			there.append_array(nothing.slice(0, by.x))
	return there

## Something is at `spot`, `reach` px wide each way. `hurry`, 0 to 1 or more, is
## how fast it goes: the faster, the higher the fog piles up around it.
func push(spot: Vector2, reach: Vector2, hurry: float, delta: float) -> void:
	var middle := spot / cell - Vector2(from)
	var wide := reach / cell
	var inside := Rect2i(Vector2i.ONE, size - Vector2i(2, 2))
	var first := Vector2i((middle - wide * 1.6).floor())
	var last := Vector2i((middle + wide * 1.6).ceil())
	var touched := Rect2i(first, last - first).intersection(inside)
	if !touched.has_area():
		return
	stirred = touched if !stirred.has_area() else stirred.merge(touched)
	var opens := 1.0 - exp(-OPENING * (1.0 + hurry) * delta)
	for y in range(touched.position.y, touched.end.y):
		var down := (y + 0.5 - middle.y) / wide.y
		var i := y * size.x + touched.position.x
		for x in range(touched.position.x, touched.end.x):
			var along := (x + 0.5 - middle.x) / wide.x
			var away := along * along + down * down
			if away < 1.0:
				var most := minf((1.0 - away) * 1.8, 1.0)
				if pushed[i] < most:
					pushed[i] += (most - pushed[i]) * opens
					speed[i] = 0.0
			elif away < 2.4:
				speed[i] -= PILE * hurry * (2.4 - away) * (away - 1.0) * delta
			i += 1

func step(delta: float) -> void:
	if !stirred.has_area():
		return
	var area := stirred.grow(1).intersection(Rect2i(Vector2i.ONE, size - Vector2i(2, 2)))
	var first := area.end
	var last := area.position
	var row := size.x
	var pull := TENSION * delta
	var kept := 1.0 - DAMPING * delta
	var back := (SPRING + 4.0 * TENSION) * delta
	for y in range(area.position.y, area.end.y):
		var start := y * row
		for i in range(start + area.position.x, start + area.end.x):
			var here := pushed[i]
			var now := speed[i] * kept + pull * (pushed[i - 1] + pushed[i + 1] + pushed[i - row] + pushed[i + row]) - back * here
			here += now * delta
			if absf(here) + absf(now) > STILL:
				var x := i - start
				if x < first.x: first.x = x
				if x >= last.x: last.x = x + 1
				if y < first.y: first.y = y
				last.y = y + 1
				pushed[i] = here
				speed[i] = now
			else:
				pushed[i] = 0.0
				speed[i] = 0.0
	stirred = Rect2i(first, last - first) if last.x > first.x else Rect2i()
