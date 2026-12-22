extends Node2D
@onready var audio_stream_player_2d = $AudioStreamPlayer2D

@export var state = false
var defaultState = state
var isPressed := false
@onready var lights = $lights
@onready var picture = $Picture
@onready var threads = $Threads
@onready var platforms = $platforms

func _on_area_2d_body_entered(body):
	if body.is_in_group("switch"):
		switch()
		switchPlatforms()

func _on_area_2d_body_exited(body):
	if body.is_in_group("switch"):
		switch()
		switchPlatforms()

func switch():
	isPressed = !isPressed
	picture.loop(picture.hframes if isPressed else 0, picture.drawings)
	audio_stream_player_2d.play()
	for i in lights.get_children():
		i.switch()

func switchPlatforms():
	for i in platforms.get_children():
		i.switch()
	threads.show_(lights.get_children(), platforms.get_children())
