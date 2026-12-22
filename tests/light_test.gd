extends "res://tests/pad_case.gd"
## The light the player burns in: by lamps, distance and shadows, in the same
## spots as when it was read from the picture. tests/light_picture.tscn, which
## needs a window, compares it with the picture everywhere.

## Every frame is one tick, so what is counted here is the same every run.
const ENGINE_ARGS := ["--fixed-fps", "60"]
const LightMeter := preload("res://Scenes/light_meter.gd")
const WORLD := "res://Scenes/world.tscn"
const DARK := 0.051
const AREAS := 8
## Where it was read from the picture before there was a meter, with every lamp
## of the area on: x, y and how bright.
const DRAWN: Dictionary[int, Array] = {
	1: [Vector3(2021, -73, 0.051), Vector3(3732, 194, 0.051), Vector3(2913, 306, 0.737), Vector3(-1603, 355, 0.851), Vector3(2682, 160, 0.843), Vector3(-2657, 200, 0.769)],
	2: [Vector3(6096, -813, 0.051), Vector3(6171, 261, 0.051), Vector3(6553, 373, 0.914), Vector3(5833, 228, 0.792), Vector3(5749, 187, 0.827), Vector3(5805, 207, 0.808)],
	3: [Vector3(7832, -972, 0.051), Vector3(8407, -828, 0.816), Vector3(8315, -733, 0.051), Vector3(8432, -999, 0.867), Vector3(8668, -1495, 0.867), Vector3(8376, -1059, 0.886)],
	4: [Vector3(9799, -1515, 0.051), Vector3(9049, -2062, 0.051), Vector3(9711, -2042, 0.906), Vector3(10118, -1741, 1.000), Vector3(9260, -1755, 1.000)],
	5: [Vector3(7499, -1303, 0.694), Vector3(5965, -1416, 0.682), Vector3(5464, -1365, 0.051), Vector3(5589, -1275, 0.051), Vector3(5935, -1330, 0.733), Vector3(7437, -1277, 0.722)],
	6: [Vector3(2919, -746, 0.051), Vector3(1009, -1011, 0.051), Vector3(2589, -1679, 0.871), Vector3(2800, -1678, 0.871), Vector3(1223, -1689, 0.910), Vector3(1941, -1316, 0.741)],
	7: [Vector3(10211, -757, 0.706), Vector3(10941, 584, 0.051), Vector3(9120, 649, 0.051), Vector3(10232, -811, 0.761), Vector3(9958, -793, 0.765), Vector3(9603, -110, 0.898)],
	8: [Vector3(8398, 516, 0.906), Vector3(8162, 560, 0.051), Vector3(8462, 182, 0.051), Vector3(8357, 460, 0.847), Vector3(8497, 456, 0.839), Vector3(8165, 483, 0.871)],
}

func after_each() -> void:
	for child: Node in get_children():
		child.queue_free()
	await super()

func add(scene: String, at: Vector2) -> Node2D:
	var node: Node2D = (load("res://Scenes/%s.tscn" % scene) as PackedScene).instantiate()
	node.position = at
	add_child(node)
	return node

## A lamp at the middle of the world, shining down.
func lamp() -> Node2D:
	var node := add("light_1", Vector2.ZERO)
	(node.get_node("LightBulb") as Node2D).call("setLightState", true)
	return node

func at(spot: Vector2) -> float:
	return LightMeter.luminanceAt(get_tree(), spot)

func checkLit(spot: Vector2, what: String) -> void:
	check_gt(at(spot), 0.5, "%s: lit" % what)

func checkDark(spot: Vector2, what: String) -> void:
	check_near(at(spot), DARK, 0.005, "%s: dark" % what)

func test_the_same_spots_burn_as_in_the_picture() -> void:
	await open(WORLD)
	var world := get_tree().current_scene
	world.process_mode = Node.PROCESS_MODE_DISABLED
	for area in range(1, AREAS + 1):
		world.call("loadWorld", area)
		for other in range(1, AREAS + 1):
			if other != area:
				world.call("unloadWorld", other)
		await frames(2)
		var chunk: Node2D = world.get("chunks")[area]
		for bulb: Node in chunk.find_children("LightBulb", "", true, false):
			bulb.call("setLightState", true)
		for drawn: Vector3 in DRAWN[area]:
			var spot := Vector2(drawn.x, drawn.y)
			check_near(at(spot), drawn.z, 0.01, "area %d at %s" % [area, spot])

func test_a_lamp_lights_what_it_shines_on() -> void:
	checkDark(Vector2(0, 100), "no lamp")
	var node := lamp()
	checkLit(Vector2(0, 100), "under it")
	checkLit(Vector2(0, 820), "as far as it burns")
	check_between(at(Vector2(0, 860)), 0.4, 0.5, "a little further it only shows")
	checkDark(Vector2(0, 1600), "out of reach")
	checkLit(Vector2(180, 400), "within its cone")
	checkDark(Vector2(220, 400), "beside its cone")
	checkDark(Vector2(0, -100), "above it")
	node.rotation = PI
	checkLit(Vector2(0, -100), "above it, upside down")
	checkDark(Vector2(0, 100), "under it, upside down")
	node.rotation = 0.0
	node.scale = Vector2(1.0, 0.25)
	checkLit(Vector2(0, 200), "under it, squashed")
	checkDark(Vector2(0, 400), "a quarter as far, squashed")
	checkLit(Vector2(180, 100), "four times as wide, squashed")
	node.scale = Vector2.ONE
	node.call("switch")
	checkDark(Vector2(0, 100), "off")
	node.call("switch")
	checkLit(Vector2(0, 100), "on again")

func test_two_dim_lamps_burn_together() -> void:
	lamp()
	var spot := Vector2(0, 900)
	check_between(at(spot), 0.3, 0.5, "one is too dim")
	add("light_1", Vector2(60, 0)).get_node("LightBulb").call("setLightState", true)
	checkLit(spot, "two")

func test_boxes_and_platforms_give_shade() -> void:
	lamp()
	for scene: String in ["rb_box", "moving_platform"]:
		var thing := add(scene, Vector2(0, 200))
		thing.process_mode = Node.PROCESS_MODE_DISABLED
		var occluder: LightOccluder2D = thing.find_children("*", "LightOccluder2D", true, false)[0]
		occluder.global_position = Vector2(0, 200)
		checkLit(Vector2(0, 150), "above the %s" % scene)
		checkDark(Vector2(0, 260), "under the %s" % scene)
		checkDark(Vector2(0, 700), "far under the %s" % scene)
		occluder.global_position = Vector2(300, 200)
		checkLit(Vector2(0, 260), "the %s moved away" % scene)
		thing.free()

func test_walls_give_shade() -> void:
	lamp()
	var walls := add("tile_map", Vector2(0, 0)) as TileMap
	# A whole tile, and one that is solid only in its upper part.
	for atlas: Vector2i in [Vector2i(2, 9), Vector2i(2, 0)]:
		walls.set_cell(0, Vector2i(0, 4), 0, atlas)
		var solid := walls.get_cell_tile_data(0, Vector2i(0, 4)).get_occluder_polygon(0, 0).polygon
		check_eq(solid[2].y, 34.5 if atlas.y == 9 else 5.0, "the tile's shape")
		checkLit(Vector2(30, 260), "above the wall")
		checkDark(Vector2(30, 360), "under the wall")
		checkDark(Vector2(60, 700), "far under the wall")
		checkLit(Vector2(-30, 360), "beside the wall")
	walls.erase_cell(0, Vector2i(0, 4))
	checkLit(Vector2(30, 360), "no wall")

## The light is that of the very tick, wherever the camera is.
func test_the_player_burns_where_it_stands_and_nowhere_else() -> void:
	lamp()
	var player := add("player", Vector2(0, 100)) as CharacterBody2D
	player.gravity = 0.0
	await physics_frames(3)
	check(player.isLit, "lit")
	check_near(player.luminance, at(player.global_position), 0.001, "as bright as the spot")
	player.global_position = Vector2(30000, 100)
	var health: float = player.health
	await physics_frames(2)
	check(!player.isLit, "dark at once")
	check_ge(player.health, health, "not burnt by the light left behind")
	await physics_frames(30)
	player.global_position = Vector2(0, 100)
	health = player.health
	await physics_frames(2)
	check(player.isLit, "lit at once")
	check_lt(player.health, health, "burning at once")

## What the meter counts is told by groups and by the world's darkness: all the
## scenes have to keep to it.
func test_every_lamp_and_occluder_is_counted() -> void:
	var skin := 0.0
	for tone: float in LightMeter.SKIN:
		skin += tone / LightMeter.SKIN.size()
	check_near(skin * LightMeter.AMBIENT, DARK, 0.001, "the player in the dark")
	var scenes: Array[String] = [WORLD, "res://Scenes/debug_room.tscn"]
	for area in range(1, AREAS + 1):
		scenes.append("res://Scenes/world_%d.tscn" % area)
	for path: String in scenes:
		var scene := (load(path) as PackedScene).instantiate()
		for sun: DirectionalLight2D in scene.find_children("*", "DirectionalLight2D", true, false):
			check_near(1.0 - sun.energy, LightMeter.AMBIENT, 0.001, "%s: the dark" % path)
		var mask := 0
		for light: PointLight2D in scene.find_children("*", "PointLight2D", true, false):
			if light.visible:
				check(light.is_in_group(LightMeter.LAMPS), "%s: %s is a lamp" % [path, light.name])
				check(light.texture is GradientTexture2D, "%s: %s has a gradient" % [path, light.name])
				mask |= light.shadow_item_cull_mask
		for occluder: LightOccluder2D in scene.find_children("*", "LightOccluder2D", true, false):
			if occluder.occluder_light_mask & mask:
				check(occluder.is_in_group(LightMeter.SHADES), "%s: %s gives shade" % [path, occluder.get_parent().name])
		for walls: Node in scene.find_children("*", "TileMap") + scene.find_children("*", "TileMapLayer"):
			check(walls.is_in_group(LightMeter.WALLS), "%s: %s is a wall" % [path, walls.name])
		scene.free()
