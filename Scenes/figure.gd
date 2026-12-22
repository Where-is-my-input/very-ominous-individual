extends Node2D
## The main character: she follows what the player does (its speed, the floor, a
## dash, a box, a bite, the light) and changes nothing of it. figure_drawing.gd
## draws her; here are the poses and when each one is.
##
## It runs in physics ticks: the same at any frame rate, and still while the game is
## paused. She is drawn unlit, as bright as the light at the player's middle, which is
## what burns: she is white exactly while she burns.

const Drawing := preload("res://Scenes/figure_drawing.gd")

enum Doing { STAND, RUN, RISE, FALL, LAND, DASH, PULL, BITTEN, APPEAR }
enum Holding { NOTHING, REACHING, BOX }

# How long each lasts, in ticks. None of them holds the player back.
const LAND_TICKS := 9
const PULL_TICKS := 16
const BITTEN_TICKS := 14
const APPEAR_TICKS := 20
const FALLEN_TICKS := 34
const AIR_TICKS := 2 # off the floor for less is a seam or a step
const HARD_FALL := 180.0 # px a second: less is no landing

const DRAWN_EVERY := 2 # ticks between two drawings
const DRAWN_STANDING := 4
const REDRAWN := 9 # ticks between two redrawings of the lines
const TURN := 0.36 # a tick, of the 2 from one side to the other
const STRIDE := 72.0 # px she runs in two steps
const STEP := 8.5 # px a foot goes ahead of her, and behind
const STEP_UP := 7.0
const WIND := Vector2(0.0030, 0.0016) # on the hair, for each px a second
const FASTEST := 900.0
const DIM := 0.45 # how light she gets where it does not burn yet
const BREEZE := 0.07 # px a tick a tick
const BREATH := 130.0 # ticks
const STARE := 420 # ticks standing, before she does

# What each pose changes of Drawing.STANDING.
const POSES: Dictionary[Doing, Dictionary] = {
	Doing.STAND: {},
	Doing.RUN: {
		Drawing.LEAN: 0.24, Drawing.HEAD_X: 1.2, Drawing.HEAD_TILT: -0.1, Drawing.SWING: -3.0, Drawing.BILLOW: 1.0,
		Drawing.HAND_AX: -4.0, Drawing.HAND_AY: 7.5, Drawing.HAND_BX: -7.0, Drawing.HAND_BY: 5.0, Drawing.TUFTS: -0.15},
	Doing.RISE: {
		Drawing.LEAN: 0.1, Drawing.HEAD_Y: 0.6, Drawing.HEAD_TILT: -0.14, Drawing.BILLOW: 1.0,
		Drawing.FOOT_AX: 3.0, Drawing.FOOT_AY: -0.5, Drawing.FOOT_BX: -6.5, Drawing.FOOT_BY: -2.0,
		Drawing.HAND_AX: 3.0, Drawing.HAND_AY: 8.0, Drawing.HAND_BX: -5.5, Drawing.HAND_BY: 7.0, Drawing.TUFTS: -0.45},
	Doing.FALL: {
		Drawing.LEAN: -0.06, Drawing.HEAD_Y: -0.6, Drawing.HEAD_TILT: 0.1, Drawing.BILLOW: 2.6,
		Drawing.FOOT_AX: 4.0, Drawing.FOOT_AY: -2.0, Drawing.FOOT_BX: -3.0, Drawing.FOOT_BY: -4.5,
		Drawing.HAND_AX: 10.3, Drawing.HAND_AY: -1.5, Drawing.HAND_BX: -10.0, Drawing.HAND_BY: -1.0,
		Drawing.EYE: 1.3, Drawing.BROW: -0.6, Drawing.MOUTH: 0.5, Drawing.TUFTS: 0.5},
	Doing.LAND: {
		Drawing.LIFT: 3.0, Drawing.LEAN: 0.16, Drawing.HEAD_Y: 1.2, Drawing.HEAD_TILT: 0.12,
		Drawing.FOOT_AX: 5.5, Drawing.FOOT_BX: -5.5, Drawing.HAND_AX: 6.0, Drawing.HAND_AY: 5.0,
		Drawing.HAND_BX: -7.0, Drawing.HAND_BY: 4.0, Drawing.EYE: 0.45, Drawing.TUFTS: -0.3},
	Doing.DASH: {
		Drawing.ROLL: 1.0, Drawing.HEAD_TILT: -0.5, Drawing.HEAD_Y: -1.0, Drawing.SWING: 0.0, Drawing.BILLOW: -1.5,
		Drawing.FOOT_AX: 1.5, Drawing.FOOT_AY: 0.5, Drawing.FOOT_BX: -2.5, Drawing.FOOT_BY: -2.0,
		Drawing.HAND_AX: -3.0, Drawing.HAND_AY: 9.0, Drawing.HAND_BX: -5.0, Drawing.HAND_BY: 8.0,
		Drawing.EYE: 0.55, Drawing.BROW: 0.7, Drawing.TUFTS: -0.6},
	Doing.PULL: {
		Drawing.LEAN: 0.3, Drawing.HEAD_X: 1.0, Drawing.HAND_AX: 10.5, Drawing.HAND_AY: -1.5,
		Drawing.FOOT_AX: 5.0, Drawing.FOOT_BX: -5.0, Drawing.BROW: 0.6, Drawing.EYE: 0.8},
	Doing.BITTEN: {
		Drawing.LEAN: -0.36, Drawing.HEAD_TILT: -0.24, Drawing.FOOT_AX: 6.0, Drawing.FOOT_AY: -3.0, Drawing.FOOT_BX: -1.0,
		Drawing.HAND_AX: 10.0, Drawing.HAND_AY: -3.0, Drawing.HAND_BX: -9.0, Drawing.HAND_BY: -2.0,
		Drawing.EYE: 1.4, Drawing.BROW: -1.0, Drawing.MOUTH: 1.0, Drawing.TUFTS: 0.7},
	Doing.APPEAR: {
		Drawing.LIFT: 4.0, Drawing.HEAD_Y: 1.5, Drawing.HEAD_TILT: 0.3, Drawing.EYE: 0.0, Drawing.TUFTS: -0.6},
}
# The lever's second half: down, with her weight.
const PULLED: Dictionary[int, float] = {
	Drawing.LIFT: 2.0, Drawing.LEAN: -0.16, Drawing.HAND_AX: 8.5, Drawing.HAND_AY: 5.5, Drawing.EYE: 0.4}
const FALLEN: Dictionary[int, float] = {
	Drawing.LIFT: 6.5, Drawing.LEAN: 0.9, Drawing.HEAD_TILT: 0.5, Drawing.HEAD_Y: 1.0, Drawing.EYE: 0.0, Drawing.TUFTS: -1.0,
	Drawing.FOOT_AX: 7.0, Drawing.FOOT_BX: -8.0, Drawing.HAND_AX: 6.0, Drawing.HAND_AY: 7.0, Drawing.HAND_BX: 2.0, Drawing.HAND_BY: 9.0}

@onready var player: CharacterBody2D = get_parent()
@onready var grab: CollisionShape2D = player.get_node("a2dGrab/csGrab")

## What she shows.
var doing := Doing.STAND
var holding := Holding.NOTHING
var drawing := Drawing.new()

var random := RandomNumberGenerator.new()
var tick := 0
var since := 0 # ticks doing it
var left: Dictionary[Doing, int] = {Doing.LAND: 0, Doing.PULL: 0, Doing.BITTEN: 0, Doing.APPEAR: 0}
var offFloor := 0
var fell := 0.0 # px a second, a tick ago
var pose := PackedFloat32Array(Drawing.STANDING) # before her steps
var strides := 0.0 # radians: a turn is two steps
var running := 0.0 # 0 to 1: how much of the pose is the run's
var bounce := 0.0 # how fast she is stretching
var blinkIn := 90
var glanceIn := 200
var glance := 0.0
var stood := 0

func _ready() -> void:
	random.seed = 69
	player.connect("bitten", func(_from: Vector2) -> void: left[Doing.BITTEN] = BITTEN_TICKS)
	player.connect("died", leaveRemains)
	player.connect("cameBack", appear)
	(player.get_node("a2dGrab") as Area2D).area_entered.connect(touch)

# After the player's own tick, being its child.
func _physics_process(_delta: float) -> void:
	tick += 1
	var was := doing
	look()
	since = since + 1 if doing == was else 0
	move()
	drawing.blow(wind(), Drawing.GROUND - 0.5 if offFloor == 0 else INF)
	for each in left:
		left[each] = maxi(left[each] - 1, 0)
	drawing.redrawing = tick / REDRAWN % Drawing.REDRAWINGS
	if tick % (DRAWN_STANDING if doing == Doing.STAND else DRAWN_EVERY) == 0 || doing != was:
		queue_redraw()

func _draw() -> void:
	# Upright: which way she looks is her own matter, and she turns round in it.
	draw_set_transform_matrix(Transform2D(Vector2(signf(player.global_transform.determinant()), 0), Vector2(0, 1), Vector2.ZERO))
	drawing.drawOn(self)

## How far her head is from where it is as she stands: what sits on it follows.
func headMoved() -> Vector2:
	var middle := Vector2(1.0, -9.0)
	return drawing.head * middle - middle * Vector2(signf(drawing.look), 1.0)

# --- What she does -----------------------------------------------------------

## What the player is at.
func look() -> void:
	var speed := player.velocity
	if player.is_on_floor():
		if offFloor > AIR_TICKS && fell > HARD_FALL:
			left[Doing.LAND] = LAND_TICKS
			bounce -= 0.09 * minf(fell / 600.0, 1.4)
		offFloor = 0
	else:
		offFloor += 1
	fell = speed.y
	holding = Holding.BOX if is_instance_valid(player.get("grabbedObject")) else Holding.NOTHING if grab.disabled else Holding.REACHING
	var isRising := speed.y < 0.0
	if left[Doing.APPEAR] > 0:
		doing = Doing.APPEAR
	elif left[Doing.BITTEN] > 0:
		doing = Doing.BITTEN
	elif player.get("isDashing"):
		doing = Doing.DASH
	elif left[Doing.PULL] > 0:
		doing = Doing.PULL
	elif offFloor > AIR_TICKS || (offFloor > 0 && isRising):
		if isRising && doing != Doing.RISE:
			bounce += 0.05
		doing = Doing.RISE if isRising else Doing.FALL
	elif left[Doing.LAND] > 0 && absf(speed.x) < 1.0:
		doing = Doing.LAND
	else:
		doing = Doing.RUN if absf(speed.x) > 1.0 else Doing.STAND

func touch(area: Area2D) -> void:
	if area.get_parent().scene_file_path == "res://Scenes/switch.tscn":
		left[Doing.PULL] = PULL_TICKS

func appear() -> void:
	for each in left:
		left[each] = 0
	left[Doing.APPEAR] = APPEAR_TICKS
	doing = Doing.APPEAR
	offFloor = 0
	fell = 0.0
	bounce = 0.0
	holding = Holding.NOTHING
	drawing.light = 0.0
	pose = posed(POSES[Doing.APPEAR])
	drawing.pose = pose.duplicate()
	drawing.stretch = -0.5
	drawing.place()
	drawing.settle()
	queue_redraw()

# --- Her pose ----------------------------------------------------------------

static func posed(changes: Dictionary) -> PackedFloat32Array:
	var made := PackedFloat32Array(Drawing.STANDING)
	change(made, changes)
	return made

static func change(goal: PackedFloat32Array, changes: Dictionary) -> void:
	for part: int in changes:
		goal[part] = changes[part]

func move() -> void:
	drawing.look = move_toward(drawing.look, player.get("facing") as float, TURN)
	var goal := posed(POSES[doing])
	if doing == Doing.PULL && since > 4:
		change(goal, PULLED)
	elif doing == Doing.DASH:
		goal[Drawing.ROLL] += 0.55 * (player.get("dashDirection") as Vector2).y
	elif doing == Doing.FALL:
		goal[Drawing.HAND_AY] += 2.0 * sin(tick * 0.7)
		goal[Drawing.HAND_BY] -= 2.0 * sin(tick * 0.7)
	idle(goal)
	hold(goal)
	suffer(goal)
	var quick := 0.62 if doing in [Doing.DASH, Doing.BITTEN, Doing.PULL] else 0.34
	for part in Drawing.PARTS:
		pose[part] = lerpf(pose[part], goal[part], quick)
	drawing.pose = pose.duplicate()
	step()
	# She is squashed and stretched like a spring.
	bounce = (bounce - drawing.stretch * 0.16) * 0.74
	drawing.stretch = clampf(drawing.stretch + bounce, -0.6, 0.3)
	drawing.light = move_toward(drawing.light, brightness(), 0.34)
	drawing.place()

func brightness() -> float:
	if player.get("isLit"):
		return 1.0
	return DIM * clampf(inverse_lerp(0.052, 0.5, player.get("luminance") as float), 0.0, 1.0)

## Her steps, on top of the pose: as long as the way she really goes.
func step() -> void:
	running = move_toward(running, 1.0 if doing == Doing.RUN else 0.0, 0.25)
	if running == 0.0:
		strides = 0.0
		return
	strides += absf(player.velocity.x) / Engine.physics_ticks_per_second / STRIDE * TAU
	var now := drawing.pose
	for foot in 2:
		var turn := strides + PI * foot
		var ahead := Vector2(cos(turn) * STEP + 0.5, minf(sin(turn), 0.0) * STEP_UP)
		now[Drawing.FOOT_AX + 2 * foot] = lerpf(now[Drawing.FOOT_AX + 2 * foot], ahead.x, running)
		now[Drawing.FOOT_AY + 2 * foot] = lerpf(now[Drawing.FOOT_AY + 2 * foot], ahead.y, running)
	now[Drawing.LIFT] -= (absf(sin(strides)) * 2.0 - 0.6) * running
	now[Drawing.HEAD_TILT] += sin(strides * 2.0) * 0.04 * running
	if holding != Holding.BOX:
		now[Drawing.HAND_AX] -= cos(strides) * 2.0 * running
		now[Drawing.HAND_BX] += cos(strides) * 2.0 * running

## She breathes, blinks and glances about; left alone, she tilts her head and stares
## at whoever is playing.
func idle(goal: PackedFloat32Array) -> void:
	blinkIn -= 1
	if blinkIn < 0:
		goal[Drawing.EYE] = 0.0
		if blinkIn < -5:
			blinkIn = random.randi_range(70, 260)
	if doing != Doing.STAND:
		stood = 0
		glance = 0.0
		return
	stood += 1
	var breath := sin(stood * TAU / BREATH)
	goal[Drawing.LIFT] += 0.35 * breath
	goal[Drawing.HEAD_Y] += 0.55 * breath
	goal[Drawing.HAND_AY] += 0.4 * breath
	glanceIn -= 1
	if glanceIn < 0:
		glance = 0.0 if glance != 0.0 else random.randf_range(0.7, 1.0) * (-1.0 if random.randf() < 0.65 else 1.0)
		glanceIn = random.randi_range(35, 80) if glance != 0.0 else random.randi_range(120, 300)
	goal[Drawing.GLANCE] = glance
	goal[Drawing.HEAD_X] += glance * 0.8
	goal[Drawing.TUFTS] += absf(glance) * 0.3
	if stood > STARE:
		var much := smoothstep(0.0, 90.0, stood - STARE)
		goal[Drawing.HEAD_TILT] -= 0.3 * much
		goal[Drawing.HEAD_X] -= 1.5 * much
		goal[Drawing.GLANCE] = lerpf(glance, -0.45, much)
		if goal[Drawing.EYE] > 0.0:
			goal[Drawing.EYE] += 0.25 * much

func hold(goal: PackedFloat32Array) -> void:
	if doing in [Doing.PULL, Doing.BITTEN, Doing.APPEAR]:
		return
	if holding == Holding.BOX:
		# Under the box, which hangs in front of her (rb_box.gd), leaning back.
		goal[Drawing.LEAN] = -0.12
		goal[Drawing.HEAD_TILT] -= 0.05
		change(goal, {Drawing.HAND_AX: 10.0, Drawing.HAND_AY: 0.8, Drawing.HAND_BX: 10.0, Drawing.HAND_BY: 1.5})
	elif holding == Holding.REACHING:
		goal[Drawing.LEAN] += 0.12
		change(goal, {Drawing.HAND_AX: 10.4, Drawing.HAND_AY: -0.5})

## In the light that burns, and nearly dead (as hurt_fx.gd).
func suffer(goal: PackedFloat32Array) -> void:
	if doing in [Doing.BITTEN, Doing.APPEAR]:
		return
	if player.get("isLit"):
		goal[Drawing.HEAD_Y] += 1.0
		goal[Drawing.HEAD_TILT] += 0.1
		change(goal, {Drawing.EYE: 0.4, Drawing.BROW: -0.9, Drawing.MOUTH: 0.7, Drawing.TUFTS: -0.7})
		if holding == Holding.NOTHING && doing in [Doing.STAND, Doing.RUN]:
			# Both hands to her face.
			change(goal, {Drawing.HAND_AX: 3.6, Drawing.HAND_AY: -6.0, Drawing.HAND_BX: 1.5, Drawing.HAND_BY: -5.5})
	var weak := clampf(inverse_lerp(0.5, 0.0, (player.get("health") as float) / (player.get("maxHealth") as float)), 0.0, 1.0)
	goal[Drawing.LIFT] += 1.2 * weak
	goal[Drawing.LEAN] += 0.14 * weak
	goal[Drawing.TUFTS] -= 0.6 * weak

## What blows her hair, px a tick a tick: her own way through the air, and a breath of
## wind that never stops.
func wind() -> Vector2:
	var against := -player.velocity.limit_length(FASTEST) * WIND
	return against + Vector2(sin(tick * 0.031) + 0.6 * sin(tick * 0.077), 0.4 * sin(tick * 0.053)) * BREEZE

# --- Dying -------------------------------------------------------------------

## What is left where she died, for a moment: she drops, and fades. Play goes on at
## the checkpoint meanwhile.
class Remains extends Node2D:
	var drawing: Drawing
	var goal := PackedFloat32Array()
	var age := 0

	func _physics_process(_delta: float) -> void:
		age += 1
		if age > FALLEN_TICKS:
			queue_free()
			return
		for part in Drawing.PARTS:
			drawing.pose[part] = lerpf(drawing.pose[part], goal[part], 0.2)
		drawing.stretch = move_toward(drawing.stretch, -0.1, 0.02)
		drawing.redrawing = age / 4 % Drawing.REDRAWINGS
		drawing.place()
		drawing.blow(Vector2(0, -0.5), Drawing.GROUND - 0.5)
		modulate.a = clampf(2.0 * (1.0 - float(age) / FALLEN_TICKS), 0.0, 1.0)
		if age % DRAWN_EVERY == 0:
			queue_redraw()

	func _draw() -> void:
		drawing.drawOn(self)

func leaveRemains() -> void:
	var remains := Remains.new()
	remains.drawing = Drawing.new(drawing)
	remains.drawing.copy(drawing)
	remains.goal = posed(FALLEN)
	remains.material = material
	remains.top_level = true
	remains.position = player.global_position
	add_child(remains)
