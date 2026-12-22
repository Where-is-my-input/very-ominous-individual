extends Node2D
@onready var audio_stream_player_2d = $AudioStreamPlayer2D

@export var state = false
var defaultState = state
# Down while at least one thing is on it: the player, a box or a spider.
var isPressed := false
var thingsOn := 0
@onready var lights = $lights
@onready var picture = $Picture
@onready var threads = $Threads
@onready var platforms = $platforms

func _on_area_2d_body_entered(body):
	if body.is_in_group("switch"):
		count(1)

func _on_area_2d_body_exited(body):
	if body.is_in_group("switch"):
		count(-1)

# Switches as the first arrives and as the last leaves, not for those in between.
func count(change: int) -> void:
	thingsOn += change
	# An area being freed takes these out first, then tells of all that was on it.
	if isPressed == (thingsOn > 0) || !platforms.is_inside_tree():
		return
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
