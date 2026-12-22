extends Control

const MenuScene := preload("res://Scenes/menu_scene.gd")
const FADE := 0.25 # seconds; a press works from the first
const VEIL := 0.75 # over what is behind the settings

@onready var behind: MenuScene = $"../MenuScene"
@onready var start_game: Button = %StartGame
@onready var timer: BaseButton = %Timer
@onready var settingsPage: Control = %SettingsPage
@onready var screens: WimiMenuStack = %Screens

func _ready() -> void:
	showProgress()
	screens.changed.connect(func(screen: WimiMenuScreen) -> void: (%Heading as Label).text = screen.title)
	start_game.grab_focus()
	fadeIn(self)

## What there is only once the game was finished.
func showProgress() -> void:
	timer.visible = Stats.newGame > 0
	timer.set_pressed_no_signal(Stats.showTimer)
	behind.isPictureShown = Stats.newGame > 0

static func fadeIn(page: Control) -> void:
	page.create_tween().tween_property(page, "modulate:a", 1.0, FADE).from(0.0)

func _on_start_game_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/world.tscn")

func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/credits.tscn")

func _on_timer_toggled(toggled_on: bool) -> void:
	Stats.showTimer = toggled_on
	Stats.saveProgress()

func _on_controls_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/controls.tscn")

func _on_settings_pressed() -> void:
	turnTo(settingsPage, self, VEIL)
	screens.reset(%SettingsRows as WimiMenuScreen)

func _on_settings_back() -> void:
	showProgress() # it may have been erased there
	turnTo(self, settingsPage, 0.0)
	(%Settings as Button).grab_focus()

func turnTo(page: Control, from: Control, veil: float) -> void:
	from.visible = false
	page.visible = true
	behind.veil = veil
	fadeIn(page)
