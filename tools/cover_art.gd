extends SceneTree
## Draws docs/release/cover.png, the cover of the itch.io page (N27), 630x500: the main
## character on the edge of a lamp's light, burning in it and whole in the dark, with the
## strokes, the clearing and the fog of the game. Run it after a change of how any of them
## look; it opens a small window for a moment, as there is nothing to draw on without:
##   godot --path . --resolution 64x64 --audio-driver Dummy --log-file build/cover.log --script res://tools/cover_art.gd -- --profile=cover
## `--out=<dir>` also saves there the other compositions, and each as small as itch.io lists it.

const Drawing := preload("res://Scenes/figure_drawing.gd")
const Figure := preload("res://Scenes/figure.gd")
const CLEARING := preload("res://Scenes/menu_scene.tscn")
const TITLE := preload("res://Art/title.png")
const TITLE_SHADER := preload("res://Scenes/title.gdshader")
const LAMP := preload("res://Art/ink/lamp.png")
const EDGES := preload("res://Art/ink/edges.png")

const OUT := "res://docs/release/cover.png"
const SIZE := Vector2i(630, 500)
const SMALL := Vector2i(315, 250)
const FINER := 3 # drawn that many times larger, for smooth lines
const TITLE_PART := Rect2(39, 194, 904, 496) # the letters, in the picture
const BLACK := Color(0, 0, 0)
const GLARE := 0.3 # the light, over what it is in the menus

## What a cover is made of. All in px of the cover, but for `trees`.
class Cover:
	var named := ""
	var lamp := Vector2(560, 20)
	var lampSize := 1.0
	var spread := 0.375 # px the light goes to each side, for one down
	var ground := 462.0
	var trees := 1.2 # how much larger than in the menus
	var clock := 0.0
	var middle := Vector2(440, 325) # of her
	var zoom := 7.0
	var nib := 4.6
	var looks := -1.0
	var pose := {}
	var wind := Vector2.ZERO # on her hair
	var flames := 60.0 # px, the tallest
	var title := Rect2(20, 20, 330, 181)

func _initialize() -> void:
	draw.call_deferred()

func covers() -> Array[Cover]:
	var edge := Cover.new()
	edge.named = "edge"
	edge.zoom = 8.4
	edge.nib = 5.6
	edge.middle = Vector2(468, 381)
	edge.lamp = Vector2(574, 24)
	edge.lampSize = 0.9
	edge.spread = 0.44
	edge.ground = 580.0
	edge.flames = 215.0
	edge.clock = 40.0
	edge.title = Rect2(18, 14, 328, 180)
	edge.wind = Vector2(0.12, -0.05)
	var away := Cover.new()
	away.named = "away"
	away.pose = Figure.POSES[Figure.Doing.RUN].duplicate()
	away.pose.merge({Drawing.FOOT_AX: 9.0, Drawing.FOOT_AY: -1.0, Drawing.FOOT_BX: -8.0, Drawing.FOOT_BY: -5.0}, true)
	away.wind = Vector2(1.3, -0.45)
	away.zoom = 6.3
	away.middle = Vector2(420, 338)
	away.lamp = Vector2(566, 24)
	away.spread = 0.40
	away.flames = 120.0
	away.title = Rect2(18, 14, 338, 185)
	return [edge, away]

func draw() -> void:
	var folder := WimiShot.out_dir("")
	var all := covers()
	for i in all.size() if folder != "" else 1:
		var picture := await paint(all[i])
		if i == 0:
			print("%s %s: %s" % [OUT, picture.get_size(), error_string(picture.save_png(OUT))])
		if folder != "":
			WimiShot.save_image(picture, folder.path_join(all[i].named + ".png"))
			picture.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
			WimiShot.save_image(picture, folder.path_join(all[i].named + "_small.png"))
	quit()

func page(isClear: bool) -> SubViewport:
	var view := SubViewport.new()
	view.size = SIZE * FINER
	view.transparent_bg = isClear
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.canvas_transform = Transform2D(0.0, Vector2(FINER, FINER), 0.0, Vector2.ZERO)
	return view

func paint(cover: Cover) -> Image:
	var view := page(false)
	addClearing(view, cover)
	# Her as she is in the dark and as she is in the light, each where it is.
	for light: float in [0.0, 1.0]:
		var side := page(true)
		var paper := Node2D.new()
		paper.draw.connect(drawHer.bind(paper, cover, light))
		side.add_child(paper)
		var shown := TextureRect.new()
		shown.texture = side.get_texture()
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.size = SIZE
		shown.material = within(cover, light)
		view.add_child(shown)
	addTitle(view, cover)
	for i in 4: # until it is drawn
		await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	for child in root.get_children():
		if child is SubViewport:
			child.queue_free()
	return picture

const HALF := "shader_type canvas_item;
uniform vec2 size;
uniform vec2 lamp;
uniform float spread;
uniform float lit;
void fragment() {
	vec2 from = UV * size - lamp;
	float inside = smoothstep(0.6, -0.6, abs(from.x) - max(from.y, 1.0) * spread);
	COLOR.rgb /= max(texture(TEXTURE, UV).a, 0.001); // a page comes with its black in it
	COLOR.a *= mix(1.0 - inside, inside, lit);
}"

## What only shows in the light, or only out of it.
func within(cover: Cover, lit: float) -> ShaderMaterial:
	var part := ShaderMaterial.new()
	part.shader = Shader.new()
	part.shader.code = HALF
	part.set_shader_parameter("size", Vector2(SIZE))
	part.set_shader_parameter("lamp", cover.lamp)
	part.set_shader_parameter("spread", cover.spread)
	part.set_shader_parameter("lit", lit)
	return part

## The clearing behind the menus, with its own lamp.
func addClearing(view: SubViewport, cover: Cover) -> void:
	var scene := CLEARING.instantiate()
	var how := ((scene.get_node("Backdrop") as ColorRect).material as ShaderMaterial).duplicate() as ShaderMaterial
	scene.free()
	var values := {"size": SIZE / cover.trees, "clock": cover.clock, "lamp": cover.lamp / cover.trees, "ground": cover.ground / cover.trees,
		"spread": cover.spread, "lit": 1.0, "shown": 0.0, "veil": 0.0, "row": Vector2(-1000, -1000)}
	for named: String in values:
		how.set_shader_parameter(named, values[named])
	var back := ColorRect.new()
	back.size = SIZE
	back.material = how
	view.add_child(back)
	var glare := ColorRect.new()
	glare.size = SIZE
	glare.color = Color(1, 1, 1, GLARE)
	glare.material = within(cover, 1.0)
	view.add_child(glare)
	var paper := Node2D.new()
	paper.draw.connect(drawLamp.bind(paper, cover))
	view.add_child(paper)

func drawLamp(paper: Node2D, cover: Cover) -> void:
	var half := LAMP.get_size() / Vector2(2, 1)
	var place := Rect2(cover.lamp - Vector2(half.x / 2.0, 60.0) * cover.lampSize, half * cover.lampSize)
	paper.draw_line(Vector2(cover.lamp.x, 0), Vector2(cover.lamp.x, place.position.y), Color(0.85, 0.85, 0.85), 2.6 * cover.lampSize, true)
	paper.draw_texture_rect_region(LAMP, place, Rect2(Vector2.ZERO, half))

func drawHer(paper: Node2D, cover: Cover, light: float) -> void:
	var drawing := Drawing.new(null, 14, cover.zoom, cover.nib, 0.9)
	drawing.thinnest = -1.0
	drawing.look = cover.looks
	drawing.light = light
	for part: int in cover.pose:
		drawing.pose[part] = cover.pose[part]
	drawing.place()
	drawing.settle()
	for i in 90:
		drawing.blow(cover.wind, Drawing.GROUND - 0.5)
	paper.draw_set_transform(cover.middle)
	if light > 0.0:
		drawFlames(paper, cover, drawing)
	drawing.drawOn(paper)

## As hurt_fx.gd draws them, larger.
func drawFlames(paper: Node2D, cover: Cover, drawing: Drawing) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 69
	var head := drawing.head * Vector2(1.0, -9.0) * cover.zoom
	const TONGUES := 11
	for i in TONGUES:
		var across := (i + random.randf_range(-0.25, 0.25)) / (TONGUES - 1.0) * 2.0 - 1.0
		var root_ := head + Vector2.from_angle(-PI / 2 + across * 1.2) * Vector2(15, 11) * cover.zoom
		var high := cover.flames * random.randf_range(0.55, 1.2) * (1.0 - 0.5 * absf(across))
		var wide := random.randf_range(2.4, 3.4) * cover.zoom
		var turn := random.randf() * TAU
		var middles := PackedVector2Array()
		for j in 5:
			var up := j / 4.0
			middles.append(root_ + Vector2((across * 0.45 + cover.wind.x * 0.35) * high * up * up + sin(turn + up * 4.0) * high * 0.1 * up, 2.0 - high * up))
		var line := Drawing.smooth(middles, 8)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for j in line.size():
			var half := wide * pow(1.0 - float(j) / (line.size() - 1), 0.8)
			left.append(line[j] - Vector2(half, 0))
			right.append(line[j] + Vector2(half, 0))
		right.reverse()
		for j in left.size() - 1:
			var other := right.size() - 1 - j
			paper.draw_primitive(PackedVector2Array([left[j], left[j + 1], right[other - 1], right[other]]), PackedColorArray([Color.WHITE]), PackedVector2Array())
		paper.draw_polyline(left + right, BLACK, 0.45 * cover.nib + 1.0, true)

func addTitle(view: SubViewport, cover: Cover) -> void:
	var letters := AtlasTexture.new()
	letters.atlas = TITLE
	letters.region = TITLE_PART
	var title := TextureRect.new()
	title.texture = letters
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.position = cover.title.position
	title.size = cover.title.size
	var how := ShaderMaterial.new()
	how.shader = TITLE_SHADER
	how.set_shader_parameter("scribbled", 0.68)
	title.material = how
	view.add_child(title)
