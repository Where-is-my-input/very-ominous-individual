extends StyleBox
## A box of the theme (Default.tres), drawn from a picture of tools/ui_art.gd: its
## corners keep their size, and the pen lines between them are stretched.

@export var picture: Texture2D
## How much of the picture (px) each corner takes.
@export var corner := 28.0
@export var tone := Color.WHITE

const DENSITY := 2.0 # px of the pictures to one on screen

func _draw(item: RID, rect: Rect2) -> void:
	var whole := picture.get_size()
	var inPicture := Vector2.ONE * minf(corner, minf(whole.x, whole.y) / 2.0)
	var onScreen := (inPicture / DENSITY).min(rect.size / 2.0)
	var from: Array[Vector2] = [Vector2.ZERO, inPicture, whole - inPicture, whole]
	var to: Array[Vector2] = [rect.position, rect.position + onScreen, rect.end - onScreen, rect.end]
	for y in 3:
		for x in 3:
			var part := Rect2(from[x].x, from[y].y, from[x + 1].x - from[x].x, from[y + 1].y - from[y].y)
			var place := Rect2(to[x].x, to[y].y, to[x + 1].x - to[x].x, to[y + 1].y - to[y].y)
			if place.has_area():
				RenderingServer.canvas_item_add_texture_rect_region(item, place, picture.get_rid(), part, tone)
