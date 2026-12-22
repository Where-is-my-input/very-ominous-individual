extends Node
## Who made what: the short version of CREDITS.md. Change both together.

const MainMenu := preload("res://Scenes/main_menu.gd")
## Titles and names stay as their authors write them; the rest is translated.
# l10n-skip-begin: names
const SOUNDS: Array[Array] = [
	["Zippo click sound", "dawith", "CC0"],
	["Wind", "IgnasD", "CC0"],
	["stove switch", "TinyWorlds", "CC0"],
	["Fire Loop", "qubodup", "CC BY 3.0"],
	["Spider Chattering", "spookymodem", "CC BY 3.0"],
	["Jump Sound Effect (Yo Frankie!)", "Blender Foundation", "CC BY 3.0"],
	["Fire Whip Hit (Yo Frankie!)", "Blender Foundation", "CC BY 3.0"],
]
const TILES := ["Platformer Art Complete Pack", "Kenney", "CC0"]
## The spiders of today are a new drawing of theirs.
const SPIDERS := ["Platformer Bugs from Last Escape", "Stephen Challener (Redshrike), Poss", "CC BY 3.0"]
## Fonts/*.otf are made from it.
const LETTERS := ["Noto Sans CJK", "Adobe", "SIL OFL 1.1"]
# l10n-skip-end

@onready var button: Button = %Back
@onready var text: WimiTextScroll = %Text

var column := VBoxContainer.new()
var edges := ShaderMaterial.new()

func _ready() -> void:
	edges.shader = preload("res://Scenes/scroll_edges.gdshader")
	# In the place of its own text: what moves it is the same.
	text.label.hide()
	text.label.add_sibling(column)
	column.add_theme_constant_override("separation", 6)
	fill()
	button.grab_focus()
	MainMenu.fadeIn($Page)

func fill() -> void:
	section(tr("Code and some art"))
	line("Ikkisoad") # l10n-skip: a name
	line("%s  -  %s" % [tr("Made for Godot Wild Jam #69"), "godotwildjam.com"], &"Quiet")
	section(tr("Music"))
	entry("Endless Void", "Tsorthan Grove") # l10n-skip: names
	section(tr("Sounds"))
	for sound in SOUNDS:
		entry(sound[0] as String, "%s, %s" % [sound[1], sound[2]])
	line("(c) copyright Blender Foundation | apricot.blender.org", &"Quiet") # l10n-skip: as they ask for it
	section(tr("Art, edited for this game"))
	entry(TILES[0] as String, "%s, %s" % [TILES[1], TILES[2]])
	section(tr("The spiders are drawn after"))
	entry(SPIDERS[0] as String, "%s, %s" % [SPIDERS[1], SPIDERS[2]])
	section(tr("Where they come from"))
	line("opengameart.org")
	line("CC BY 3.0: creativecommons.org/licenses/by/3.0", &"Quiet") # l10n-skip: a licence
	section(tr("Chinese, Japanese and Korean letters"))
	entry(LETTERS[0] as String, "%s, %s" % [LETTERS[1], LETTERS[2]])
	section(tr("Made with Godot Engine (MIT License)"))
	line("godotengine.org/license")
	line("Copyright (c) 2014-present Godot Engine contributors.\nCopyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.", &"Quiet") # l10n-skip: as its licence has it

func section(title: String) -> void:
	if column.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 20.0
		column.add_child(gap)
	line(title).add_theme_font_size_override("font_size", 27)

func line(words: String, look: StringName = &"", on: Control = column) -> Label:
	var label := Label.new()
	label.text = words
	label.material = edges
	label.theme_type_variation = look
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	on.add_child(label)
	return label

## A title, and who made it.
func entry(title: String, who: String) -> void:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 20)
	column.add_child(both)
	line(title, &"", both).size_flags_stretch_ratio = 1.25
	line(who, &"Quiet", both)

func _process(_delta: float) -> void:
	var room := text.get_global_rect()
	edges.set_shader_parameter("edges", Vector2(room.position.y, room.end.y))
	edges.set_shader_parameter("more", Vector2(float(text.can_scroll(-1)), float(text.can_scroll(1))))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_button_pressed()

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

func _on_licences_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/licences.tscn")
