extends WimiMenuScreen
## The settings, as one screen of a menu: a child of a WimiMenuStack, in the main
## menu and in the pause menu. Back does what the stack's Back does.

@onready var music: Range = %Music
@onready var effects: Range = %Effects
@onready var fullscreen: WimiToggleRow = %Fullscreen
@onready var hint: Label = %Hint

func _ready() -> void:
	super()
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
	for row: Range in [music, effects]:
		row.set_value_no_signal(roundf(Settings.get_volume("Music" if row == music else "Sfx") * 100.0))
		row.queue_redraw()
	fullscreen.set_pressed_no_signal(Settings.isFullscreen())

func setVolume(percent: float, bus: String) -> void:
	Settings.set_volume(bus, percent / 100.0)

func _on_back_pressed() -> void:
	(get_parent() as WimiMenuStack).back()
