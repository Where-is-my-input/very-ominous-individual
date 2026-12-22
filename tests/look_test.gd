extends "res://tests/pad_case.gd"
## The hand-drawn look (N18): the liquid fog opens around the player and closes
## behind them, stands still while the game is paused, and goes on from one area to
## the next as if there was no border; every area has the look, and its walls are
## drawn where they are solid.

const WORLD := "res://Scenes/world.tscn"
const FogField := preload("res://Scenes/fog_field.gd")
const Land := preload("res://Scenes/land.gd")
const Look := preload("res://Scenes/look.gd")
const Stage := preload("res://Scenes/stage.gd")
const AREAS := 8
const TICK := 1.0 / 60.0
const HALL := Vector2(-704, 325) # where a run starts, on its feet

var world: Node2D
var player: CharacterBody2D
var stage: Stage

func start() -> void:
	await open(WORLD)
	world = get_tree().current_scene
	player = world.get_node("Player")
	stage = world.get_node("Stage")
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO

## How far the fog is pushed away at a place of the world.
func pushedAt(place: Vector2) -> float:
	return stage.field.at(place - stage.land.corner)

func test_it_opens_and_flows_back() -> void:
	var field := FogField.new(Vector2i(40, 20), 34.5)
	var spot := Vector2(690, 345)
	check_eq(field.at(spot), 0.0, "at rest")
	for i in 30:
		field.push(spot, Vector2(74, 66), 0.0, TICK)
		field.step(TICK)
	check(field.at(spot) > 0.9, "open where someone stands (%.2f)" % field.at(spot))
	check_near(field.at(spot + Vector2(400, 0)), 0.0, 0.1, "as it was far from there")
	for i in 20:
		field.step(TICK)
	check_between(field.at(spot), 0.1, 0.95, "a third of a second later it is still coming back")
	var least := 1.0
	for i in 240:
		field.step(TICK)
		least = minf(least, field.at(spot))
	check(least < 0.0, "it comes back a little too far, as a liquid (%.2f)" % least)
	check_near(field.at(spot), 0.0, 0.05, "and settles")
	for i in 600:
		field.step(TICK)
	check(!field.stirred.has_area(), "then there is nothing left to work out")

func test_faster_stirs_it_more() -> void:
	var step := highestPile(0.1)
	var dash := highestPile(1.0)
	check(dash > 2.0 * step && dash > 0.05, "a dash piles it up (%.2f) more than a step (%.2f)" % [dash, step])

## How high the fog stands around a thing that has just pushed it.
func highestPile(hurry: float) -> float:
	var field := FogField.new(Vector2i(40, 20), 34.5)
	for i in 12:
		field.push(Vector2(690, 345), Vector2(74, 66), hurry, TICK)
		field.step(TICK)
	var least := 0.0
	for each in field.pushed:
		least = minf(least, each)
	return -least

func test_the_window_goes_along() -> void:
	var field := FogField.new(Vector2i(40, 20), 34.5)
	var spot := Vector2(690, 345)
	for i in 30:
		field.push(spot, Vector2(74, 66), 0.0, TICK)
	var before := field.at(spot)
	for place: Vector2i in [Vector2i(8, 0), Vector2i(-8, -4), Vector2i(3, 5)]:
		field.moveTo(place)
		check_eq(field.at(spot), before, "the same at the same place of the world")
	field.moveTo(Vector2i(100, 100))
	check_eq(field.at(spot), 0.0, "still, out of the window")
	check(!field.stirred.has_area(), "and nothing left to work out")

func test_it_opens_around_the_player_and_closes_behind() -> void:
	await start()
	player.global_position = HALL
	await physics_frames(40)
	check(pushedAt(HALL) > 0.9, "open around the player")
	for i in 40: # a run to the right
		player.velocity = Vector2(300, 0)
		player.global_position.x += 5.0
		await physics_frames(2)
		if i % 10 == 9:
			check(pushedAt(player.global_position) > 0.8, "never over the player on the run")
	player.velocity = Vector2.ZERO
	check(await wait_until(func() -> bool: return absf(pushedAt(HALL)) < 0.2, 5.0), "closed where the player was")
	check(pushedAt(player.global_position) > 0.9, "and open where they are")
	get_tree().paused = true
	await frames(2)
	var before := stage.field.pushed.duplicate()
	var clock := stage.clock
	player.global_position = HALL
	await wait_until(func() -> bool: return false, 0.3)
	check(stage.field.pushed == before && stage.clock == clock, "it stands still while the game is paused")
	get_tree().paused = false
	check(await wait_until(func() -> bool: return pushedAt(HALL) > 0.9, 2.0), "and goes on after")

func test_every_area_has_the_look() -> void:
	for number in range(1, AREAS + 1):
		var area: Node = (load("res://Scenes/world_%d.tscn" % number) as PackedScene).instantiate()
		var look := area.get_node_or_null("Look") as Look
		var walls := area.get_node("TileMap") as TileMapLayer
		check(look != null && look.walls == walls, "area %d has it, over its own tiles" % number)
		check(walls.visible, "a hidden tile map would stop no light")
		check_eq(walls.modulate.a, 0.0, "its own tiles are not seen under the drawn ones")
		check(area.find_children("*", "ColorRect", false, false).is_empty(), "nor the old background")
		area.free()

## What is drawn as solid is what one stands on, in every area.
func test_the_walls_are_drawn_where_they_are_solid() -> void:
	await start()
	var land := stage.land
	var wrong := 0
	var tiles := 0
	for number in range(1, AREAS + 1):
		var area: Node2D = (load("res://Scenes/world_%d.tscn" % number) as PackedScene).instantiate()
		area.position = (world.get("CHUNKS") as Dictionary)[number]["position"]
		world.add_child(area)
		var walls := area.get_node("TileMap") as TileMapLayer
		for cell in walls.get_used_cells():
			var place := (walls.to_global(walls.map_to_local(cell)) - land.corner) / Land.TILE
			var isSolid := walls.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0
			var isDrawn := land.kind(floori(place.x), floori(place.y)) in [Land.WALL, Land.SLAB]
			tiles += 1
			wrong += int(isSolid != isDrawn)
		area.free()
	check(tiles > 3000, "%d tiles" % tiles)
	check_eq(wrong, 0, "tiles drawn wrong")

## From area to area on foot, as they load and go: nothing of the look changes.
func test_no_border_is_felt() -> void:
	await start()
	check(await wait_until(func() -> bool: return stage.walls.undrawn.is_empty(), 10.0), "every wall is drawn, in the end")
	var walls := stage.walls.lines.get_child_count()
	player.global_position = Vector2(3560, 390)
	await physics_frames(40)
	var least := 1.0
	var jump := 0.0
	var here := Vector2(4002, 390) # in the middle of the border
	var last := pushedAt(here)
	while player.global_position.x < 4800.0:
		player.velocity = Vector2(600, 0)
		player.global_position.x += 10.0
		await physics_frames(1)
		least = minf(least, pushedAt(player.global_position))
		jump = maxf(jump, absf(pushedAt(here) - last))
		last = pushedAt(here)
	check(world.call("isLoaded", 2) && !world.call("isLoaded", 1), "in area 2, and area 1 is gone")
	check(least > 0.6, "always open around the player (%.2f)" % least)
	check_between(jump, 0.02, 0.35, "it moves at the border, and never jumps")
	check_eq(stage.walls.lines.get_child_count(), walls, "no wall came or went")

## The backdrop is only as large as the screen: it has to be there wherever one is
## put, in the same frame.
func test_there_is_a_backdrop_everywhere() -> void:
	await start()
	var camera := world.get_node("Camera2D") as Camera2D
	for place in stage.land.places:
		player.global_position = stage.land.corner + Vector2(place.get_center()) * Land.TILE
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			camera.set_limit(side, 100000 if side in [SIDE_RIGHT, SIDE_BOTTOM] else -100000)
		await frames(1)
		camera.reset_smoothing()
		await frames(2)
		var seen := stage.get_viewport().get_canvas_transform().affine_inverse() * stage.get_viewport_rect()
		check(seen.has_point(player.global_position), "the camera is there")
		check(stage.backdrop.get_global_rect().encloses(seen), "behind all that is seen")
		check(stage.ground - stage.eye.y >= stage.GROUND.x && stage.ground - stage.eye.y <= stage.GROUND.y, "with trees that stand below")
