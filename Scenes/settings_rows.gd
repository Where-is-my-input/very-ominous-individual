extends WimiMenuScreen
## The settings, as one screen of a menu: a child of a WimiMenuStack, in the main
## menu and in the pause menu, with language_rows.tscn beside it. Back does what the stack's Back does.

const InkChoice := preload("res://Scenes/ink_choice.gd")
const InkFocus := preload("res://Scenes/ink_focus.gd")
const LanguageRows := preload("res://Scenes/language_rows.gd")
const QUESTION_WIDTH := 740.0

## Has Erase progress, while there is any. Not during a run, which would go on as New Game+.
@export var canErase := false

@onready var volumes: Dictionary[String, Range] = {"Music": %Music, "Sfx": %Effects, "Ambience": %Ambience} # l10n-skip: buses
@onready var fullscreen: WimiToggleRow = %Fullscreen
@onready var language: InkChoice = %Language
@onready var hint: Label = %Hint
@onready var erase: Button = %Erase
@onready var backRow: Button = %Back

func _ready() -> void:
	super()
	showSettings()
	for bus in volumes:
		volumes[bus].value_changed.connect(setVolume.bind(bus))
	fullscreen.toggled.connect(Settings.setFullscreen)
	entered.connect(showErase.unbind(1))
	# Fullscreen also changes from outside.
	Settings.setting_changed.connect(showSettings.unbind(3))
	Settings.refreshed.connect(showSettings)

func _process(_delta: float) -> void:
	hint.visible = Settings.showsHint()

func showSettings() -> void:
	for bus in volumes:
		volumes[bus].set_value_no_signal(roundf(Settings.get_volume(bus) * 100.0))
		volumes[bus].queue_redraw()
	fullscreen.set_pressed_no_signal(Settings.isFullscreen())
	language.chosen = LanguageRows.Languages.NAMES[Settings.spoken()]

func setVolume(percent: float, bus: String) -> void:
	Settings.set_volume(bus, percent / 100.0)

func _on_language_pressed() -> void:
	var screens := get_parent() as WimiMenuStack
	screens.push(screens.get_node("LanguageRows") as WimiMenuScreen)

func showErase() -> void:
	erase.visible = canErase && Stats.hasProgress()

func _on_erase_pressed() -> void:
	var question := WimiMenuConfirm.ask(self, "Erase progress?", "New Game+ will be lost for good. Your settings stay.",
			"Erase", eraseProgress, "Cancel", false)
	var card := question.get_node("Center/Card") as Control
	card.custom_minimum_size.x = QUESTION_WIDTH
	# The chalk under the answer in use, as under every row.
	var focus := InkFocus.new()
	card.add_child(focus)
	card.move_child(focus, 0)

func eraseProgress() -> void:
	Stats.eraseProgress()
	backRow.grab_focus()
	showErase()

func _on_back_pressed() -> void:
	(get_parent() as WimiMenuStack).back()
