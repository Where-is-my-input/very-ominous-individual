extends RefCounted
## The main character as pen strokes: what she looks like in a pose, and her hair,
## locks of springing points that trail behind whatever she does. figure.gd says the
## pose; tools/player_art.gd draws the ending's picture and the icon with the same
## strokes.
##
## Her shapes are traced over the first picture of her, Art/Player.png, mirrored: she
## looks right. They are written as px of that picture enlarged 5.5 times (see on()).

## What a pose is made of. px and radians, for her looking right; feet from the
## ground under her middle, hands from their shoulders.
enum {
	LIFT, LEAN, ROLL, HEAD_X, HEAD_Y, HEAD_TILT,
	FOOT_AX, FOOT_AY, FOOT_BX, FOOT_BY, HAND_AX, HAND_AY, HAND_BX, HAND_BY,
	EYE, GLANCE, BROW, MOUTH, TUFTS, SWING, BILLOW, PARTS,
}
const STANDING: Array[float] = [
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	3.6, 0.0, -3.4, 0.0, 1.5, 8.5, -2.0, 8.5,
	1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
]

const GROUND := 20.0 # px under her middle: the bottom of the player's collision
const HIP := Vector2(0, 9)
const NECK := Vector2(2.0, -2.5)
const LEG := 11.5
const ARM := 10.5

# Her inks, and how bright each is in the dark and in the light that burns.
enum { HAIR, HAIR_BEHIND, SKIN, DRESS, PLEATS, EYEBALL, INK, FAINT }
const DARK: Array[float] = [0.46, 0.29, 0.56, 0.035, 0.2, 1.0, 0.0, 0.0]
const LIT: Array[float] = [1.0, 0.72, 0.97, 0.03, 0.42, 1.0, 0.0, 0.0]
const SKIN_TINT := Color(1.0, 0.975, 0.935) # both from the first picture
const EYE_TINT := Color(0.89, 1.0, 1.0)
const FAINT_ALPHA := 0.38

const EDGE := 1.5 # px: the black all around her, which cuts her out of the fog
const PEN := 1.15
const HAIR_PEN := 0.85
const FINE := 0.65
const SOFT := 0.35 # px, half of where a line fades out
const THINNEST := 0.45 # px, half: the tip of a lock

# Line boil: as if redrawn by hand, three times over.
const REDRAWINGS := 3
const WAVER := 0.28 # px

const PenStrokes := preload("res://Scenes/pen_strokes.gd")
const Piece := PenStrokes.Piece

## A lock of hair: points that spring back to how it falls at rest.
class Lock:
	var root: Vector2 # on the head
	var falls := PackedVector2Array() # each point from the one before
	var halves: Array[PackedFloat32Array] = [] # to each side along it, one a redrawing
	var points := PackedVector2Array() # around the player's middle
	var before := PackedVector2Array()
	var behind := false # her body
	var from := &"" # the shape of the head it goes on from
	var tone := HAIR

var pose := PackedFloat32Array(STANDING)
## Which way she looks, 1 right, -1 left; in between she is turning, her back to us.
var look := 1.0
## How much she is squashed (below 0) or stretched.
var stretch := 0.0
## 0 in the dark, 1 in the light that burns.
var light := 0.0
var redrawing := 0
var locks: Array[Lock] = []

## The parts that keep their shape, one of each a redrawing. Another drawing of her can
## use the same ones, and the same strokes.
var shapes: Dictionary[StringName, Array] = {}
var strokes := PenStrokes.new()

var detail: int # points between two traced ones
var zoom: float # times larger than in the game; the pen, `nib` times thicker
var nib: float
var edge: float
var thinnest := THINNEST
var random := RandomNumberGenerator.new()
var wavers: Array[PackedFloat32Array] = []

# Where things are, as of the last place(): around the player's middle.
var whole := Transform2D.IDENTITY
var body := Transform2D.IDENTITY
var head := Transform2D.IDENTITY

func _init(like: RefCounted = null, fineness := 3, larger := 1.0, thicker := 1.0, edged := EDGE) -> void:
	detail = fineness
	zoom = larger
	nib = thicker
	edge = edged
	random.seed = 69
	for i in REDRAWINGS:
		var waver := PackedFloat32Array()
		for j in 64:
			waver.append(random.randf_range(-WAVER, WAVER))
		wavers.append(waver)
	if like == null:
		makeShapes()
	else:
		shapes = like.get("shapes")
		strokes = like.get("strokes")
	makeLocks()
	place()
	settle()
	if like == null:
		prepare()

## The width of a line of the game's, in the px she is drawn in before `zoom`.
func wide(width: float) -> float:
	return width * nib / zoom

func soft() -> float:
	return SOFT / zoom

# --- Her parts ---------------------------------------------------------------

const SCALE := 0.066 # px of the game to one of those

static func on(x: float, y: float) -> Vector2:
	return Vector2(363.0 - x, y - 357.0) * SCALE + Vector2(0.0, -1.2)

func makeShapes() -> void:
	# The hair on the side she looks to, from the parting to where it covers the ear.
	shape(&"near", [
		[330, 48, 300, 24, 245, 14, 180, 24, 118, 68, 80, 140, 70, 215, 90, 280, 140, 326, 205, 356, 262, 372],
		[262, 372, 285, 366, 272, 330, 248, 270, 241, 200, 260, 138, 293, 104, 330, 90]], [
		[318, 44, 235, 48, 160, 100, 122, 180, 124, 250, 160, 306],
		[322, 66, 250, 94, 200, 160, 190, 235, 212, 310]])
	# The fringe, over her other eye.
	shape(&"far", [
		[330, 48, 345, 36, 395, 32, 446, 52, 495, 98, 520, 155, 514, 205, 492, 236, 448, 256, 400, 274, 376, 296, 342, 318],
		[342, 318, 362, 284, 384, 256, 391, 220, 380, 170, 357, 118, 330, 90]], [
		[348, 52, 412, 84, 446, 145, 440, 205, 412, 244],
		[344, 76, 392, 130, 408, 200, 398, 250]])
	shape(&"side", [
		[430, 50, 500, 82, 550, 138, 582, 200, 592, 255, 580, 310, 548, 350, 500, 372, 452, 350, 432, 300, 430, 200, 430, 50]], [
		[520, 120, 552, 190, 556, 262, 536, 330]])
	shape(&"face", [
		[330, 74, 268, 104, 232, 180, 232, 252, 254, 308, 288, 338, 345, 343, 398, 326, 448, 288, 440, 230, 400, 130, 330, 74]], [], SKIN)
	# All hair: what is seen of her from behind.
	shape(&"back", [
		[330, 40, 245, 14, 150, 40, 90, 120, 72, 215, 92, 290, 150, 350, 240, 392, 340, 402, 440, 390, 530, 345, 582, 270, 580, 195, 535, 110, 440, 40, 330, 40]], [
		[330, 44, 230, 90, 160, 190, 160, 330],
		[330, 44, 290, 130, 262, 250, 280, 380],
		[330, 44, 380, 130, 420, 250, 400, 380],
		[330, 44, 450, 100, 520, 200, 510, 330]])
	shape(&"nape", [
		[330, 60, 150, 80, 96, 200, 120, 330, 190, 410, 330, 440, 470, 400, 556, 320, 560, 180, 480, 80, 330, 60]], [], HAIR_BEHIND)
	# Three tufts that never lie down, like ears.
	shape(&"tuftNear", [[128, 46, 88, 62, 38, 38], [38, 38, 36, 100, 78, 138], [78, 138, 110, 100, 128, 46]])
	shape(&"tuftTop", [[318, 46, 322, 24, 290, 8], [290, 8, 340, 10, 350, 32, 338, 48], [338, 48, 318, 46]])
	shape(&"tuftFar", [[410, 46, 452, 46, 500, 24], [500, 24, 492, 58, 466, 84], [466, 84, 430, 70, 410, 46]])
	shape(&"chest", [
		[285, 330, 268, 370, 262, 420, 282, 470, 285, 505], [285, 505, 400, 505], [400, 505, 398, 470, 405, 420, 392, 372, 378, 330], [378, 330, 285, 330]], [], DRESS)
	shape(&"skirt", [SKIRT], PLEATS_AT, DRESS, PLEATS)
	for i in REDRAWINGS:
		for named: StringName in [&"back", &"tuftNear", &"tuftTop", &"tuftFar", &"skirt"]:
			var shadow := Piece.new()
			shadow.line(edges[named][i], wide(PEN + 2.0 * edge), soft(), INK, true)
			pieces(named + &"Shadow").append(shadow)
		var ring := circle(wavers[i], detail)
		var ball := Piece.new()
		ball.area(ring, Geometry2D.triangulate_polygon(ring), HAIR_BEHIND)
		ball.line(ring, wide(FINE) / EYE_HALF.y, soft() / EYE_HALF.y, INK, true)
		pieces(&"eye").append(ball)
		var iris := Piece.new()
		iris.area(ring, Geometry2D.triangulate_polygon(ring), EYEBALL)
		iris.line(ring, wide(0.8) / IRIS, soft() / IRIS, INK, true)
		pieces(&"iris").append(iris)
		var brow := Piece.new()
		brow.line(smooth(PackedVector2Array([Vector2(-2.6, 0), Vector2(0, -0.2), Vector2(2.6, 0)]), detail), wide(0.9), soft(), INK)
		pieces(&"brow").append(brow)
	edges.clear()

const EYE_AT := Vector2(4.1, -8.9)
const EYE_HALF := Vector2(3.2, 2.2)
const IRIS := 1.65

# From the waist round the hem and back; and in chalk, as the walls are, for black on
# black would not show, the hem and the pleats.
const WAIST := 7.0 # px under her middle
const HEM := 13.0
const SKIRT: Array = [292, 478, 240, 500, 186, 532, 172, 550, 236, 560, 312, 567, 392, 569, 470, 558, 528, 524, 476, 496, 396, 478, 292, 478]
const PLEATS_AT: Array = [
	[186, 532, 172, 550, 236, 560, 312, 567, 392, 569, 470, 558, 528, 524],
	[282, 488, 254, 526, 236, 560], [318, 486, 312, 526, 312, 567], [356, 486, 376, 526, 392, 569], [396, 488, 440, 522, 470, 558],
]

# While they are made: the edge of each shape, a redrawing each.
var edges: Dictionary[StringName, Array] = {}

func pieces(named: StringName) -> Array:
	return shapes.get_or_add(named, [])

## `outline`: runs of x, y, x, y..., smooth along each and sharp where two meet; painted
## with `ink`, and `lines` drawn on it.
func shape(named: StringName, outline: Array, lines: Array = [], ink := HAIR, lineInk := FAINT) -> void:
	edges[named] = []
	var triangles := PackedInt32Array()
	for i in REDRAWINGS:
		var around_ := PackedVector2Array()
		for run: Array in outline:
			var part := smooth(wavering(traced(run), i), detail)
			around_.append_array(part if around_.is_empty() else part.slice(1))
		if around_[0].distance_to(around_[-1]) < 0.01:
			around_.remove_at(around_.size() - 1)
		if triangles.is_empty():
			triangles = Geometry2D.triangulate_polygon(around_)
			assert(!triangles.is_empty(), "%s crosses itself" % named)
		var piece := Piece.new()
		piece.area(around_, triangles, ink)
		piece.line(around_, wide(PEN), soft(), INK, true)
		for line: Array in lines:
			piece.line(smooth(wavering(traced(line), i), detail), wide(FINE), soft(), lineInk)
		pieces(named).append(piece)
		edges[named].append(around_)

static func smooth(points: PackedVector2Array, parts: int) -> PackedVector2Array:
	return PenStrokes.smooth(points, parts)

## A ring 1 px across its half, not quite round.
static func circle(waver: PackedFloat32Array, parts: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 8:
		points.append(Vector2.from_angle(TAU * i / 8.0) * (1.0 + waver[i] * 0.12))
	points.append(points[0])
	points = smooth(points, parts)
	points.remove_at(points.size() - 1)
	return points

static func traced(run: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, run.size(), 2):
		points.append(on(run[i] as float, run[i + 1] as float))
	return points

## The ends stay: another run begins there.
func wavering(points: PackedVector2Array, which: int) -> PackedVector2Array:
	for i in range(1, points.size() - 1):
		points[i] += Vector2(wavers[which][i * 2 % 64], wavers[which][(i * 2 + 1) % 64])
	return points


func makeLocks() -> void:
	# From the root down, and how wide at each point. The first are the furthest back.
	lock([528, 340, 552, 415, 584, 480, 622, 530, 664, 568], [54, 54, 42, 24, 0], true)
	lock([165, 318, 164, 415, 142, 490, 92, 522, 46, 506, 27, 468, 46, 444, 68, 458], [30, 38, 36, 24, 16, 11, 8, 0], true)
	lock([225, 360, 206, 430, 196, 490, 204, 560], [48, 50, 36, 0], true)
	lock([462, 316, 440, 400, 456, 480, 500, 548], [50, 54, 46, 0], false)
	lock([430, 306, 388, 380, 346, 455, 362, 530, 420, 592], [40, 52, 62, 52, 0], false)
	lock([478, 66, 548, 72, 590, 116, 600, 180, 648, 206], [22, 34, 30, 18, 0], true, HAIR)
	lock([526, 296, 502, 372, 470, 428, 482, 478], [96, 84, 60, 0], false, -1, &"side")
	lock([206, 296, 254, 378, 272, 450, 240, 526], [96, 76, 58, 0], false, -1, &"near")

## `from`: the shape it goes on from, drawn with it.
func lock(line: Array, widths: Array, behind: bool, tone := -1, from := &"") -> void:
	var made := Lock.new()
	var points := traced(line)
	made.root = points[0]
	made.behind = behind
	made.from = from
	made.tone = tone if tone >= 0 else HAIR_BEHIND if behind else HAIR
	for i in points.size():
		made.falls.append(points[i] - points[maxi(i - 1, 0)])
	for which in REDRAWINGS:
		var halves := PackedFloat32Array()
		for i in (points.size() - 1) * lockDetail() + 1:
			var at := mini(i / lockDetail(), points.size() - 2)
			var along := float(i) / lockDetail() - at
			halves.append(lerpf(widths[at] as float, widths[at + 1] as float, along) * SCALE / 2.0 + lerpf(wavers[which][at], wavers[which][at + 1], along) * 0.8)
		halves[-1] = 0.0
		made.halves.append(halves)
	made.points = points
	made.before = points.duplicate()
	locks.append(made)

func lockDetail() -> int:
	return maxi(detail - 2, 2)

# --- Where they are ----------------------------------------------------------

## After a change of the pose.
func place() -> void:
	var side := -1.0 if look < 0.0 else 1.0
	var thin := lerpf(0.66, 1.0, absf(look))
	var tall := 1.0 + stretch
	whole = Transform2D(pose[ROLL], Vector2.ZERO) * Transform2D(Vector2(1.0 / sqrt(tall), 0), Vector2(0, tall), Vector2(0, GROUND * (1.0 - tall)))
	whole = Transform2D(Vector2(side * thin, 0), Vector2(0, 1), Vector2.ZERO) * whole
	body = whole * around(HIP, pose[LEAN], Vector2(0, pose[LIFT]))
	head = body * around(NECK, pose[HEAD_TILT], Vector2(pose[HEAD_X], pose[HEAD_Y]))

static func around(pivot: Vector2, angle: float, moved: Vector2) -> Transform2D:
	return Transform2D(angle, pivot + moved) * Transform2D(0.0, -pivot)

## The hair, a physics tick later. `wind`, px a tick a tick, is what blows it.
## `floor_`: how far down it may hang.
func blow(wind: Vector2, floor_ := INF) -> void:
	# It hangs more than it turns with the head.
	var hang := Transform2D((head.y.angle() - PI / 2.0) * 0.5, Vector2.ZERO) * Transform2D(Vector2(-1.0 if look < 0.0 else 1.0, 0), Vector2(0, 1), Vector2.ZERO)
	for each in locks:
		each.points[0] = head * each.root
		var last := each.points.size() - 1
		for i in range(1, last + 1):
			var loose := float(i) / last
			var fall := hang * each.falls[i]
			var spot := each.points[i]
			var goal := each.points[i - 1] + fall
			var next := spot + (spot - each.before[i]) * 0.8 + wind * loose + (goal - spot) * lerpf(0.42, 0.13, loose)
			next = each.points[i - 1] + (next - each.points[i - 1]).limit_length(fall.length() * 1.08)
			next.y = minf(next.y, floor_)
			each.before[i] = spot
			each.points[i] = next

## The hair at rest at once, as she is now.
func settle() -> void:
	for each in locks:
		each.points[0] = head * each.root
		for i in range(1, each.points.size()):
			each.points[i] = each.points[i - 1] + whole.basis_xform(each.falls[i])
		each.before = each.points.duplicate()

## The same pose and hair as another one.
func copy(other: RefCounted) -> void:
	pose = (other.get("pose") as PackedFloat32Array).duplicate()
	look = other.get("look")
	stretch = other.get("stretch")
	light = other.get("light")
	place()
	var from: Array = other.get("locks")
	for i in locks.size():
		locks[i].points = ((from[i] as Lock).points).duplicate()
		locks[i].before = ((from[i] as Lock).before).duplicate()

# --- Drawing -----------------------------------------------------------------

func palette() -> PackedColorArray:
	var colors := PackedColorArray()
	for ink in INK + 1:
		var grey := lerpf(DARK[ink], LIT[ink], light)
		var tint := SKIN_TINT if ink == SKIN else EYE_TINT if ink == EYEBALL else Color.WHITE
		colors.append(Color(grey * tint.r, grey * tint.g, grey * tint.b))
	colors.append(Color(0.0, 0.0, 0.0, FAINT_ALPHA))
	return colors

## Every order her strokes come in, worked out now rather than in the middle of play.
func prepare() -> void:
	var was := [look, pose[HAND_AY]]
	for side: float in [0.0, 1.0]:
		for hand: float in [8.5, 0.0, -6.0]:
			look = side
			pose[HAND_AY] = hand
			gather()
	look = was[0]
	pose[HAND_AY] = was[1]

func drawOn(item: CanvasItem) -> void:
	gather()
	strokes.drawOn(item, palette(), Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2.ZERO))

func gather() -> void:
	var isTurned := absf(look) < 0.45
	# Down at her side an arm is under her hair; held out, over it; at her face, over all.
	var isOut := pose[HAND_AY] < 7.0
	var isUp := pose[HAND_AY] < -4.0
	strokes.begin(int(isTurned) + 2 * int(isOut) + 4 * int(isUp))

	var strands: Array[PackedVector2Array] = []
	for each in locks:
		strands.append(smooth(each.points, lockDetail()))
	var limbs: Array[PackedVector2Array] = [leg(false), leg(true), arm(false), arm(true)]
	var strandWays: Array[PackedVector2Array] = []
	for strand in strands:
		strandWays.append(PenStrokes.across(strand))
	var limbWays: Array[PackedVector2Array] = []
	for line in limbs:
		limbWays.append(PenStrokes.across(line))
	var up := pose[TUFTS]
	var tufts: Dictionary[StringName, Transform2D] = {
		&"tuftNear": head * around(on(100, 92), -up, Vector2.ZERO),
		&"tuftTop": head * around(on(330, 46), up * 0.5, Vector2.ZERO),
		&"tuftFar": head * around(on(440, 62), up, Vector2.ZERO),
	}
	# From the waist down, the hem swings, rises and widens.
	var drop := HEM - WAIST
	var skirt := body * Transform2D(Vector2(1.0 + pose[BILLOW] * 0.04, 0), Vector2(pose[SWING] / drop, 1.0 - pose[BILLOW] / drop), Vector2(-WAIST * pose[SWING] / drop, WAIST * pose[BILLOW] / drop))

	# Black all around her, under everything.
	var around_ := wide(HAIR_PEN / 2.0 + edge)
	for i in locks.size():
		strokes.shadow(strands[i], strandWays[i], locks[i].halves[redrawing], INK, around_, soft())
	for i in 4:
		strokes.shadow(limbs[i], limbWays[i], limbHalves(i), INK, around_, soft())
	put(&"skirtShadow", skirt)
	put(&"backShadow", head)
	for named: StringName in tufts:
		put(named + &"Shadow", tufts[named])

	for i in locks.size():
		if locks[i].behind:
			putLock(locks[i], strands[i], strandWays[i])
	put(&"nape", head)
	for i in 3: # the legs and the far arm
		putLimb(limbs[i], limbWays[i], i)
	put(&"chest", body)
	put(&"skirt", skirt)
	if !isOut:
		putLimb(limbs[3], limbWays[3], 3)
	for i in locks.size():
		if !locks[i].behind && (isTurned || locks[i].from == &""):
			putLock(locks[i], strands[i], strandWays[i])
	if isOut && !isUp:
		putLimb(limbs[3], limbWays[3], 3)
	for named: StringName in tufts:
		put(named, tufts[named])
	if isTurned:
		put(&"back", head)
	else:
		put(&"side", head)
		putLocksFrom(&"side", strands, strandWays)
		put(&"face", head)
		putFace()
		put(&"near", head)
		putLocksFrom(&"near", strands, strandWays)
		put(&"far", head)
		if isUp:
			putLimb(limbs[2], limbWays[2], 2)
			putLimb(limbs[3], limbWays[3], 3)

func put(named: StringName, at: Transform2D) -> void:
	strokes.put(shapes[named][redrawing] as Piece, at)

func putLock(which: Lock, strand: PackedVector2Array, ways: PackedVector2Array) -> void:
	strokes.ribbon(strand, ways, which.halves[redrawing], which.tone, INK, wide(HAIR_PEN), soft(), thinnest)

func putLocksFrom(named: StringName, strands: Array[PackedVector2Array], strandWays: Array[PackedVector2Array]) -> void:
	for i in locks.size():
		if locks[i].from == named:
			putLock(locks[i], strands[i], strandWays[i])

# --- Arms and legs

const LIMB := 3 # points between two joints
static var legHalves := along([2.8, 2.5, 0.6])
static var armHalves := along([1.6, 1.5, 1.1])

static func along(joints: Array[float]) -> PackedFloat32Array:
	var halves := PackedFloat32Array()
	for i in 2 * LIMB + 1:
		var at := mini(i / LIMB, 1)
		halves.append(lerpf(joints[at], joints[at + 1], float(i) / LIMB - at))
	return halves

func limbHalves(which: int) -> PackedFloat32Array:
	return legHalves if which < 2 else armHalves

func putLimb(line: PackedVector2Array, ways: PackedVector2Array, which: int) -> void:
	strokes.ribbon(line, ways, limbHalves(which), SKIN, INK, wide(PEN), soft())

## From the hip, which leans with her, to a pointed foot, which stands on the ground.
func leg(near: bool) -> PackedVector2Array:
	var hip := whole.affine_inverse() * (body * (HIP + Vector2(3.4 if near else -3.4, -0.5)))
	var foot := Vector2(pose[FOOT_AX if near else FOOT_BX], GROUND + pose[FOOT_AY if near else FOOT_BY])
	return limb(whole, hip, foot, LEG, 1.0)

func arm(near: bool) -> PackedVector2Array:
	var shoulder := Vector2(4.8, 1.5) if near else Vector2(-2.5, 1.5)
	var hand := shoulder + Vector2(pose[HAND_AX if near else HAND_BX], pose[HAND_AY if near else HAND_BY])
	# Elbows back, or out when both hands go to her face.
	var isUp := !near && pose[HAND_BY] < -4.0
	return limb(body, shoulder, hand, ARM, 1.0 if isUp else -1.0)

## `bend`: which way its joint goes when it is not stretched out, 1 forward.
func limb(at: Transform2D, from: Vector2, to: Vector2, long: float, bend: float) -> PackedVector2Array:
	var way := (to - from).limit_length(long)
	var out := sqrt(maxf(long * long - way.length_squared(), 0.0)) / 2.0
	var joint := from + way / 2.0 + way.normalized().orthogonal() * out * bend
	return smooth(at * PackedVector2Array([from, joint, from + way]), LIMB)

# --- Her face

func putFace() -> void:
	var open := pose[EYE]
	# Shut, there is no eye, but it keeps its place among the strokes.
	var ball := EYE_HALF * Vector2(1.0, open) if open > 0.2 else Vector2.ZERO
	var iris := Vector2(IRIS, minf(IRIS * 1.08, ball.y)) if open > 0.2 else Vector2.ZERO
	put(&"eye", head * Transform2D(Vector2(ball.x, 0), Vector2(0, ball.y), EYE_AT))
	put(&"iris", head * Transform2D(Vector2(iris.x, 0), Vector2(0, iris.y), EYE_AT + Vector2(0.5 + pose[GLANCE] * 1.4, 0.1)))
	# The lid, heavy; shut, it is all there is.
	var lid := EYE_AT + Vector2(0.0, 0.6 - 0.6 * open)
	var high := lerpf(-0.9, EYE_HALF.y, open)
	putLine([lid + Vector2(-3.7, 0.1), lid + Vector2(-0.2, -high), lid + Vector2(3.6, 0.3)], 0.75)
	put(&"brow", head * Transform2D(Vector2(1, -pose[BROW] / 2.6), Vector2(0, 1), EYE_AT + Vector2(0.0, -4.0 - 0.8 * open)))
	var mouth := pose[MOUTH]
	putLine([Vector2(3.0 + 0.4 * mouth, -4.3), Vector2(4.0, -4.3), Vector2(5.0 - 0.4 * mouth, -4.3)], 0.45 + 0.85 * mouth)

## A line of the pen, thinner where it begins.
func putLine(line: Array[Vector2], half: float) -> void:
	var drawn := smooth(head * PackedVector2Array(line), 3)
	strokes.shadow(drawn, PenStrokes.across(drawn), PackedFloat32Array([-0.6 * wide(half), 0, 0, 0, 0, 0, 0]), INK, wide(half), soft())
