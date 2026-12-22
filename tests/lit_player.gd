extends "res://Scenes/player.gd"
## The player in a light the test chooses: a headless run draws nothing, so
## only what comes from the drawing is made up, and the game's own code does
## the rest.

var brightness := 0.0

func get_average_color(_texture: Variant) -> Color:
	return Color(brightness, brightness, brightness)
