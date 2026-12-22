extends Node
## The winds, now and then, in every area: they come from nowhere, so they are as loud
## wherever the player is.
@onready var timer = $Timer
@onready var winds: AudioStreamPlayer = $Winds

func _ready():
	timer.start(randf_range(0,10))



func _on_timer_timeout():
	if !winds.playing:
		winds.play()
	timer.start(randf_range(0,10))
