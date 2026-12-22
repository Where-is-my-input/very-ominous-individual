extends "res://tests/pad_case.gd"
## Crossing between areas: the player is put into every trigger of every area,
## and into the void, and the engine logs no error while it happens.

const WORLD := "res://Scenes/world.tscn"
const GAME_OVER := "res://Scenes/game_over.tscn"
## Where the player touches nothing.
const NOWHERE := Vector2(-20000, -20000)
const CHUNKS: Dictionary[int, Vector2] = {
	1: Vector2(-896, 0),
	2: Vector2(4692, 414),
	3: Vector2(7798, -828),
	4: Vector2(9112, -2001),
	5: Vector2(7798, -1725),
	6: Vector2(3933, -690),
	7: Vector2(7797, 345),
	8: Vector2(7797, 0),
}

var world: Node2D
var player: CharacterBody2D
var camera: Camera2D
var errors := WimiErrorLog.new()
## What the triggers asked for, in order: [signal name, chunk number].
var asked: Array[Array] = []

func _init() -> void:
	time_limit = 120.0
	errors.include_engine_errors = true

func before_each() -> void:
	Stats.load.connect(heard.bind("load"))
	Stats.unload.connect(heard.bind("unload"))
	Stats.setBoundaries.connect(heard.bind("setBoundaries"))
	OS.add_logger(errors)
	get_tree().node_added.connect(withoutLight)
	await open(WORLD)
	world = get_tree().current_scene
	player = world.get_node("Player")
	camera = world.get_node("Camera2D")
	# Moved by the tests only: it neither falls nor walks.
	player.set_physics_process(false)
	await goTo(NOWHERE)
	noErrors("starting a run")

func after_each() -> void:
	await super()
	noErrors("leaving the run")
	OS.remove_logger(errors)
	get_tree().node_added.disconnect(withoutLight)
	Stats.load.disconnect(heard)
	Stats.unload.disconnect(heard)
	Stats.setBoundaries.disconnect(heard)

func test_a_run_starts_in_the_first_area() -> void:
	check_eq(loaded(), [1], "only the first area is there")
	checkLimits(1, "at the start")

func test_every_loading_trigger() -> void:
	var crossed := 0
	for number: int in CHUNKS:
		await only([number])
		for trigger: String in triggers(number, "loadder.gd"):
			var other: int = node(number, trigger).get("load")
			var leaving: int = node(number, trigger).get("unload")
			check((other > 0) != (leaving > 0), "%d/%s loads or frees one" % [number, trigger])
			var needs: Array[int] = [number]
			if leaving > 0 && leaving != number:
				needs.append(leaving)
			needs.sort()
			await only(needs)
			await cross(number, trigger, ["load", other] if other > 0 else ["unload", leaving])
			crossed += 1
	check_eq(crossed, 40, "every loading trigger was crossed")

func test_every_camera_trigger() -> void:
	var crossed := 0
	for number: int in CHUNKS:
		await only([number])
		for trigger: String in triggers(number, "world_transition.gd"):
			await only([number])
			camera.limit_left = 1
			camera.limit_right = 2
			camera.limit_top = 1
			camera.limit_bottom = 2
			await cross(number, trigger, ["setBoundaries", number])
			checkLimits(number, "%d/%s" % [number, trigger])
			crossed += 1
	check_eq(crossed, 20, "every camera trigger was crossed")

func test_two_triggers_at_once() -> void:
	await meet([[5, 0], [6, 0]])
	check_eq(loaded(), [1, 5, 6], "two areas load together")
	await meet([[5, 0], [5, 0]])
	check_eq(loaded(), [1, 5, 6], "the same area twice is there once")
	await meet([[0, 5], [0, 5]])
	check_eq(loaded(), [1, 6], "and is freed once")
	await meet([[7, 7]])
	check_eq(loaded(), [1, 6], "loaded and freed at once: gone")
	noErrors("two triggers at once")

func test_requests_in_one_frame_count_in_order() -> void:
	Stats.load.emit(5)
	Stats.setBoundaries.emit(5)
	await physics_frames(3)
	check_eq(loaded(), [1, 5], "loaded")
	checkLimits(5, "asked for right after loading")
	Stats.unload.emit(5)
	Stats.load.emit(5)
	await physics_frames(3)
	check_eq(loaded(), [1, 5], "freed and loaded at once: there")
	Stats.load.emit(6)
	Stats.unload.emit(6)
	await physics_frames(3)
	check_eq(loaded(), [1, 5], "loaded and freed at once: gone")
	noErrors("requests in one frame")

func test_the_void_ends_the_run_once() -> void:
	await goTo(area(node(1, "void")).global_position)
	check(await arrived(GAME_OVER), "the ending shows")
	check_eq(Stats.newGame, 1, "New Game+ goes up by one")
	noErrors("reaching the ending")

func test_two_endings_at_once_count_once() -> void:
	var there := NOWHERE * 2.0
	for i in 2:
		var ending := (load("res://Scenes/void.tscn") as PackedScene).instantiate() as Node2D
		ending.position = there
		world.add_child(ending)
	# An area asked for in the same frame has no world to go to any more.
	var trigger := (load("res://Scenes/loadder.tscn") as PackedScene).instantiate() as Node2D
	trigger.set("load", 5)
	trigger.position = there
	world.add_child(trigger)
	await physics_frames(2)
	player.global_position = there
	check(await arrived(GAME_OVER), "the ending shows")
	check_eq(Stats.newGame, 1, "New Game+ goes up by one")
	noErrors("two endings at once")

func test_two_endings_asked_for_count_once() -> void:
	Stats.gameOver.emit()
	Stats.gameOver.emit()
	check(await arrived(GAME_OVER), "the ending shows")
	check_eq(Stats.newGame, 1, "New Game+ goes up by one")
	noErrors("two endings asked for")

func test_requests_as_the_world_goes_away() -> void:
	for freed: bool in [false, true]:
		Stats.load.emit(5)
		Stats.unload.emit(1)
		Stats.setBoundaries.emit(1)
		if freed:
			world.free()
		else:
			Stats.gameOver.emit()
			Stats.load.emit(6)
			Stats.unload.emit(5)
			Stats.setBoundaries.emit(1)
			check(await arrived(GAME_OVER), "the ending shows")
			await open(WORLD)
			world = get_tree().current_scene
	await frames(3)
	noErrors("requests as the world goes away")

func heard(number: int, what: String) -> void:
	asked.append([what, number])

## Puts the player there, with time for the triggers to answer.
func goTo(place: Vector2) -> void:
	player.velocity = Vector2.ZERO
	player.global_position = place
	await physics_frames(4)

## Exactly these areas are loaded, and the player is away from all of them.
func only(numbers: Array[int]) -> void:
	await goTo(NOWHERE)
	for number: int in CHUNKS:
		if number in numbers:
			Stats.load.emit(number)
		else:
			Stats.unload.emit(number)
	await physics_frames(2)
	check_eq(loaded(), numbers, "set up")
	noErrors("setting up")

## Into one trigger. It asks for what it should, and what is loaded afterwards
## is what was asked for (a place can be inside more than one trigger).
func cross(number: int, trigger: String, expected: Array) -> void:
	var label := "area %d, %s" % [number, trigger]
	var wanted := loaded()
	asked.clear()
	await goTo(area(node(number, trigger)).global_position)
	check_has(asked, expected, label)
	for request: Array in asked:
		var other: int = request[1]
		if request[0] == "load" && !(other in wanted):
			wanted.append(other)
		elif request[0] == "unload":
			wanted.erase(other)
	wanted.sort()
	check_eq(loaded(), wanted, "%s: what is loaded" % label)
	noErrors(label)

## Triggers of [load, unload] on one spot, and the player stepping on it.
func meet(pairs: Array[Array]) -> void:
	await goTo(NOWHERE)
	var made: Array[Node2D] = []
	for pair: Array in pairs:
		var trigger := (load("res://Scenes/loadder.tscn") as PackedScene).instantiate() as Node2D
		trigger.set("load", pair[0])
		trigger.set("unload", pair[1])
		trigger.position = NOWHERE * 2.0
		world.add_child(trigger)
		made.append(trigger)
	await physics_frames(2)
	await goTo(NOWHERE * 2.0)
	for trigger: Node2D in made:
		trigger.queue_free()

## The numbers of the areas in the world, each where it belongs.
func loaded() -> Array[int]:
	var numbers: Array[int] = []
	for number: int in CHUNKS:
		for child: Node in world.get_children():
			if child.scene_file_path == scenePath(number):
				numbers.append(number)
				check_eq((child as Node2D).global_position, CHUNKS[number], "where area %d is" % number)
	return numbers

func scenePath(number: int) -> String:
	return "res://Scenes/world_%d.tscn" % number

func chunk(number: int) -> Node2D:
	for child: Node in world.get_children():
		if child.scene_file_path == scenePath(number):
			return child as Node2D
	return null

func node(number: int, trigger: String) -> Node2D:
	return chunk(number).get_node(trigger) as Node2D

func area(trigger: Node2D) -> Node2D:
	return trigger.get_node("Area2D/CollisionShape2D") as Node2D

func triggers(number: int, script: String) -> Array[String]:
	var names: Array[String] = []
	for child: Node in chunk(number).get_children():
		var its := child.get_script() as Script
		if its != null && its.resource_path.get_file() == script:
			names.append(String(child.name))
	return names

func checkLimits(number: int, label: String) -> void:
	var map := chunk(number).get_node("TileMap")
	var used: Rect2i = map.call("get_used_rect")
	var cell: Vector2i = (map.get("tile_set") as TileSet).tile_size
	var from := Vector2i(CHUNKS[number]) + used.position * cell
	var to := Vector2i(CHUNKS[number]) + used.end * cell
	check_eq(Vector2i(camera.limit_left, camera.limit_top), from, "%s: camera's top left" % label)
	check_eq(Vector2i(camera.limit_right, camera.limit_bottom), to, "%s: camera's bottom right" % label)

func noErrors(label: String) -> void:
	var logged := errors.take()
	check_eq(logged.size(), 0, "%s logs no error%s" % [label, "" if logged.is_empty() else ", first: " + logged[0]])
