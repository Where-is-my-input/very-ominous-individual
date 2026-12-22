extends Node2D

@onready var animation_player = $Path2D/AnimationPlayer
@onready var animation_tree = $Path2D/AnimationTree
@onready var picture = $Path2D/AnimatableBody2D/Picture
@onready var shape = $Path2D/AnimatableBody2D/CollisionShape2D
const timeScale = "parameters/TimeScale/scale"
# Drawn as wide as this (px): the areas make some of them shorter.
const LONG = 160.0
const SHORT = 70.0
const SHORT_PICTURE = preload("res://Art/objects/platform_short.png")

@export var state = true
@export var advance = 0

# Called when the node enters the scene tree for the first time.
func _ready():
	drawAsWide()
	if state:
		animation_tree.set(timeScale, 1)
	else:
		#animation_player.stop(true)
		animation_tree.set(timeScale, 0)
	animation_player.seek(advance)
	showState()

func switch():
	state = !state
	if state:
		animation_tree.set(timeScale, 1)
	else:
		animation_tree.set(timeScale, 0)
	showState()

# Its eye is open while it moves.
func showState():
	picture.loop(picture.hframes if state else 0, picture.drawings)

# As wide as what one stands on, but its strokes no thinner for it.
func drawAsWide():
	var size = global_scale
	var wide = shape.shape.size.x * size.x
	var drawnAs = LONG
	if wide < (LONG + SHORT) / 2.0:
		picture.texture = SHORT_PICTURE
		drawnAs = SHORT
	picture.scale *= Vector2(wide / drawnAs, 1.0) / size
	picture.position.y /= size.y
