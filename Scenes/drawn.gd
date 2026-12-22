extends Sprite2D
## An object of the levels in pen strokes: shows its sheet (Art/objects/, by
## tools/objects_art.gd), going round the drawings of what it does. In physics ticks: the
## same at any frame rate, and still while the game is paused.

const REDRAWN := 9 # ticks between two drawings of what doesn't move

## How many drawings it goes round, from the first on the sheet, until told otherwise.
@export var drawings := 3

var looped: Array[int] = [] # from which drawing, how many, ticks each
var played: Array[int] = [] # the same, over it, once
var since := 0

func _ready() -> void:
	if looped.is_empty():
		loop(0, drawings)
	# Not all at once with the ones beside it.
	since = absi(hash(global_position.round())) % (looped[1] * looped[2])
	turnPage()

func loop(from: int, count: int, ticks := REDRAWN) -> void:
	var asked: Array[int] = [from, count, ticks]
	if asked == looped:
		return
	looped = asked
	if played.is_empty():
		since = 0
		turnPage()

func playOnce(from: int, count: int, ticks: int) -> void:
	played = [from, count, ticks]
	since = 0
	turnPage()

func _physics_process(_delta: float) -> void:
	since += 1
	if !played.is_empty() && since >= played[1] * played[2]:
		played = []
		since = 0
	turnPage()

func turnPage() -> void:
	var now := looped if played.is_empty() else played
	frame = now[0] + since / now[2] % now[1]
