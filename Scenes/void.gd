extends Node2D
## The ending. Its picture looks at whoever comes near, and opens its eyes.

const FAR = Vector2(900, 230) # px: from where it stirs, and where it is wide awake
const WAKES = 0.5 # a second

@onready var picture = $Picture

var clock = 0.0
var near = 0.0

func _on_area_2d_body_entered(body):
	if body.is_in_group("player"):
		Stats.gameOver.emit()

func _physics_process(delta):
	clock += delta
	var player = get_tree().get_first_node_in_group("player")
	var someone = to_local(player.global_position) if player != null else Vector2.INF
	near = move_toward(near, clampf(inverse_lerp(FAR.x, FAR.y, someone.length()), 0.0, 1.0), WAKES * delta)
	picture.material.set_shader_parameter("clock", clock)
	picture.material.set_shader_parameter("near", near)
	picture.material.set_shader_parameter("someone", someone)
