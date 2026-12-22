extends Node

const MainMenu := preload("res://Scenes/main_menu.gd")

@onready var new_game: Label = %NewGame
@onready var lbl_time: Label = %Time
@onready var lbl_deaths: Label = %Deaths
@onready var lbl_percent: Label = %Percent
@onready var button: Button = %Back

# Jump is also the button that accepts: one still being mashed on reaching the
# void would leave this screen before it is read, so the button waits.
const FOCUS_DELAY = 1.0

func _ready() -> void:
	new_game.visible = Stats.newGame > 1
	new_game.text = tr("New Game+ %d") % (Stats.newGame - 1)
	lbl_deaths.text = str(Stats.deaths)
	lbl_time.text = "%02d:%02d:%02d.%03d" % [Stats.hours, Stats.minutes, Stats.seconds, Stats.msec]
	lbl_percent.text = tr("%s%%") % ("%02d" % int(Stats.collected / Stats.maxCollectibles * 100.0))
	MainMenu.fadeIn($Page)
	get_tree().create_timer(FOCUS_DELAY).timeout.connect(offerTheWayOut)

func offerTheWayOut() -> void:
	button.focus_mode = Control.FOCUS_ALL
	button.grab_focus()

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

func _unhandled_input(event: InputEvent) -> void:
	# Back waits as the button does: a pad's B is also the one that grabs.
	if button.focus_mode != Control.FOCUS_NONE && event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_button_pressed()
