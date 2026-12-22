extends Node
## Whether light_meter.gd tells the light the picture shows. It draws every area
## with all its lamps on, and more boxes and platforms in the way, and compares
## the picture with the meter all over it; then the player's own two by two
## pixels at random spots. It needs a window, so the suites leave it out:
##   godot --path . --log-file build/light.log res://tests/light_picture.tscn
## It fails (exit code 1) when they tell apart a spot that is not on the edge of
## a shadow, or a brightness there. `-- --out=<dir>` also saves the pictures.

const LightMeter := preload("res://Scenes/light_meter.gd")
const AREAS := 8
const STEP := 6 # px between two spots compared
const TILE := 2048 # px of a picture's side, at most
const SPOTS := 250 # an area, read as the player's own pixels
## How far (px) an edge may be from where it is drawn: a shadow is drawn from
## 512 depths to a quarter turn of a lamp, a few px apart at the far end of its
## light.
const EDGE := 5
const LUMINANCE := 0.02
const LIT := 0.5

var world: Node2D
var player: CharacterBody2D
var random := RandomNumberGenerator.new()
var failures := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	random.seed = 7
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world = (load("res://Scenes/world.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	AudioServer.set_bus_mute(0, true)
	get_tree().paused = true
	player = world.get_node("Player")
	print("area | spots | picture and meter differ on lit | furthest from an edge, px | luminance off, mean and most, away from edges")
	var only := areaAsked()
	for area in range(1, AREAS + 1):
		if only > 0 && area != only:
			continue
		await compare(area)
	print("RESULT: ", "all the same" if failures == 0 else "%d areas differ" % failures)
	get_tree().quit(0 if failures == 0 else 1)

func compare(area: int) -> void:
	world.call("loadWorld", area)
	for other in range(1, AREAS + 1):
		if other != area:
			world.call("unloadWorld", other)
	var chunk: Node2D = world.get("chunks")[area]
	for bulb: Node in chunk.find_children("LightBulb", "", true, false):
		bulb.call("setLightState", true)
	var walls: TileMapLayer = chunk.get_node("TileMap")
	var cells := walls.get_used_rect()
	var size := Vector2(walls.tile_set.tile_size)
	var all := Rect2(walls.to_global(Vector2(cells.position) * size), Vector2(cells.size) * size)
	putInTheWay(chunk, walls, all)
	var spots := 0
	var differ := 0
	var furthest := 0
	var off := 0.0
	var most := 0.0
	var compared := 0
	for x in range(0, int(all.size.x), TILE):
		for y in range(0, int(all.size.y), TILE):
			var part := Rect2(all.position + Vector2(x, y), Vector2(TILE, TILE)).intersection(all)
			var picture := await draw(part)
			save(picture, "area_%d_%d_%d" % [area, x, y])
			for px in range(0, picture.get_width(), STEP):
				for py in range(0, picture.get_height(), STEP):
					var spot := part.position + Vector2(px, py) + Vector2(0.5, 0.5)
					if walled(walls, spot):
						continue
					spots += 1
					var shown := picture.get_pixel(px, py).get_luminance()
					var told := plain(spot)
					if (shown > LIT) != (told > LIT):
						differ += 1
						furthest = maxi(furthest, toEdge(spot, told > LIT))
					elif absf(shown - told) <= LUMINANCE || toEdge(spot, told, true) > EDGE:
						compared += 1
						off += absf(shown - told)
						most = maxf(most, absf(shown - told))
	print("%4d | %6d | %4d (%.2f%%) | %2d | %.4f, %.4f" % [area, spots, differ, 100.0 * differ / spots, furthest, off / compared, most])
	var own := await asThePlayer(walls, all)
	if furthest > EDGE || most > LUMINANCE || !own:
		failures += 1

## Boxes, turned any way, and platforms, all over the area.
func putInTheWay(chunk: Node2D, walls: TileMapLayer, all: Rect2) -> void:
	for i in 40:
		var scene := "res://Scenes/moving_platform.tscn" if i % 8 == 0 else "res://Scenes/rb_box.tscn"
		var thing: Node2D = (load(scene) as PackedScene).instantiate()
		thing.position = freeSpot(walls, all) - chunk.global_position
		thing.rotation = random.randf() * TAU
		chunk.add_child(thing)

func freeSpot(walls: TileMapLayer, all: Rect2) -> Vector2:
	while true:
		var spot := all.position + Vector2(random.randf(), random.randf()) * all.size
		if !walled(walls, spot):
			return spot
	return Vector2.ZERO

## Inside a wall, where the player can't be.
func walled(walls: TileMapLayer, spot: Vector2) -> bool:
	var tile := walls.get_cell_tile_data(walls.local_to_map(walls.to_local(spot)))
	return tile != null && tile.get_occluder_polygons_count(0) > 0

## The light on a plain surface as bright as the player's middle, on average.
func plain(spot: Vector2) -> float:
	var light := LightMeter.AMBIENT
	for lamp: PointLight2D in get_tree().get_nodes_in_group(LightMeter.LAMPS):
		light += LightMeter.lampLight(lamp, spot)
	return minf(light * tone(), 1.0)

func tone() -> float:
	var sum := 0.0
	for each: float in LightMeter.SKIN:
		sum += each
	return sum / LightMeter.SKIN.size()

## How many px away the meter's own answer changes: from lit to dark, or by
## more than LUMINANCE.
func toEdge(spot: Vector2, told: Variant, byLuminance: bool = false) -> int:
	for distance in range(1, 3 * EDGE):
		for turn in 16:
			var there := plain(spot + Vector2.from_angle(turn * TAU / 16.0) * distance)
			if absf(there - float(told)) > LUMINANCE if byLuminance else (there > LIT) != bool(told):
				return distance
	return 3 * EDGE

## `part` of the world with that surface over everything, in the light that
## reaches the player.
func draw(part: Rect2) -> Image:
	var surface := ColorRect.new()
	surface.position = part.position
	surface.size = part.size
	surface.color = Color(tone(), tone(), tone())
	surface.z_index = 1000 # the lamps light up to 1024
	world.add_child(surface)
	var image := await shoot(Vector2i(part.size), part.get_center())
	surface.free()
	return image

func shoot(size: Vector2i, centre: Vector2) -> Image:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.world_2d = get_tree().root.world_2d
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	viewport.canvas_transform = Transform2D(0.0, Vector2(size) / 2.0 - centre)
	for i in 2:
		await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.free()
	return image

## The player put at random spots, read as the game used to: two by two pixels at its
## middle, drawn with all the lights, against the player's own reading. She draws
## herself unlit, so four pixels as bright as the rule says (SKIN) stand in for her.
func asThePlayer(walls: TileMapLayer, all: Rect2) -> bool:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(2, 2)
	viewport.world_2d = get_tree().root.world_2d
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	standIn()
	player.z_index = 1000 # over the boxes put in the way, which are in front of it in play
	var litSpots := 0
	var differ := 0
	var far := 0
	var most := 0.0
	for i in SPOTS:
		player.global_position = freeSpot(walls, all).round()
		viewport.canvas_transform = Transform2D(0.0, Vector2.ONE - player.global_position)
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		image.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		var shown := image.get_pixel(0, 0).get_luminance()
		player.call("readLight")
		var told: float = player.get("luminance")
		litSpots += int(shown > LIT)
		if (shown > LIT) != (told > LIT):
			differ += 1
			far += int(toEdge(player.global_position, told > LIT) > EDGE)
		elif toEdge(player.global_position, plain(player.global_position), true) > EDGE:
			most = maxf(most, absf(shown - told))
	viewport.free()
	print("       the player at %d spots, %d lit: %d differ, %d of them away from an edge; luminance off by %.4f at most" % [SPOTS, litSpots, differ, far, most])
	return far == 0 && most <= LUMINANCE

func standIn() -> void:
	if player.has_node("StandIn"):
		return
	(player.get_node("Figure") as Node2D).hide()
	var four := Image.create_empty(2, 2, false, Image.FORMAT_RGBF)
	for i in 4:
		var tone_ := LightMeter.SKIN[i]
		four.set_pixel(i % 2, i / 2, Color(tone_, tone_, tone_))
	var middle := Sprite2D.new()
	middle.name = "StandIn"
	middle.texture = ImageTexture.create_from_image(four)
	middle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(middle)

func save(image: Image, named: String) -> void:
	var folder := WimiShot.out_dir("")
	if folder != "":
		WimiShot.save_image(image, folder.path_join(named + ".png"))

## `-- --area=4` compares that one alone.
func areaAsked() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--area="):
			return int(argument.trim_prefix("--area="))
	return 0
