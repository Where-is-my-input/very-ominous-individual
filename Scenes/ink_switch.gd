extends WimiToggleRow
## A row that is on or off, its switch in pen strokes. The theme's own icon for it
## is empty: it keeps the room.

const PICTURE := preload("res://Art/ui/switch.png")

func _draw() -> void:
	var half := PICTURE.get_size() / Vector2(1, 2)
	var shown := half / 2.0
	var place := Vector2(size.x - shown.x - get_theme_stylebox(&"normal").get_margin(SIDE_RIGHT), (size.y - shown.y) / 2.0)
	draw_texture_rect_region(PICTURE, Rect2(place, shown), Rect2(0, half.y if button_pressed else 0.0, half.x, half.y), get_theme_color(&"font_color"))
