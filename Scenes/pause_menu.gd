extends CanvasLayer
## The menu over a run (Esc, or a pad's Start). While it shows, the tree is
## paused: the player, the enemies, the cooldowns, the light, the run's timer
## and the sounds all stop, and only the music goes on.
## A new row is a button in Rows; a new screen is a WimiMenuScreen pushed onto
## Screens, where Back comes back to this one.

## Return to checkpoint was chosen. The run is already going on again.
signal checkpointAsked

@onready var screens: WimiMenuStack = %Screens
@onready var rows: WimiMenuScreen = %Rows
@onready var checkpointRow: Button = %Checkpoint
@onready var settingsRows: WimiMenuScreen = %SettingsRows
@onready var title: Label = %Label

func _ready() -> void:
	visible = false
	rows.back_requested.connect(close)
	screens.changed.connect(func(screen: WimiMenuScreen) -> void: title.text = screen.title)
	Prompts.padLost.connect(open)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT && is_node_ready():
		open()

func open() -> void:
	if visible || !is_inside_tree():
		return
	get_tree().paused = true
	# It only works in New Game+ (world.gd).
	checkpointRow.visible = Stats.newGame > 0
	visible = true
	screens.reset(rows)

## What was pressed in the menu stays in it: see backFromPause() in player.gd.
func close() -> void:
	if !visible:
		return
	visible = false
	get_tree().paused = false

# Ahead of Screens, which has another use for Start.
func _shortcut_input(event: InputEvent) -> void:
	if !event.is_action_pressed("pause"):
		return
	if !visible:
		open()
	elif event.is_action_pressed("ui_cancel"):
		return # Esc is also Back, which is for Screens to answer.
	else:
		close()
	get_viewport().set_input_as_handled()

func _on_checkpoint_pressed() -> void:
	close()
	checkpointAsked.emit()

func _on_settings_pressed() -> void:
	screens.push(settingsRows)

func _on_main_menu_pressed() -> void:
	# The run leaves the tree first and still paused, so that nothing more can
	# happen in it, the ending included.
	var tree := get_tree()
	tree.change_scene_to_file("res://Scenes/main_menu.tscn")
	tree.paused = false
