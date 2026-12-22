extends "res://Scenes/drawn.gd"
## What a spider looks like: it follows what spider.gd does, and changes nothing of it.

const WALK := 0 # rows of Art/objects/spider.png
const CHASE := 8
const STAND := 16
const BITE := 19
const STRUCK := 23
const DIE := 24
const STEPS := 8
const STRIDE := 27.0 # px it goes in a round of its steps
const TURN := 7 # ticks

@onready var spider: CharacterBody2D = get_parent()
@onready var calm: float = spider.get("speed")
@onready var hp: int = spider.get("hp")
@onready var faced: float = spider.get("facing")
@onready var size := scale

var last := Vector2.INF
var walked := 0.0
var turning := 0

func _ready() -> void:
	super()
	(spider.get_node("hit") as Area2D).body_entered.connect(bite)

# After the spider's own tick, being its child.
func _physics_process(delta: float) -> void:
	super(delta)
	var moved := absf(spider.global_position.x - last.x) if last != Vector2.INF else 0.0
	last = spider.global_position
	if spider.is_on_floor() && moved > 0.1:
		walked += moved / STRIDE * STEPS
		if played.is_empty():
			frame = (CHASE if float(spider.get("speed")) > calm else WALK) + int(walked) % STEPS
	else:
		loop(STAND, 3)
	if hp != int(spider.get("hp")):
		hp = spider.get("hp")
		playOnce(STRUCK, 1, 12)
	if faced != float(spider.get("facing")):
		faced = spider.get("facing")
		turning = TURN
	turning = maxi(turning - 1, 0)
	scale.x = size.x * lerpf(1.0, 0.3, float(turning) / TURN)

func bite(body: Node2D) -> void:
	if body.is_in_group("player"):
		playOnce(BITE, 4, 5)

## It is gone at once; how it dies is only drawn, where it was.
func leaveRemains() -> void:
	var remains := Sprite2D.new()
	remains.set_script(preload("res://Scenes/spider_remains.gd"))
	for each: StringName in [&"texture", &"hframes", &"vframes", &"offset", &"material", &"texture_filter", &"z_index"]:
		remains.set(each, get(each))
	remains.set("from", DIE)
	spider.get_parent().add_child(remains)
	remains.global_transform = spider.global_transform * Transform2D(0.0, size, 0.0, position)
