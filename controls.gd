extends Node

const LIST = "MarginContainer/CenterContainer/VBoxContainer/HBoxContainer/"

@onready var button: Button = $Button
@onready var lblMovement: Label = get_node(LIST + "VBoxContainer2/Label")
@onready var lblJump: Label = get_node(LIST + "VBoxContainer2/Label2")
@onready var lblDash: Label = get_node(LIST + "VBoxContainer2/Label3")
@onready var lblGrab: Label = get_node(LIST + "VBoxContainer2/Label4")
@onready var lblRespawn: Label = get_node(LIST + "VBoxContainer2/Label5")
@onready var lblRespawnName: Label = get_node(LIST + "VBoxContainer/Label5")
@onready var lblPause: Label = get_node(LIST + "VBoxContainer2/Label6")

func _ready() -> void:
	Prompts.changed.connect(showButtons)
	showButtons()
	button.grab_focus()

func showButtons() -> void:
	lblMovement.text = Prompts.movement()
	lblJump.text = Prompts.label("jump")
	lblDash.text = Prompts.label("dash")
	lblGrab.text = Prompts.label("grab")
	lblRespawn.text = Prompts.label("respawn")
	lblPause.text = Prompts.label("pause")
	# It only works in New Game+ (world.gd), and a pad has no button for it: there
	# it is a row of the pause menu.
	lblRespawn.visible = Stats.newGame > 0 && !lblRespawn.text.is_empty()
	lblRespawnName.visible = lblRespawn.visible

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_button_pressed()

func _on_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
