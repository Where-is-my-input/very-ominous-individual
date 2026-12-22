extends "res://tests/lit_player.gd"
## The player near a lamp, with the light read as the game reads it: from the
## last drawing, which shows where the player was a frame before.

var lamp := Vector2.INF
var drawnAt := Vector2.INF
var reach := 50.0

func readLight() -> void:
	brightness = 1.0 if drawnAt.distance_to(lamp) < reach else 0.0
	super()
	drawnAt = light_detection.global_position
