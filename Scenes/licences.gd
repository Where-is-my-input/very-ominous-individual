extends "res://Scenes/credits.gd"
## The licences of what the game is made with, whole, as they ask to be passed on: in
## English, whatever the game speaks. Godot's come from the engine itself, so they are
## always those of the version the game was built with.

const LETTERS_LICENCE := "res://Fonts/OFL.txt"
# l10n-skip-begin: licences, names and links
## What CC BY 3.0 asks to be named: the work, its author, where it is, what was changed.
const CC_BY: Array[Array] = [
	["Fire Loop", "qubodup", "opengameart.org/content/fire-loop", "none known"],
	["Spider Chattering", "spookymodem", "opengameart.org/content/spider-chattering", "none known"],
	["Jump Sound Effect (Yo Frankie!)", "(c) copyright Blender Foundation | apricot.blender.org", "opengameart.org/content/jump-sound-effect-yo-frankie", "converted to WAV"],
	["Fire Whip Hit (Yo Frankie!)", "(c) copyright Blender Foundation | apricot.blender.org", "opengameart.org/content/fire-whip-hit-yo-frankie", "converted to WAV"],
	["Platformer Bugs from Last Escape", "Stephen Challener (Redshrike) and Poss", "opengameart.org/content/platformer-bugs-from-last-escape", "the spiders are drawn anew after them, in black and white"],
]

func _ready() -> void:
	super()
	# So long a text would leave next to nothing of the bar for the mouse to hold.
	var bar := text.get_v_scroll_bar()
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		var style := bar.get_theme_stylebox(part).duplicate() as StyleBox
		style.content_margin_top = 20.0
		style.content_margin_bottom = 20.0
		bar.add_theme_stylebox_override(part, style)

func fill() -> void:
	section("Creative Commons Attribution 3.0")
	line("creativecommons.org/licenses/by/3.0", &"Quiet")
	for work in CC_BY:
		line("%s, by %s\n%s\nChanges: %s." % work, &"Quiet")
	section("Chinese, Japanese and Korean letters")
	paragraphs(FileAccess.get_file_as_string(LETTERS_LICENCE))
	section("Godot Engine")
	paragraphs(Engine.get_license_text())
	section("What Godot Engine is made with")
	for component: Dictionary in Engine.get_copyright_info():
		line(noticeOf(component), &"Quiet")
	var licences := Engine.get_license_info()
	for named: String in licences:
		section(named)
		paragraphs(licences[named] as String)

static func noticeOf(component: Dictionary) -> String:
	var said := PackedStringArray([component["name"]])
	for part: Dictionary in component["parts"]:
		for who: String in part["copyright"]:
			said.append("(c) " + who)
		said.append("License: " + (part["license"] as String))
	return "\n".join(said)
# l10n-skip-end

## Each in a label of its own, as wide as the screen has it: the files break their lines
## at 80 letters.
func paragraphs(text: String) -> void:
	for paragraph in paragraphsOf(text):
		line(paragraph, &"Quiet")

static func paragraphsOf(text: String) -> PackedStringArray:
	var found := PackedStringArray()
	for paragraph in text.replace("\r", "").split("\n\n", false):
		var words := " ".join(paragraph.split("\n", false)).strip_edges()
		while words.contains("  "):
			words = words.replace("  ", " ")
		if words != "":
			found.append(words)
	return found

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/credits.tscn")
