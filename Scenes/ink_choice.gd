extends Button
## A row that opens a list to choose from: its name, and what is chosen now.

var chosen := "":
	set(value):
		chosen = value
		queue_redraw()

const NAME_PART := 0.5 # of the row, for its name at the least
const GAP := 24.0
const SMALLEST := 14

func _init() -> void:
	# Clipped from the start, so a long name never widens the row.
	clip_text = true

func _draw() -> void:
	var font := get_theme_font(&"font")
	var biggest := get_theme_font_size(&"font_size")
	var margins := get_theme_stylebox(&"normal")
	var words := "%s  ›" % chosen
	var name_ := font.get_string_size(atr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, biggest).x
	var whole := size.x - margins.get_margin(SIDE_LEFT) - margins.get_margin(SIDE_RIGHT)
	var room := whole - maxf(name_ + GAP, whole * (1.0 - NAME_PART))
	var fits := WimiFontFit.largest_size(font, words, room, biggest, SMALLEST)
	var baseline := (size.y + font.get_ascent(fits) - font.get_descent(fits)) / 2.0
	draw_string(font, Vector2(size.x - margins.get_margin(SIDE_RIGHT) - room, baseline), words, HORIZONTAL_ALIGNMENT_RIGHT, room, fits, get_theme_color(&"font_color"))
