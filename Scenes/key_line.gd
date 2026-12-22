extends HFlowContainer
## A sentence that names buttons, each drawn as a key: "Press [X] [Shift] to dash".
## It goes on in a new line when it is wider than `widest`.

## px.
@export var widest := 760.0

## `sentence` has %s where the buttons go.
func say(sentence: String, buttons: PackedStringArray) -> void:
	for part in get_children():
		remove_child(part)
		part.queue_free()
	var parts := sentence.split("%s")
	write(parts[0])
	for button in buttons:
		write(button, &"Key")
	if parts.size() > 1:
		write(parts[1])
	var wide := -float(get_theme_constant(&"h_separation"))
	for part: Control in get_children():
		wide += part.get_combined_minimum_size().x + get_theme_constant(&"h_separation")
	custom_minimum_size.x = minf(ceilf(wide), widest)

func write(text: String, look: StringName = &"") -> void:
	text = text.strip_edges()
	if text.is_empty():
		return
	var label := Label.new()
	label.text = text
	label.theme_type_variation = look
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	# Translated before it came here.
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	if look == &"Key":
		label.custom_minimum_size.x = 42.0 # a letter's key is as wide as tall
	add_child(label)

## What it says, for a test or a reader: "Press / X / Shift / to dash".
func spoken() -> String:
	return " / ".join(get_children().map(func(part: Label) -> String: return part.text))
