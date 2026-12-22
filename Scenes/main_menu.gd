extends MarginContainer
@onready var start_game = %StartGame
@onready var credits = %Credits
@onready var check_button = $CenterContainer/VBoxContainer/CheckButton
@onready var texture_rect_4 = $"../TextureRect4"
@onready var settingsPage: CanvasLayer = %SettingsPage

func _ready():
	check_button.visible = false
	texture_rect_4.visible = false
	if Stats.newGame > 0:
		check_button.visible = true
		check_button.set_pressed_no_signal(Stats.showTimer)
		texture_rect_4.visible = true
		#texture_rect_4.modulate = Color(1,1,1, Stats.newGame * 0.1)
	RenderingServer.set_default_clear_color(Color.BLACK)
	start_game.grab_focus()

func _on_start_game_pressed():
	get_tree().change_scene_to_file("res://Scenes/world.tscn")

func _on_credits_pressed():
	get_tree().change_scene_to_file("res://Scenes/credits.tscn")


func _on_check_button_toggled(toggled_on):
	Stats.showTimer = toggled_on
	Stats.saveProgress()


func _on_controls_pressed():
	get_tree().change_scene_to_file("res://Scenes/controls.tscn")

func _on_settings_pressed() -> void:
	settingsPage.visible = true
	(%Screens as WimiMenuStack).reset(%SettingsRows as WimiMenuScreen)

func _on_settings_back() -> void:
	settingsPage.visible = false
	(%Settings as Button).grab_focus()
