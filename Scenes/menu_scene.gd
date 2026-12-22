extends Control
## What is behind the main menu, Controls, Credits and the ending: a clearing in the
## game's world, with a lamp, trees and the liquid fog. Going from one screen to
## another it goes on as it was: only what the next one has different changes, slowly.

const EDGES := preload("res://Art/ink/edges.png")
const LAMP := preload("res://Art/ink/lamp.png")

## Who stands in the light: the ending's drawing. None if empty.
@export var picture: Texture2D
var isPictureShown := true
## How bright they are in the dark.
@export_range(0.0, 1.0) var glow := 0.24
## The lamp is on.
@export var isLit := true
## How dark it is behind the text on the left, 0 to 1.
@export_range(0.0, 1.0) var veil := 0.0

const CHANGE := 0.35 # seconds, from one screen to the next
const FOLLOWS := 9.0 # how soon the fog opens round another row
const AWAY := Vector2(-1000, -1000)
const SPREAD := 0.8 # px the light goes to each side, for one down
const TILE := 69.0
# In Art/ink/edges.png: strips of the top of a wall, in units.
const STRIP := Vector2(85, 40)
const STRIPS := Vector2(6, 3)

# As the last screen left them: x the lamp, y the picture, z the veil.
static var before := Vector3(-1, -1, -1)
static var row := AWAY

@onready var backdrop: ColorRect = $Backdrop
@onready var how := backdrop.material as ShaderMaterial

func _ready() -> void:
	how.set_shader_parameter("picture", picture)
	how.set_shader_parameter("spread", SPREAD)
	how.set_shader_parameter("glow", glow)
	# After every _ready, as the main menu says there who is shown, and still before it is drawn.
	_process.call_deferred(0.0)

func wanted() -> Vector3:
	return Vector3(float(isLit), float(picture != null && isPictureShown), veil)

func _process(delta: float) -> void:
	if before.x < 0.0:
		before = wanted()
	var next := before.move_toward(wanted(), delta / CHANGE)
	if next != before:
		before = next
		queue_redraw()
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		var there := focused.get_global_rect().get_center()
		row = there if row == AWAY else row.lerp(there, 1.0 - exp(-FOLLOWS * delta))
	how.set_shader_parameter("size", size)
	how.set_shader_parameter("clock", Time.get_ticks_msec() / 1000.0)
	how.set_shader_parameter("lit", before.x)
	how.set_shader_parameter("shown", before.y)
	how.set_shader_parameter("veil", before.z)
	how.set_shader_parameter("row", row)

## The edge of the ground, and the lamp.
func _draw() -> void:
	var lamp: Vector2 = how.get_shader_parameter("lamp")
	var ground: float = how.get_shader_parameter("ground")
	var reach := (ground - lamp.y) * SPREAD
	var strip := EDGES.get_size() / STRIPS
	for i in ceili(size.x / TILE) + 1:
		var middle := (i + 0.5) * TILE
		var bright := lerpf(0.2, 0.85, before.x * smoothstep(reach + 30.0, reach - 30.0, absf(middle - lamp.x)))
		draw_texture_rect_region(EDGES, Rect2(Vector2(middle, ground) - STRIP / 2.0, STRIP), Rect2(Vector2((i * 7) % 6 * strip.x, 0.0), strip), Color(bright, bright, bright))
	var half := LAMP.get_size() / Vector2(2, 1)
	# Its bulb is 60 px down in the picture.
	var place := Rect2(lamp - Vector2(half.x / 2.0, 60.0), half)
	draw_line(Vector2(lamp.x, 0.0), Vector2(lamp.x, place.position.y), Color(0.85, 0.85, 0.85), 2.6, true)
	draw_texture_rect_region(LAMP, place, Rect2(Vector2(0.0 if before.x > 0.5 else half.x, 0.0), half), Color.WHITE.darkened(0.6 * (1.0 - before.x)))
