extends Node2D
## What the player looks like when hurt, drawn as pen strokes at run time: flames
## and smoke while burning, a jagged star and a jolt of the camera for a bite, the
## head scribbled over when nearly dead, and strokes where the player dies and
## comes back. It only listens to the player and changes nothing of the game.
##
## It runs in physics ticks, as the burning does: the same at any frame rate, and
## still while the game is paused. It shines on nothing (see light_meter.gd): it is
## drawn unshaded. White with a black edge shows on black and in a grey light.
##
## This node draws behind the player's sprite, and $Front in front of it.

# Burning. How strong, 0 to 1, by the light (from the dimmest that burns to the
# brightest) and by the health lost.
const BURN_DIM := 0.35
const BURN_LOW_HEALTH := 0.45 # more, near death
const FLAMES := 6
const FLAME_SHORT := 14.0
const FLAME_TALL := 48.0
const FLAME_PARTS := 4 # of a tongue, up to its tip
const REDRAWN := 6 # ticks between two drawings of the flames
const SMOKE_EVERY := 6.0 # ticks, at full strength
const SHIVER := 1.6 # px, at full strength

# Nearly dead: below this part of the health, strokes cover the head.
const SCRIBBLE_BELOW := 0.5
const SCRIBBLES := 9
const PALE := Color(0.45, 0.45, 0.45) # their colour in the dark

# A bite.
const HIT_TICKS := 14
const FLASH_TICKS := 5 # the player all black, in the star
const STAR := 50.0 # px, to its longest tips
const HIT_STROKES := 12
const SHAKE := 6.0 # px
const SHAKE_TICKS := 15
const SHAKE_SWINGS := 2.5
# Ticks between two stars, however many bite: never over 3 flashes a second.
const FLASH_GAP := 21

# Death, and coming back.
const DEATH_STROKES := 8
const DEATH_TICKS := 26

# The player's drawing (figure.gd): only its position and modulate are touched, and it
# says how far its head is from HEAD, where it is at rest and how big, half across.
const BODY := ^"Figure"
const HEAD := Vector2(0, -9)
const HEAD_SIZE := Vector2(18, 13)
const MOST_MARKS := 60

## A stroke on its own, in the world.
class Mark:
	var points: PackedVector2Array # around `place`
	var place: Vector2
	var speed: Vector2 # px a tick
	var drag := 1.0
	var width := 2.0
	var ink := false # all black: smoke
	var ofDeath := false
	var age := 0
	var life := 20

@onready var player: CharacterBody2D = get_parent()
@onready var body: Node2D = player.get_node(BODY)
@onready var rest := body.position
@onready var front: Node2D = $Front

## How strongly the player burns, 0 to 1: 0 exactly while nothing burns.
var burning := 0.0
## Ticks left of a bite's star.
var hitLeft := 0
var sinceStar := FLASH_GAP
var shakeLeft := 0
var shakeWay := Vector2.ZERO
var marks: Array[Mark] = []

var random := RandomNumberGenerator.new()
var tick := 0
var smokeDue := 0.0
var flames: Array[PackedVector2Array] = []
var flameTriangles := PackedInt32Array()
var star := PackedVector2Array()
var scribbles: Array[PackedVector2Array] = []
var scribblesShown := 0
var wasShown := false

func _ready() -> void:
	random.seed = 69
	makeScribbles()
	for i in FLAME_PARTS:
		var across := 2 * FLAME_PARTS - i
		flameTriangles.append_array([i, i + 1, across, i + 1, across - 1, across])
	player.connect("bitten", hit)
	player.connect("died", die)
	player.connect("cameBack", comeBack)
	draw.connect(drawBehind)
	front.draw.connect(drawInFront)

func _exit_tree() -> void:
	shake(0)

# After the player's own tick, being its child: the light is this tick's.
func _physics_process(_delta: float) -> void:
	tick += 1
	sinceStar += 1
	burn()
	hitLeft = maxi(hitLeft - 1, 0)
	if shakeLeft > 0:
		shake(shakeLeft - 1)
	for mark in marks:
		mark.age += 1
		mark.place += mark.speed
		mark.speed *= mark.drag
	marks = marks.filter(func(mark: Mark) -> bool: return mark.age < mark.life)
	var hurt := inverse_lerp(SCRIBBLE_BELOW, 0.0, healthLeft())
	scribblesShown = clampi(ceili(hurt * SCRIBBLES), 0, SCRIBBLES)
	dress()
	show_()

func healthLeft() -> float:
	return (player.get("health") as float) / (player.get("maxHealth") as float)

func burn() -> void:
	if !player.get("isLit"):
		burning = 0.0
		return
	var light := inverse_lerp(0.5, 1.0, player.get("luminance") as float)
	var lost := 1.0 - healthLeft()
	burning = clampf(lerpf(BURN_DIM, 1.0 - BURN_LOW_HEALTH, light) + BURN_LOW_HEALTH * lost * lost, 0.0, 1.0)
	if tick % REDRAWN == 0 || flames.is_empty():
		makeFlames()
	smokeDue += burning / SMOKE_EVERY
	while smokeDue >= 1.0:
		smokeDue -= 1.0
		makeSmoke()

## The player's own sprite: shivering as it burns, all black for a bite.
func dress() -> void:
	body.position = rest
	if burning > 0.0:
		body.position.x += SHIVER * burning * (1.0 if tick / 2 % 2 == 0 else -1.0)
	body.modulate = Color.BLACK if hitLeft > HIT_TICKS - FLASH_TICKS else Color.WHITE

func show_() -> void:
	var shown := isShowing()
	if shown || wasShown:
		queue_redraw()
		front.queue_redraw()
	wasShown = shown

## Whether anything at all is drawn.
func isShowing() -> bool:
	return burning > 0.0 || hitLeft > 0 || scribblesShown > 0 || !marks.is_empty()

func hit(from: Vector2) -> void:
	var way := from.direction_to(player.global_position)
	# Bitten again at once, everything shows but another flash.
	if sinceStar >= FLASH_GAP:
		sinceStar = 0
		hitLeft = HIT_TICKS
		makeStar()
	shakeWay = Vector2(-1.0 if way.x < 0.0 else 1.0, 0.35)
	shake(SHAKE_TICKS)
	var contact := from.lerp(player.global_position, 0.5)
	for i in HIT_STROKES:
		var out := Vector2.from_angle(TAU * (i + random.randf_range(-0.3, 0.3)) / HIT_STROKES)
		var mark := stroke(contact + out * 14.0, out, random.randf_range(12.0, 24.0))
		mark.speed = out * random.randf_range(5.0, 9.0) + way * 2.0
		mark.drag = 0.86
		mark.life = random.randi_range(14, 22)
		mark.width = 3.0
		add(mark)
	dress()
	show_()

## The scribble she is comes undone where she stood.
func die() -> void:
	for line in scribbles:
		var mark := Mark.new()
		mark.points = line
		var out := Vector2.from_angle(random.randf() * TAU)
		mark.place = player.global_position
		mark.speed = Vector2(out.x * 2.5, -absf(out.y) * 2.5 - 0.5)
		mark.drag = 0.94
		mark.life = random.randi_range(DEATH_TICKS - 8, DEATH_TICKS)
		mark.ofDeath = true
		add(mark)
	for i in DEATH_STROKES:
		var out := Vector2.from_angle(TAU * i / DEATH_STROKES)
		var mark := stroke(player.global_position + out * HEAD_SIZE, out, random.randf_range(10.0, 18.0))
		mark.speed = out * random.randf_range(2.5, 4.0)
		mark.drag = 0.93
		mark.life = random.randi_range(DEATH_TICKS - 12, DEATH_TICKS - 4)
		mark.width = 3.0
		mark.ofDeath = true
		add(mark)

## At the checkpoint, dead or not: all that belongs to the place left is gone. Only
## the strokes of a death end by themselves.
func comeBack() -> void:
	burning = 0.0
	hitLeft = 0
	smokeDue = 0.0
	scribblesShown = 0
	shake(0)
	marks = marks.filter(func(mark: Mark) -> bool: return mark.ofDeath)
	dress()
	queue_redraw()
	front.queue_redraw()
	wasShown = true

func shake(left: int) -> void:
	if shakeLeft == 0 && left == 0:
		return
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	shakeLeft = left
	if camera == null:
		return
	var part := float(left) / SHAKE_TICKS
	camera.offset = shakeWay * SHAKE * part * part * cos((1.0 - part) * TAU * SHAKE_SWINGS)

# --- The shapes

func stroke(place: Vector2, along: Vector2, long: float) -> Mark:
	var mark := Mark.new()
	mark.place = place
	var side := along.orthogonal()
	for i in 4:
		mark.points.append(along * long * (i / 3.0 - 0.5) + side * random.randf_range(-1.5, 1.5))
	return mark

func add(mark: Mark) -> void:
	marks.append(mark)
	if marks.size() > MOST_MARKS:
		marks.pop_front()

## A curl of black, rising from the head.
func makeSmoke() -> void:
	var mark := Mark.new()
	mark.place = player.global_position + headNow() + Vector2(random.randf_range(-1.0, 1.0) * HEAD_SIZE.x, -HEAD_SIZE.y - 14.0 * burning)
	var size := random.randf_range(4.0, 8.0)
	var turn := random.randf() * TAU
	for i in 14:
		mark.points.append(Vector2.from_angle(turn + i * 0.6) * size * (1.0 - i * 0.055))
	mark.speed = Vector2(random.randf_range(-0.5, 0.5), random.randf_range(-2.2, -1.4))
	mark.ink = true
	mark.width = 2.5
	mark.life = random.randi_range(26, 40)
	add(mark)

## Tongues around the head, licking up and all swaying one way, blown back by
## moving. Each is its left side, its tip and its right side.
func makeFlames() -> void:
	flames.clear()
	var blown := clampf(-player.velocity.x / 300.0, -1.0, 1.0) * 0.9 + 0.3 * sin(tick * 0.06)
	var tall := lerpf(FLAME_SHORT, FLAME_TALL, burning)
	for i in FLAMES:
		var across := (i + random.randf_range(-0.25, 0.25)) / (FLAMES - 1.0) * 2.0 - 1.0
		var root := headNow() + Vector2.from_angle(-PI / 2 + across * 1.45) * HEAD_SIZE * 0.95
		var high := tall * random.randf_range(0.55, 1.2) * (1.0 - 0.6 * absf(across))
		var wide := random.randf_range(7.0, 10.0)
		var turn := random.randf() * TAU
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for j in FLAME_PARTS:
			var up := float(j) / FLAME_PARTS
			var middle := root + Vector2((across * 0.45 + blown) * high * up * up + sin(turn + up * 4.0) * high * 0.1 * up, 2.0 - high * up)
			var half := wide * pow(1.0 - up, 0.8)
			left.append(middle - Vector2(half, 0))
			right.append(middle + Vector2(half, 0))
		left.append(root + Vector2((across * 0.45 + blown) * high + sin(turn + 4.0) * high * 0.1, 2.0 - high))
		right.reverse()
		flames.append(left + right)

func makeStar() -> void:
	star.clear()
	var tips := 11
	for i in tips * 2:
		var far := STAR * random.randf_range(0.75, 1.0) if i % 2 == 0 else STAR * random.randf_range(0.42, 0.52)
		star.append(Vector2.from_angle(TAU * (i + random.randf_range(-0.25, 0.25)) / (tips * 2)) * far)

## To and fro across the head at every slant, a little past its edge.
func makeScribbles() -> void:
	for i in SCRIBBLES:
		var line := PackedVector2Array()
		# In steps of 4, which 9 doesn't divide by: all over the head from the first ones.
		var row := i * 4 % SCRIBBLES
		var slant := random.randf_range(-0.55, 0.35)
		for j in 5:
			var down := clampf((row + j * 0.5) / SCRIBBLES * 1.8 - 0.9 + random.randf_range(-0.1, 0.1), -0.9, 0.9)
			var wide := sqrt(1.0 - down * down) * random.randf_range(0.8, 1.2) * (1.0 if (i + j) % 2 == 0 else -1.0)
			line.append(HEAD + (Vector2(wide, down) * HEAD_SIZE).rotated(slant))
		scribbles.append(line)

# --- Drawing. Marks stay where they are in the world, however the player moves
# or turns.

func drawBehind() -> void:
	draw_set_transform_matrix(upright())
	if burning > 0.0:
		for flame in flames:
			# Its own triangles: Godot fails to make them for a tongue that folds.
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), flameTriangles, flame, [Color.WHITE])
			draw_polyline(flame, Color.BLACK, 2.0, true)
	if hitLeft > 0:
		var grown := 1.0 - 0.6 * pow(1.0 - float(hitLeft) / HIT_TICKS, 3.0)
		var shape := PackedVector2Array()
		for tip in star:
			shape.append(tip * grown)
		draw_colored_polygon(shape, Color.WHITE)
		shape.append(shape[0])
		draw_polyline(shape, Color.BLACK, 3.0, true)

func drawInFront() -> void:
	front.draw_set_transform_matrix(upright().translated_local(headNow() - HEAD))
	# Black on the lit player, pale on the dark one.
	var pen := Color.BLACK if player.get("isLit") else PALE
	var pieces := PackedVector2Array()
	for i in scribblesShown:
		for j in scribbles[i].size() - 1:
			pieces.append(scribbles[i][j])
			pieces.append(scribbles[i][j + 1])
	if !pieces.is_empty():
		front.draw_multiline(pieces, pen, 1.8, true)
	front.draw_set_transform_matrix(player.global_transform.affine_inverse())
	for mark in marks:
		# They get shorter and thinner, and are gone.
		var left := 1.0 - float(mark.age) / mark.life
		var points := PackedVector2Array()
		for point in mark.points:
			points.append(mark.place + point * (minf(left * 1.6, 1.0) if !mark.ink else 1.0 + (1.0 - left) * 0.8))
		var width := maxf(mark.width * minf(left * 2.0, 1.0), 0.8)
		if !mark.ink:
			front.draw_polyline(points, Color.BLACK, width + 2.5, true)
		front.draw_polyline(points, Color.BLACK if mark.ink else Color.WHITE, width, true)

## Around the player, whichever way it faces.
func upright() -> Transform2D:
	return player.global_transform.affine_inverse() * Transform2D(0.0, player.global_position)

func headNow() -> Vector2:
	return HEAD + (body.call("headMoved") as Vector2)
