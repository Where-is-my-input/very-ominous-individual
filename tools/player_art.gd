extends SceneTree
## Draws Art/figureGameOver.png, the picture of the main character on the ending, the
## menus and the icon, with the strokes she has in the game (Scenes/figure_drawing.gd),
## in the pose of the first one, Art/playerGameOver.png. Run it after a change of how she
## looks; it opens a small window for a moment, as there is nothing to draw on without:
##   godot --path . --resolution 64x64 --log-file build/art.log --script res://tools/player_art.gd
## then --import.

const Drawing := preload("res://Scenes/figure_drawing.gd")
const OUT := "res://Art/figureGameOver.png"
const SIZE := 1000
const ZOOM := 26.5 # px to one of the game
const NIB := 17.0
const MIDDLE := Vector2(268, 535) # of her, in the picture
# What floats behind her, barely there: x, y, x, y..., in px of the picture.
const SCRAWL: Array[Array] = [
	[820, 14, 900, 6, 1010, 10],
	[965, 14, 880, 120, 838, 232, 806, 300, 868, 366, 1010, 424],
	[846, 236, 920, 246, 1010, 262],
	[752, 424, 868, 462, 948, 516, 930, 604, 846, 662, 786, 706, 852, 768, 1010, 812],
	[1010, 846, 962, 872, 1010, 910],
	[772, 988, 870, 968, 1010, 966],
]
const SCRAWL_INK := Color(0.71, 0.71, 0.71, 0.13)

func _initialize() -> void:
	draw.call_deferred()

func draw() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var paper := Node2D.new()
	paper.draw.connect(drawAll.bind(paper))
	paper.modulate = Color(0.95, 0.95, 0.95)
	view.add_child(paper)
	for i in 3: # until it is drawn
		await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	print("%s %s: %s" % [OUT, picture.get_size(), error_string(picture.save_png(OUT))])
	quit()

func drawAll(paper: Node2D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 69
	for run: Array in SCRAWL:
		# Gone over five times, as a pen fills a thick letter.
		for i in 5:
			var points := PackedVector2Array()
			for j in range(0, run.size(), 2):
				points.append(Vector2(run[j] as float, run[j + 1] as float) + Vector2.from_angle(random.randf() * TAU) * random.randf_range(6.0, 24.0))
			paper.draw_polyline(Drawing.smooth(points, 12), SCRAWL_INK, 14.0, true)
	var drawing := Drawing.new(null, 14, ZOOM, NIB, 0.5)
	drawing.thinnest = -1.0 # so near, a lock ends in a point
	drawing.look = -1.0
	drawing.light = 1.0
	drawing.place()
	drawing.settle()
	paper.draw_set_transform(MIDDLE)
	drawing.drawOn(paper)
