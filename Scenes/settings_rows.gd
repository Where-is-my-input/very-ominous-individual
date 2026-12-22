extends WimiMenuScreen
## The settings, as one screen of a menu: a child of a WimiMenuStack, in the main
## menu and in the pause menu. Back does what the stack's Back does.

@onready var music: WimiNumberRow = %Music
@onready var effects: WimiNumberRow = %Effects
@onready var fullscreen: WimiToggleRow = %Fullscreen
@onready var hint: Label = %Hint

func _ready() -> void:
	super()
	for row: WimiNumberRow in [music, effects]:
		# As the buttons around it: black, and no tooltip.
		row.get_line_edit().add_theme_color_override("font_color", Color.BLACK)
		row.tooltip_text = ""
	# The theme has no box for a switch that is on: its name would be black on black.
	fullscreen.add_theme_stylebox_override("pressed", fullscreen.get_theme_stylebox("normal"))
	fullscreen.add_theme_stylebox_override("hover_pressed", fullscreen.get_theme_stylebox("hover"))
	fullscreen.add_theme_color_override("font_hover_pressed_color", fullscreen.get_theme_color("font_hover_color"))
	showSettings()
	music.value_changed.connect(setVolume.bind("Music"))
	effects.value_changed.connect(setVolume.bind("Sfx"))
	fullscreen.toggled.connect(Settings.setFullscreen)
	# Fullscreen also changes from outside.
	Settings.setting_changed.connect(showSettings.unbind(3))
	Settings.refreshed.connect(showSettings)

func _process(_delta: float) -> void:
	hint.visible = Settings.showsHint()

func showSettings() -> void:
	music.set_value_no_signal(roundf(Settings.get_volume("Music") * 100.0))
	effects.set_value_no_signal(roundf(Settings.get_volume("Sfx") * 100.0))
	fullscreen.set_pressed_no_signal(Settings.isFullscreen())

func setVolume(percent: float, bus: String) -> void:
	Settings.set_volume(bus, percent / 100.0)

func _on_back_pressed() -> void:
	(get_parent() as WimiMenuStack).back()
