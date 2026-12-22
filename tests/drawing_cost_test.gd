extends "res://tests/run_case.gd"
## What kept a browser busy (N28), told by what is drawn and when, not by a clock: the
## walls give shade as a few lines and not tile by tile, the same shade; and the threads of
## a floor button are drawn no more often than they change.

const Threads := preload("res://Scenes/button_threads.gd")
const PAIRS := 150 # ways compared in each area
const FAR := 700.0 # px, the longest of them
const LINES := 60 # an area's, at most: area 7, with the most loose bits, has 55

func outlinesOf(walls: TileMapLayer) -> Array[OccluderPolygon2D]:
	var found: Array[OccluderPolygon2D] = []
	for child in walls.get_children():
		if child is LightOccluder2D:
			found.append((child as LightOccluder2D).occluder)
	return found

func shadeTiles(walls: TileMapLayer) -> int:
	return walls.get_used_cells().filter(func(cell: Vector2i) -> bool: return walls.get_cell_tile_data(cell).get_occluder_polygons_count(0) > 0).size()

func test_the_walls_give_shade_as_a_few_lines() -> void:
	await only([1, 2, 3, 4, 5, 6, 7, 8])
	for number in range(1, AREAS + 1):
		var walls := area(number).get_node("TileMap") as TileMapLayer
		check(!walls.occlusion_enabled, "area %d: not tile by tile as well" % number)
		var lines := outlinesOf(walls)
		check_between(lines.size(), 1, mini(LINES, shadeTiles(walls) / 5), "area %d: lines for its %d tiles" % [number, shadeTiles(walls)])
		for shade: Node in walls.get_children():
			if shade is LightOccluder2D:
				check_eq((shade as LightOccluder2D).occluder_light_mask, walls.tile_set.get_occlusion_layer_light_mask(0), "area %d: for the same lamps" % number)
				check(!shade.is_in_group(LightMeter.SHADES), "area %d: the meter counts the tiles" % number)

func test_the_lines_stop_the_light_where_the_tiles_do() -> void:
	await only([1, 2, 3, 4, 5, 6, 7, 8])
	var random := RandomNumberGenerator.new()
	random.seed = 28
	for number in range(1, AREAS + 1):
		var walls := area(number).get_node("TileMap") as TileMapLayer
		var lines := outlinesOf(walls)
		var all := Rect2(Vector2(walls.get_used_rect().position) * 69.0, Vector2(walls.get_used_rect().size) * 69.0)
		var stopped := 0
		var differ := 0
		var compared := 0
		while compared < PAIRS:
			var from := all.position + Vector2(random.randf(), random.randf()) * all.size
			var to := from + Vector2.from_angle(random.randf() * TAU) * random.randf() * FAR
			if !all.has_point(to) || isIn(walls, from) || isIn(walls, to):
				continue
			compared += 1
			var byTiles := LightMeter.isWalled(walls, from, to)
			stopped += int(byTiles)
			differ += int(byTiles != isStopped(lines, from, to))
		check_eq(differ, 0, "area %d: ways the lines and the tiles tell apart" % number)
		check_between(stopped, PAIRS / 10, PAIRS - 5, "area %d: some stopped, some not" % number)

func isIn(walls: TileMapLayer, spot: Vector2) -> bool:
	var tile := walls.get_cell_tile_data(walls.local_to_map(spot))
	return tile != null && tile.get_occluder_polygons_count(0) > 0

func isStopped(lines: Array[OccluderPolygon2D], from: Vector2, to: Vector2) -> bool:
	for line in lines:
		for i in range(1, line.polygon.size()):
			if Geometry2D.segment_intersects_segment(from, to, line.polygon[i - 1], line.polygon[i]) != null:
				return true
	return false

func test_an_area_that_comes_back_has_the_lines_it_had() -> void:
	await only([6])
	var before := outlinesOf(area(6).get_node("TileMap") as TileMapLayer)
	await only([6])
	check(before == outlinesOf(area(6).get_node("TileMap") as TileMapLayer), "not worked out again")

func test_threads_are_drawn_only_as_they_change() -> void:
	await only([6])
	for spider in things(6, SPIDER):
		spider.free()
	await physics_frames(Threads.GONE + 5)
	var button := things(6, FLOOR_BUTTON)[0]
	for platform in button.get_node("platforms").get_children():
		platform.process_mode = Node.PROCESS_MODE_DISABLED
	var threads := button.get_node("Threads") as Threads
	var drawn: Array[int] = [0, 0]
	threads.draw.connect(func() -> void: drawn[0] += 1)
	threads.strokes.draw.connect(func() -> void: drawn[1] += 1)
	await physics_frames(5)
	check_eq(drawn, [0, 0] as Array[int], "nothing while no one steps on it")
	button.call("count", 1)
	check(await soon(func() -> bool: return !threads.is_physics_processing(), 40), "gone")
	check_between(drawn[0], Threads.RUNS, Threads.RUNS + 3, "the threads: as they run out, and once to be gone")
	check_between(drawn[1], Threads.GONE - 2, Threads.GONE + 2, "the strokes: once a tick")
	check_near(threads.self_modulate.a, 0.0, 0.001, "faded out")
	drawn.fill(0)
	await physics_frames(20)
	check_eq(drawn, [0, 0] as Array[int], "nothing afterwards")

func test_a_thread_follows_a_platform_that_moves() -> void:
	await only([6])
	var button := things(6, FLOOR_BUTTON)[0]
	var threads := button.get_node("Threads") as Threads
	button.call("count", 1)
	await physics_frames(Threads.RUNS + 4)
	check_eq(threads.drawnTo.size(), threads.targets.size(), "drawn to all of them")
	var platform := threads.targets[-1]
	platform.get_parent().process_mode = Node.PROCESS_MODE_DISABLED
	await physics_frames(2)
	platform.position += Vector2(0, 30)
	await physics_frames(2)
	check_near(threads.drawnTo[-1].y, threads.to_local(platform.global_position).y, 0.01, "drawn again, to where it is")
