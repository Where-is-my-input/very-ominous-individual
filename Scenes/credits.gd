extends Node

@onready var button: Button = $Button

func _ready() -> void:
	button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_button_pressed()

func _on_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
