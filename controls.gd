extends Node

const MainMenu := preload("res://Scenes/main_menu.gd")

@onready var button: Button = %Back

func _ready() -> void:
	Prompts.changed.connect(showButtons)
	showButtons()
	button.grab_focus()
	MainMenu.fadeIn($Page)

func showButtons() -> void:
	(%Move as WimiKeyLine).say("{keys}", {"keys": Prompts.movement()})
	for line: WimiKeyLine in [%Jump, %Dash, %Grab, %Pause]:
		line.say("{keys}", {"keys": Prompts.list(line.name.to_lower())})

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_button_pressed()

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
